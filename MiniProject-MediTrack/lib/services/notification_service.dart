import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter/material.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // -----------------------------------------------------------
  // INITIALIZATION
  // -----------------------------------------------------------
  static Future<void> initialize() async {
    // Android settings
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS/macOS settings
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await _notificationsPlugin.initialize(initializationSettings);

    // Timezone setup
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata')); 

    // Ask for Android 13+ permission
    final androidPlugin =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
    }

    // ---------------------------------------------------------
    // 🔥 REQUIRED: CREATE ALL CHANNELS BEFORE USING THEM
    // ---------------------------------------------------------
    final android = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (android != null) {
      // Medicine channel
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          'medicine_channel',
          'Medicine Reminders',
          description: 'Daily medicine reminders',
          importance: Importance.max,
        ),
      );

      // Calendar channel
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          'reminder_channel',
          'Calendar Reminders',
          description: 'One-time reminders',
          importance: Importance.max,
        ),
      );

      // Water reminder channel
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          'water_channel',
          'Hydration Reminders',
          description: 'Repeated water intake reminders',
          importance: Importance.max,
        ),
      );

      // Instant notification channel
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          'instant_channel',
          'Instant Alerts',
          description: 'Immediate alerts',
          importance: Importance.max,
        ),
      );

      // Daily reminder channel
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          'daily_channel',
          'Daily Reminders',
          description: 'Daily repeating notifications',
          importance: Importance.max,
        ),
      );
    }
  }

  // -----------------------------------------------------------
  // MEDICINE REMINDER (DAILY REPEATING)
  // -----------------------------------------------------------
  static Future<void> showScheduledNotification({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    final now = tz.TZDateTime.now(tz.local);

    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _notificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'medicine_channel',
          'Medicine Reminders',
          channelDescription: 'Daily medicine reminders',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidAllowWhileIdle: true,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // -----------------------------------------------------------
  // SPECIFIC DATE REMINDER (ONE-TIME)
  // -----------------------------------------------------------
  static Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    final tzScheduledTime = tz.TZDateTime.from(scheduledTime, tz.local);

    if (tzScheduledTime.isBefore(tz.TZDateTime.now(tz.local))) {
      print("Cannot schedule notification in the past. Skipping.");
      return;
    }

    await _notificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      tzScheduledTime,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'reminder_channel',
          'Calendar Reminders',
          channelDescription: 'One-time reminders for calendar events',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // -----------------------------------------------------------
  // WATER REMINDERS (REPEATED INTERVALS)
  // -----------------------------------------------------------
  static Future<void> startWaterReminders({int intervalHours = 3}) async {
    await stopWaterReminders();

    const androidDetails = AndroidNotificationDetails(
      'water_channel',
      'Hydration Reminders',
      channelDescription: 'Regular water drinking reminders',
      importance: Importance.max,
      priority: Priority.high,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    final now = tz.TZDateTime.now(tz.local);

    for (int i = 1; i <= 24; i++) {
      final scheduledTime = now.add(Duration(hours: i * intervalHours));
      final uniqueId = 1000 + i;

      await _notificationsPlugin.zonedSchedule(
        uniqueId,
        'Stay Hydrated 💧',
        'Time to drink some water!',
        scheduledTime,
        details,
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  static Future<void> stopWaterReminders() async {
    for (int i = 1; i <= 24; i++) {
      await _notificationsPlugin.cancel(1000 + i);
    }
  }

  // -----------------------------------------------------------
  // GENERAL CLEANUP
  // -----------------------------------------------------------
  static Future<void> cancelNotificationById(int id) async {
    await _notificationsPlugin.cancel(id);
  }

  static Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }

  // -----------------------------------------------------------
  // INSTANT NOTIFICATIONS
  // -----------------------------------------------------------
  static Future<void> showInstantNotification(
    String title,
    String body,
  ) async {
    await _notificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'instant_channel',
          'Instant Alerts',
          channelDescription: 'Immediate alerts',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  static Future<void> notifyLowWaterGoal(double percent) async {
    if (percent < 50) {
      await showInstantNotification(
        'Hydration Alert 🚰',
        'You’ve completed only ${percent.toStringAsFixed(1)}% today!',
      );
    }
  }

  // -----------------------------------------------------------
  // DAILY NOTIFICATION
  // -----------------------------------------------------------
  static Future<void> scheduleDailyNotification({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    final now = tz.TZDateTime.now(tz.local);

    var scheduledDate =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _notificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_channel',
          'Daily Reminders',
          channelDescription: 'Daily app reminders',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidAllowWhileIdle: true,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}
