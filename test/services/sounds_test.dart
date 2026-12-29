import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/services/sounds.dart';

class FakeOutput implements SoundOutput {
  final played = <String>[];
  final log = <String>[];
  double? gain;
  Object? fails;

  @override
  Future<void> load(String name) async => log.add('load $name');
  @override
  Future<void> once(String name, double g) async {
    if (fails != null) throw fails!;
    played.add(name);
    gain = g;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeOutput out;
  late PhoneSounds sounds;
  var phone = (silent: false, blocked: false, volumeOff: false);

  var volume = .5;

  setUp(() {
    volume = .5;
    phone = (silent: false, blocked: false, volumeOff: false);
    out = FakeOutput();
    sounds = PhoneSounds(volume: () => volume, output: out, phone: () async => phone);
  });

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
    phone = (silent: true, blocked: false, volumeOff: false);
    sounds
      ..tick(1)
      ..grow();
    await t.pump();
    expect(out.played, isEmpty);
  });

  test('it can say why nothing is heard', () async {
    expect(await sounds.quiet(), isNull);
    phone = (silent: false, blocked: false, volumeOff: true);
    expect(await sounds.quiet(), Quiet.volume);
    phone = (silent: true, blocked: false, volumeOff: true);
    expect(await sounds.quiet(), Quiet.silent);
    phone = (silent: false, blocked: true, volumeOff: false);
    expect(await sounds.quiet(), Quiet.doNotDisturb);
    sounds.rustle();
    await pumpEventQueue();
    expect(out.played, isEmpty);
  });

  testWidgets('sounds are softer than full by default, and follow the slider', (t) async {
    sounds.tick(1);
    await t.pump();
    expect(out.gain, closeTo(.35, .01));
    volume = 1;
    sounds.tick(1);
    await t.pump();
    expect(out.gain, 1);
    volume = .1;
    sounds.tick(1);
    await t.pump();
    expect(out.gain, inExclusiveRange(0, .05));
  });

  testWidgets('a broken sound harms nothing, and the next one is tried', (t) async {
    out.fails = StateError('no player');
    sounds.tick(1);
    await t.pump();
    out.fails = null;
    sounds.tick(2);
    await t.pump();
    expect(out.played, ['tick_1']);
  });

  test('every sound the app asks for is in the app', () async {
    final names = [
      for (var i = 0; i < 9; i++) ...['tick_$i', 'untick_$i'],
      'grow',
      'grow_stage',
      'fall',
      'rustle',
    ];
    for (final name in names) {
      final data = await rootBundle.load('assets/sounds/$name.ogg');
      expect(data.lengthInBytes, greaterThan(1000), reason: name);
    }
  });
}
