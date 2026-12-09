import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    // 1) Load timezone data AND set the phone's real timezone (this was missing)
    tz.initializeTimeZones();
    try {
      final dynamic info = await FlutterTimezone.getLocalTimezone();
      // Older versions return a String, newer ones return an object with .identifier
      final String name = info is String ? info : info.identifier as String;
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur')); // fallback
    }

    // 2) Initialise the plugin
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await plugin.initialize(settings: settings);

    // 3) Ask for permissions
    final androidPlugin = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'water_reminders',
      'Water Reminders',
      importance: Importance.max,
      priority: Priority.high,
    ),
  );

  /// Test button: shows a notification immediately.
  static Future<void> showNotification() async {
    await plugin.show(
      id: 0,
      title: 'AquaTrack Reminder',
      body: 'Remember to track your water usage today!',
      notificationDetails: _details,
    );
  }

  /// Daily reminder at [hour]:[minute] (phone's local time).
  static Future<void> scheduleDaily(int hour, int minute) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    // Use exact alarms if allowed, otherwise fall back so it still fires
    final androidPlugin = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await androidPlugin?.canScheduleExactNotifications() ?? false;

    await plugin.zonedSchedule(
      id: 1,
      title: 'AquaTrack Reminder',
      body: 'Have you tracked your water usage today?',
      scheduledDate: scheduled,
      notificationDetails: _details,
      androidScheduleMode: canExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // repeats every day
    );
  }

  static Future<void> cancelReminder() async {
    await plugin.cancel(id: 1);
  }
}