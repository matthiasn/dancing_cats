import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_geography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  test('stage faces a broad open-water corridor before the bridge', () {
    for (var z = -16.0; z >= -95; z -= 2) {
      for (final x in [-6.0, 0.0, 6.0]) {
        expect(
          WaterfrontGeography.isLand(Vector3(x, 0, z)),
          isFalse,
          reason: 'Water corridor at $x, $z',
        );
      }
    }
    for (final p in WaterfrontGeography.bridge) {
      if (p.x.abs() < 6) {
        expect(p.z, lessThan(-95));
      }
    }
    expect(WaterfrontGeography.isLand(Vector3(-25, 0, -21)), isFalse);
  });

  test('bridge crosses the creek and joins the avenues at ground level', () {
    final path = WaterfrontGeography.bridge;
    expect(path.first, WaterfrontGeography.ikoyiLanding);
    expect(path.last, WaterfrontGeography.lekkiLanding);
    expect(WaterfrontGeography.roads['alexander-avenue'], contains(path.first));
    expect(WaterfrontGeography.roads['admiralty-way'], contains(path.last));
    for (final end in [path.first, path.last]) {
      for (final dx in [-4.0, 4.0]) {
        for (final dz in [-4.0, 4.0]) {
          expect(WaterfrontGeography.isLand(end + Vector3(dx, 0, dz)), isTrue);
        }
      }
      expect(end.y, closeTo(WaterfrontGeography.roadTop, 1e-6));
    }
    expect(WaterfrontGeography.isLand(WaterfrontGeography.pylon), isFalse);
    expect(
      path.where((p) => !WaterfrontGeography.isLand(p)).length,
      greaterThan(50),
    );
    final startHeading = (path[1] - path[0]).normalized();
    final endHeading = (path.last - path[path.length - 2]).normalized();
    expect(startHeading.dot(endHeading), lessThan(0.8));
    for (var i = 1; i < path.length; i++) {
      final delta = path[i] - path[i - 1];
      final run = Vector2(delta.x, delta.z).length;
      expect(delta.y.abs() / run, lessThan(0.32));
      expect(
        path[i].y,
        inInclusiveRange(
          WaterfrontGeography.roadTop - 1e-6,
          WaterfrontGeography.deckTop + 1e-6,
        ),
      );
    }
  });

  test(
    'shore geometry preserves concave creek inlets without filling water',
    () {
      for (final polygon in WaterfrontGeography.banks.values) {
        final triangles = WaterfrontGeography.triangulate(polygon);
        expect(triangles.length, (polygon.length - 2) * 3);
        var polygonArea = 0.0;
        for (var i = 0; i < polygon.length; i++) {
          final a = polygon[i];
          final b = polygon[(i + 1) % polygon.length];
          polygonArea += a.x * b.z - b.x * a.z;
        }
        var meshArea = 0.0;
        for (var i = 0; i < triangles.length; i += 3) {
          final a = polygon[triangles[i]];
          final b = polygon[triangles[i + 1]];
          final c = polygon[triangles[i + 2]];
          final normalY = (b.z - a.z) * (c.x - a.x) - (b.x - a.x) * (c.z - a.z);
          expect(normalY, greaterThan(0));
          meshArea += normalY;
          expect(
            WaterfrontGeography.contains(polygon, (a + b + c) / 3),
            isTrue,
          );
        }
        expect(meshArea, closeTo(polygonArea.abs(), 0.01));
      }
      // Actual creek branches remain open around the Lekki peninsula.
      for (final point in [
        WaterfrontGeography.point(290, 360),
        WaterfrontGeography.point(490, 215),
        WaterfrontGeography.point(710, 300),
      ]) {
        expect(WaterfrontGeography.isLand(point), isFalse);
      }
      expect(WaterfrontGeography.isLand(Vector3.zero()), isTrue);
    },
  );

  test('approach roads remain on land and the venue leaves a clear street', () {
    for (final entry in WaterfrontGeography.roads.entries) {
      final path = entry.value;
      for (var i = 1; i < path.length; i++) {
        for (var step = 0; step <= 20; step++) {
          final p = path[i - 1] + (path[i] - path[i - 1]) * (step / 20);
          expect(
            WaterfrontGeography.isLand(p),
            isTrue,
            reason: '${entry.key}: $p',
          );
        }
      }
    }
    expect(WaterfrontGeography.distanceToRoad(Vector3.zero()), greaterThan(12));
  });
}
