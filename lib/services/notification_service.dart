import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    // Khởi tạo timezone database cho scheduled notifications
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _notificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification tap nếu cần
        debugPrint('Notification tapped: ${details.payload}');
      },
    );

    // Yêu cầu quyền thông báo (Android 13+)
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // ─── INSTANT NOTIFICATION ────────────────────────────────────────────────

  static Future<void> showInstantNotification(
    String title,
    String body, {
    int id = 0,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'workspace_main_channel',
      'Workspace Alerts',
      channelDescription: 'Thông báo cập nhật task và tin nhắn nhóm',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      icon: '@mipmap/ic_launcher',
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        presentBadge: true,
      ),
    );

    await _notificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: platformDetails,
      payload: payload,
    );
  }

  // ─── DEADLINE REMINDER (Smart — quét hằng ngày) ──────────────────────────

  /// Lên lịch nhắc deadline lúc 7:00 AM hôm nay hoặc ngày mai
  static Future<void> scheduleDailyDeadlineReminder({
    required int id,
    required String title,
    required String body,
  }) async {
    await cancelNotification(id);

    final now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledTime = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      7, // 7:00 AM
      0,
    );

    // Nếu đã qua 7:00 AM, đặt cho ngày hôm sau
    if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }

    await _notificationsPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledTime,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'deadline_channel',
          'Deadline Reminders',
          channelDescription: 'Nhắc nhở task sắp hết hạn hôm nay',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // Lặp hằng ngày
    );
  }

  // ─── PERSONAL CALENDAR REMINDER ──────────────────────────────────────────

  /// Lên lịch nhắc cho sự kiện cá nhân tại thời điểm cụ thể
  static Future<void> scheduleEventReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    String? payload,
  }) async {
    if (scheduledAt.isBefore(DateTime.now())) return;

    final tzScheduled = tz.TZDateTime.from(scheduledAt, tz.local);

    await _notificationsPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzScheduled,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'personal_calendar_channel',
          'Personal Calendar',
          channelDescription: 'Nhắc nhở lịch hẹn cá nhân',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          styleInformation: BigTextStyleInformation(''),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
          presentBadge: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload,
    );

    debugPrint('📅 Scheduled reminder #$id: "$title" at $scheduledAt');
  }

  // ─── TASK STATUS NOTIFICATION ─────────────────────────────────────────────

  static Future<void> showTaskStatusNotification(String taskTitle, String newStatus) async {
    await showInstantNotification(
      '🔄 Task Updated',
      '"$taskTitle" đã chuyển sang trạng thái: $newStatus',
      id: 3,
    );
  }

  // ─── UTILITIES ────────────────────────────────────────────────────────────

  static Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id: id);
  }

  static Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }

  /// Lấy danh sách các notification đã lên lịch
  static Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notificationsPlugin.pendingNotificationRequests();
  }
}
