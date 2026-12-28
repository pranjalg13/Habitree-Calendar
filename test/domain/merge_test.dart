import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/domain/day.dart';
import 'package:habitree/domain/ledger.dart';
import 'package:habitree/domain/merge.dart';
import 'package:habitree/domain/models.dart';
import 'package:habitree/domain/snapshot_codec.dart';

import 'helpers.dart';

void main() {
  Snapshot join(Snapshot a, Snapshot b) => mergeSnapshots(a, b, treeId: 'tree');

  test('keeps ticks made on two devices while offline', () {
    final base = Book()
      ..habit('a', d(6, 1))
      ..habit('b', d(6, 1));
    final phone = Snapshot(
      treeId: 'tree',
      habits: base.habits,
      schedules: base.schedules,
      completions: [Completion(habitId: 'a', day: d(6, 1), done: true, updatedAt: 5000)],
    );
    final tablet = Snapshot(
      treeId: 'tree',
      habits: base.habits,
      schedules: base.schedules,
      completions: [Completion(habitId: 'b', day: d(6, 1), done: true, updatedAt: 5001)],
    );
    expect(Ledger.build(phone, d(6, 1)).points, 0);
    expect(Ledger.build(join(phone, tablet), d(6, 1)).points, 1);
  });

  test('the newest edit of the same record wins, unticking included', () {
    Snapshot one(bool done, int at) => Snapshot(
      treeId: 'tree',
      habits: const [Habit(id: 'a', name: 'A', updatedAt: 1)],
      completions: [Completion(habitId: 'a', day: d(6, 1), done: done, updatedAt: at)],
    );
    expect(join(one(true, 10), one(false, 20)).completions.single.done, isFalse);
    expect(join(one(false, 20), one(true, 10)).completions.single.done, isFalse);
    // Same instant: both sides must still agree.
    expect(
      join(one(true, 10), one(false, 10)).completions.single.done,
      join(one(false, 10), one(true, 10)).completions.single.done,
    );
  });

  test('a deleted habit does not come back from an old copy', () {
    const old = Snapshot(
      treeId: 'tree',
      habits: [Habit(id: 'a', name: 'A', updatedAt: 1)],
    );
    const gone = Snapshot(
      treeId: 'tree',
      habits: [Habit(id: 'a', name: 'A', deleted: true, updatedAt: 2)],
    );
    expect(join(old, gone).habits.single.deleted, isTrue);
    expect(join(gone, old).isEmpty, isTrue);
  });

  test('random histories: any order and any repeats give the same result', () {
    final random = Random(7);
    Snapshot some() {
      final ids = [
        for (var i = 0; i < 4; i++)
          if (random.nextBool()) 'h$i',
      ];
      return Snapshot(
        treeId: 'tree',
        habits: [
          for (final id in ids)
            Habit(
              id: id,
              name: 'n${random.nextInt(3)}',
              deleted: random.nextInt(5) == 0,
              updatedAt: random.nextInt(4),
            ),
        ],
        schedules: [
          for (final id in ids)
            ScheduleVersion(
              habitId: id,
              from: d(6, 1 + random.nextInt(3)),
              weekdays: 1 + random.nextInt(127),
              active: random.nextBool(),
              updatedAt: random.nextInt(4),
            ),
        ],
        completions: [
          for (final id in ids)
            for (var day = 1; day < 9; day++)
              if (random.nextBool())
                Completion(
                  habitId: id,
                  day: d(6, day),
                  done: random.nextBool(),
                  updatedAt: random.nextInt(4),
                ),
        ],
      );
    }

    for (var i = 0; i < 300; i++) {
      final a = some(), b = some(), c = some();
      final expected = encodeSnapshot(join(join(a, b), c));
      expect(encodeSnapshot(join(c, join(b, a))), expected);
      expect(encodeSnapshot(join(join(a, c), join(b, c))), expected);
      expect(encodeSnapshot(join(decodeSnapshot(expected), a)), expected);
      // Nothing recorded on either side is lost.
      final keys = {for (final x in decodeSnapshot(expected).completions) (x.habitId, x.day)};
      for (final x in [...a.completions, ...b.completions, ...c.completions]) {
        expect(keys, contains((x.habitId, x.day)));
      }
    }
  });

  group('backup file', () {
    final book = Book()
      ..habit('a', d(6, 1), reminder: 420, kind: HabitKind.avoid)
      ..tick('a', d(2, 29, 2028));

    test('round trips, Hindi and emoji included', () {
      final named = Snapshot(
        treeId: 't',
        habits: [book.habits.single.copyWith(name: 'सुबह की सैर 🌱 "x"\n')],
        schedules: book.schedules,
        completions: book.completions,
      );
      final text = encodeSnapshot(named);
      final back = decodeSnapshot(text);
      expect(encodeSnapshot(back), text);
      expect(back.habits.single.name, 'सुबह की सैर 🌱 "x"\n');
      expect(back.habits.single.kind, HabitKind.avoid);
      expect(back.completions.single.day, Day.ymd(2028, 2, 29));
    });

    Map<String, Object?> json() => jsonDecode(encodeSnapshot(book.data)) as Map<String, Object?>;
    void rejects(String name, void Function(Map<String, Object?>) damage) {
      test('refuses $name', () {
        final j = json();
        damage(j);
        expect(() => decodeSnapshot(jsonEncode(j)), throwsA(isA<SnapshotFormatException>()));
      });
    }

    Map<String, Object?> first(Map<String, Object?> j, String key) =>
        (j[key]! as List<Object?>).first! as Map<String, Object?>;

    for (final text in [
      '',
      '{',
      '[]',
      'null',
      '42',
      '{"format":"other"}',
      '{"format":"habitree"}',
    ]) {
      test('refuses "$text"', () {
        expect(() => decodeSnapshot(text), throwsA(isA<SnapshotFormatException>()));
      });
    }
    rejects('an impossible date', (j) => first(j, 'completions')['day'] = '2026-02-30');
    rejects('a date with extra text', (j) => first(j, 'completions')['day'] = '2026-02-01T00');
    rejects('a missing field', (j) => first(j, 'habits').remove('name'));
    rejects('a wrong type', (j) => first(j, 'habits')['color'] = 'red');
    rejects('weekdays out of range', (j) => first(j, 'schedules')['weekdays'] = 128);
    rejects('a reminder out of range', (j) => first(j, 'habits')['reminder'] = 1440);
    rejects('a record with no habit', (j) => first(j, 'completions')['habit'] = 'ghost');
    rejects('a habit listed twice', (j) {
      final list = j['habits']! as List<Object?>;
      list.add(list.first);
    });
    rejects('a day listed twice', (j) {
      final list = j['completions']! as List<Object?>;
      list.add(list.first);
    });
    rejects('an empty tree id', (j) => j['treeId'] = '');

    test('says when a newer app wrote it', () {
      final j = json()..['version'] = 2;
      expect(
        () => decodeSnapshot(jsonEncode(j)),
        throwsA(isA<SnapshotFormatException>().having((e) => e.newerVersion, 'newer', isTrue)),
      );
    });
  });
}
