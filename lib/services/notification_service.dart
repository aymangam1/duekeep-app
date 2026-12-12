import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../logic/reminder_planner.dart';

abstract class ReminderSink {
  Future<void> reschedule(List<PlannedReminder> plans);
  Future<void> requestNotifications();
  Future<void> requestExactAlarms();
}

class NoopReminders implements ReminderSink {
  @override
  Future<void> reschedule(List<PlannedReminder> plans) async {}

  @override
  Future<void> requestNotifications() async {}

  @override
  Future<void> requestExactAlarms() async {}
}

class NotificationService implements ReminderSink {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  var _ready = false;

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
    } catch (_) {
      // Time zone data is optional. Reminders still schedule in UTC.
    }
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // A missing timezone plugin must not stop launch.
    }
    try {
      const android = AndroidInitializationSettings('ic_stat_duekeep');
      await _plugin.initialize(
        settings: const InitializationSettings(android: android),
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> requestNotifications() async {
    try {
      await _android?.requestNotificationsPermission();
    } catch (_) {}
  }

  @override
  Future<void> requestExactAlarms() async {
    try {
      await _android?.requestExactAlarmsPermission();
    } catch (_) {}
  }

  @override
  Future<void> reschedule(List<PlannedReminder> plans) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {
      return;
    }
    var exact = false;
    try {
      exact = await _android?.canScheduleExactNotifications() ?? false;
    } catch (_) {
      exact = false;
    }
    final mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'renewals',
        'Renewals',
        channelDescription:
            'Reminders before a line or subscription renews, expires, or a trial ends.',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    for (final plan in plans) {
      try {
        await _plugin.zonedSchedule(
          id: plan.notificationId,
          title: plan.title,
          body: plan.body,
          scheduledDate: tz.TZDateTime.from(plan.fireAt, tz.local),
          notificationDetails: details,
          androidScheduleMode: mode,
          payload: '${plan.entityKind}:${plan.entityId}',
        );
      } catch (_) {
        // One rejected reminder should not drop the rest.
      }
    }
  }
}
