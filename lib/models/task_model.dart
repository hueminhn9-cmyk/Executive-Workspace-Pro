import 'package:cloud_firestore/cloud_firestore.dart';

/// Các trạng thái Kanban của Task
class TaskStatus {
  static const String todo = 'todo';
  static const String inProgress = 'in_progress';
  static const String review = 'review';
  static const String done = 'done';

  static const List<String> all = [todo, inProgress, review, done];

  static String label(String status) {
    switch (status) {
      case todo: return 'Todo';
      case inProgress: return 'In Progress';
      case review: return 'Review';
      case done: return 'Done';
      default: return 'Todo';
    }
  }

  static String emoji(String status) {
    switch (status) {
      case todo: return '📋';
      case inProgress: return '🔄';
      case review: return '🔍';
      case done: return '✅';
      default: return '📋';
    }
  }
}

class TaskModel {
  String id;
  String title;
  String description;
  int priority; // 1: HIGH, 2: MEDIUM, 3: LOW
  String createdBy; // Email của Leader tạo Task để phân quyền
  DateTime createdAt;
  DateTime dueDate;
  List<String> assignedTo;
  List<String> completedBy;

  // === Fields mới ===
  /// Trạng thái Kanban: 'todo' | 'in_progress' | 'review' | 'done'
  String status;

  /// Danh sách URL file đã upload lên Firebase Storage
  List<String> fileUrls;

  /// Danh sách Task ID mà Task này phụ thuộc vào (phải Done trước)
  List<String> dependsOn;

  /// Tracking ai đã xem task này: { 'email': Timestamp }
  Map<String, dynamic> viewedBy;

  TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    required this.createdBy,
    required this.createdAt,
    required this.dueDate,
    required this.assignedTo,
    required this.completedBy,
    this.status = TaskStatus.todo,
    List<String>? fileUrls,
    List<String>? dependsOn,
    Map<String, dynamic>? viewedBy,
  })  : fileUrls = fileUrls ?? [],
        dependsOn = dependsOn ?? [],
        viewedBy = viewedBy ?? {};

  factory TaskModel.fromMap(Map<String, dynamic> map, String docId) {
    return TaskModel(
      id: docId,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      priority: map['priority'] ?? 2,
      createdBy: map['createdBy'] ?? '',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      dueDate: map['dueDate'] != null
          ? (map['dueDate'] as Timestamp).toDate()
          : DateTime.now(),
      assignedTo: List<String>.from(map['assignedTo'] ?? []),
      completedBy: List<String>.from(map['completedBy'] ?? []),
      status: map['status'] ?? TaskStatus.todo,
      fileUrls: List<String>.from(map['fileUrls'] ?? []),
      dependsOn: List<String>.from(map['dependsOn'] ?? []),
      viewedBy: Map<String, dynamic>.from(map['viewedBy'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'priority': priority,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'dueDate': Timestamp.fromDate(dueDate),
      'assignedTo': assignedTo,
      'completedBy': completedBy,
      'status': status,
      'fileUrls': fileUrls,
      'dependsOn': dependsOn,
      'viewedBy': viewedBy,
    };
  }

  /// Kiểm tra task có bị block bởi dependencies chưa hoàn thành
  bool isBlocked(List<TaskModel> allTasks) {
    if (dependsOn.isEmpty) return false;
    for (final depId in dependsOn) {
      final depTask = allTasks.where((t) => t.id == depId).firstOrNull;
      if (depTask != null && depTask.status != TaskStatus.done) return true;
    }
    return false;
  }

  bool get isFullyCompleted =>
      completedBy.length == assignedTo.length && assignedTo.isNotEmpty;
}