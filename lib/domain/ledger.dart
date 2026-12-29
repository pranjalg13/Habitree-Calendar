import 'day.dart';
import 'models.dart';
import 'rules.dart';

enum DayStatus {
  /// Every scheduled habit was done.
  complete,

  /// Some were done, and no shield covered the day.
  partial,

  /// None were done, and no shield covered the day.
  missed,

  /// Not complete, but a shield covered it.
  shielded,

  /// Nothing was scheduled.
  rest,

  /// Today, with habits still open.
  open,
}

class DayRecord {
  const DayRecord({
    required this.day,
    required this.status,
    required this.scheduled,
    required this.done,
    this.change = 0,
  });

  final Day day;
  final DayStatus status;

  /// Ids of the habits scheduled that day, in list order.
  final List<String> scheduled;
  final Set<String> done;

  /// Leaves gained or lost: 1, 0 or -1. A full tree gains none and a seed loses none.
  final int change;
}

enum ShieldEventKind { earned, used }

class ShieldEvent {
  const ShieldEvent(this.day, this.kind);

  /// For [ShieldEventKind.earned], the first day the shield can be used.
  final Day day;
  final ShieldEventKind kind;
}

/// Growth, streaks and shields, worked out from the records alone.
///
/// The same records, date and rules always give the same ledger. If a sync changes
/// an old day, building the ledger again corrects everything after it.
class Ledger {
  Ledger._({
    required this.today,
    required this.rules,
    required this.days,
    required this.points,
    required this.streak,
    required this.longestStreak,
    required this.shields,
    required this.successfulDays,
    required this.scheduledDays,
    required this.completeByMonth,
    required this.shieldEvents,
  });

  factory Ledger.build(Snapshot data, Day today, {Rules rules = Rules.standard}) {
    final plan = SchedulePlan(data);
    final days = <Day, DayRecord>{};
    final byMonth = <int, int>{};
    final events = <ShieldEvent>[];
    var points = 0, streak = 0, longest = 0, shields = 0, successes = 0, scheduledDays = 0;

    void succeed(Day day) {
      if (points < rules.matureAt) points++;
      streak++;
      if (streak > longest) longest = streak;
      successes++;
      scheduledDays++;
      byMonth[day.monthKey] = (byMonth[day.monthKey] ?? 0) + 1;
    }

    final first = plan.firstDay;
    if (first != null) {
      for (var day = first; day <= today; day = day.next) {
        final scheduled = plan.scheduledOn(day);
        final done = plan.doneOn(day, scheduled);
        final DayStatus status;
        final before = points;
        if (scheduled.isEmpty) {
          status = DayStatus.rest;
        } else if (done.length == scheduled.length) {
          status = DayStatus.complete;
          succeed(day);
        } else if (day == today) {
          status = DayStatus.open;
        } else {
          scheduledDays++;
          if (shields > 0) {
            shields--;
            events.add(ShieldEvent(day, ShieldEventKind.used));
            status = DayStatus.shielded;
          } else {
            if (points > 0) points--;
            streak = 0;
            status = done.isEmpty ? DayStatus.missed : DayStatus.partial;
          }
        }
        days[day] = DayRecord(
          day: day,
          status: status,
          scheduled: scheduled,
          done: done,
          change: points - before,
        );

        // The month has to be over before its shield arrives.
        if (day.isLastOfMonth &&
            day < today &&
            (byMonth[day.monthKey] ?? 0) >= rules.shieldDays &&
            shields < rules.maxShields) {
          shields++;
          events.add(ShieldEvent(day.next, ShieldEventKind.earned));
        }
      }
    }

    return Ledger._(
      today: today,
      rules: rules,
      days: days,
      points: points,
      streak: streak,
      longestStreak: longest,
      shields: shields,
      successfulDays: successes,
      scheduledDays: scheduledDays,
      completeByMonth: byMonth,
      shieldEvents: events,
    );
  }

  final Day today;
  final Rules rules;

  /// One record for each date from the first scheduled one to [today].
  final Map<Day, DayRecord> days;
  final int points;
  final int streak;
  final int longestStreak;
  final int shields;
  final int successfulDays;

  /// Closed days with something scheduled, plus today once it is complete.
  final int scheduledDays;

  /// Complete days by [Day.monthKey].
  final Map<int, int> completeByMonth;
  final List<ShieldEvent> shieldEvents;

  Stage get stage => rules.stageFor(points);

  DayRecord get todayRecord =>
      days[today] ??
      DayRecord(day: today, status: DayStatus.rest, scheduled: const [], done: const {});

  bool get todayComplete => todayRecord.status == DayStatus.complete;

  /// Whole percent, or null before the first scheduled day is over.
  int? get completionRate =>
      scheduledDays == 0 ? null : (100 * successfulDays / scheduledDays).round();

  /// True once this month has enough complete days and there is room for its shield.
  bool get shieldOnTheWay =>
      (completeByMonth[today.monthKey] ?? 0) >= rules.shieldDays && shields < rules.maxShields;
}

/// Answers which habits apply on a date.
class SchedulePlan {
  SchedulePlan(Snapshot data)
    : _habits = data.habits.where((h) => !h.deleted).toList()
        ..sort((a, b) {
          final byPosition = a.position.compareTo(b.position);
          return byPosition != 0 ? byPosition : a.id.compareTo(b.id);
        }) {
    final live = {for (final h in _habits) h.id};
    for (final s in data.schedules) {
      if (live.contains(s.habitId)) (_versions[s.habitId] ??= []).add(s);
    }
    for (final list in _versions.values) {
      list.sort((a, b) => a.from.compareTo(b.from));
    }
    for (final c in data.completions) {
      if (c.done && live.contains(c.habitId)) (_done[c.day] ??= {}).add(c.habitId);
    }
  }

  final List<Habit> _habits;
  final Map<String, List<ScheduleVersion>> _versions = {};
  final Map<Day, Set<String>> _done = {};

  /// Habits that are not deleted, in list order.
  List<Habit> get habits => _habits;

  /// The earliest date any habit could apply to.
  Day? get firstDay {
    Day? first;
    for (final list in _versions.values) {
      if (first == null || list.first.from < first) first = list.first.from;
    }
    return first;
  }

  ScheduleVersion? versionOn(String habitId, Day day) {
    ScheduleVersion? found;
    for (final v in _versions[habitId] ?? const <ScheduleVersion>[]) {
      if (v.from > day) break;
      found = v;
    }
    return found;
  }

  bool isArchived(String habitId, Day day) => !(versionOn(habitId, day)?.active ?? true);

  List<String> scheduledOn(Day day) => [
    for (final h in _habits)
      if (versionOn(h.id, day)?.includes(day) ?? false) h.id,
  ];

  Set<String> doneOn(Day day, List<String> scheduled) {
    final done = _done[day];
    return done == null
        ? const {}
        : {
            for (final id in scheduled)
              if (done.contains(id)) id,
          };
  }
}
