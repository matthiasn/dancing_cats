import 'dart:math' as math;

import 'package:dancing_cats/features/scenery/layers/distant_jet_layer.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_drone_show.dart';
import 'package:vector_math/vector_math.dart';

/// The original opening-minute pass, retargeted into world coordinates.
/// Nose is +X, wings span Z. World +X reads right-to-left from the stage.
abstract final class WaterfrontAirlinerFlight {
  static const double cycle = WaterfrontDroneShow.duration;

  static DistantJetSample? sample(double seconds) => sampleDistantJet(
    seconds.isFinite ? math.max(0, seconds) : 0,
    cycleSeconds: cycle,
  );

  static double _progress(DistantJetSample sample) =>
      ((0.98 - sample.position.dx) / 1.1).clamp(0.0, 1.0);

  static Vector3 position(DistantJetSample sample) {
    final z = -340 - 280 * _progress(sample);
    return Vector3(
      (0.5 - sample.position.dx) * 2 * (18 - z),
      100 + (0.25 - sample.position.dy) * 120,
      z,
    );
  }

  static Matrix4 transform(DistantJetSample sample) =>
      Matrix4.translation(position(sample))
        // Tangent of the receding path: the nose follows the world-space turn.
        ..rotateY(math.atan2(280, 518.8 + 1232 * _progress(sample)))
        ..rotateZ(sample.headingRadians);
}
