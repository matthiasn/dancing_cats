import 'dart:math' as math;

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_airliner.dart';
import 'package:vector_math/vector_math.dart';

export 'waterfront_choreography.dart';

/// Stage-scale units, Y up, audience on +Z. No dependency on the original 2D dancers.
abstract final class WaterfrontLayout {
  static const stageTop = 1.2;
  static const stageWidth = 28.0;
  static const stageDepth = 18.0;
  static const pylonHeight = 31.0;
  static const maxTowerHeight = 52.0;
  static const dancerXs = [-3.0, 0.0, 3.0];
}

class WaterfrontCameraPose {
  const WaterfrontCameraPose(this.eye, this.target, this.fov);

  final Vector3 eye;
  final Vector3 target;
  final double fov;
}

/// A one-shot aerial tour that settles on the performers after 42 seconds.
/// Quintic easing gives zero velocity and acceleration at shot boundaries.
/// Sampling by absolute time makes replay, capture and pause deterministic.
abstract final class WaterfrontTimeline {
  static const duration = 42.0;

  static final _shots = <(double, Vector3, Vector3, double)>[
    (0, Vector3(0, 5.6, 20), Vector3(0, 3, -22), 0.90),
    (5, Vector3(4, 5.2, 18), Vector3(0, 3, -18), 0.90),
    (12, Vector3(95, 90, -80), Vector3(10, 35, -170), 1.05),
    (20, Vector3(120, 210, -420), Vector3(40, 8, -130), 1.05),
    (27, Vector3(-170, 160, -200), Vector3(5, 8, -100), 1.05),
    (35, Vector3(-28, 21, 14), Vector3(0, 2.7, 0), 0.82),
    (42, Vector3(0, 4.2, 12), Vector3(0, 2.6, 0), 0.72),
  ];

  static double ease(double t) => t * t * t * (t * (t * 6 - 15) + 10);

  static WaterfrontCameraPose camera(double seconds) {
    final t = seconds.isFinite ? seconds.clamp(0.0, duration) : 0.0;
    for (var i = 1; i < _shots.length; i++) {
      final a = _shots[i - 1];
      final b = _shots[i];
      if (t <= b.$1) {
        final u = ease((t - a.$1) / (b.$1 - a.$1));
        final tour = WaterfrontCameraPose(
          a.$2 + (b.$2 - a.$2) * u,
          a.$3 + (b.$3 - a.$3) * u,
          a.$4 + (b.$4 - a.$4) * u,
        );
        return _cockpitPass(t, tour);
      }
    }
    throw StateError('Camera timeline has no terminal shot');
  }

  /// Follow the aircraft in its own moving frame, holding both pilots in view.
  /// The entry/exit envelope also eases velocity and acceleration to zero.
  static WaterfrontCameraPose _cockpitPass(
    double seconds,
    WaterfrontCameraPose tour,
  ) {
    if (seconds <= 12 || seconds >= 32) return tour;
    final sample = WaterfrontAirlinerFlight.sample(seconds);
    if (sample == null) return tour;
    final transform = WaterfrontAirlinerFlight.transform(sample);
    final approach = ease(((seconds - 15) / 5).clamp(0.0, 1.0));
    final departure = ease(((seconds - 25) / 5).clamp(0.0, 1.0));
    final wide = Vector3(36, 9, 22);
    final close = Vector3(18.8, 2.05, 0.15);
    final alongside = Vector3(23, 5, -9);
    final localEye = wide + (close - wide) * approach;
    final eye = transform.transformed3(
      localEye + (alongside - localEye) * departure,
    );
    final target = transform.transformed3(Vector3(13.7, 1.91, 0));
    final blend =
        ease(((seconds - 12) / 4).clamp(0.0, 1.0)) *
        (1 - ease(((seconds - 28) / 4).clamp(0.0, 1.0)));
    final fov = 0.72 + (0.42 - 0.72) * approach;
    return WaterfrontCameraPose(
      tour.eye + (eye - tour.eye) * blend,
      tour.target + (target - tour.target) * blend,
      tour.fov + (fov - tour.fov) * blend,
    );
  }

  /// Helicopter follows an orbit above the tallest tower, framed by the
  /// aerial camera across the city.
  static Vector3 aircraft(double seconds) {
    final phase = seconds * math.pi / 28;
    return Vector3(
      30 - 65 * math.sin(phase),
      64 + 5 * math.sin(phase * 2),
      -175 + 48 * math.cos(phase),
    );
  }

  static double aircraftYaw(double seconds) {
    final phase = seconds * math.pi / 28;
    return math.atan2(-65 * math.cos(phase), -48 * math.sin(phase));
  }
}

/// Playback state independent of widgets. Suspended frames never accumulate
/// hidden time, and reduced motion pins the complete scene to the hero shot.
class WaterfrontPlayback {
  double seconds = 0;
  bool paused = false;
  bool reducedMotion = false;
  bool active = true;
  Duration? _last;

  bool get running => active && !paused && !reducedMotion;
  double get sampleTime =>
      reducedMotion ? WaterfrontTimeline.duration : seconds;

  void tick(Duration elapsed) {
    final last = _last;
    _last = elapsed;
    if (running && last != null) {
      seconds += math.max(0, (elapsed - last).inMicroseconds / 1e6);
    }
  }

  void synchronize() => _last = null;

  void replay() {
    seconds = 0;
    paused = false;
    synchronize();
  }
}
