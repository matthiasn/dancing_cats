import 'dart:math' as math;

import 'package:dancing_cats/features/scenery/layers/drone_show_layer.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_geography.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_timeline.dart';
import 'package:vector_math/vector_math.dart';

class WaterfrontDrone {
  const WaterfrontDrone(this.position, this.brightness, this.diameter);

  final Vector3 position;
  final double brightness;
  final double diameter;
}

/// Retargets the original show without changing its glyphs, identities or timing.
/// Source screen coordinates become a shallow curved sky formation; launches
/// follow the real deck and only travel sideways after clearing the pylon.
abstract final class WaterfrontDroneShow {
  static const int count = kDroneShowDroneCount;
  static const previewTime = 100.0;
  static const returnSeconds = 36.0;
  static const double duration = kDroneShowCycleSeconds + returnSeconds;
  static final List<DroneShowSample> _sourcePads = sampleDroneShow(0);
  static final Vector3 _heading =
      (WaterfrontGeography.bridge[1] - WaterfrontGeography.bridge[0])
          .normalized();
  static final launchPads = List<Vector3>.generate(count, (i) {
    const half = count ~/ 2;
    final local = i % half;
    final column = local % 20;
    final row = local ~/ 20;
    // Cable anchors stop 33 m from the pylon. Both pads stay beyond 45 m.
    final heading = Vector3(_heading.x, 0, _heading.z).normalized();
    final along = i < half ? -59 + 0.7 * column : 45 + 0.7 * column;
    return WaterfrontGeography.pylon +
        heading * along +
        Vector3(heading.z, 0, -heading.x) * ((row - 3) * 0.6) +
        Vector3(0, WaterfrontGeography.deckTop + 0.22, 0);
  });

  static double _ease(double t) => WaterfrontTimeline.ease(t.clamp(0.0, 1.0));

  static List<WaterfrontDrone> sample(
    double seconds, {
    bool reducedMotion = false,
  }) {
    final t = reducedMotion
        ? kDroneShowCycleSeconds * 0.9
        : (seconds.isFinite ? math.max(0, seconds) : 0.0) % duration;
    // A separate recovery leg avoids teleporting from sky text onto the deck.
    final sourceTime = math.min(t, kDroneShowCycleSeconds - 0.0001);
    final source = sampleDroneShow(sourceTime, reducedMotion: reducedMotion);
    return List.generate(count, (i) {
      final s = source[i];
      final pad = launchPads[i];
      final rise = math.max(
        0,
        (_sourcePads[i].position.dy - s.position.dy) * 240,
      );
      final u = i / (count - 1);
      final spread = (s.position.dx - 0.5) * 240;
      final sky = Vector3(
        -spread,
        pad.y + rise,
        -163 - spread * spread * 0.003,
      );
      // The additional dimension is coherent by drone identity: cylindrical
      // ascent, a thick beam, then a fan that settles into legible curved text.
      final timeline = droneShowTimelineAt(sourceTime);
      final volume = switch (timeline.phase) {
        DroneShowPhase.launch => 0.0,
        DroneShowPhase.beam => 7 * _ease(timeline.progress),
        DroneShowPhase.fan => 7 + 8 * math.sin(math.pi * timeline.progress),
        DroneShowPhase.formation => 7 * (1 - _ease(timeline.progress / 0.16)),
      };
      sky.z += volume * math.sin(u * math.pi * 10);
      final travel = _ease((rise - 31) / 9);
      final spiralFade = _ease(rise / 6) * (1 - travel);
      final angle = u * math.pi * 20 + rise * 0.48;
      final position = Vector3(
        pad.x + (sky.x - pad.x) * travel + 1.1 * spiralFade * math.cos(angle),
        sky.y,
        pad.z + (sky.z - pad.z) * travel + 1.1 * spiralFade * math.sin(angle),
      );
      var brightness = s.isLit ? s.opacity : 0.0;
      if (t >= kDroneShowCycleSeconds) {
        final recovery = (t - kDroneShowCycleSeconds) / returnSeconds;
        // First traverse above the rigging, then descend vertically to pads.
        final traverse = _ease(recovery / 0.52);
        position
          ..x += (pad.x - position.x) * traverse
          ..z += (pad.z - position.z) * traverse
          ..y += (pad.y - position.y) * _ease((recovery - 0.52) / 0.48);
        brightness *= 1 - _ease((recovery - 0.55) / 0.20);
      }
      return WaterfrontDrone(position, brightness, s.radius * 185);
    }, growable: false);
  }

  /// Ease out from the dance close-up once the beam begins to spread.
  static double framing(double seconds, {bool reducedMotion = false}) {
    if (reducedMotion) return 1;
    final t = math.max(0, seconds) % duration;
    return _ease((t - 48) / 14) * (1 - _ease((t - 162) / 18));
  }
}
