import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../domain/day.dart';
import '../domain/models.dart';
import 'settings.dart';

/// Records to add or replace together.
class Changes {
  const Changes({this.habits = const [], this.schedules = const [], this.completions = const []});
  final List<Habit> habits;
  final List<ScheduleVersion> schedules;
  final List<Completion> completions;
}

/// The on-device database. It is the main copy: the app never needs a network.
class Store {
  Store(this._db);

  /// With [shared] off, this gets a connection of its own that can be closed safely.
  static Future<Store> open(DatabaseFactory factory, String path, {bool shared = true}) async =>
      Store(
        await factory.openDatabase(
          path,
          options: OpenDatabaseOptions(
            version: 1,
            singleInstance: shared,
            onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
            onCreate: _create,
          ),
        ),
      );

  final Database _db;

  static Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE habits(
        id TEXT PRIMARY KEY, name TEXT NOT NULL, note TEXT NOT NULL, kind TEXT NOT NULL,
        icon TEXT NOT NULL, color INTEGER NOT NULL, reminder INTEGER, position INTEGER NOT NULL,
        deleted INTEGER NOT NULL, updated_at INTEGER NOT NULL)''');
    await db.execute('''
      CREATE TABLE schedules(
        habit_id TEXT NOT NULL REFERENCES habits(id), from_day INTEGER NOT NULL,
        weekdays INTEGER NOT NULL, active INTEGER NOT NULL, updated_at INTEGER NOT NULL,
        PRIMARY KEY(habit_id, from_day))''');
    await db.execute('''
      CREATE TABLE completions(
        habit_id TEXT NOT NULL REFERENCES habits(id), day INTEGER NOT NULL,
        done INTEGER NOT NULL, updated_at INTEGER NOT NULL,
        PRIMARY KEY(habit_id, day))''');
    await db.execute('CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
    await db.insert('meta', {'key': 'treeId', 'value': newId()});
  }

  Future<Snapshot> load() => _db.readTransaction((t) async {
    final tree = await t.query('meta', where: "key = 'treeId'");
    final habits = await t.query('habits');
    final schedules = await t.query('schedules');
    final completions = await t.query('completions');
    return Snapshot(
      treeId: tree.single['value']! as String,
      habits: [
        for (final r in habits)
          Habit(
            id: r['id']! as String,
            name: r['name']! as String,
            note: r['note']! as String,
            kind: HabitKind.values.asNameMap()[r['kind']] ?? HabitKind.build,
            icon: r['icon']! as String,
            color: r['color']! as int,
            reminderMinutes: r['reminder'] as int?,
            position: r['position']! as int,
            deleted: r['deleted'] == 1,
            updatedAt: r['updated_at']! as int,
          ),
      ],
      schedules: [
        for (final r in schedules)
          ScheduleVersion(
            habitId: r['habit_id']! as String,
            from: Day(r['from_day']! as int),
            weekdays: r['weekdays']! as int,
            active: r['active'] == 1,
            updatedAt: r['updated_at']! as int,
          ),
      ],
      completions: [
        for (final r in completions)
          Completion(
            habitId: r['habit_id']! as String,
            day: Day(r['day']! as int),
            done: r['done'] == 1,
            updatedAt: r['updated_at']! as int,
          ),
      ],
    );
  });

  /// Saves all of [changes], or none of them. A record that is newer in the database
  /// is left alone, because the home screen widget writes to it as well.
  Future<void> save(Changes changes) => _db.transaction((t) => _write(t, changes));

  /// Swaps everything for [data] in one step.
  Future<void> replaceAll(Snapshot data) => _db.transaction((t) async {
    await t.delete('completions');
    await t.delete('schedules');
    await t.delete('habits');
    await _write(
      t,
      Changes(habits: data.habits, schedules: data.schedules, completions: data.completions),
    );
    await t.update('meta', {'value': data.treeId}, where: "key = 'treeId'");
  });

  Future<void> _write(Transaction t, Changes c) async {
    final batch = t.batch();
    for (final h in c.habits) {
      batch.rawInsert(
        '''INSERT INTO habits VALUES(?,?,?,?,?,?,?,?,?,?)
           ON CONFLICT(id) DO UPDATE SET name=excluded.name, note=excluded.note,
             kind=excluded.kind, icon=excluded.icon, color=excluded.color,
             reminder=excluded.reminder, position=excluded.position, deleted=excluded.deleted,
             updated_at=excluded.updated_at
           WHERE excluded.updated_at >= habits.updated_at''',
        [
          h.id,
          h.name,
          h.note,
          h.kind.name,
          h.icon,
          h.color,
          h.reminderMinutes,
          h.position,
          h.deleted ? 1 : 0,
          h.updatedAt,
        ],
      );
    }
    for (final s in c.schedules) {
      batch.rawInsert(
        '''INSERT INTO schedules VALUES(?,?,?,?,?)
           ON CONFLICT(habit_id, from_day) DO UPDATE SET weekdays=excluded.weekdays,
             active=excluded.active,
             updated_at=excluded.updated_at
           WHERE excluded.updated_at >= schedules.updated_at''',
        [s.habitId, s.from.number, s.weekdays, s.active ? 1 : 0, s.updatedAt],
      );
    }
    for (final x in c.completions) {
      batch.rawInsert(
        '''INSERT INTO completions VALUES(?,?,?,?)
           ON CONFLICT(habit_id, day) DO UPDATE SET done=excluded.done,
             updated_at=excluded.updated_at
           WHERE excluded.updated_at >= completions.updated_at''',
        [x.habitId, x.day.number, x.done ? 1 : 0, x.updatedAt],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<Settings> loadSettings() async => Settings.fromMap({
    for (final r in await _db.query('meta')) r['key']! as String: r['value']! as String,
  });

  Future<void> saveSettings(Settings settings) => _db.transaction((t) async {
    for (final MapEntry(:key, :value) in settings.toMap().entries) {
      if (value == null) {
        await t.delete('meta', where: 'key = ?', whereArgs: [key]);
      } else {
        await t.insert('meta', {
          'key': key,
          'value': value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
  });

  Future<void> close() => _db.close();
}

final Random _random = Random.secure();

/// A random 128-bit id in hex.
String newId() =>
    [for (var i = 0; i < 16; i++) _random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
