import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/data/settings.dart';
import 'package:habitree/domain/day.dart';
import 'package:habitree/domain/ledger.dart';
import 'package:habitree/domain/models.dart';
import 'package:habitree/domain/notification_plan.dart';
import 'package:habitree/l10n/app_localizations.dart';
import 'package:habitree/services/files.dart';
import 'package:habitree/services/notifications.dart';
import 'package:habitree/services/sounds.dart';
import 'package:habitree/ui/app.dart';
import 'package:material_ui/material_ui.dart';

import '../app_helpers.dart';

/// Without this, tests draw every letter as a box.
Future<void> loadFonts() async {
  for (final (family, files) in [
    ('Baloo2', ['Baloo2']),
    ('Mukta', ['Mukta-Regular', 'Mukta-Medium', 'Mukta-SemiBold', 'Mukta-Bold']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File('assets/fonts/$f.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

class FakeReminders implements Reminders {
  bool isAllowed = true;
  bool grants = true;
  int asked = 0;

  int forgotten = 0;

  @override
  void forget() => forgotten++;
  @override
  Future<bool> allowed() async => isAllowed;
  @override
  Future<bool> askPermission() async {
    asked++;
    return isAllowed = grants;
  }

  bool isOnTime = true;
  bool grantsOnTime = true;
  int askedOnTime = 0;
  @override
  Future<bool> onTime() async => isOnTime;
  @override
  Future<void> askOnTime() async {
    askedOnTime++;
    isOnTime = grantsOnTime;
  }

  @override
  Future<void> book(
    List<Notice> plan,
    ({String title, String body}) Function(Notice) words,
    L10n l,
  ) async {}
}

class FakeFiles implements Files {
  String? toPick;
  final shared = <String, String>{};

  @override
  Future<String?> pick() async => toPick;
  @override
  Future<void> share(String name, String text) async => shared[name] = text;

  /// Whether the person picks a place when asked for one.
  bool picksPlace = true;
  Object? failSave;
  final kept = <String, String>{};

  @override
  Future<bool> save(String name, String text) async {
    if (failSave != null) throw failSave!;
    if (picksPlace) kept[name] = text;
    return picksPlace;
  }
}

class FakeSounds implements Sounds {
  final heard = <String>[];
  Quiet? isQuiet;

  @override
  Future<Quiet?> quiet() async => isQuiet;

  @override
  void prepare(int habits) {}
  @override
  void tick(int count) => heard.add('tick $count');
  @override
  void untick(int count) => heard.add('untick $count');
  @override
  void grow({bool newStage = false}) => heard.add(newStage ? 'grow stage' : 'grow');
  @override
  void fall() => heard.add('fall');
  @override
  void rustle() => heard.add('rustle');
}

const sampleNames = ['Morning walk', 'Meditate', 'No sugar in tea', 'Gym', 'Read 10 pages'];
const sampleNamesHindi = ['सुबह की सैर', 'ध्यान', 'चाय में चीनी नहीं', 'जिम', '10 पन्ने पढ़ना'];

/// The person in the design: five habits since 6 July 2026, with [doneToday] of them
/// done on [today]. The missed days come from the same file as the rules test.
Snapshot sampleData({
  Day? today,
  int doneToday = 3,
  List<String> names = sampleNames,
  bool archived = true,
}) {
  final now = today ?? Day.ymd(2026, 12, 28);
  final start = Day.ymd(2026, 7, 6);
  const looks = [
    ('walk', 0xFFB4511B, 7 * 60),
    ('calm', 0xFF1F7484, 7 * 60 + 30),
    ('cup', 0xFFA93A5C, null),
    ('gym', 0xFF6A5A1C, 18 * 60 + 30),
    ('book', 0xFF5D51A6, 21 * 60 + 30),
  ];
  final habits = [
    for (final (i, (icon, color, reminder)) in looks.indexed)
      Habit(
        id: 'h$i',
        name: names[i],
        icon: icon,
        color: color,
        reminderMinutes: reminder,
        kind: i == 2 ? HabitKind.avoid : HabitKind.build,
        position: i,
        updatedAt: 1,
      ),
    if (archived)
      const Habit(id: 'old', name: 'Learn guitar', icon: 'music', position: 9, updatedAt: 1),
  ];
  final schedules = [
    for (var i = 0; i < 5; i++)
      ScheduleVersion(habitId: 'h$i', from: start, weekdays: i == 3 ? 21 : 63, updatedAt: 1),
    if (archived)
      ScheduleVersion(
        habitId: 'old',
        from: Day.ymd(2026, 9, 30),
        weekdays: 127,
        active: false,
        updatedAt: 1,
      ),
  ];
  final fixture =
      jsonDecode(File('test/domain/rules_fixture.json').readAsStringSync()) as Map<String, Object?>;
  final short = (fixture['incomplete']! as Map<String, Object?>).map(
    (k, v) => MapEntry(Day.of(DateTime.parse(k)), v! as int),
  );
  final plan = SchedulePlan(Snapshot(treeId: 't', habits: habits, schedules: schedules));
  return Snapshot(
    treeId: 'sample',
    habits: habits,
    schedules: schedules,
    completions: [
      for (var day = start; day <= now; day = day.next)
        for (final id in plan.scheduledOn(day).take(day == now ? doneToday : short[day] ?? 9))
          Completion(habitId: id, day: day, done: true, updatedAt: 1),
    ],
  );
}

class Phone {
  Phone(this.device, this.reminders, this.files);
  final Device device;
  final FakeReminders reminders;
  final FakeFiles files;
  final sounds = FakeSounds();
  final opened = <String>[];
  bool hasBrowser = true;
}

/// Starts the real app on a fake phone of the design's size.
Future<Phone> launch(
  WidgetTester tester, {
  Snapshot? data,
  Settings settings = const Settings(onboarded: true, language: AppLanguage.en),
  DateTime? now,
  Size size = const Size(390, 844),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Widget? home,
  FakeCloud? cloud,
  Stream<Object?>? widgetTaps,
  Future<void> Function(Device)? before,
  bool canAddWidget = true,
  double bottomInset = 0,
  bool moving = false,
}) async {
  tester.view
    ..devicePixelRatio = 2
    ..physicalSize = size * 2
    ..padding = FakeViewPadding(top: 48, bottom: bottomInset * 2);
  tester.platformDispatcher
    // First, because only the other two tell the app to look again.
    ..alwaysUse24HourFormatTestValue = true
    ..textScaleFactorTestValue = textScale
    ..platformBrightnessTestValue = brightness
    // The scene never comes to rest, and most tests wait until everything has.
    ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: !moving);
  final reminders = FakeReminders();
  final files = FakeFiles();
  final clock = now ?? DateTime(2026, 12, 28, 18);
  late Device device;
  await tester.runAsync(() async {
    device = await Device.start(clock, cloud: cloud);
    if (data != null) await device.store.replaceAll(data);
    await device.store.saveSettings(
      settings.lastOpened == null ? settings.copyWith(lastOpened: Day.of(clock).number) : settings,
    );
    await device.reopen();
    await before?.call(device);
  });
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(device.close);
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
  final phone = Phone(device, reminders, files);
  await tester.pumpWidget(
    HabitreeApp(
      app: device.app,
      reminders: reminders,
      files: files,
      sounds: phone.sounds,
      addWidget: () async => canAddWidget,
      openPage: (page) async {
        phone.opened.add('$page');
        return phone.hasBrowser;
      },
      home: home,
      widgetTaps: widgetTaps,
    ),
  );
  await settle(tester, moving: moving);
  return phone;
}

/// Lets real database and file work finish, then the animations.
///
/// Each round lets one step of real work finish, and a save takes many steps. How long a
/// step takes depends on the machine, so this goes on while the app shows that it is busy,
/// and until [until] holds.
///
/// With [moving], the scene on Today never stops, so nothing waits for it.
Future<void> settle(WidgetTester tester, {bool moving = false, bool Function()? until}) async {
  bool busy() =>
      find.byType(CircularProgressIndicator).evaluate().isNotEmpty || !(until?.call() ?? true);
  final time = Stopwatch()..start();
  for (var i = 0; i < 25 || (busy() && time.elapsed < const Duration(seconds: 15)); i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 3)));
    await tester.pump(const Duration(milliseconds: 16));
  }
  if (!moving) await tester.pumpAndSettle();
}

Future<void> tapOn(WidgetTester tester, Finder finder, {bool Function()? until}) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await settle(tester, until: until);
}
