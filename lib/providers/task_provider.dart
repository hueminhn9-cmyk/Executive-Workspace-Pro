import 'dart:async';
import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../services/notification_service.dart';
import '../models/task_model.dart';

class TaskProvider with ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();

  List<TaskModel> _tasks = [];
  List<Map<String, dynamic>> _myWorkspaces = [];
  String? _selectedWorkspaceId;
  String? _selectedWorkspaceName;
  bool _isLoading = false;
  String _currentFilter = 'Mới nhất';

  /// Filter theo trạng thái Kanban: null = hiển thị tất cả
  String? _statusFilter;

  // ─── Stream subscriptions (tránh memory leak) ────────────────────────────
  StreamSubscription<List<Map<String, dynamic>>>? _workspacesSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _tasksSubscription;

  // ═══ GETTERS ═══════════════════════════════════════════════════════════════

  List<TaskModel> get tasks {
    List<TaskModel> filtered = List.from(_tasks);

    // Lọc theo status Kanban nếu đang filter
    if (_statusFilter != null) {
      filtered = filtered.where((t) => t.status == _statusFilter).toList();
    }

    // Sắp xếp
    if (_currentFilter == 'Mới nhất') {
      filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } else if (_currentFilter == 'Gần hết hạn') {
      filtered.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    } else if (_currentFilter == 'Ưu tiên') {
      filtered.sort((a, b) => a.priority.compareTo(b.priority));
    }
    return filtered;
  }

  /// Tất cả tasks chưa lọc (dùng cho analytics)
  List<TaskModel> get allTasks => _tasks;

  List<Map<String, dynamic>> get myWorkspaces => _myWorkspaces;
  String? get selectedWorkspaceId => _selectedWorkspaceId;
  String? get selectedWorkspaceName => _selectedWorkspaceName;
  bool get isLoading => _isLoading;
  String get currentFilter => _currentFilter;
  String? get statusFilter => _statusFilter;

  /// Đếm tasks theo từng status (dùng cho tab badges)
  int countByStatus(String status) =>
      _tasks.where((t) => t.status == status).length;

  // ═══ SETTERS ═══════════════════════════════════════════════════════════════

  void setFilter(String filter) {
    _currentFilter = filter;
    notifyListeners();
  }

  void setStatusFilter(String? status) {
    _statusFilter = status;
    notifyListeners();
  }

  // ═══ WORKSPACE METHODS ═════════════════════════════════════════════════════

  void initWorkspacesListener(String myEmail) {
    if (myEmail.isEmpty) return;

    // HUỶ subscription cũ trước khi tạo mới (tránh duplicate listener)
    _workspacesSubscription?.cancel();

    _isLoading = true;
    notifyListeners();

    _workspacesSubscription =
        _firebaseService.getMyWorkspacesStream(myEmail).listen(
      (workspaces) {
        _myWorkspaces = workspaces;
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('TaskProvider.initWorkspacesListener error: $error');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void selectWorkspace(String id, String name) {
    // Huỷ subscription tasks cũ nếu đang chọn workspace mới
    _tasksSubscription?.cancel();

    _selectedWorkspaceId = id;
    _selectedWorkspaceName = name;
    _statusFilter = null;
    _isLoading = true;
    notifyListeners();

    _tasksSubscription = _firebaseService
        .getWorkspaceTasksStream(id)
        .listen(
      (updatedTasks) {
        _tasks = updatedTasks
            .map((dataMap) => TaskModel.fromMap(dataMap, dataMap['id'] ?? ''))
            .toList();
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('TaskProvider.selectWorkspace tasks error: $error');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void clearWorkspaceSession() {
    _workspacesSubscription?.cancel();
    _tasksSubscription?.cancel();
    _workspacesSubscription = null;
    _tasksSubscription = null;
    _tasks = [];
    _myWorkspaces = [];
    _selectedWorkspaceId = null;
    _selectedWorkspaceName = null;
    _statusFilter = null;
    _isLoading = false;
    notifyListeners();
  }

  // ═══ TASK CRUD ═════════════════════════════════════════════════════════════

  Future<void> addTask({
    required String workspaceId,
    required String title,
    required String description,
    required String fileUrl,
    List<String>? fileUrls,
    required int priority,
    required String createdBy,
    required DateTime dueDate,
    required List<String> assignedTo,
    List<String>? dependsOn,
  }) async {
    try {
      await _firebaseService.insertTask(
        workspaceId: workspaceId,
        title: title,
        description: description,
        fileUrl: fileUrl,
        fileUrls: fileUrls ?? [],
        priority: priority,
        createdBy: createdBy,
        dueDate: dueDate,
        assignedTo: assignedTo,
        dependsOn: dependsOn,
      );
      await NotificationService.showInstantNotification(
        '✅ Task Assigned & Created',
        "Đã tạo và giao task: '$title'",
        id: 1,
      );
    } catch (e) {
      debugPrint('TaskProvider.addTask error: $e');
    }
  }

  Future<bool> deleteTask(String taskId, String requestUserEmail) async {
    try {
      return await _firebaseService.deleteTaskWithRoleCheck(
          taskId, requestUserEmail);
    } catch (e) {
      debugPrint('TaskProvider.deleteTask error: $e');
      return false;
    }
  }

  Future<void> toggleMemberStatus(
      String taskId, String memberEmail, bool isChecked) async {
    try {
      await _firebaseService.toggleMemberTaskStatus(
          taskId, memberEmail, isChecked);
      await NotificationService.showInstantNotification(
        '🔄 Task Status Synced',
        "Đã đánh dấu: ${isChecked ? 'Hoàn thành ✅' : 'Chưa xong ❌'}",
        id: 2,
      );
    } catch (e) {
      debugPrint('TaskProvider.toggleMemberStatus error: $e');
    }
  }

  /// Cập nhật trạng thái Kanban (mục 7)
  Future<void> updateTaskStatus(String taskId, String newStatus) async {
    try {
      await _firebaseService.updateTaskStatus(taskId, newStatus);
    } catch (e) {
      debugPrint('TaskProvider.updateTaskStatus error: $e');
    }
  }

  /// Cập nhật mô tả Task (mục 4)
  Future<void> updateTaskDescription(
      String taskId, String newDescription) async {
    try {
      await _firebaseService.updateTaskDescription(taskId, newDescription);
    } catch (e) {
      debugPrint('TaskProvider.updateTaskDescription error: $e');
    }
  }

  /// Ghi lại việc user đã xem Task (mục 6)
  Future<void> markTaskViewed(String taskId, String viewerEmail) async {
    try {
      await _firebaseService.markTaskViewed(taskId, viewerEmail);
    } catch (e) {
      debugPrint('TaskProvider.markTaskViewed error: $e');
    }
  }

  /// Cập nhật task dependencies (mục 8)
  Future<void> updateTaskDependencies(
      String taskId, List<String> dependsOn) async {
    try {
      await _firebaseService.updateTaskDependencies(taskId, dependsOn);
    } catch (e) {
      debugPrint('TaskProvider.updateTaskDependencies error: $e');
    }
  }

  // ═══ SMART DEADLINE REMINDER (mục 9) ══════════════════════════════════════

  /// Quét tasks sắp hết hạn hôm nay và lên lịch nhắc 7AM
  Future<void> scheduleDeadlineRemindersForToday() async {
    final today = DateTime.now();
    final todayTasks = _tasks.where((t) {
      return t.dueDate.year == today.year &&
          t.dueDate.month == today.month &&
          t.dueDate.day == today.day &&
          !t.isFullyCompleted;
    }).toList();

    if (todayTasks.isEmpty) {
      await NotificationService.cancelNotification(999);
      return;
    }

    final taskNames = todayTasks.take(3).map((t) => '• ${t.title}').join('\n');
    final body = todayTasks.length == 1
        ? '📋 ${todayTasks.first.title}'
        : '📋 ${todayTasks.length} task cần hoàn thành:\n$taskNames';

    await NotificationService.scheduleDailyDeadlineReminder(
      id: 999,
      title: '⏰ Deadline hôm nay!',
      body: body,
    );
  }

  @override
  void dispose() {
    _workspacesSubscription?.cancel();
    _tasksSubscription?.cancel();
    super.dispose();
  }
}