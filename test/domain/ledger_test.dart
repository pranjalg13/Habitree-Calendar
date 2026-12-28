import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/domain/day.dart';
import 'package:habitree/domain/ledger.dart';
import 'package:habitree/domain/models.dart';
import 'package:habitree/domain/rules.dart';
import 'package:habitree/domain/snapshot_codec.dart';

import 'helpers.dart';

void main() {
  Ledger ledger(Book b, Day today, [Rules rules = Rules.standard]) =>
      Ledger.build(b.data, today, rules: rules);

  group('growth', () {
    test('nothing recorded is a seed on a rest day', () {
      final l = ledger(Book(), d(12, 28));
      expect((l.points, l.streak, l.shields, l.stage), (0, 0, 0, Stage.seed));
      expect(l.completionRate, isNull);
      expect(l.todayRecord.status, DayStatus.rest);
      expect(l.todayComplete, isFalse);
    });

    test('a point needs every scheduled habit', () {
      final b = Book()
        ..habit('a', d(6, 1))
        ..habit('b', d(6, 1))
        ..tick('a', d(6, 1));
      expect(ledger(b, d(6, 1)).points, 0);
      expect(ledger(b, d(6, 1)).todayRecord.status, DayStatus.open);
      b.tick('b', d(6, 1));
      expect(ledger(b, d(6, 1)).points, 1);
      expect(ledger(b, d(6, 1)).todayComplete, isTrue);
    });

    test('unticking takes the point back', () {
      final b = Book()
        ..habit('a', d(6, 1))
        ..tick('a', d(6, 1), done: false);
      expect(ledger(b, d(6, 1)).points, 0);
    });

    test('today costs nothing until it is over', () {
      final b = Book()
        ..habit('a', d(6, 1))
        ..tick('a', d(6, 1));
      expect(ledger(b, d(6, 2)).points, 1);
      expect(ledger(b, d(6, 2)).streak, 1);
      expect(ledger(b, d(6, 3)).points, 0);
      expect(ledger(b, d(6, 3)).streak, 0);
    });

    test('never goes below zero, and recovers from zero at once', () {
      final b = Book()
        ..habit('a', d(6, 1))
        ..tick('a', d(6, 11));
      expect(ledger(b, d(6, 11)).points, 1);
    });

    test('partial and missed days both cost one point', () {
      final b = Book()
        ..habit('a', d(6, 1))
        ..habit('b', d(6, 1))
        ..tickRange('a', d(6, 1), d(6, 4))
        ..tickRange('b', d(6, 1), d(6, 3));
      final l = ledger(b, d(6, 6));
      expect(l.days[d(6, 4)]!.status, DayStatus.partial);
      expect(l.days[d(6, 5)]!.status, DayStatus.missed);
      expect(l.points, 1);
    });

    test('stops at a mature tree and drops from there', () {
      final b = Book()..habit('a', d(1, 1, 2025));
      final last = d(1, 1, 2025).plus(399);
      b.tickRange('a', d(1, 1, 2025), last);
      final l = ledger(b, last);
      expect(l.points, 365);
      expect(l.stage, Stage.matureTree);
      expect(l.successfulDays, 400);
      const noShields = Rules(maxShields: 0);
      expect(ledger(b, last.plus(2), noShields).points, 364);
      expect(ledger(b, last.plus(2), noShields).stage, Stage.youngTree);
    });

    test('stage boundaries', () {
      const r = Rules.standard;
      expect([0, 1, 14, 15, 59, 60, 149, 150, 364, 365].map(r.stageFor), [
        Stage.seed,
        Stage.sprout,
        Stage.sprout,
        Stage.seedling,
        Stage.seedling,
        Stage.sapling,
        Stage.sapling,
        Stage.youngTree,
        Stage.youngTree,
        Stage.matureTree,
      ]);
    });
  });

  group('schedules', () {
    test('rest days change nothing and keep the streak', () {
      final b = Book()..habit('a', d(6, 1), weekdays: monday | friday);
      b
        ..tick('a', d(6, 1))
        ..tick('a', d(6, 5))
        ..tick('a', d(6, 8));
      final l = ledger(b, d(6, 8));
      expect((l.points, l.streak, l.scheduledDays), (3, 3, 3));
      expect(l.days[d(6, 3)]!.status, DayStatus.rest);
    });

    test('a tick on a rest day earns nothing', () {
      final b = Book()
        ..habit('a', d(6, 1), weekdays: monday)
        ..tick('a', d(6, 2));
      expect(ledger(b, d(6, 2)).points, 0);
    });

    test('changing the days leaves the past alone', () {
      final b = Book()..habit('a', d(6, 1), weekdays: weekdaysOnly);
      b.tickRange('a', d(6, 1), d(6, 5));
      b.schedule('a', d(6, 8), ScheduleVersion.everyDay);
      final l = ledger(b, d(6, 8));
      expect(l.days[d(6, 6)]!.status, DayStatus.rest);
      expect(l.points, 5);
      expect(l.todayRecord.status, DayStatus.open);
    });

    test('a habit added later does not reopen earlier days', () {
      final b = Book()
        ..habit('a', d(6, 1))
        ..tickRange('a', d(6, 1), d(6, 3))
        ..habit('b', d(6, 4));
      expect(ledger(b, d(6, 4)).points, 3);
      expect(ledger(b, d(6, 4)).todayRecord.scheduled, ['a', 'b']);
    });

    test('archiving stops from that day and keeps history', () {
      final b = Book()
        ..habit('a', d(6, 1))
        ..tickRange('a', d(6, 1), d(6, 3))
        ..schedule('a', d(6, 4), ScheduleVersion.everyDay, active: false);
      final l = ledger(b, d(6, 20));
      expect((l.points, l.streak), (3, 3));
      expect(l.todayRecord.status, DayStatus.rest);
      final plan = SchedulePlan(b.data);
      expect(plan.isArchived('a', d(6, 3)), isFalse);
      expect(plan.isArchived('a', d(6, 4)), isTrue);
    });

    test('deleting a habit recounts as if it had never been there', () {
      final b = Book()
        ..habit('a', d(6, 1))
        ..habit('b', d(6, 1))
        ..tickRange('a', d(6, 1), d(6, 5));
      expect(ledger(b, d(6, 6)).points, 0);
      b.habits[1] = b.habits[1].copyWith(deleted: true, updatedAt: 9999);
      expect(ledger(b, d(6, 6)).points, 5);
    });

    test('a record dated in the future waits for its day', () {
      final b = Book()
        ..habit('a', d(6, 1))
        ..tick('a', d(6, 1))
        ..tick('a', d(6, 9));
      expect(ledger(b, d(6, 1)).points, 1);
      expect(ledger(b, d(5, 30)).days, isEmpty);
    });
  });

  group('shields', () {
    Book month(int completeDays) => Book()
      ..habit('a', d(6, 1))
      ..tickRange('a', d(6, 1), d(6, completeDays));

    test('nineteen days earn nothing and twenty earn one', () {
      // The misses at the end of June come before any shield exists.
      expect(ledger(month(19), d(7, 1)).shields, 0);
      expect(ledger(month(20), d(7, 1)).shields, 1);
    });

    test('arrives only when the month is over', () {
      final b = month(30);
      expect(ledger(b, d(6, 30)).shields, 0);
      expect(ledger(b, d(6, 30)).shieldOnTheWay, isTrue);
      expect(ledger(b, d(7, 1)).shields, 1);
      expect(ledger(b, d(7, 1)).shieldOnTheWay, isFalse);
      expect(ledger(b, d(7, 1)).shieldEvents.single.day, d(7, 1));
    });

    test('a miss on the last day is not covered by that month\'s own shield', () {
      final l = ledger(month(29), d(7, 1));
      expect(l.days[d(6, 30)]!.status, DayStatus.missed);
      expect(l.shields, 1);
    });

    test('covers a miss: no leaf lost, streak kept, no success counted', () {
      final b = month(30)..tick('a', d(7, 2));
      final l = ledger(b, d(7, 2));
      expect(l.days[d(7, 1)]!.status, DayStatus.shielded);
      expect((l.points, l.streak, l.shields, l.successfulDays), (31, 31, 0, 31));
      expect(l.scheduledDays, 32);
      expect(l.completionRate, 97);
    });

    test('is spent once, then the next miss costs a leaf', () {
      final l = ledger(month(30), d(7, 3));
      expect(l.days[d(7, 1)]!.status, DayStatus.shielded);
      expect(l.days[d(7, 2)]!.status, DayStatus.missed);
      expect((l.points, l.streak, l.shields), (29, 0, 0));
    });

    test('is not used on a rest day or while today is open', () {
      final b = Book()
        ..habit('a', d(6, 1), weekdays: notSunday)
        ..tickRange('a', d(6, 1), d(7, 4));
      expect(ledger(b, d(7, 6)).shields, 1);
      expect(ledger(b, d(7, 7)).shields, 0);
    });

    test('holds three at most', () {
      final b = Book()
        ..habit('a', d(1, 1))
        ..tickRange('a', d(1, 1), d(6, 30));
      final l = ledger(b, d(7, 1));
      expect(l.shields, 3);
      expect(l.shieldEvents.length, 3);
      expect(ledger(b, d(6, 30)).shieldOnTheWay, isFalse);
    });

    test('February can earn one', () {
      final b = Book()
        ..habit('a', d(2, 1))
        ..tickRange('a', d(2, 1), d(2, 20));
      expect(ledger(b, d(3, 1)).shields, 1);
    });

    test('protected days do not count towards the next shield', () {
      final b = month(30)..tickRange('a', d(7, 2), d(7, 20));
      final l = ledger(b, d(8, 1));
      expect(l.completeByMonth[202607], 19);
      expect(l.shieldEvents.where((e) => e.kind == ShieldEventKind.earned).length, 1);
    });

    test('the numbers can be changed in one place', () {
      const easy = Rules(shieldDays: 2, maxShields: 1, matureAt: 3);
      final l = ledger(month(10), d(6, 10), easy);
      expect(l.points, 3);
      expect(l.stage, Stage.matureTree);
      expect(ledger(month(30), d(8, 1), easy).shieldEvents.length, 2);
    });
  });

  test('correcting an old day changes everything after it', () {
    final b = Book()
      ..habit('a', d(6, 1))
      ..tickRange('a', d(6, 1), d(6, 10), except: {d(6, 5)});
    expect((ledger(b, d(6, 10)).points, ledger(b, d(6, 10)).streak), (8, 5));
    b.tick('a', d(6, 5));
    expect((ledger(b, d(6, 10)).points, ledger(b, d(6, 10)).streak), (10, 10));
  });

  test('record order does not matter', () {
    final b = Book()
      ..habit('a', d(6, 1))
      ..habit('b', d(6, 3), weekdays: weekdaysOnly)
      ..tickRange('a', d(6, 1), d(7, 20), except: {d(6, 9), d(7, 7)})
      ..tickRange('b', d(6, 1), d(7, 20))
      ..schedule('b', d(6, 20), monday);
    final one = ledger(b, d(7, 21));
    final other = Ledger.build(
      Snapshot(
        treeId: 'x',
        habits: b.habits.reversed.toList(),
        schedules: b.schedules.reversed.toList(),
        completions: b.completions.reversed.toList(),
      ),
      d(7, 21),
    );
    expect(
      (one.points, one.streak, one.longestStreak, one.shields, one.successfulDays),
      (other.points, other.streak, other.longestStreak, other.shields, other.successfulDays),
    );
  });

  test('matches the design\'s sample history on every one of its 176 days', () {
    // The fixture comes from a separate Python version of the rules.
    final fixture = jsonDecode(
      File('test/domain/rules_fixture.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final incomplete = (fixture['incomplete']! as Map<String, Object?>).map(
      (k, v) => MapEntry(dayFromText(k), v! as int),
    );
    final start = d(7, 6), end = d(12, 28);
    final b = Book();
    for (var i = 0; i < 5; i++) {
      b.habit('$i', start, weekdays: i == 3 ? monday | wednesday | friday : notSunday);
    }
    final plan = SchedulePlan(b.data);
    for (var day = start; day < end; day = day.next) {
      final scheduled = plan.scheduledOn(day);
      scheduled.take(incomplete[day] ?? scheduled.length).forEach((id) => b.tick(id, day));
    }
    final states = fixture['states']! as List<Object?>;
    expect(states.length, 176);
    for (final row in states.cast<List<Object?>>()) {
      final day = dayFromText(row[0]! as String);
      final upTo = Snapshot(
        treeId: 't',
        habits: b.habits,
        schedules: b.schedules,
        completions: b.completions.where((c) => c.day < day).toList(),
      );
      final l = Ledger.build(upTo, day);
      expect(
        [l.points, l.streak, l.longestStreak, l.shields, l.successfulDays, l.scheduledDays],
        row.sublist(1),
        reason: '${row[0]}',
      );
    }
  });
}
