import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What plays on and on while the tree is on screen.
enum Background { birds, crickets }

/// Why the phone lets nothing be heard.
enum Quiet { silent, volume }

/// The sounds of the tree page. None of them may ever get in the way of the app, so
/// nothing here throws.
abstract interface class Sounds {
  /// Loads what is likely to be heard soon, so that the first tick is not late.
  void prepare(int habits);

  /// [count] habits are done now. Each one plays a higher note than the one before.
  void tick(int count);

  /// [count] habits are still done after one was unticked.
  void untick(int count);

  /// Today's leaf opens. [newStage] is when the tree also reaches its next stage.
  void grow({bool newStage = false});
  void fall();
  void rustle();

  /// Changes what plays in the background, or stops it with null.
  Future<void> background(Background? sound);

  /// Why nothing can be heard at the moment, or null if the phone is set for it.
  Future<Quiet?> quiet();
}

/// How the phone is set at this moment.
typedef PhoneState = ({bool silent, bool music, bool volumeOff});

/// The part that makes noise, apart from the rules about when to.
abstract interface class SoundOutput {
  Future<void> load(String name);
  Future<void> once(String name);

  /// Starts [name] over and over, without any volume yet.
  Future<void> loop(String name);
  Future<void> loopVolume(double volume);
  Future<void> stopLoop();
}

class PhoneSounds implements Sounds {
  PhoneSounds({SoundOutput? output, Future<PhoneState> Function()? phone})
    : _out = output ?? _Players(),
      _phone = phone ?? _askPhone {
    // Android says when the ringer is switched to silent or back.
    _channel.setMethodCallHandler((_) => _follow());
  }

  static const _channel = MethodChannel('habitree/sound');
  static const int _notes = 9;

  /// How long the app's own sounds may ring on. Android counts them as music too.
  static const _ringsFor = Duration(seconds: 5);

  final SoundOutput _out;
  final Future<PhoneState> Function() _phone;
  final _sinceOwn = Stopwatch();
  Background? _want;
  Background? _playing;
  Future<void>? _following;
  bool _again = false;

  static Future<PhoneState> _askPhone() async {
    final m = await _channel.invokeMapMethod<String, bool>('state');
    return (
      silent: m?['silent'] ?? false,
      music: m?['music'] ?? false,
      volumeOff: m?['volumeOff'] ?? false,
    );
  }

  static String _note(String kind, int i) => '${kind}_${i.clamp(0, _notes - 1)}';

  @override
  void prepare(int habits) => unawaited(
    _safely(() async {
      for (var i = 0; i < habits && i < _notes; i++) {
        await _out.load(_note('tick', i));
      }
      await _out.load('grow');
      await _out.load('rustle');
    }),
  );

  @override
  void tick(int count) => _once(_note('tick', count - 1));
  @override
  void untick(int count) => _once(_note('untick', count));
  @override
  void grow({bool newStage = false}) => _once(newStage ? 'grow_stage' : 'grow');
  @override
  void fall() => _once('fall');
  @override
  void rustle() => _once('rustle');

  void _once(String name) => unawaited(
    _safely(() async {
      if ((await _phone()).silent) return;
      _sinceOwn
        ..reset()
        ..start();
      await _out.once(name);
    }),
  );

  @override
  Future<Quiet?> quiet() async {
    try {
      final phone = await _phone();
      return phone.silent
          ? Quiet.silent
          : phone.volumeOff
          ? Quiet.volume
          : null;
    } catch (e) {
      debugPrint('Sound failed: $e');
      return null;
    }
  }

  @override
  Future<void> background(Background? sound) {
    _want = sound;
    return _follow();
  }

  /// Brings what plays in line with what is wanted. One run at a time: a call that comes
  /// during a run makes it look once more.
  Future<void> _follow() {
    _again = true;
    return _following ??= _safely(() async {
      while (_again) {
        _again = false;
        await _change();
      }
    }).whenComplete(() => _following = null);
  }

  Future<void> _change() async {
    var target = _want;
    if (target != null) {
      final phone = await _phone();
      final own = _playing != null || (_sinceOwn.isRunning && _sinceOwn.elapsed < _ringsFor);
      // Birds would only disturb someone who is already listening to something.
      if (phone.silent || (phone.music && !own)) target = null;
    }
    if (target == _playing) return;
    if (_playing != null) {
      for (var v = .8; v > 0 && _want != _playing; v -= .2) {
        await _out.loopVolume(v);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      _playing = null;
      _sinceOwn
        ..reset()
        ..start();
      await _out.stopLoop();
    }
    if (target == null || target != _want) return;
    _playing = target;
    try {
      await _out.loop(target.name);
    } catch (_) {
      _playing = null;
      rethrow;
    }
    for (var v = .05; v < 1.01 && _want == target; v += .05) {
      await _out.loopVolume(v);
      await Future<void>.delayed(const Duration(milliseconds: 70));
    }
  }

  static Future<void> _safely(Future<void> Function() work) async {
    try {
      await work();
    } catch (e) {
      debugPrint('Sound failed: $e');
    }
  }
}

class _Players implements SoundOutput {
  final _players = <String, Future<AudioPlayer>>{};
  AudioPlayer? _loop;

  /// Plays along with other apps instead of pausing them.
  static final _context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  /// Without a position updater, which would ask Android for the position on every frame.
  static AudioPlayer _newPlayer() => AudioPlayer()..positionUpdater = null;

  Future<AudioPlayer> _player(String name) => _players.putIfAbsent(name, () async {
    final player = _newPlayer();
    try {
      await player.setAudioContext(_context);
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource('sounds/$name.ogg'));
    } catch (_) {
      _players.remove(name)?.ignore();
      await player.dispose();
      rethrow;
    }
    return player;
  });

  @override
  Future<void> load(String name) => _player(name);

  @override
  Future<void> once(String name) async {
    final player = await _player(name);
    await player.stop();
    await player.resume();
  }

  @override
  Future<void> loop(String name) async {
    final player = _loop ??= _newPlayer();
    await player.setAudioContext(_context);
    await player.setReleaseMode(ReleaseMode.loop);
    await player.setVolume(0);
    await player.setSource(AssetSource('sounds/$name.ogg'));
    await player.resume();
  }

  @override
  Future<void> loopVolume(double volume) async => _loop?.setVolume(volume.clamp(0, 1));

  @override
  Future<void> stopLoop() async => _loop?.stop();
}
