import 'day.dart';
import 'ledger.dart';
import 'models.dart';
import 'rules.dart';

enum NoticeKind { habit, evening, partialDay, missedDay, shieldUsed, shieldEarned }

/// One notification to show at a wall-clock time. Wording is added later.
class Notice {
  const Notice({
    required this.kind,
    required this.day,
    required this.minutes,
    required this.slot,
    this.habitName,
    this.count = 0,
  });

  final NoticeKind kind;
  final Day day;

  /// Minutes after midnight on [day].
  final int minutes;

  /// Unique within a day.
  final int slot;
  final String? habitName;

  /// Habits left, leaves left or streak length, depending on [kind].
  final int count;

  /// Stable across rebuilds, and unique within any 64 days.
  int get id => (day % 64) * 1024 + slot;
}

class NoticeSettings {
  const NoticeSettings({
    this.evening = false,
    this.eveningMinutes = 20 * 60 + 30,
    this.morningAfter = false,
    this.morningMinutes = 8 * 60,
  });

  final bool evening;
  final int eveningMinutes;
  final bool morningAfter;
  final int morningMinutes;
}

/// How far ahead reminders are booked. Opening the app or using the widget books
/// more, so this only matters for someone who has been away.
const int noticeHorizonDays = 21;

/// Android refuses more than 500 waiting alarms from one app.
const int maxNotices = 400;

/// Works out every notification that should be waiting right now, assuming nothing
/// else is ticked. It is run again after each change, so a finished habit loses
/// today's reminder and a finished day loses its evening and morning notes.
List<Notice> planNotices(
  Snapshot data,
  DateTime now,
  NoticeSettings settings, {
  Rules rules = Rules.standard,
}) {
  final today = Day.of(now);
  final nowMinutes = now.hour * 60 + now.minute;
  final plan = SchedulePlan(data);
  final out = <Notice>[];

  void add(Notice n) {
    if (n.day > today || n.minutes > nowMinutes) out.add(n);
  }

  for (var i = 0; i < noticeHorizonDays; i++) {
    final day = today.plus(i);
    final scheduled = plan.scheduledOn(day);
    final done = plan.doneOn(day, scheduled);
    final left = scheduled.length - done.length;
    for (final (index, habit) in plan.habits.indexed) {
      final at = habit.reminderMinutes;
      if (at == null || !scheduled.contains(habit.id) || done.contains(habit.id)) continue;
      add(
        Notice(
          kind: NoticeKind.habit,
          day: day,
          minutes: at,
          slot: 8 + index,
          habitName: habit.name,
        ),
      );
    }
    if (settings.evening && left > 0) {
      add(
        Notice(
          kind: NoticeKind.evening,
          day: day,
          minutes: settings.eveningMinutes,
          slot: 0,
          count: left,
        ),
      );
    }
  }

  if (settings.morningAfter) {
    // Only the first morning. A note after every missed day would read as nagging.
    final tomorrow = Ledger.build(data, today.next, rules: rules);
    final closing = tomorrow.days[today]?.status;
    final kind = switch (closing) {
      DayStatus.partial => NoticeKind.partialDay,
      DayStatus.missed => NoticeKind.missedDay,
      DayStatus.shielded => NoticeKind.shieldUsed,
      _ => null,
    };
    if (kind != null) {
      add(
        Notice(
          kind: kind,
          day: today.next,
          minutes: settings.morningMinutes,
          slot: 1,
          count: kind == NoticeKind.shieldUsed ? tomorrow.streak : tomorrow.points,
        ),
      );
    }
    final newMonth = today.firstOfNextMonth;
    if (newMonth - today < noticeHorizonDays) {
      final earned = Ledger.build(
        data,
        newMonth,
        rules: rules,
      ).shieldEvents.any((e) => e.kind == ShieldEventKind.earned && e.day == newMonth);
      if (earned) {
        add(
          Notice(
            kind: NoticeKind.shieldEarned,
            day: newMonth,
            minutes: settings.morningMinutes,
            slot: 2,
          ),
        );
      }
    }
  }
  out.sort((a, b) {
    final byDay = a.day.compareTo(b.day);
    return byDay != 0 ? byDay : a.minutes.compareTo(b.minutes);
  });
  return out.length > maxNotices ? out.sublist(0, maxNotices) : out;
}
