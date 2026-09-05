import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:media_kit/media_kit.dart';

/// Optional local soundtrack. The media position owns the scene clock; an
/// interpolated presentation clock avoids stepping between backend updates.
class WaterfrontAudio {
  WaterfrontAudio._(this.player) {
    _positionSubscription = player.stream.position.listen((position) {
      _position = position.inMicroseconds / 1e6;
      _sincePosition
        ..reset()
        ..start();
    });
  }

  static Future<WaterfrontAudio?> open() async {
    const configured = String.fromEnvironment(
      'DANCE_AUDIO',
      defaultValue: '~/Downloads/Omah_Lay-Moving.mp3',
    );
    var path = Platform.environment['DANCE_AUDIO'] ?? configured;
    if (path.startsWith('~/')) {
      path = '${Platform.environment['HOME']}/${path.substring(2)}';
    }
    if (!File(path).existsSync()) return null;
    final audio = WaterfrontAudio._(Player());
    try {
      await audio.player.open(Media(path), play: false);
      return audio;
    } on Object {
      await audio.dispose();
      rethrow;
    }
  }

  final Player player;
  late final StreamSubscription<Duration> _positionSubscription;
  final Stopwatch _sincePosition = Stopwatch();
  double _position = 0;
  bool muted = false;

  double get seconds {
    final extrapolation = player.state.playing && !player.state.buffering
        ? math.min(0.15, _sincePosition.elapsedMicroseconds / 1e6)
        : 0.0;
    final duration = player.state.duration.inMicroseconds / 1e6;
    final position = _position + extrapolation;
    return duration > 0 ? position.clamp(0.0, duration) : position;
  }

  Future<void> play() => player.play();

  Future<void> pause() => player.pause();

  Future<void> seek(double seconds) async {
    await player.seek(Duration(microseconds: (seconds * 1e6).round()));
    _position = seconds;
    _sincePosition
      ..reset()
      ..start();
  }

  Future<void> toggleMute() async {
    muted = !muted;
    await player.setVolume(muted ? 0 : 100);
  }

  Future<void> dispose() async {
    await _positionSubscription.cancel();
    await player.dispose();
  }
}
