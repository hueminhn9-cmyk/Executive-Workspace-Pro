import 'dart:async';
import 'package:flutter/material.dart';
import '../models/personal_event_model.dart';
import '../services/firebase_service.dart';
import '../services/notification_service.dart';

class PersonalEventProvider with ChangeNotifier {
  final FirebaseService _fs = FirebaseService();

  List<PersonalEvent> _events = [];
  bool _isLoading = false;
  String _ownerEmail = '';
  StreamSubscription<List<PersonalEvent>>? _eventsSubscription;

  List<PersonalEvent> get events => _events;
  bool get isLoading => _isLoading;

  /// Events trong 7 ngày tới (Upcoming)
  List<PersonalEvent> get upcomingEvents {
    final now = DateTime.now();
    final limit = now.add(const Duration(days: 7));
    return _events
        .where((e) => e.startTime.isAfter(now) && e.startTime.isBefore(limit))
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  /// Events theo ngày cụ thể
  List<PersonalEvent> getEventsForDay(DateTime day) {
    return _events.where((e) {
      return e.startTime.year == day.year &&
          e.startTime.month == day.month &&
          e.startTime.day == day.day;
    }).toList();
  }

  // ─── INIT ──────────────────────────────────────────────────────────────────

  void initEventsListener(String ownerEmail) {
    if (ownerEmail.isEmpty || ownerEmail == _ownerEmail) return;
    _ownerEmail = ownerEmail;
    _eventsSubscription?.cancel();
    _isLoading = true;
    notifyListeners();

    _eventsSubscription = _fs.getPersonalEventsStream(ownerEmail).listen(
      (events) {
        _events = events;
        _isLoading = false;
        notifyListeners();
        // Tự động lên lịch notifications cho upcoming events
        _rescheduleAllReminders();
      },
      onError: (e) {
        debugPrint('PersonalEventProvider error: $e');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  // ─── CRUD ──────────────────────────────────────────────────────────────────

  Future<void> createEvent(PersonalEvent event) async {
    try {
      final id = await _fs.createPersonalEvent(event);
      // Schedule reminder ngay sau khi tạo
      if (event.reminderMinutes >= 0) {
        final reminderTime = event.startTime
            .subtract(Duration(minutes: event.reminderMinutes));
        await NotificationService.scheduleEventReminder(
          id: event.copyWith(id: id).notificationId,
          title: '📅 ${event.title}',
          body: event.description.isNotEmpty
              ? event.description
              : 'Sự kiện cá nhân của bạn bắt đầu sau ${event.reminderMinutes} phút!',
          scheduledAt: reminderTime,
          payload: id,
        );
      }
    } catch (e) {
      debugPrint('PersonalEventProvider.createEvent error: $e');
    }
  }

  Future<void> deleteEvent(String eventId) async {
    try {
      final event = _events.firstWhere((e) => e.id == eventId,
          orElse: () => PersonalEvent(
                id: eventId,
                ownerEmail: _ownerEmail,
                title: '',
                startTime: DateTime.now(),
                endTime: DateTime.now(),
                createdAt: DateTime.now(),
              ));
      // Huỷ notification
      await NotificationService.cancelNotification(event.notificationId);
      await _fs.deletePersonalEvent(_ownerEmail, eventId);
    } catch (e) {
      debugPrint('PersonalEventProvider.deleteEvent error: $e');
    }
  }

  // ─── PRIVATE HELPERS ───────────────────────────────────────────────────────

  Future<void> _rescheduleAllReminders() async {
    final now = DateTime.now();
    for (final event in _events) {
      if (event.reminderMinutes < 0) continue;
      final reminderTime =
          event.startTime.subtract(Duration(minutes: event.reminderMinutes));
      if (reminderTime.isAfter(now)) {
        await NotificationService.scheduleEventReminder(
          id: event.notificationId,
          title: '📅 ${event.title}',
          body: event.description.isNotEmpty
              ? event.description
              : 'Sự kiện của bạn bắt đầu sau ${event.reminderMinutes} phút!',
          scheduledAt: reminderTime,
          payload: event.id,
        );
      }
    }
  }

  @override
  void dispose() {
    _eventsSubscription?.cancel();
    super.dispose();
  }
}

/// Extension tiện ích để copy event với id mới
extension PersonalEventCopy on PersonalEvent {
  PersonalEvent copyWith({
    String? id,
    String? ownerEmail,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    bool? isAllDay,
    int? reminderMinutes,
    String? colorHex,
    DateTime? createdAt,
  }) {
    return PersonalEvent(
      id: id ?? this.id,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      title: title ?? this.title,
      description: description ?? this.description,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isAllDay: isAllDay ?? this.isAllDay,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      colorHex: colorHex ?? this.colorHex,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
