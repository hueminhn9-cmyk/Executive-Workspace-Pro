import 'package:cloud_firestore/cloud_firestore.dart';

/// Model cho Lịch cá nhân (không thuộc workspace nào)
class PersonalEvent {
  String id;
  String ownerEmail;
  String title;
  String description;
  DateTime startTime;
  DateTime endTime;
  bool isAllDay;
  int reminderMinutes; // Số phút trước khi nhắc, -1 = không nhắc
  String colorHex;     // Màu sắc sự kiện, ví dụ '#FF5733'
  DateTime createdAt;

  PersonalEvent({
    required this.id,
    required this.ownerEmail,
    required this.title,
    this.description = '',
    required this.startTime,
    required this.endTime,
    this.isAllDay = false,
    this.reminderMinutes = 30,
    this.colorHex = '#3D5AFE',
    required this.createdAt,
  });

  factory PersonalEvent.fromMap(Map<String, dynamic> map, String docId) {
    return PersonalEvent(
      id: docId,
      ownerEmail: map['ownerEmail'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      startTime: map['startTime'] != null
          ? (map['startTime'] as Timestamp).toDate()
          : DateTime.now(),
      endTime: map['endTime'] != null
          ? (map['endTime'] as Timestamp).toDate()
          : DateTime.now().add(const Duration(hours: 1)),
      isAllDay: map['isAllDay'] ?? false,
      reminderMinutes: map['reminderMinutes'] ?? 30,
      colorHex: map['colorHex'] ?? '#3D5AFE',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerEmail': ownerEmail,
      'title': title,
      'description': description,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'isAllDay': isAllDay,
      'reminderMinutes': reminderMinutes,
      'colorHex': colorHex,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Notification ID duy nhất cho event này (dùng hashCode truncated)
  int get notificationId => id.hashCode.abs() % 100000 + 10000;

  /// Parse colorHex thành Color int
  int get colorValue {
    final hex = colorHex.replaceAll('#', '');
    return int.parse('FF$hex', radix: 16);
  }
}

/// Danh sách màu preset cho lịch cá nhân
const List<Map<String, String>> kEventColorPresets = [
  {'label': 'Indigo', 'hex': '#3D5AFE'},
  {'label': 'Teal', 'hex': '#00BFA5'},
  {'label': 'Coral', 'hex': '#FF6B6B'},
  {'label': 'Amber', 'hex': '#FFB300'},
  {'label': 'Purple', 'hex': '#7C4DFF'},
  {'label': 'Green', 'hex': '#43A047'},
];

/// Các lựa chọn nhắc nhở
const List<Map<String, dynamic>> kReminderOptions = [
  {'label': 'Không nhắc', 'minutes': -1},
  {'label': '5 phút trước', 'minutes': 5},
  {'label': '15 phút trước', 'minutes': 15},
  {'label': '30 phút trước', 'minutes': 30},
  {'label': '1 giờ trước', 'minutes': 60},
  {'label': '1 ngày trước', 'minutes': 1440},
];
