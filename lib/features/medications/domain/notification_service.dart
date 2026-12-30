import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

abstract class NotificationService {
  Future<void> initialize();

  Future<void> scheduleDoseReminder({
    required int notificationId,
    required String title,
    required String body,
    required DateTime scheduledAtUtc,
    String? payload,
  });

  Future<void> scheduleSnoozeReminder({
    required int notificationId,
    required String title,
    required String body,
    Duration delay = const Duration(minutes: 15),
    String? payload,
  });

  Future<void> cancelNotification(int notificationId);

  Future<void> cancelAll();
}

class LocalNotificationService implements NotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const _channelId = 'pawlog_med_reminders';
  static const _channelName = 'Medication Reminders';
  static const _channelDescription =
      'Offline local reminders for scheduled pet medications.';

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(settings: initSettings);
    _initialized = true;
  }

  @override
  Future<void> scheduleDoseReminder({
    required int notificationId,
    required String title,
    required String body,
    required DateTime scheduledAtUtc,
    String? payload,
  }) async {
    await initialize();
    final scheduledTz = tz.TZDateTime.from(scheduledAtUtc.toUtc(), tz.UTC);
    final nowTz = tz.TZDateTime.now(tz.UTC);
    if (!scheduledTz.isAfter(nowTz)) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    await _plugin.zonedSchedule(
      id: notificationId,
      title: title,
      body: body,
      scheduledDate: scheduledTz,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  @override
  Future<void> scheduleSnoozeReminder({
    required int notificationId,
    required String title,
    required String body,
    Duration delay = const Duration(minutes: 15),
    String? payload,
  }) {
    final targetUtc = DateTime.now().toUtc().add(delay);
    return scheduleDoseReminder(
      notificationId: notificationId,
      title: title,
      body: body,
      scheduledAtUtc: targetUtc,
      payload: payload,
    );
  }

  @override
  Future<void> cancelNotification(int notificationId) async {
    await initialize();
    await _plugin.cancel(id: notificationId);
  }

  @override
  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }
}

class NoOpNotificationService implements NotificationService {
  final List<ScheduledNotificationCall> scheduledCalls = [];
  final List<int> cancelledIds = [];

  @override
  Future<void> initialize() async {}

  @override
  Future<void> scheduleDoseReminder({
    required int notificationId,
    required String title,
    required String body,
    required DateTime scheduledAtUtc,
    String? payload,
  }) async {
    scheduledCalls.add(
      ScheduledNotificationCall(
        notificationId: notificationId,
        title: title,
        body: body,
        scheduledAtUtc: scheduledAtUtc.toUtc(),
        payload: payload,
      ),
    );
  }

  @override
  Future<void> scheduleSnoozeReminder({
    required int notificationId,
    required String title,
    required String body,
    Duration delay = const Duration(minutes: 15),
    String? payload,
  }) async {
    scheduledCalls.add(
      ScheduledNotificationCall(
        notificationId: notificationId,
        title: title,
        body: body,
        scheduledAtUtc: DateTime.now().toUtc().add(delay),
        payload: payload,
        isSnooze: true,
      ),
    );
  }

  @override
  Future<void> cancelNotification(int notificationId) async {
    cancelledIds.add(notificationId);
  }

  @override
  Future<void> cancelAll() async {
    scheduledCalls.clear();
  }
}

class ScheduledNotificationCall {
  const ScheduledNotificationCall({
    required this.notificationId,
    required this.title,
    required this.body,
    required this.scheduledAtUtc,
    this.payload,
    this.isSnooze = false,
  });

  final int notificationId;
  final String title;
  final String body;
  final DateTime scheduledAtUtc;
  final String? payload;
  final bool isSnooze;
}
