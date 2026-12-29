import 'day.dart';

/// Something to do, or something to avoid.
enum HabitKind { build, avoid }

/// What a habit is. When it applies lives in [ScheduleVersion].
class Habit {
  const Habit({
    required this.id,
    required this.name,
    this.note = '',
    this.kind = HabitKind.build,
    this.icon = 'leaf',
    this.color = 0xFF2A7042,
    this.reminderMinutes,
    this.position = 0,
    this.deleted = false,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String note;
  final HabitKind kind;

  /// Key into the app's icon set. Unknown keys fall back to a leaf.
  final String icon;
  final int color;

  /// Minutes after midnight, or null for no reminder.
  final int? reminderMinutes;
  final int position;

  /// A deleted habit stays as a marker, so that a sync cannot bring it back.
  final bool deleted;

  /// Milliseconds since the epoch. The newest edit wins when two devices differ.
  final int updatedAt;

  Habit copyWith({
    String? name,
    String? note,
    HabitKind? kind,
    String? icon,
    int? color,
    int? Function()? reminderMinutes,
    int? position,
    bool? deleted,
    int? updatedAt,
  }) => Habit(
    id: id,
    name: name ?? this.name,
    note: note ?? this.note,
    kind: kind ?? this.kind,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    reminderMinutes: reminderMinutes == null ? this.reminderMinutes : reminderMinutes(),
    position: position ?? this.position,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// The weekdays a habit applies to from [from] until the next version starts.
///
/// Changing the days adds a version, so past days keep the schedule they had.
/// Archiving is a version with [active] off. It still holds the days, for restoring.
class ScheduleVersion {
  const ScheduleVersion({
    required this.habitId,
    required this.from,
    required this.weekdays,
    this.active = true,
    required this.updatedAt,
  });

  static const int everyDay = 0x7F;

  final String habitId;
  final Day from;

  /// Bit 0 is Monday and bit 6 is Sunday.
  final int weekdays;
  final bool active;
  final int updatedAt;

  bool includes(Day day) => active && weekdays & (1 << day.weekday) != 0;
}

/// Whether a habit was done on a date. Unticking keeps the record with [done] false.
class Completion {
  const Completion({
    required this.habitId,
    required this.day,
    required this.done,
    required this.updatedAt,
  });

  final String habitId;
  final Day day;
  final bool done;
  final int updatedAt;
}

/// Everything a person has recorded. Growth, streaks and shields are never stored:
/// they are always worked out from this.
class Snapshot {
  const Snapshot({
    required this.treeId,
    this.habits = const [],
    this.schedules = const [],
    this.completions = const [],
  });

  /// Names one line of history. Two devices with the same id merge silently.
  /// Two different ids mean the person must choose what to keep.
  final String treeId;
  final List<Habit> habits;
  final List<ScheduleVersion> schedules;
  final List<Completion> completions;

  bool get isEmpty => habits.every((h) => h.deleted);
}
