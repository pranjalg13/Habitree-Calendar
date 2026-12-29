import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Why the phone lets nothing be heard.
enum Quiet { silent, doNotDisturb, volume }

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

  /// Why nothing can be heard at the moment, or null if the phone is set for it.
  Future<Quiet?> quiet();
}

/// How the phone is set at this moment.
typedef PhoneState = ({bool silent, bool blocked, bool volumeOff});

/// The part that makes noise, apart from the rules about when to.
abstract interface class SoundOutput {
  Future<void> load(String name);

  /// Plays [name] once, at a [gain] from 0 to 1.
  Future<void> once(String name, double gain);
}

class PhoneSounds implements Sounds {
  /// [volume] gives the person's choice, from 0 to 1, each time something is played.
  PhoneSounds({required this._volume, SoundOutput? output, Future<PhoneState> Function()? phone})
    : _out = output ?? _Players(),
      _phone = phone ?? _askPhone;

  static const _channel = MethodChannel('habitree/sound');
  static const int _notes = 9;

  final double Function() _volume;
  final SoundOutput _out;
  final Future<PhoneState> Function() _phone;

  static Future<PhoneState> _askPhone() async {
    final m = await _channel.invokeMapMethod<String, bool>('state');
    return (
      silent: m?['silent'] ?? false,
      blocked: m?['blocked'] ?? false,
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
      final phone = await _phone();
      if (phone.silent || phone.blocked) return;
      // Ears hear loudness on a curve, so half on the slider is about a third of the gain.
      await _out.once(name, math.pow(_volume(), 1.5).toDouble());
    }),
  );

  @override
  Future<Quiet?> quiet() async {
    try {
      final phone = await _phone();
      return phone.silent
          ? Quiet.silent
          : phone.blocked
          ? Quiet.doNotDisturb
          : phone.volumeOff
          ? Quiet.volume
          : null;
    } catch (e) {
      debugPrint('Sound failed: $e');
      return null;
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
  Future<void> once(String name, double gain) async {
    final player = await _player(name);
    await player.stop();
    await player.setVolume(gain);
    await player.resume();
  }
}
