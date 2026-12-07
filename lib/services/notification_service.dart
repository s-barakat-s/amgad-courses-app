import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../data/dhikr_list.dart';
import '../state/app_store.dart';
import 'reminder_planner.dart';

/// The app-wide notification service instance (created in main.dart's
/// file scope originally; lives here so screens can use it without
/// importing main.dart).
final notificationService = NotificationService();

/// Local delivery of the daily reminders (Phase 4).
///
/// Two daily reminders, each scheduled one week ahead and re-scheduled on
/// every app start (so the window rolls forward):
///  * «درس اليوم» — at the user's chosen time (default 09:00), one
///    notification per day, each naming that day's lesson.
///  * «ذكر اليوم» — optional (default OFF), daily at 21:00, one short
///    dhikr.
///
/// ADMIN SEAM: the *content* of «درس اليوم» is owned by an admin account
/// (Barakat, 2026-12-07). This service only *delivers* what
/// [AppStore.lessonForDay] returns; when the admin backend lands, the
/// provider behind that seam changes and this file stays untouched.
///
/// Timing choice: `AndroidScheduleMode.inexactAllowWhileIdle` — a daily
/// reminder does not need to-the-minute exactness, and it avoids the
/// exact-alarm settings flow (SCHEDULE_EXACT_ALARM) on Android 12+.
class NotificationService extends ChangeNotifier {
  /// Notification ids: one slot per day of the scheduled week.
  static const int _lessonNotificationBaseId = 1000;
  static const int _dhikrNotificationBaseId = 2000;

  /// Fixed time of the optional dhikr reminder (21:00), shown in Settings.
  static const int dhikrMinutesSinceMidnight = 21 * 60;

  static const int _scheduledDays = 7;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool get isInitialized => _initialized;

  /// Payload of a tapped lesson notification that has not been opened yet,
  /// formatted as `courseId|lessonId`. The root shell consumes it.
  String? _pendingLessonPayload;
  String? get pendingLessonPayload => _pendingLessonPayload;

  Future<void> initialize() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      // Timezone lookup failed (e.g. unknown zone name): tz.local falls
      // back to UTC and scheduling still works, shifted by the offset.
    }
    const android =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    // iOS: permission is requested separately via [requestPermission],
    // so the defaults here only declare the intent.
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestSoundPermission: false,
      requestBadgePermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: _onNotificationTap,
    );
    _initialized = true;
  }

  void _onNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null && payload.startsWith('lesson:')) {
      _pendingLessonPayload = payload.substring('lesson:'.length);
      notifyListeners();
    }
  }

  /// Clears the pending tap payload after the shell has opened it.
  void consumePendingLesson() {
    _pendingLessonPayload = null;
    notifyListeners();
  }

  /// Asks the OS for notification permission. Returns true when granted.
  /// Safe to call repeatedly; the OS only prompts once.
  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final androidGranted =
        await android?.requestNotificationsPermission() ?? true;
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final iosGranted = await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        true;
    return androidGranted && iosGranted;
  }

  /// (Re)schedules the daily reminders for the next week from [store].
  /// Safe to call on every app start: the previous week's slots are
  /// cancelled first, so nothing ever doubles up.
  Future<void> scheduleDailyReminders(AppStore store) async {
    if (!_initialized) return;
    for (var i = 0; i < _scheduledDays; i++) {
      await _plugin.cancel(id: _lessonNotificationBaseId + i);
      await _plugin.cancel(id: _dhikrNotificationBaseId + i);
    }

    if (store.dailyLessonReminderEnabled) {
      final times = dailyFireTimes(
        now: DateTime.now(),
        minutesSinceMidnight: store.dailyLessonReminderMinutes,
        days: _scheduledDays,
      );
      for (var i = 0; i < times.length; i++) {
        final day = times[i];
        final lesson = store.lessonForDay(day);
        final course = store.pinnedCourse;
        if (lesson == null || course == null) continue;
        await _plugin.zonedSchedule(
          id: _lessonNotificationBaseId + i,
          scheduledDate: tz.TZDateTime.from(day, tz.local),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: 'درس اليوم',
          body: lesson.displayTitle,
          payload: 'lesson:${course.id}|${lesson.id}',
        );
      }
    }

    if (store.dailyDhikrReminderEnabled) {
      final times = dailyFireTimes(
        now: DateTime.now(),
        minutesSinceMidnight: dhikrMinutesSinceMidnight,
        days: _scheduledDays,
      );
      for (var i = 0; i < times.length; i++) {
        final day = times[i];
        await _plugin.zonedSchedule(
          id: _dhikrNotificationBaseId + i,
          scheduledDate: tz.TZDateTime.from(day, tz.local),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: 'ذكر اليوم',
          body: dhikrForDay(day),
        );
      }
    }
  }

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'daily_reminders',
      'التذكيرات اليومية',
      channelDescription: 'تذكير يومي بدرس اليوم والذكر',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
  );
}
