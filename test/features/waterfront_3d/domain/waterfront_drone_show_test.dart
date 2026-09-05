import 'dart:math' as math;

import 'package:dancing_cats/features/scenery/layers/drone_show_layer.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_drone_show.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_geography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  test('launch pads occupy the bridge outside the cable fan', () {
    final samples = WaterfrontDroneShow.sample(0);
    expect(samples, hasLength(kDroneShowDroneCount));
    for (final drone in samples) {
      expect(drone.brightness, 0);
      expect(
        drone.position.y,
        closeTo(WaterfrontGeography.deckTop + 0.22, 1e-5),
      );
      expect(WaterfrontGeography.distanceToRoad(drone.position), lessThan(2));
      expect(
        (drone.position - WaterfrontGeography.pylon).length,
        greaterThan(44),
      );
    }
  });

  test(
    'both source text formations retain glyph positions and readable order',
    () {
      for (final seconds in [100.0, 135.0]) {
        final source = sampleDroneShow(seconds);
        final world = WaterfrontDroneShow.sample(seconds);
        for (var i = 0; i < world.length; i++) {
          expect(
            world[i].position.x,
            closeTo((0.5 - source[i].position.dx) * 240, 1e-4),
          );
          expect(world[i].brightness, closeTo(source[i].opacity, 1e-9));
        }
      }
    },
  );

  test(
    'flight has depth, clears the pylon, and returns continuously to deck',
    () {
      final heading =
          (WaterfrontGeography.bridge[1] - WaterfrontGeography.bridge[0])
              .normalized();
      final across = Vector3(heading.z, 0, -heading.x);
      for (var t = 0.0; t <= WaterfrontDroneShow.duration; t += 0.5) {
        final samples = WaterfrontDroneShow.sample(t);
        for (final s in samples) {
          expect(
            s.position.y,
            greaterThanOrEqualTo(WaterfrontGeography.deckTop + 0.21),
          );
          final p = s.position - WaterfrontGeography.pylon;
          if (p.dot(heading).abs() < 35 && p.dot(across).abs() < 6) {
            expect(p.y, greaterThan(32), reason: 'Cable clearance at $t');
          }
        }
      }
      final fan = WaterfrontDroneShow.sample(70);
      final zs = fan.map((p) => p.position.z);
      expect(zs.reduce(math.max) - zs.reduce(math.min), greaterThan(15));
      for (final boundary in [31.68, 54.72, 83.52, 144.0, 180.0]) {
        final before = WaterfrontDroneShow.sample(boundary - 0.001);
        final after = WaterfrontDroneShow.sample(boundary + 0.001);
        for (var i = 0; i < before.length; i++) {
          expect(
            (before[i].position - after[i].position).length,
            lessThan(0.04),
            reason: 'Continuity at $boundary',
          );
        }
      }
    },
  );

  test('reduced motion freezes a lit formation and wide framing', () {
    final a = WaterfrontDroneShow.sample(0, reducedMotion: true);
    final b = WaterfrontDroneShow.sample(70, reducedMotion: true);
    for (var i = 0; i < a.length; i++) {
      expect(a[i].position, b[i].position);
      expect(a[i].brightness, b[i].brightness);
      expect(a[i].brightness, greaterThan(0));
    }
    expect(WaterfrontDroneShow.framing(0, reducedMotion: true), 1);
  });
}
