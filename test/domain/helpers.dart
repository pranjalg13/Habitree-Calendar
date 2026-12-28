import 'package:habitree/domain/day.dart';
import 'package:habitree/domain/models.dart';

Day d(int month, int day, [int year = 2026]) => Day.ymd(year, month, day);

/// Builds snapshots one record at a time, with rising edit times.
class Book {
  Book([this.treeId = 'tree']);
  final String treeId;
  final habits = <Habit>[];
  final schedules = <ScheduleVersion>[];
  final completions = <Completion>[];
  int clock = 1000;

  void habit(
    String id,
    Day from, {
    int weekdays = ScheduleVersion.everyDay,
    int? reminder,
    HabitKind kind = HabitKind.build,
  }) {
    habits.add(
      Habit(
        id: id,
        name: 'Habit $id',
        kind: kind,
        reminderMinutes: reminder,
        position: habits.length,
        updatedAt: clock++,
      ),
    );
    schedule(id, from, weekdays);
  }

  void schedule(String id, Day from, int weekdays, {bool active = true}) => schedules.add(
    ScheduleVersion(
      habitId: id,
      from: from,
      weekdays: weekdays,
      active: active,
      updatedAt: clock++,
    ),
  );

  void tick(String id, Day day, {bool done = true}) =>
      completions.add(Completion(habitId: id, day: day, done: done, updatedAt: clock++));

  void tickRange(String id, Day from, Day to, {Set<int> except = const {}}) {
    for (var day = from; day <= to; day = day.next) {
      if (!except.contains(day)) tick(id, day);
    }
  }

  Snapshot get data => Snapshot(
    treeId: treeId,
    habits: List.of(habits),
    schedules: List.of(schedules),
    completions: List.of(completions),
  );
}

const int monday = 1, wednesday = 4, friday = 16, sunday = 64;
const int weekdaysOnly = 31, notSunday = 63;
