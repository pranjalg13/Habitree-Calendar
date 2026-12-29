import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/services/sounds.dart';

class FakeOutput implements SoundOutput {
  final played = <String>[];
  final log = <String>[];
  String? looping;
  double volume = 0;
  bool overlapped = false;
  Object? fails;

  @override
  Future<void> load(String name) async => log.add('load $name');
  @override
  Future<void> once(String name) async {
    if (fails != null) throw fails!;
    played.add(name);
  }

  @override
  Future<void> loop(String name) async {
    if (fails != null) throw fails!;
    if (looping != null) overlapped = true;
    looping = name;
    volume = 0;
  }

  @override
  Future<void> loopVolume(double v) async => volume = v;
  @override
  Future<void> stopLoop() async => looping = null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeOutput out;
  late PhoneSounds sounds;
  var phone = (silent: false, music: false, volumeOff: false);

  setUp(() {
    phone = (silent: false, music: false, volumeOff: false);
    out = FakeOutput();
    sounds = PhoneSounds(output: out, phone: () async => phone);
  });

  tearDown(() => expect(out.overlapped, isFalse, reason: 'two backgrounds at once'));

  /// What Android sends when the ringer is switched.
  Future<void> ringerChanged(WidgetTester t) async {
    unawaited(
      t.binding.defaultBinaryMessenger.handlePlatformMessage(
        'habitree/sound',
        const StandardMethodCodec().encodeMethodCall(const MethodCall('changed')),
        (_) {},
      ),
    );
    await t.pump(const Duration(seconds: 3));
  }

  testWidgets('ticks climb, and stay on the last note after nine', (t) async {
    [1, 2, 9, 10, 40].forEach(sounds.tick);
    await t.pump();
    expect(out.played, ['tick_0', 'tick_1', 'tick_8', 'tick_8', 'tick_8']);
  });

  testWidgets('unticking gives the lower twin of the note that was ticked', (t) async {
    [0, 1, 30].forEach(sounds.untick);
    await t.pump();
    expect(out.played, ['untick_0', 'untick_1', 'untick_8']);
  });

  testWidgets('a new stage sounds larger', (t) async {
    sounds
      ..grow()
      ..grow(newStage: true)
      ..fall()
      ..rustle();
    await t.pump();
    expect(out.played, ['grow', 'grow_stage', 'fall', 'rustle']);
  });

  testWidgets('a phone on silent hears nothing', (t) async {
    phone = (silent: true, music: false, volumeOff: false);
    sounds
      ..tick(1)
      ..grow();
    await sounds.background(Background.birds);
    expect(out.played, isEmpty);
    expect(out.looping, isNull);
  });

  test('it can say why nothing is heard', () async {
    expect(await sounds.quiet(), isNull);
    phone = (silent: false, music: false, volumeOff: true);
    expect(await sounds.quiet(), Quiet.volume);
    phone = (silent: true, music: false, volumeOff: true);
    expect(await sounds.quiet(), Quiet.silent);
  });

  testWidgets('birds fade in, and follow the ringer', (t) async {
    unawaited(sounds.background(Background.birds));
    await t.pump(const Duration(milliseconds: 100));
    expect(out.volume, lessThan(.3));
    await t.pump(const Duration(seconds: 3));
    expect(out.looping, 'birds');
    expect(out.volume, closeTo(1, .01));
    phone = (silent: true, music: false, volumeOff: false);
    await ringerChanged(t);
    expect(out.looping, isNull);
    phone = (silent: false, music: false, volumeOff: false);
    await ringerChanged(t);
    expect(out.looping, 'birds');
  });

  testWidgets('no birds over music, but ticks still sound', (t) async {
    phone = (silent: false, music: true, volumeOff: false);
    await sounds.background(Background.birds);
    expect(out.looping, isNull);
    sounds.tick(1);
    await t.pump();
    expect(out.played, ['tick_0']);
  });

  testWidgets('its own ringing note is not mistaken for music', (t) async {
    sounds.tick(1);
    await t.pump();
    phone = (silent: false, music: true, volumeOff: false);
    unawaited(sounds.background(Background.birds));
    await t.pump(const Duration(seconds: 3));
    expect(out.looping, 'birds');
  });

  testWidgets('a change of theme swaps birds for crickets', (t) async {
    unawaited(sounds.background(Background.birds));
    await t.pump(const Duration(seconds: 3));
    unawaited(sounds.background(Background.crickets));
    await t.pump(const Duration(seconds: 3));
    expect(out.looping, 'crickets');
    expect(out.volume, closeTo(1, .01));
  });

  testWidgets('leaving at once, or in a hurry, leaves nothing playing', (t) async {
    for (var i = 0; i < 5; i++) {
      unawaited(sounds.background(Background.birds));
      await t.pump(Duration(milliseconds: 40 * i));
      unawaited(sounds.background(null));
      await t.pump(Duration(milliseconds: 25 * i));
    }
    await t.pump(const Duration(seconds: 3));
    expect(out.looping, isNull);
    unawaited(sounds.background(Background.birds));
    await t.pump(const Duration(seconds: 3));
    expect(out.looping, 'birds');
    expect(out.volume, closeTo(1, .01));
  });

  testWidgets('a broken sound harms nothing, and the next one is tried', (t) async {
    out.fails = StateError('no player');
    sounds.tick(1);
    await sounds.background(Background.birds);
    out.fails = null;
    sounds.tick(2);
    unawaited(sounds.background(Background.birds));
    await t.pump(const Duration(seconds: 3));
    expect(out.played, ['tick_1']);
    expect(out.looping, 'birds');
  });

  test('every sound the app asks for is in the app', () async {
    final names = [
      for (var i = 0; i < 9; i++) ...['tick_$i', 'untick_$i'],
      'grow',
      'grow_stage',
      'fall',
      'rustle',
      for (final b in Background.values) b.name,
    ];
    for (final name in names) {
      final data = await rootBundle.load('assets/sounds/$name.ogg');
      expect(data.lengthInBytes, greaterThan(1000), reason: name);
    }
  });
}
