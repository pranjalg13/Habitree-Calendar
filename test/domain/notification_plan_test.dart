import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/domain/notification_plan.dart';

import 'helpers.dart';

void main() {
  const all = NoticeSettings(evening: true, morningAfter: true);
  DateTime at(int month, int day, int hour, [int minute = 0]) =>
      DateTime(2026, month, day, hour, minute);
  Iterable<Notice> on(List<Notice> list, int day) => list.where((n) => n.day == day);

  test('books each habit at its own time, only on its days', () {
    final b = Book()
      ..habit('a', d(6, 1), reminder: 7 * 60)
      ..habit('b', d(6, 1), reminder: 18 * 60, weekdays: monday)
      ..habit('c', d(6, 1));
    final plan = planNotices(b.data, at(6, 1, 6), const NoticeSettings());
    expect(on(plan, d(6, 1)).map((n) => (n.habitName, n.minutes)), [
      ('Habit a', 420),
      ('Habit b', 1080),
    ]);
    expect(on(plan, d(6, 2)).map((n) => n.habitName), ['Habit a']);
    expect(plan.map((n) => n.kind).toSet(), {NoticeKind.habit});
  });

  test('skips times that have passed, the current minute included', () {
    final b = Book()..habit('a', d(6, 1), reminder: 7 * 60);
    expect(on(planNotices(b.data, at(6, 1, 6, 59), all), d(6, 1)).length, 2);
    expect(on(planNotices(b.data, at(6, 1, 7), all), d(6, 1)).map((n) => n.kind), [
      NoticeKind.evening,
    ]);
  });

  test('a ticked habit loses today\'s reminder but keeps tomorrow\'s', () {
    final b = Book()
      ..habit('a', d(6, 1), reminder: 18 * 60)
      ..tick('a', d(6, 1));
    final plan = planNotices(b.data, at(6, 1, 9), all);
    expect(on(plan, d(6, 1)), isEmpty);
    expect(on(plan, d(6, 2)).map((n) => n.kind), [NoticeKind.habit, NoticeKind.evening]);
  });

  test('the evening note counts what is left', () {
    final b = Book()
      ..habit('a', d(6, 1))
      ..habit('b', d(6, 1))
      ..habit('c', d(6, 1))
      ..tick('a', d(6, 1));
    final plan = planNotices(b.data, at(6, 1, 9), all);
    expect(on(plan, d(6, 1)).single.count, 2);
    expect(on(plan, d(6, 2)).firstWhere((n) => n.kind == NoticeKind.evening).count, 3);
  });

  test('the morning note fits how the day ended, and comes once', () {
    final b = Book()
      ..habit('a', d(6, 1))
      ..habit('b', d(6, 1))
      ..tickRange('a', d(6, 1), d(6, 5))
      ..tickRange('b', d(6, 1), d(6, 5));
    List<Notice> morning() =>
        planNotices(b.data, at(6, 6, 9), all).where((n) => n.kind != NoticeKind.evening).toList();
    expect(morning().single.kind, NoticeKind.missedDay);
    expect((morning().single.day, morning().single.count), (d(6, 7), 4));
    b.tick('a', d(6, 6));
    expect(morning().single.kind, NoticeKind.partialDay);
    b.tick('b', d(6, 6));
    expect(morning(), isEmpty);
  });

  test('says a shield was used, with the streak it kept', () {
    final b = Book()
      ..habit('a', d(6, 1))
      ..tickRange('a', d(6, 1), d(6, 30));
    final note = planNotices(
      b.data,
      at(7, 1, 9),
      all,
    ).singleWhere((n) => n.kind == NoticeKind.shieldUsed);
    expect((note.day, note.count), (d(7, 2), 30));
  });

  test('announces a shield on the first of the month, only once it is certain', () {
    final b = Book()
      ..habit('a', d(6, 1))
      ..tickRange('a', d(6, 1), d(6, 19));
    bool earned() => planNotices(
      b.data,
      at(6, 20, 9),
      all,
    ).any((n) => n.kind == NoticeKind.shieldEarned && n.day == d(7, 1));
    expect(earned(), isFalse);
    b.tick('a', d(6, 20));
    expect(earned(), isTrue);
  });

  test('archived, deleted and rest days stay quiet', () {
    final b = Book()
      ..habit('a', d(6, 1), reminder: 600)
      ..schedule('a', d(6, 3), 127, active: false);
    expect(planNotices(b.data, at(6, 3, 6), all), isEmpty);
    expect(planNotices(Book().data, at(6, 3, 6), all), isEmpty);
  });

  test('ids never clash within the booking window', () {
    final b = Book();
    for (var i = 0; i < 40; i++) {
      b.habit('$i', d(6, 1), reminder: i * 10);
    }
    final plan = planNotices(b.data, at(6, 25, 0), all);
    expect({for (final n in plan) n.id}.length, plan.length);
  });
}
