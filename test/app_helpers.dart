import 'dart:io';

import 'package:habitree/app/controller.dart';
import 'package:habitree/data/store.dart';
import 'package:habitree/services/cloud.dart';
import 'package:habitree/services/safety_copies.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A cloud held in memory. Several fake devices can share one.
class FakeCloud implements CloudStore {
  String? backup;
  Object? failRead;
  Object? failWrite;
  Object? failDelete;
  int writes = 0;

  /// Whether someone else wrote since the last read.
  bool _changed = false;

  /// Runs after a read has started, to act out a change made meanwhile.
  Future<void> Function()? duringRead;

  @override
  Future<String?> read() async {
    if (failRead != null) throw failRead!;
    final copy = backup;
    await duringRead?.call();
    _changed = backup != copy;
    return copy;
  }

  @override
  Future<void> write(String text) async {
    if (failWrite != null) throw failWrite!;
    if (_changed) {
      _changed = false;
      throw const CloudChanged();
    }
    writes++;
    backup = text;
  }

  @override
  Future<void> delete() async {
    if (failDelete != null) throw failDelete!;
    backup = null;
  }
}

class FakeAccount implements CloudAccount {
  FakeAccount(this.cloud, {this.isAvailable = true});
  final FakeCloud cloud;
  bool isAvailable;
  @override
  Future<bool> get available async => isAvailable;
  String? email = 'someone@example.com';
  Object? failSignIn;
  Object? failDeleteUser;

  /// Whether the person picks the account again when asked.
  bool confirmed = true;

  /// Clouds of further accounts, by email. Any other account has [cloud].
  final others = <String, FakeCloud>{};

  /// The account that Google gives access to, whatever the app believes.
  String? current;
  final log = <String>[];

  /// Runs while the sign-in sheet is open.
  Future<void> Function()? duringSignIn;

  @override
  Future<String?> signIn() async {
    log.add('sign in');
    await duringSignIn?.call();
    if (failSignIn != null) throw failSignIn!;
    // Closing the sheet leaves whoever was signed in before.
    return email == null ? null : current = email;
  }

  @override
  Future<void> signOut() async {
    log.add('sign out');
    current = null;
  }

  @override
  Future<bool> confirm() async => confirmed;

  @override
  Future<void> deleteUser() async {
    log.add('delete user');
    if (failDeleteUser != null) throw failDeleteUser!;
  }

  @override
  Future<CloudStore> store(String email) async {
    if (current != email) throw const CloudAccessEnded();
    return others[email] ?? cloud;
  }
}

/// One phone: its own database and clock.
class Device {
  Device._(this.store, this.app, this.path, this.folder, this._now, this.account);

  static Future<Device> start(DateTime now, {FakeCloud? cloud, String? path}) async {
    sqfliteFfiInit();
    final folder = await Directory.systemTemp.createTemp('habitree');
    final file = path ?? '${folder.path}/habitree.db';
    final store = await Store.open(databaseFactoryFfiNoIsolate, file);
    final account = FakeAccount(cloud ?? FakeCloud());
    late final Device device;
    final app = AppController(
      store: store,
      copies: SafetyCopies(Directory('${folder.path}/copies')),
      account: account,
      clock: () => device._now,
      syncDelay: Duration.zero,
    );
    device = Device._(store, app, file, folder, now, account);
    await app.start();
    return device;
  }

  final Store store;
  AppController app;
  final String path;
  final Directory folder;
  final FakeAccount account;
  DateTime _now;

  set now(DateTime value) => _now = value;

  /// Starts the app again from what is saved, as after a restart of the phone.
  Future<void> reopen() async {
    app.dispose();
    app = AppController(
      store: store,
      copies: app.copies,
      account: account,
      clock: () => _now,
      syncDelay: Duration.zero,
    );
    await app.start();
  }

  Future<void> goTo(DateTime time) async {
    _now = time;
    await app.resume();
  }

  Future<void> tick(String id) => app.toggle(id, shownDay: app.today);

  Future<void> tickAll() async {
    for (final id in app.ledger.todayRecord.scheduled) {
      if (!app.ledger.todayRecord.done.contains(id)) await tick(id);
    }
  }

  Future<void> close() async {
    app.dispose();
    await store.close();
    await folder.delete(recursive: true);
  }
}
