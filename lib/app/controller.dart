import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/settings.dart';
import '../data/store.dart';
import '../domain/day.dart';
import '../domain/ledger.dart';
import '../domain/merge.dart';
import '../domain/models.dart';
import '../domain/rules.dart';
import '../domain/snapshot_codec.dart';
import '../services/cloud.dart';
import '../services/safety_copies.dart';

/// What the form collects for a new or changed habit.
class HabitDraft {
  const HabitDraft({
    required this.name,
    this.note = '',
    this.kind = HabitKind.build,
    this.icon = 'leaf',
    this.color = 0xFF2A7042,
    this.weekdays = ScheduleVersion.everyDay,
    this.reminderMinutes,
  });
  final String name;
  final String note;
  final HabitKind kind;
  final String icon;
  final int color;
  final int weekdays;
  final int? reminderMinutes;
}

/// What happened since the last visit, for the greeting screen.
class Welcome {
  const Welcome({
    required this.last,
    required this.missedDays,
    required this.leavesFallen,
    required this.shieldsUsed,
  });

  /// The most recent day that was not complete.
  final DayRecord last;
  final int missedDays;
  final int leavesFallen;
  final int shieldsUsed;
}

enum KeepChoice { combine, phone, backup }

/// [ended] means that the sign-in no longer works, so only signing in again helps.
enum SyncState { off, idle, syncing, failed, ended }

enum SignInResult { done, cancelled, failed, notSetUp }

/// [userLeft] means that the backup is gone but the sign-in itself could not be deleted.
enum DeleteBackupResult { done, userLeft, cancelled, failed }

/// Asks whether habits last synced with the account [from] may be copied to [to].
typedef AskToCopy = Future<bool> Function(String from, String to);

/// Holds the current state and is the only thing that changes it.
class AppController extends ChangeNotifier {
  AppController({
    required this.store,
    required this.copies,
    required this.account,
    this.rules = Rules.standard,
    DateTime Function()? clock,
    this.syncDelay = const Duration(seconds: 4),
  }) : _clock = clock ?? DateTime.now;

  final Store store;
  final SafetyCopies copies;
  final CloudAccount account;
  final Rules rules;
  final Duration syncDelay;
  final DateTime Function() _clock;

  /// Called after records, settings or the date change.
  void Function()? onChanged;

  late Snapshot _data;
  late Settings _settings;
  late Ledger _ledger;
  late SchedulePlan _plan;
  Welcome? _welcome;
  Snapshot? _cloudConflict;

  /// How the last sync went: idle, failed or ended.
  SyncState _syncResult = SyncState.idle;
  Future<void>? _syncRunning;
  Future<void>? _resolving;

  /// True while the account may change. Nothing syncs until that has settled, because a
  /// token asked for now could belong to the other account.
  bool _accountBusy = false;
  Timer? _syncTimer;
  Timer? _midnight;
  bool _disposed = false;
  bool _inBackground = false;
  Future<void> _writes = Future.value();

  Snapshot get data => _data;
  Settings get settings => _settings;
  Ledger get ledger => _ledger;
  SchedulePlan get plan => _plan;
  Day get today => _ledger.today;
  DateTime get now => _clock();
  Welcome? get welcome => _welcome;

  /// A cloud copy with a different history. Sync waits until the person chooses.
  Snapshot? get cloudConflict => _cloudConflict;

  SyncState get syncState => _settings.account == null
      ? SyncState.off
      : _syncRunning != null
      ? SyncState.syncing
      : _syncResult;

  Habit? habit(String id) {
    for (final h in _data.habits) {
      if (h.id == id) return h;
    }
    return null;
  }

  List<Habit> get activeHabits => [
    for (final h in _plan.habits)
      if (!_plan.isArchived(h.id, today)) h,
  ];
  List<Habit> get archivedHabits => [
    for (final h in _plan.habits)
      if (_plan.isArchived(h.id, today)) h,
  ];

  /// With [inBackground], only the records are loaded: no greeting is worked out, nothing
  /// syncs, and no clock runs.
  Future<void> start({bool inBackground = false}) async {
    _inBackground = inBackground;
    _settings = await store.loadSettings();
    _data = await store.load();
    _rebuild();
    if (inBackground) return;
    await _visit();
    _watchMidnight();
    if (_settings.account != null) unawaited(sync());
  }

  void _rebuild() {
    _plan = SchedulePlan(_data);
    _ledger = Ledger.build(_data, Day.of(_clock()), rules: rules);
  }

  void _changed() {
    if (_disposed) return;
    notifyListeners();
    onChanged?.call();
  }

  /// Call when the app comes back to the front. The widget may have saved ticks, and
  /// the date or time zone may have changed.
  Future<void> resume() async {
    if (_inBackground) return;
    await _writes;
    _data = await store.load();
    _rebuild();
    await _visit();
    _watchMidnight();
    _changed();
    if (_settings.account != null) unawaited(sync());
  }

  void _watchMidnight() {
    _midnight?.cancel();
    final now = _clock();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(next.difference(now) + const Duration(seconds: 1), () async {
      _rebuild();
      await _visit();
      _changed();
      _watchMidnight();
    });
  }

  // --- Welcome back -------------------------------------------------------

  Future<void> _visit() async {
    final last = _settings.lastOpened;
    if (last == today) return;
    if (last != null && last < today) {
      final before = _ledger.days.values.where((r) => r.day >= last && r.day < today);
      final missed = [
        for (final r in before)
          if (const {DayStatus.partial, DayStatus.missed, DayStatus.shielded}.contains(r.status)) r,
      ];
      if (missed.isNotEmpty) {
        _welcome = Welcome(
          last: missed.last,
          missedDays: missed.length,
          leavesFallen: missed.where((r) => r.change < 0).length,
          shieldsUsed: missed.where((r) => r.status == DayStatus.shielded).length,
        );
      }
    }
    await _putSettings(_settings.copyWith(lastOpened: today.number));
  }

  bool _leafFell = false;

  /// True once after a greeting that told of a fallen leaf, so Today can show it fall.
  bool takeFallenLeaf() {
    final fell = _leafFell;
    _leafFell = false;
    return fell;
  }

  void dismissWelcome() {
    _leafFell = (_welcome?.leavesFallen ?? 0) > 0;
    _welcome = null;
    notifyListeners();
  }

  // --- Records ------------------------------------------------------------

  /// Later than both the clock and the record it replaces, so an edit made here always
  /// wins over the version it was based on, even if another device's clock runs fast.
  int _stamp([int? previous]) {
    final now = _clock().millisecondsSinceEpoch;
    return previous != null && previous >= now ? previous + 1 : now;
  }

  Future<void> _save(Changes changes) {
    final before = _data;
    _data = _apply(_data, changes);
    _rebuild();
    _changed();
    _syncSoon();
    return _inOrder(() async {
      try {
        await store.save(changes);
      } catch (_) {
        // Show what is really saved, not what was hoped for.
        try {
          _data = await store.load();
        } catch (_) {
          _data = before;
        }
        _rebuild();
        _changed();
        rethrow;
      }
    });
  }

  Future<T> _inOrder<T>(Future<T> Function() work) {
    final result = _writes.then((_) => work());
    _writes = result.then((_) {}, onError: (_) {});
    return result;
  }

  static Snapshot _apply(Snapshot data, Changes c) {
    List<T> put<T>(List<T> old, List<T> fresh, Object Function(T) key) {
      if (fresh.isEmpty) return old;
      final map = {for (final x in old) key(x): x};
      for (final x in fresh) {
        map[key(x)] = x;
      }
      return map.values.toList();
    }

    return Snapshot(
      treeId: data.treeId,
      habits: put(data.habits, c.habits, (h) => h.id),
      schedules: put(data.schedules, c.schedules, (s) => (s.habitId, s.from.number)),
      completions: put(data.completions, c.completions, (x) => (x.habitId, x.day.number)),
    );
  }

  /// Ticks or unticks a habit for today. [shownDay] is the date on the screen: a tap
  /// that lands after midnight refreshes the screen and changes nothing.
  Future<void> toggle(String habitId, {required Day shownDay}) =>
      setDone(habitId, done: !_ledger.todayRecord.done.contains(habitId), shownDay: shownDay);

  /// Like [toggle], but says which way, so that doing it twice changes nothing more.
  Future<void> setDone(String habitId, {required bool done, required Day shownDay}) async {
    if (Day.of(_clock()) != shownDay) return resume();
    if (!_ledger.todayRecord.scheduled.contains(habitId)) return;
    if (_ledger.todayRecord.done.contains(habitId) == done) return;
    final old = _data.completions
        .where((c) => c.habitId == habitId && c.day == shownDay)
        .firstOrNull;
    await _save(
      Changes(
        completions: [
          Completion(
            habitId: habitId,
            day: shownDay,
            done: done,
            updatedAt: _stamp(old?.updatedAt),
          ),
        ],
      ),
    );
  }

  ScheduleVersion _scheduleFrom(String habitId, int weekdays, {bool active = true}) {
    final old = _data.schedules.where((s) => s.habitId == habitId && s.from == today).firstOrNull;
    return ScheduleVersion(
      habitId: habitId,
      from: today,
      weekdays: weekdays,
      active: active,
      updatedAt: _stamp(old?.updatedAt),
    );
  }

  void _check(HabitDraft d) {
    if (d.name.trim().isEmpty) throw ArgumentError('A habit needs a name');
    if (d.weekdays <= 0 || d.weekdays > ScheduleVersion.everyDay) {
      throw ArgumentError('A habit needs at least one day');
    }
  }

  Future<String> addHabit(HabitDraft d) async {
    _check(d);
    _refreshDate();
    final id = newId();
    final last = _data.habits.fold(-1, (m, h) => h.position > m ? h.position : m);
    await _save(
      Changes(
        habits: [
          Habit(
            id: id,
            name: d.name.trim(),
            note: d.note.trim(),
            kind: d.kind,
            icon: d.icon,
            color: d.color,
            reminderMinutes: d.reminderMinutes,
            position: last + 1,
            updatedAt: _stamp(),
          ),
        ],
        schedules: [_scheduleFrom(id, d.weekdays)],
      ),
    );
    return id;
  }

  /// New days apply from today. Past days keep the schedule they had.
  Future<void> editHabit(String id, HabitDraft d) async {
    _check(d);
    _refreshDate();
    final old = habit(id)!;
    await _save(
      Changes(
        habits: [
          old.copyWith(
            name: d.name.trim(),
            note: d.note.trim(),
            kind: d.kind,
            icon: d.icon,
            color: d.color,
            reminderMinutes: () => d.reminderMinutes,
            updatedAt: _stamp(old.updatedAt),
          ),
        ],
        schedules: [
          if (_plan.versionOn(id, today)?.weekdays != d.weekdays) _scheduleFrom(id, d.weekdays),
        ],
      ),
    );
  }

  int _daysOf(String id) => _plan.versionOn(id, today)?.weekdays ?? ScheduleVersion.everyDay;

  Future<void> archive(String id) {
    _refreshDate();
    return _save(Changes(schedules: [_scheduleFrom(id, _daysOf(id), active: false)]));
  }

  Future<void> restore(String id) {
    _refreshDate();
    return _save(Changes(schedules: [_scheduleFrom(id, _daysOf(id))]));
  }

  Future<void> delete(String id) {
    final old = habit(id)!;
    return _save(Changes(habits: [old.copyWith(deleted: true, updatedAt: _stamp(old.updatedAt))]));
  }

  void _refreshDate() {
    if (Day.of(_clock()) != today) _rebuild();
  }

  // --- Settings -----------------------------------------------------------

  Future<void> _putSettings(Settings s) {
    _settings = s;
    return _inOrder(() => store.saveSettings(s));
  }

  Future<void> updateSettings(Settings Function(Settings) change) async {
    final saved = _putSettings(change(_settings));
    _changed();
    await saved;
  }

  // --- Backup, restore and merge -----------------------------------------

  String exportText() => encodeSnapshot(_data);

  /// True when bringing [incoming] in needs a choice, because both sides have habits
  /// and they are not the same tree.
  bool needsChoice(Snapshot incoming) => !_data.isEmpty && !incoming.isEmpty;

  /// How many leaves the combined history would have.
  int combinedPoints(Snapshot other) =>
      Ledger.build(mergeSnapshots(_data, other, treeId: other.treeId), today, rules: rules).points;

  Future<void> _replaceWith(Snapshot next) async {
    await _inOrder(() => store.replaceAll(next));
    _data = next;
    _welcome = null;
    _rebuild();
    _changed();
  }

  /// Puts [incoming] in place as the person chose. Both sides are copied first.
  Future<void> importBackup(Snapshot incoming, KeepChoice choice) async {
    if (choice == KeepChoice.phone) return;
    await _keepCopies(incoming);
    if (choice == KeepChoice.combine) {
      await _replaceWith(mergeSnapshots(_data, incoming, treeId: _data.treeId));
    } else {
      // A new id, so that other devices ask before following this one back in time.
      final sameTree = _settings.account == null ? incoming.treeId : newId();
      await _replaceWith(
        Snapshot(
          treeId: sameTree,
          habits: incoming.habits,
          schedules: incoming.schedules,
          completions: incoming.completions,
        ),
      );
    }
    _syncSoon();
  }

  Future<void> _keepCopies(Snapshot other) async {
    final now = _clock();
    if (!_data.isEmpty) await copies.save(_data, now, 'phone');
    if (!other.isEmpty) await copies.save(other, now, 'backup');
  }

  // --- Cloud --------------------------------------------------------------

  /// Waits for work that writes to the cloud. Call with [_accountBusy] set, so that no
  /// more of it starts.
  Future<void> _cloudQuiet() async {
    _syncTimer?.cancel();
    await _resolving;
    await _syncRunning;
  }

  /// Signs in and syncs. If this phone last synced with another account, [askToCopy]
  /// decides whether its habits may go to the new one. Without an answer they stay here.
  Future<SignInResult> signIn({AskToCopy? askToCopy}) async {
    if (!await account.available) return SignInResult.notSetUp;
    if (_accountBusy) return SignInResult.cancelled;
    _accountBusy = true;
    var result = SignInResult.failed;
    try {
      await _cloudQuiet();
      result = await _changeAccount(askToCopy);
    } catch (e) {
      debugPrint('Sign-in failed: $e');
    } finally {
      _accountBusy = false;
    }
    if (result == SignInResult.done) {
      await sync();
    } else {
      _syncSoon(); // For changes made while syncing was held back.
    }
    return result;
  }

  Future<SignInResult> _changeAccount(AskToCopy? askToCopy) async {
    final email = await account.signIn();
    if (email == null) return SignInResult.cancelled;
    final last = _settings.lastAccount;
    if (last != null && last != email && !_data.isEmpty) {
      var allowed = false;
      try {
        allowed = await _mayCopy(last, email, askToCopy);
      } finally {
        // Also ends an older sign-in, as its next token could be for the new account.
        if (!allowed) await signOut();
      }
      if (!allowed) return SignInResult.cancelled;
    }
    if (email != _settings.account) _cloudConflict = null;
    _syncResult = SyncState.idle;
    await updateSettings((s) => s.copyWith(account: () => email, lastSynced: () => null));
    return SignInResult.done;
  }

  Future<bool> _mayCopy(String from, String to, AskToCopy? askToCopy) async {
    final remote = _decoded(await (await account.store(to)).read());
    // The next sync finds two different trees and asks what to do with them.
    if (remote != null && !remote.isEmpty && remote.treeId != _data.treeId) return true;
    return await askToCopy?.call(from, to) ?? false;
  }

  /// Deletes the cloud copy and the person's sign-in with Habitree, after asking for the
  /// account once more. The tree on this phone stays. If deleting the copy fails, the
  /// person stays signed in.
  Future<DeleteBackupResult> deleteBackup() async {
    if (_accountBusy || _settings.account == null) return DeleteBackupResult.failed;
    _accountBusy = true;
    try {
      await _cloudQuiet();
      try {
        if (!await account.confirm()) return DeleteBackupResult.cancelled;
        await (await account.store(_settings.account!)).delete();
      } catch (e) {
        debugPrint('Deleting the backup failed: $e');
        if (e is CloudAccessEnded) _syncResult = SyncState.ended;
        return DeleteBackupResult.failed;
      }
      var result = DeleteBackupResult.done;
      try {
        await account.deleteUser();
      } catch (e) {
        debugPrint('Deleting the sign-in failed: $e');
        result = DeleteBackupResult.userLeft;
      }
      await signOut();
      return result;
    } finally {
      _accountBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Stops syncing. Nothing on this phone or in the cloud is removed.
  Future<void> signOut() async {
    _syncTimer?.cancel();
    _cloudConflict = null;
    _syncResult = SyncState.idle;
    await updateSettings((s) => s.copyWith(account: () => null, lastSynced: () => null));
    try {
      await account.signOut();
    } catch (e) {
      debugPrint('Sign-out failed: $e');
    }
  }

  void _syncSoon() {
    if (_inBackground || _settings.account == null || _cloudConflict != null) return;
    _syncTimer?.cancel();
    _syncTimer = Timer(syncDelay, sync);
  }

  /// Brings this phone and the cloud copy together. Never throws: a failed sync leaves
  /// this phone untouched and is tried again later.
  Future<void> sync() {
    if (_accountBusy) return Future.value();
    return _syncRunning ??= _sync().whenComplete(() {
      _syncRunning = null;
      if (!_disposed) notifyListeners();
    });
  }

  static Snapshot? _decoded(String? text) => text == null ? null : decodeSnapshot(text);

  /// Saved before anything is written, so that an upload cut short counts as well.
  Future<void> _rememberAccount(String email) async {
    if (_settings.lastAccount != email) await _putSettings(_settings.copyWith(lastAccount: email));
  }

  Future<void> _sync() async {
    final email = _settings.account;
    if (email == null || _cloudConflict != null) return;
    // Let the caller store the running future before listeners look at it.
    await Future<void>.value();
    notifyListeners();
    try {
      for (var tries = 1; ; tries++) {
        try {
          await _syncOnce(email);
          return;
        } on CloudChanged {
          // Another phone synced in between, so take its changes in as well.
          if (tries == 3) rethrow;
        }
      }
    } catch (e) {
      debugPrint('Sync failed: $e');
      _syncResult = e is CloudAccessEnded ? SyncState.ended : SyncState.failed;
    }
  }

  Future<void> _syncOnce(String email) async {
    final cloud = await account.store(email);
    final remote = _decoded(await cloud.read());
    if (_settings.account != email) return;
    if (remote != null && remote.treeId != _data.treeId && needsChoice(remote)) {
      _cloudConflict = remote;
      _syncResult = SyncState.idle;
      return;
    }
    await _rememberAccount(email);
    final String treeId = remote == null || remote.isEmpty ? _data.treeId : remote.treeId;
    if (remote != null) await _mergeIn(remote, treeId);
    final mine = _normalText(_data);
    if (remote == null || mine != _normalText(remote)) {
      await cloud.write(mine);
    }
    if (_settings.account != email) return;
    _syncResult = SyncState.idle;
    await _putSettings(_settings.copyWith(lastSynced: () => _clock().millisecondsSinceEpoch));
  }

  /// The same records always give the same text, whatever order they were saved in.
  static String _normalText(Snapshot s) =>
      encodeSnapshot(mergeSnapshots(s, Snapshot(treeId: s.treeId), treeId: s.treeId));

  Future<void> _mergeIn(Snapshot remote, String treeId) async {
    final before = _normalText(_data);
    // Read the database inside the queue, so ticks made during the download count.
    final merged = await _inOrder(() async {
      final m = mergeSnapshots(await store.load(), remote, treeId: treeId);
      if (_normalText(m) != before) await store.replaceAll(m);
      return m;
    });
    _data = mergeSnapshots(merged, _data, treeId: treeId);
    _rebuild();
    if (_normalText(_data) != before) _changed();
  }

  /// Settles [cloudConflict]. Both sides are copied to this phone first.
  Future<void> resolveCloud(KeepChoice choice) {
    if (_accountBusy) return Future.error(StateError('The account is changing'));
    final work = _resolve(choice);
    _resolving = work.then((_) {}, onError: (_) {});
    return work;
  }

  Future<void> _resolve(KeepChoice choice) async {
    final remote = _cloudConflict!;
    await _keepCopies(remote);
    await _rememberAccount(_settings.account!);
    switch (choice) {
      case KeepChoice.combine:
        await _replaceWith(mergeSnapshots(_data, remote, treeId: remote.treeId));
      case KeepChoice.backup:
        await _replaceWith(remote);
      case KeepChoice.phone:
        // A new id, so other devices that followed the old copy are asked as well.
        final cloud = await account.store(_settings.account!);
        final mine = Snapshot(
          treeId: newId(),
          habits: _data.habits,
          schedules: _data.schedules,
          completions: _data.completions,
        );
        await cloud.write(_normalText(mine));
        await _replaceWith(mine);
    }
    _cloudConflict = null;
    notifyListeners();
    await sync();
  }

  @override
  void dispose() {
    _disposed = true;
    _syncTimer?.cancel();
    _midnight?.cancel();
    super.dispose();
  }
}
