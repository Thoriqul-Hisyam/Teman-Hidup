import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  FlutterLocalNotificationsPlugin get plugin => _localNotifications;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    // 1. Initialize Timezones
    tz.initializeTimeZones();
    try {
      // DateTime.now().timeZoneName returns abbreviations like "WIB" which
      // are not valid IANA names. Use the UTC offset to find the correct location.
      final now = DateTime.now();
      final offset = now.timeZoneOffset;
      
      // Try common IANA name first based on known abbreviation
      final tzName = DateTime.now().timeZoneName;
      const abbreviationMap = {
        'WIB': 'Asia/Jakarta',
        'WITA': 'Asia/Makassar',
        'WIT': 'Asia/Jayapura',
        'JST': 'Asia/Tokyo',
        'KST': 'Asia/Seoul',
        'SGT': 'Asia/Singapore',
        'ICT': 'Asia/Bangkok',
        'IST': 'Asia/Kolkata',
        'CST': 'Asia/Shanghai',
        'EST': 'America/New_York',
        'PST': 'America/Los_Angeles',
        'MST': 'America/Denver',
        'CET': 'Europe/Paris',
        'GMT': 'Europe/London',
      };
      
      String? ianaName = abbreviationMap[tzName];
      
      if (ianaName != null) {
        tz.setLocalLocation(tz.getLocation(ianaName));
      } else {
        // Try the raw name (might already be IANA format)
        try {
          tz.setLocalLocation(tz.getLocation(tzName));
        } catch (_) {
          // Fallback: find timezone by matching UTC offset
          final locations = tz.timeZoneDatabase.locations;
          String? match;
          for (final entry in locations.entries) {
            final loc = entry.value;
            final locOffset = loc.currentTimeZone.offset;
            if (locOffset == offset.inMilliseconds) {
              match = entry.key;
              break;
            }
          }
          if (match != null) {
            tz.setLocalLocation(tz.getLocation(match));
            debugPrint("Timezone detected by offset: $match (UTC+${offset.inHours})");
          } else {
            tz.setLocalLocation(tz.getLocation('UTC'));
            debugPrint("Could not detect timezone, using UTC");
          }
        }
      }
      debugPrint("Local timezone set to: ${tz.local.name}");
    } catch (e) {
      debugPrint("Could not set local timezone, falling back to UTC: $e");
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    // 2. Android Initialization Settings
    // We use the default app icon 'ic_launcher' which is present in all Flutter Android projects
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('ic_launcher');

    // 3. iOS Initialization Settings
    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    // 4. Combined Settings
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    // 5. Initialize Plugin
    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint("Notification clicked: ${response.payload}");
      },
    );

    _initialized = true;
    debugPrint("NotificationService initialized successfully.");
  }

  /// Request permissions for Android 13+ (POST_NOTIFICATIONS) and iOS
  Future<bool> requestPermissions() async {
    // Android
    final androidImplementation = _localNotifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    bool androidGranted = false;
    if (androidImplementation != null) {
      androidGranted = await androidImplementation.requestNotificationsPermission() ?? false;
    }

    // iOS
    final iosImplementation = _localNotifications.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    
    bool iosGranted = false;
    if (iosImplementation != null) {
      iosGranted = await iosImplementation.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      ) ?? false;
    }

    return androidGranted || iosGranted;
  }

  /// Send an instant notification
  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'teman_hidup_general_channel',
      'Teman Hidup General Notifications',
      channelDescription: 'General notifications for Teman Hidup reminders and updates',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _localNotifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  /// Schedule a notification at a specific date and time
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    // Prevent scheduling in the past
    if (scheduledDate.isBefore(DateTime.now())) {
      debugPrint("Warning: Trying to schedule notification in the past ($scheduledDate). Skipping.");
      return;
    }

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'teman_hidup_reminders_channel',
      'Teman Hidup Reminders',
      channelDescription: 'Scheduled reminders and tasks notifications from Teman Hidup',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    final tz.TZDateTime tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);

    await _localNotifications.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzScheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: matchDateTimeComponents,
      payload: payload,
    );

    debugPrint("Notification scheduled: ID $id, Title: '$title' at $scheduledDate");
  }

  /// Cancel a specific notification by ID
  Future<void> cancelNotification(int id) async {
    await _localNotifications.cancel(id: id);
    debugPrint("Notification cancelled: ID $id");
  }

  /// Cancel all scheduled notifications
  Future<void> cancelAllNotifications() async {
    await _localNotifications.cancelAll();
    debugPrint("All scheduled notifications cancelled.");
  }
}
