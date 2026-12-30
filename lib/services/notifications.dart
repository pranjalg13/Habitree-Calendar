import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/notification_plan.dart';
import '../l10n/app_localizations.dart';

/// Words for a notice. Habit names appear only when [showNames] is true.
({String title, String body}) noticeText(
  Notice n,
  L10n l, {
  required bool showNames,
  required int shieldDays,
}) => switch (n.kind) {
  NoticeKind.habit => (
    title: showNames && n.habitName != null ? n.habitName! : l.noticeHabitTitle,
    body: l.noticeHabitBody,
  ),
  NoticeKind.evening => (title: l.noticeEveningTitle(n.count), body: l.noticeEveningBody),
  NoticeKind.partialDay ||
  NoticeKind.missedDay => (title: l.noticeMissedTitle, body: l.noticeLeafBody(n.count)),
  NoticeKind.shieldUsed => (title: l.noticeShieldUsedTitle, body: l.noticeShieldUsedBody(n.count)),
  NoticeKind.shieldEarned => (
    title: l.noticeShieldEarnedTitle,
    body: l.noticeShieldEarnedBody(shieldDays),
  ),
};

abstract interface class Reminders {
  /// Makes the phone's waiting notifications match [plan] exactly.
  Future<void> book(
    List<Notice> plan,
    ({String title, String body}) Function(Notice) words,
    L10n l,
  );

  /// Forgets what was booked, because the widget may have changed it meanwhile.
  void forget();
  Future<bool> allowed();
  Future<bool> askPermission();

  /// Whether Android lets reminders come at their exact time. Otherwise it may hold them
  /// back for up to an hour, to save battery.
  Future<bool> onTime();

  /// Opens the Android page where the person can allow exact times.
  Future<void> askOnTime();
}

class LocalReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  /// What this process has booked, by id. Null until the first booking.
  Map<int, String>? _booked;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> _prepare() => _ready ??= () async {
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
  }();

  @override
  void forget() => _booked = null;

  @override
  Future<bool> allowed() async {
    await _prepare();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<bool> askPermission() async {
    await _prepare();
    // Android stops showing its prompt after two refusals. The settings page still works.
    final granted = await _android?.requestNotificationsPermission() ?? false;
    if (!granted) await _android?.openAppNotificationSettings();
    return granted;
  }

  @override
  Future<bool> onTime() async {
    await _prepare();
    return await _android?.canScheduleExactNotifications() ?? true;
  }

  @override
  Future<void> askOnTime() async {
    await _prepare();
    try {
      await _android?.requestExactAlarmsPermission();
    } on PlatformException catch (e) {
      // A few phones leave this page out. Reminders still come, only less exactly.
      debugPrint('Asking for exact times failed: $e');
    }
  }

  @override
  Future<void> book(
    List<Notice> plan,
    ({String title, String body}) Function(Notice) words,
    L10n l,
  ) async {
    await _prepare();
    final zone = await _localZone();
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    final wanted = <int, (Notice, String)>{};
    for (final n in plan) {
      final w = words(n);
      wanted[n.id] = (n, '${zone.name}|$exact|${n.day}|${n.minutes}|${w.title}|${w.body}');
    }

    final booked = _booked;
    if (booked == null) {
      await _plugin.cancelAllPendingNotifications();
    } else {
      for (final id in booked.keys) {
        if (!wanted.containsKey(id)) await _plugin.cancel(id: id);
      }
    }
    final now = tz.TZDateTime.now(zone);
    final result = <int, String>{};
    for (final MapEntry(key: id, value: (n, signature)) in wanted.entries) {
      result[id] = signature;
      if (booked?[id] == signature) continue;
      // Built from the wall clock, so 07:00 stays 07:00 across daylight saving.
      final at = tz.TZDateTime(
        zone,
        n.day.year,
        n.day.month,
        n.day.dayOfMonth,
        n.minutes ~/ 60,
        n.minutes % 60,
      );
      if (!at.isAfter(now)) continue;
      final w = words(n);
      final isReminder = n.kind == NoticeKind.habit || n.kind == NoticeKind.evening;
      final dayEnds = tz.TZDateTime(zone, n.day.year, n.day.month, n.day.dayOfMonth + 1);
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: at,
        title: w.title,
        body: w.body,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            isReminder ? 'reminders' : 'progress',
            isReminder ? l.channelReminders : l.channelProgress,
            importance: isReminder ? Importance.high : Importance.defaultImportance,
            priority: isReminder ? Priority.high : Priority.defaultPriority,
            // A reminder is about its own day, so it leaves when that day is over.
            timeoutAfter: isReminder ? dayEnds.difference(at).inMilliseconds : null,
          ),
        ),
      );
    }
    _booked = result;
  }

  Future<tz.Location> _localZone() async {
    try {
      return tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier);
    } on tz.LocationNotFoundException {
      return _zoneByOffset();
    } on PlatformException {
      return _zoneByOffset();
    }
  }

  /// For a zone name the database does not know: any zone on the same clock now.
  tz.Location _zoneByOffset() {
    final now = DateTime.now();
    return tz.timeZoneDatabase.locations.values.firstWhere(
      (z) => tz.TZDateTime.from(now, z).timeZoneOffset == now.timeZoneOffset,
      orElse: () => tz.UTC,
    );
  }
}
