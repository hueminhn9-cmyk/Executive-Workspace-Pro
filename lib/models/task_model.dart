import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  String id;
  String title;
  String description;
  int priority; // 1: HIGH, 2: MEDIUM, 3: LOW
  String createdBy; // Lưu email của Leader tạo Task để phân quyền
  DateTime createdAt;
  DateTime dueDate;
  List<String> assignedTo;
  List<String> completedBy;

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
  });

  factory TaskModel.fromMap(Map<String, dynamic> map, String docId) {
    return TaskModel(
      id: docId,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      priority: map['priority'] ?? 2,
      createdBy: map['createdBy'] ?? '',
      createdAt: map['createdAt'] != null ? (map['createdAt'] as Timestamp).toDate() : DateTime.now(),
      dueDate: map['dueDate'] != null ? (map['dueDate'] as Timestamp).toDate() : DateTime.now(),
      assignedTo: List<String>.from(map['assignedTo'] ?? []),
      completedBy: List<String>.from(map['completedBy'] ?? []),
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
    };
  }
}