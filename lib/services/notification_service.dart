// services/enhanced_notification_service.dart
import 'dart:ui';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/task.dart';
import 'preferences_service.dart';

class EnhancedNotificationService {
  static final EnhancedNotificationService _instance =
      EnhancedNotificationService._internal();
  factory EnhancedNotificationService() => _instance;
  EnhancedNotificationService._internal();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final PreferencesService _prefs = PreferencesService();

  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    // Android notification channel configuration
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'task_manager_channel',
      'Task Manager Notifications',
      description: 'Notifications for task reminders and updates',
      importance: Importance.high,
    );

    const AndroidNotificationChannel reminderChannel =
        AndroidNotificationChannel(
          'task_reminders',
          'Task Reminders',
          description: 'Scheduled reminders for your tasks',
          importance: Importance.high,
        );

    const AndroidNotificationChannel dailyChannel = AndroidNotificationChannel(
      'daily_reminders',
      'Daily Reminders',
      description: 'Daily reminders to check your tasks',
      importance: Importance.defaultImportance,
    );

    // Create notification channels for Android
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
        _local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(channel);
      await androidPlugin.createNotificationChannel(reminderChannel);
      await androidPlugin.createNotificationChannel(dailyChannel);
    }

    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      requestCriticalPermission: false,
      requestProvisionalPermission: false,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
      macOS: iosInit,
    );

    await _local.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
      onDidReceiveBackgroundNotificationResponse: _onBackgroundNotificationTap,
    );

    // Request permissions
    await _requestPermissions();

    // Initialize Firebase Messaging
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);

    // Handle background messages
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);

    _isInitialized = true;
  }

  Future<void> _requestPermissions() async {
    // Request notification permission using flutter_local_notifications
    final bool? notificationPermission =
        await _local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();

    if (notificationPermission == true) {
      print('Notification permission granted');
    } else {
      print('Notification permission denied');
    }

    // For iOS, request permissions
    final bool? iosPermission = await _local
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    // Fallback to permission_handler if needed
    final status = await Permission.notification.request();
    if (status.isGranted) {
      print('Notification permission granted via permission_handler');
    }
  }

  Future<bool> areNotificationsEnabled() async {
    return await _prefs.getNotificationsEnabled();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    await _prefs.setNotificationsEnabled(enabled);
    if (!enabled) {
      await cancelAllNotifications();
    }
  }

  // Handle notification tap (foreground)
  void _onNotificationTap(NotificationResponse response) {
    print('Notification tapped: ${response.payload}');
    _handleNotificationResponse(response);
  }

  // Handle notification tap (background) - new in newer versions
  @pragma('vm:entry-point')
  static void _onBackgroundNotificationTap(NotificationResponse response) {
    print('Background notification tapped: ${response.payload}');
    // Handle background notification tap
    // Note: This is a static method, so you'll need to handle navigation differently
  }

  void _handleNotificationResponse(NotificationResponse response) {
    // Handle navigation based on payload
    if (response.payload != null) {
      if (response.payload!.startsWith('task_')) {
        // Navigate to specific task
        print('Navigate to task: ${response.payload}');
      }
    }
  }

  // Handle foreground Firebase messages
  void _onForegroundMessage(RemoteMessage message) async {
    if (await areNotificationsEnabled()) {
      final notification = message.notification;
      if (notification != null) {
        await showNotification(
          id: message.hashCode,
          title: notification.title ?? 'Task Manager',
          body: notification.body ?? '',
          payload: message.data.toString(),
        );
      }
    }
  }

  // Handle background Firebase message taps
  void _onMessageOpenedApp(RemoteMessage message) {
    print('Background notification opened: ${message.data}');
    // Handle navigation from background notification
  }

  // Show immediate notification
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    String? channelId,
  }) async {
    if (!await areNotificationsEnabled()) return;

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          channelId ?? 'task_manager_channel',
          'Task Manager Notifications',
          channelDescription: 'Notifications for task reminders and updates',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: const Color(0xFF2196F3),
          showWhen: true,
          when: DateTime.now().millisecondsSinceEpoch,
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.active,
    );

    final NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      macOS: iosDetails,
    );

    await _local.show(id, title, body, details, payload: payload);
  }

  // Schedule notification for task reminder
  Future<void> scheduleTaskReminder(TaskModel task) async {
    if (!await areNotificationsEnabled()) return;
    if (task.reminderAt == null) return;

    final scheduledDate = tz.TZDateTime.from(task.reminderAt!, tz.local);

    // Don't schedule past reminders
    if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) return;

    final AndroidNotificationDetails androidDetails =
        const AndroidNotificationDetails(
          'task_reminders',
          'Task Reminders',
          channelDescription: 'Scheduled reminders for your tasks',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF2196F3),
          autoCancel: true,
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.active,
    );

    final NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      macOS: iosDetails,
    );

    await _local.zonedSchedule(
      task.id.hashCode,
      'Task Reminder: ${task.title}',
      task.description.isNotEmpty
          ? task.description
          : 'Don\'t forget to complete this task!',
      scheduledDate,
      details,
      payload: 'task_${task.id}',
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  // Cancel task reminder
  Future<void> cancelTaskReminder(String taskId) async {
    await _local.cancel(taskId.hashCode);
  }

  // Schedule daily reminder for pending tasks
  Future<void> scheduleDailyReminder() async {
    if (!await areNotificationsEnabled()) return;

    final now = tz.TZDateTime.now(tz.local);
    final scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      9, // 9 AM
    ).add(const Duration(days: 1));

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'daily_reminders',
          'Daily Reminders',
          channelDescription: 'Daily reminders to check your tasks',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.passive,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      macOS: iosDetails,
    );

    await _local.zonedSchedule(
      999999, // Fixed ID for daily reminder
      'Good Morning!',
      'You have pending tasks to complete today.',
      scheduledDate,
      details,
      matchDateTimeComponents: DateTimeComponents.time,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  // Show sync completion notification
  Future<void> showSyncCompletedNotification(int tasksCount) async {
    if (!await areNotificationsEnabled()) return;

    await showNotification(
      id: 888888,
      title: 'Sync Completed',
      body:
          tasksCount > 0
              ? 'Successfully synced $tasksCount tasks'
              : 'All tasks are up to date',
    );
  }

  // Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _local.cancelAll();
  }

  // Get pending notifications (useful for debugging)
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _local.pendingNotificationRequests();
  }

  // Get active notifications (new feature in newer versions)
  Future<List<ActiveNotification>> getActiveNotifications() async {
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
        _local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();

    if (androidPlugin != null) {
      return await androidPlugin.getActiveNotifications();
    }
    return [];
  }

  // Check if notifications are enabled at system level
  Future<bool> areNotificationsEnabledAtSystemLevel() async {
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
        _local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();

    if (androidPlugin != null) {
      final bool? enabled = await androidPlugin.areNotificationsEnabled();
      return enabled ?? false;
    }

    final IOSFlutterLocalNotificationsPlugin? iosPlugin =
        _local
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();

    if (iosPlugin != null) {
      final NotificationsEnabledOptions? permissions =
          await iosPlugin.checkPermissions();
      // Check if any of the main notification permissions are enabled
      return permissions?.isEnabled == true;
    }

    return false;
  }
}
