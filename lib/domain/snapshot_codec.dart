import 'dart:convert';

import 'day.dart';
import 'models.dart';

/// The file could not be used. [newerVersion] means a later app wrote it.
class SnapshotFormatException implements Exception {
  const SnapshotFormatException(this.message, {this.newerVersion = false});
  final String message;
  final bool newerVersion;

  @override
  String toString() => 'SnapshotFormatException: $message';
}

const String _format = 'habitree';
const int snapshotVersion = 1;

Map<String, Object?> habitToJson(Habit h) => {
  'id': h.id,
  'name': h.name,
  'note': h.note,
  'kind': h.kind.name,
  'icon': h.icon,
  'color': h.color,
  'reminder': h.reminderMinutes,
  'position': h.position,
  'deleted': h.deleted,
  'updatedAt': h.updatedAt,
};

Map<String, Object?> scheduleToJson(ScheduleVersion s) => {
  'habit': s.habitId,
  'from': dayToText(s.from),
  'weekdays': s.weekdays,
  'active': s.active,
  'updatedAt': s.updatedAt,
};

Map<String, Object?> completionToJson(Completion c) => {
  'habit': c.habitId,
  'day': dayToText(c.day),
  'done': c.done,
  'updatedAt': c.updatedAt,
};

String dayToText(Day d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.dayOfMonth.toString().padLeft(2, '0')}';

Day dayFromText(String text) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (m == null) throw SnapshotFormatException('Bad date: $text');
  final day = Day.ymd(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  if (dayToText(day) != text) throw SnapshotFormatException('Bad date: $text');
  return day;
}

String encodeSnapshot(Snapshot s) => jsonEncode({
  'format': _format,
  'version': snapshotVersion,
  'treeId': s.treeId,
  'habits': s.habits.map(habitToJson).toList(),
  'schedules': s.schedules.map(scheduleToJson).toList(),
  'completions': s.completions.map(completionToJson).toList(),
});

/// Reads a backup. The whole file is checked before anything is returned, so a
/// damaged file can never be half imported.
Snapshot decodeSnapshot(String text) {
  try {
    final root = jsonDecode(text);
    if (root is! Map<String, Object?> || root['format'] != _format) {
      throw const SnapshotFormatException('Not a Habitree file');
    }
    final version = root['version'] as int;
    if (version > snapshotVersion) {
      throw const SnapshotFormatException('Made by a newer app', newerVersion: true);
    }
    final habits = _list(root['habits'], _habit);
    final schedules = _list(root['schedules'], _schedule);
    final completions = _list(root['completions'], _completion);
    final ids = {for (final h in habits) h.id};
    if (ids.length != habits.length) throw const SnapshotFormatException('Repeated habit');
    if (schedules.any((s) => !ids.contains(s.habitId)) ||
        completions.any((c) => !ids.contains(c.habitId))) {
      throw const SnapshotFormatException('Record for a habit that is not in the file');
    }
    if ({for (final s in schedules) (s.habitId, s.from)}.length != schedules.length ||
        {for (final c in completions) (c.habitId, c.day)}.length != completions.length) {
      throw const SnapshotFormatException('Repeated record');
    }
    final treeId = root['treeId'] as String;
    if (treeId.isEmpty) throw const SnapshotFormatException('No tree id');
    return Snapshot(
      treeId: treeId,
      habits: habits,
      schedules: schedules,
      completions: completions,
    );
  } on SnapshotFormatException {
    rethrow;
  } on FormatException catch (e) {
    throw SnapshotFormatException(e.message);
  } on TypeError {
    throw const SnapshotFormatException('A field is missing or has the wrong type');
  }
}

List<T> _list<T>(Object? value, T Function(Map<String, Object?>) read) => [
  for (final item in value as List<Object?>) read(item as Map<String, Object?>),
];

Habit _habit(Map<String, Object?> j) {
  final reminder = j['reminder'] as int?;
  if (reminder != null && (reminder < 0 || reminder >= 24 * 60)) {
    throw const SnapshotFormatException('Bad reminder time');
  }
  return Habit(
    id: j['id'] as String,
    name: j['name'] as String,
    note: j['note'] as String,
    kind: j['kind'] == HabitKind.avoid.name ? HabitKind.avoid : HabitKind.build,
    icon: j['icon'] as String,
    color: j['color'] as int,
    reminderMinutes: reminder,
    position: j['position'] as int,
    deleted: j['deleted'] as bool,
    updatedAt: j['updatedAt'] as int,
  );
}

ScheduleVersion _schedule(Map<String, Object?> j) {
  final weekdays = j['weekdays'] as int;
  if (weekdays <= 0 || weekdays > ScheduleVersion.everyDay) {
    throw const SnapshotFormatException('Bad weekdays');
  }
  return ScheduleVersion(
    habitId: j['habit'] as String,
    from: dayFromText(j['from'] as String),
    weekdays: weekdays,
    active: j['active'] as bool,
    updatedAt: j['updatedAt'] as int,
  );
}

Completion _completion(Map<String, Object?> j) => Completion(
  habitId: j['habit'] as String,
  day: dayFromText(j['day'] as String),
  done: j['done'] as bool,
  updatedAt: j['updatedAt'] as int,
);
