import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/app/controller.dart';
import 'package:habitree/app/outside.dart';
import 'package:habitree/data/settings.dart';
import 'package:habitree/data/store.dart';
import 'package:habitree/domain/day.dart';
import 'package:habitree/domain/notification_plan.dart';
import 'package:habitree/domain/rules.dart';
import 'package:habitree/domain/widget_plan.dart';
import 'package:habitree/l10n/app_localizations.dart';
import 'package:habitree/services/home_widget.dart';
import 'package:habitree/services/notifications.dart';
import 'package:habitree/ui/theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../app_helpers.dart';
import '../ui/ui_helpers.dart' show sampleData;

class RecordingReminders implements Reminders {
  final booked = <List<({String title, String body})>>[];
  Completer<void>? gate;
  Object? fail;

  @override
  Future<void> book(
    List<Notice> plan,
    ({String title, String body}) Function(Notice) words,
    L10n l,
  ) async {
    if (fail != null) throw fail!;
    booked.add([for (final n in plan) words(n)]);
    await gate?.future;
  }

  @override
  void forget() {}
  @override
  Future<bool> allowed() async => true;
  @override
  Future<bool> askPermission() async => true;
  @override
  Future<bool> onTime() async => true;
  @override
  Future<void> askOnTime() async {}
}

class RecordingWidget implements HomeWidgetPort {
  final shown = <Map<String, Object?>>[];
  List<DateTime> refreshAt = [];

  @override
  Future<void> show(String text, int points, List<DateTime> refreshAt) async {
    shown.add(jsonDecode(text) as Map<String, Object?>);
    this.refreshAt = refreshAt;
  }

  Map<String, Object?> on(Day day) =>
      (shown.last['days']! as Map<String, Object?>)['$day']! as Map<String, Object?>;
}

void main() {
  final today = Day.ymd(2026, 12, 28);
  final en = lookupL10n(const Locale('en'));

  group('planWidget', () {
    test('today comes first and later days start unticked', () {
      final days = planWidget(sampleData(), today);
      expect(days.length, widgetDays);
      expect(days.first.day, today);
      expect((days.first.done, days.first.habits.length, days.first.points), (3, 5, 120));
      // Tuesday has no gym. Monday closed unfinished, so a leaf fell.
      expect((days[1].done, days[1].habits.length, days[1].points), (0, 4, 119));
    });

    test('a shield that arrives on 1 January is used before a leaf falls', () {
      final days = {for (final d in planWidget(sampleData(doneToday: 5), today)) d.day: d};
      // 28 Dec is complete at 121. 29, 30 and 31 Dec are missed without a shield.
      expect(days[Day.ymd(2027, 1, 1)]!.points, 118);
      expect(days[Day.ymd(2027, 1, 2)]!.points, 118);
      // Sunday 3 Jan is a rest day, so 2 Jan costs a leaf and 3 Jan does not.
      expect(days[Day.ymd(2027, 1, 3)]!.points, 117);
      expect(days[Day.ymd(2027, 1, 4)]!.points, 117);
      expect(days[Day.ymd(2027, 1, 3)]!.habits, isEmpty);
    });

    test('works with nothing recorded', () {
      final days = planWidget(sampleData(archived: false), Day.ymd(2020, 1, 1));
      expect(days.every((d) => d.points == 0 && d.stage == Stage.seed), isTrue);
    });
  });

  group('widgetText', () {
    test('holds no habit name unless allowed', () {
      final days = planWidget(sampleData(), today);
      final hidden = widgetText(days, en, showNames: false);
      expect(hidden, isNot(contains('Meditate')));
      expect(hidden, isNot(contains('habits":[')));
      expect(widgetText(days, en, showNames: true), contains('Meditate'));
    });

    test('says rest day when nothing is scheduled', () {
      final text = widgetText(planWidget(sampleData(), today), en, showNames: false);
      final sunday = (jsonDecode(text)['days'] as Map)['${Day.ymd(2027, 1, 3)}'] as Map;
      expect((sunday['line'], sunday['total']), ('Rest day', 0));
    });

    test('names with quotes, emoji and Hindi survive', () {
      final names = ['Say "hi"', 'पानी 💧', r'a\b', '</x>', 'e'];
      final text = widgetText(planWidget(sampleData(names: names), today), en, showNames: true);
      final day = (jsonDecode(text)['days'] as Map)['$today'] as Map;
      expect([for (final h in day['habits'] as List) (h as Map)['name']], names);
    });
  });

  group('WidgetTick', () {
    test('reads the address that the widget builds', () {
      final tick = WidgetTick.read(Uri.parse('habitree://tick?id=a%20b&day=20815&done=1'))!;
      expect((tick.habitId, tick.day, tick.done), ('a b', 20815, true));
    });

    test('ignores anything else', () {
      for (final bad in [
        null,
        Uri.parse('habitree://today'),
        Uri.parse('habitree://tick?id=a'),
        Uri.parse('habitree://tick?day=1&done=1'),
        Uri.parse('habitree://tick?id=a&day=x&done=1'),
      ]) {
        expect(WidgetTick.read(bad), isNull);
      }
    });
  });

  test('the widget picture is a PNG with something drawn at every stage', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final points in [0, 1, 14, 15, 365]) {
      final bytes = await treePicture(points, HbColors.dark, size: 120);
      expect(bytes.sublist(1, 4), 'PNG'.codeUnits);
      expect(bytes.length, greaterThan(500), reason: '$points leaves');
    }
  });

  group('Outside', () {
    late Device phone;
    late RecordingReminders reminders;
    late RecordingWidget widget;
    late Outside outside;
    setUp(() async {
      phone = await Device.start(DateTime(2026, 12, 28, 6));
      await phone.store.replaceAll(sampleData(doneToday: 0));
      await phone.store.saveSettings(const Settings(language: AppLanguage.en));
      await phone.reopen();
      reminders = RecordingReminders();
      widget = RecordingWidget();
      outside = Outside(app: phone.app, reminders: reminders, widget: widget);
    });
    tearDown(() => phone.close());

    test('keeps habit names out of both until each is allowed', () async {
      await outside.update();
      String all() => '${reminders.booked.last}';
      expect(all(), isNot(contains('Meditate')));
      expect(widget.on(today).containsKey('habits'), isFalse);
      await phone.app.updateSettings((s) => s.copyWith(namesInNotifications: true));
      await outside.update();
      expect(all(), contains('Meditate'));
      expect(widget.on(today).containsKey('habits'), isFalse);
      await phone.app.updateSettings(
        (s) => s.copyWith(namesInNotifications: false, namesOnWidget: true),
      );
      await outside.update();
      expect(all(), isNot(contains('Meditate')));
      expect(widget.on(today).containsKey('habits'), isTrue);
    });

    test('uses the chosen language', () async {
      await phone.app.updateSettings((s) => s.copyWith(language: AppLanguage.hi));
      await outside.update();
      expect(widget.on(today)['line'], lookupL10n(const Locale('hi')).widgetDone(0, 5));
    });

    test('asks for a redraw just after each midnight', () async {
      await outside.update();
      expect(widget.refreshAt.first, DateTime(2026, 12, 29, 0, 0, 5));
      expect(widget.refreshAt.length, widgetDays - 1);
    });

    test('a failing reminder does not stop the widget', () async {
      reminders.fail = StateError('no permission');
      await outside.update();
      expect(widget.shown.length, 1);
    });

    test('many changes at once become one later update with the newest data', () async {
      reminders.gate = Completer();
      final first = outside.update();
      await phone.tick('h0');
      unawaited(outside.update());
      unawaited(outside.update());
      await phone.tick('h1');
      unawaited(outside.update());
      reminders.gate!.complete();
      await first;
      expect(reminders.booked.length, 2);
      expect(widget.on(today)['done'], 2);
    });
  });

  group('A tick from the widget', () {
    late Device phone;
    setUp(() async {
      phone = await Device.start(DateTime(2026, 12, 28, 9));
      await phone.store.replaceAll(sampleData(doneToday: 0));
      await phone.store.saveSettings(
        Settings(
          onboarded: true,
          account: 'someone@example.com',
          lastOpened: Day.ymd(2026, 12, 9).number,
        ),
      );
    });
    tearDown(() => phone.close());

    Future<AppController> background() async {
      final store = await Store.open(databaseFactoryFfiNoIsolate, phone.path, shared: false);
      final app = AppController(
        store: store,
        copies: phone.app.copies,
        account: phone.account,
        clock: () => DateTime(2026, 12, 28, 9),
        syncDelay: Duration.zero,
      );
      await app.start(inBackground: true);
      return app;
    }

    test('is seen by the open app when it comes back', () async {
      await phone.reopen();
      final app = await background();
      await app.setDone('h1', done: true, shownDay: today);
      app.dispose();
      await app.store.close();
      expect(phone.app.ledger.todayRecord.done, isEmpty);
      await phone.app.resume();
      expect(phone.app.ledger.todayRecord.done, {'h1'});
      // The app's own connection still works.
      await phone.tick('h0');
      await phone.app.resume();
      expect(phone.app.ledger.todayRecord.done, {'h0', 'h1'});
    });

    test('done twice stays done, and an old day changes nothing', () async {
      final app = await background();
      await app.setDone('h1', done: true, shownDay: today);
      final before = app.exportText();
      await app.setDone('h1', done: true, shownDay: today);
      await app.setDone('h2', done: true, shownDay: today.previous);
      await app.setDone('unknown', done: true, shownDay: today);
      expect(app.exportText(), before);
      await app.setDone('h1', done: false, shownDay: today);
      expect(app.ledger.todayRecord.done, isEmpty);
      app.dispose();
      await app.store.close();
    });

    test('neither syncs nor uses up the welcome back greeting', () async {
      final app = await background();
      await app.setDone('h1', done: true, shownDay: today);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect((phone.account.cloud).writes, 0);
      app.dispose();
      await app.store.close();
      await phone.reopen();
      expect(phone.app.welcome, isNotNull);
    });
  });
}
