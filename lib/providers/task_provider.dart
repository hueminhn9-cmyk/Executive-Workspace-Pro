import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../models/task_model.dart';
import '../services/notification_service.dart';

class TaskProvider with ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  List<TaskModel> _tasks = [];
  List<Map<String, dynamic>> _myWorkspaces = [];
  String? _selectedWorkspaceId;
  String? _selectedWorkspaceName;
  bool _isLoading = false;
  String _currentFilter = 'Mới nhất';

  List<TaskModel> get tasks {
    List<TaskModel> filtered = List.from(_tasks);
    if (_currentFilter == 'Mới nhất') {
      filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } else if (_currentFilter == 'Gần hết hạn') {
      filtered.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    } else if (_currentFilter == 'Ưu tiên') {
      filtered.sort((a, b) => a.priority.compareTo(b.priority));
    }
    return filtered;
  }

  List<Map<String, dynamic>> get myWorkspaces => _myWorkspaces;
  String? get selectedWorkspaceId => _selectedWorkspaceId;
  String? get selectedWorkspaceName => _selectedWorkspaceName;
  bool get isLoading => _isLoading;
  String get currentFilter => _currentFilter;

  void setFilter(String filter) {
    _currentFilter = filter;
    notifyListeners();
  }

  void initWorkspacesListener(String myEmail) {
    if (myEmail.isEmpty) return;
    _isLoading = true;
    _firebaseService.getMyWorkspacesStream(myEmail).listen((workspaces) {
      _myWorkspaces = workspaces;
      _isLoading = false;
      notifyListeners();
    });
  }

  void clearWorkspaceSession() {
    _tasks = [];
    _myWorkspaces = [];
    _selectedWorkspaceId = null;
    _selectedWorkspaceName = null;
    _isLoading = false;
    notifyListeners();
  }

  void selectWorkspace(String id, String name) {
    _selectedWorkspaceId = id;
    _selectedWorkspaceName = name;
    _isLoading = true;
    notifyListeners();

    _firebaseService.getWorkspaceTasksStream(id).listen((updatedTasks) {
      _tasks = updatedTasks.map((dataMap) => TaskModel.fromMap(dataMap, dataMap['id'] ?? '')).toList();
      _isLoading = false;
      notifyListeners();
    }, onError: (error) {
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> addTask({
    required String workspaceId,
    required String title,
    required String description,
    required String fileUrl,
    required int priority,
    required String createdBy,
    required DateTime dueDate,
    required List<String> assignedTo,
  }) async {
    try {
      await _firebaseService.insertTask(
        workspaceId: workspaceId,
        title: title,
        description: description,
        fileUrl: fileUrl,
        priority: priority,
        createdBy: createdBy,
        dueDate: dueDate,
        assignedTo: assignedTo,
      );
      await NotificationService.showInstantNotification(
        "Task Assigned & Created",
        "Successfully created and assigned task: '$title'",
        id: 1,
      );
    } catch (e) {
      print("Error adding task: $e");
    }
  }

  Future<bool> deleteTask(String taskId, String requestUserEmail) async {
    try {
      bool isDeleted = await _firebaseService.deleteTaskWithRoleCheck(taskId, requestUserEmail);
      return isDeleted;
    } catch (e) {
      print("Error deleting task: $e");
      return false;
    }
  }

  Future<void> toggleMemberStatus(String taskId, String memberEmail, bool isChecked) async {
    try {
      await _firebaseService.toggleMemberTaskStatus(taskId, memberEmail, isChecked);
      await NotificationService.showInstantNotification(
        "Task Status Synced",
        "Marked task progress as ${isChecked ? 'Completed' : 'Incomplete'}.",
        id: 2,
      );
    } catch (e) {
      print("Error toggling status: $e");
    }
  }
}