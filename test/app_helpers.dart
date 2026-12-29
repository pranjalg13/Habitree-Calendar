import 'dart:io';

import 'package:habitree/app/controller.dart';
import 'package:habitree/data/store.dart';
import 'package:habitree/services/cloud.dart';
import 'package:habitree/services/safety_copies.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A cloud held in memory. Several fake devices can share one.
class FakeCloud implements CloudStore {
  final files = <String>[];
  Object? failRead;
  Object? failWrite;
  int writes = 0;

  /// Runs after a read has started, to act out a change made meanwhile.
  Future<void> Function()? duringRead;

  @override
  Future<List<String>> read() async {
    if (failRead != null) throw failRead!;
    final copy = List.of(files);
    await duringRead?.call();
    return copy;
  }

  @override
  Future<void> write(String text) async {
    if (failWrite != null) throw failWrite!;
    writes++;
    files
      ..clear()
      ..add(text);
  }
}

class FakeAccount implements CloudAccount {
  FakeAccount(this.cloud, {this.available = true});
  final FakeCloud cloud;
  @override
  bool available;
  String? email = 'someone@example.com';
  Object? failSignIn;

  @override
  Future<String?> signIn() async {
    if (failSignIn != null) throw failSignIn!;
    return email;
  }

  @override
  Future<void> signOut() async {}
  @override
  Future<CloudStore> store() async => cloud;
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
