import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

/// Compressed plan of Five Cowry Creek, viewed southwest from its north bank.
/// Shoreline/road landmarks are hand simplified from the map cited in the
/// architecture note (OpenStreetMap contributors), not survey coordinates.
/// The invented venue sits on the opposing bank, leaving open water between
/// the performance and the bridge. The bridge and both road landings retain
/// their geographic relationship; only the viewpoint has moved.
abstract final class WaterfrontGeography {
  static const ground = 0.85;
  static const roadTop = 0.94;
  static const deckTop = 4.5;
  static const roadWidth = 6.2;

  static Vector3 point(double east, double south, [double y = ground]) {
    final e = east - 575;
    final s = south - 165;
    return Vector3(
      -0.6 * (0.35 * e + 0.94 * s),
      y,
      0.6 * (0.94 * e - 0.35 * s),
    );
  }

  static final banks = <String, List<Vector3>>{
    'ikoyi': _outline([
      (-10000, -10000),
      (280, -10000),
      (235, -150),
      (225, -20),
      (216, 60),
      (221, 104),
      (197, 139),
      (185, 186),
      (187, 234),
      (190, 279),
      (211, 313),
      (236, 317),
      (238, 370),
      (222, 410),
      (245, 500),
      (280, 700),
      (200, 10000),
      (-10000, 10000),
    ]),
    'lekki': _outline([
      (350, 10000),
      (345, 500),
      (347, 360),
      (348, 302),
      (367, 279),
      (410, 270),
      (445, 251),
      (478, 265),
      (518, 296),
      (565, 319),
      (610, 344),
      (644, 375),
      (703, 362),
      (1000, 325),
      (10000, 340),
      (10000, 10000),
    ]),
    'northeast-bank': _outline([
      (685, -10000),
      (10000, -10000),
      (10000, 100),
      (1000, 100),
      (800, 130),
      (732, 173),
      (670, 193),
      (618, 194),
      (576, 175),
      (538, 145),
      (523, 133),
      (530, 111),
      (551, 92),
      (605, 59),
      (662, 30),
      (672, 5),
      (685, -30),
    ]),
  };

  static List<Vector3> _outline(List<(double, double)> points) => [
    for (final p in points) point(p.$1, p.$2),
  ];

  static final Vector3 ikoyiLanding = point(142, 255, roadTop);
  static final Vector3 lekkiLanding = point(700, 388, roadTop);
  static final Vector3 pylon = point(330, 239.86, 0);

  /// Alexander Avenue and Admiralty Way continue through both junctions.
  /// Side streets form connected blocks; no road terminates over the creek.
  static final roads = <String, List<Vector3>>{
    'alexander-avenue': _road([
      (-70, -140),
      (25, 35),
      (130, 133),
      (142, 255),
      (157, 395),
      (167, 477),
      (100, 630),
      (20, 850),
    ]),
    'admiralty-way': _road([
      (380, 565),
      (420, 480),
      (574, 424),
      (700, 388),
      (890, 365),
      (1200, 365),
    ]),
    'wole-olateju-crescent': _road([
      (380, 565),
      (369, 420),
      (368, 330),
      (478, 318),
      (565, 350),
      (626, 393),
      (635, 407),
    ]),
    'lekki-street-west': _road([(373, 360), (493, 321), (574, 424)]),
    'lekki-street-east': _road([(377, 405), (525, 363), (562, 428)]),
    'ikoyi-west-1': _road([(142, 255), (45, 210), (-170, 205), (-340, 175)]),
    'ikoyi-west-2': _road([(157, 395), (20, 356), (-150, 370), (-340, 360)]),
    'ikoyi-west-3': _road([(80, 85), (-110, 45), (-330, 65)]),
    'ikoyi-cross-street': _road([
      (-100, -100),
      (-110, 45),
      (-170, 205),
      (-150, 370),
      (-100, 540),
    ]),
    'second-avenue': _road([
      (560, 132),
      (655, 92),
      (735, 17),
      (760, -160),
      (790, -400),
    ]),
  };

  static List<Vector3> _road(List<(double, double)> points) => [
    for (final p in points) point(p.$1, p.$2, roadTop),
  ];

  /// Straight cable span followed by the sweeping approach visible in the
  /// aerial reference. Dense samples also make the bank ramps continuous.
  static final List<Vector3> bridge = _bridge();
  static List<Vector3> _bridge() {
    final a = ikoyiLanding;
    final b = point(440, 231);
    final c = point(545, 225);
    final d = point(666, 313);
    final e = lekkiLanding;
    final points = <Vector3>[];
    for (var i = 0; i <= 32; i++) {
      points.add(a + (b - a) * (i / 32));
    }
    for (var i = 1; i <= 40; i++) {
      final t = i / 40;
      final s = 1 - t;
      points.add(
        b * (s * s * s) +
            c * (3 * s * s * t) +
            d * (3 * s * t * t) +
            e * (t * t * t),
      );
    }
    final distances = <double>[0];
    for (var i = 1; i < points.length; i++) {
      final delta = points[i] - points[i - 1];
      distances.add(
        distances.last + math.sqrt(delta.x * delta.x + delta.z * delta.z),
      );
    }
    for (var i = 0; i < points.length; i++) {
      final ramp = (math.min(distances[i], distances.last - distances[i]) / 32)
          .clamp(0.0, 1.0);
      final blend = ramp * ramp * (3 - 2 * ramp);
      points[i].y = roadTop + (deckTop - roadTop) * blend;
    }
    return points;
  }

  static bool contains(List<Vector3> polygon, Vector3 p) {
    var inside = false;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final a = polygon[i];
      final b = polygon[j];
      if ((a.z > p.z) != (b.z > p.z) &&
          p.x < (b.x - a.x) * (p.z - a.z) / (b.z - a.z) + a.x) {
        inside = !inside;
      }
    }
    return inside;
  }

  static bool isLand(Vector3 p) =>
      banks.values.any((bank) => contains(bank, p));

  static double distanceToRoad(Vector3 p) {
    var nearest = double.infinity;
    for (final path in [...roads.values, bridge]) {
      for (var i = 1; i < path.length; i++) {
        final a = Vector2(path[i - 1].x, path[i - 1].z);
        final b = Vector2(path[i].x, path[i].z);
        final q = Vector2(p.x, p.z);
        final delta = b - a;
        final t = ((q - a).dot(delta) / delta.length2).clamp(0.0, 1.0);
        nearest = math.min(nearest, (q - a - delta * t).length);
      }
    }
    return nearest;
  }

  /// Ear clipping preserves concave inlets. Triangles face +Y in XZ space.
  static List<int> triangulate(List<Vector3> polygon) {
    double cross(Vector3 a, Vector3 b, Vector3 c) =>
        (b.x - a.x) * (c.z - a.z) - (b.z - a.z) * (c.x - a.x);
    var area = 0.0;
    for (var i = 0; i < polygon.length; i++) {
      final a = polygon[i];
      final b = polygon[(i + 1) % polygon.length];
      area += a.x * b.z - b.x * a.z;
    }
    final remaining = List.generate(polygon.length, (i) => i);
    if (area > 0) {
      final reverse = remaining.reversed.toList();
      remaining.setAll(0, reverse);
    }
    final triangles = <int>[];
    while (remaining.length > 3) {
      var clipped = false;
      for (var i = 0; i < remaining.length; i++) {
        final a = remaining[(i + remaining.length - 1) % remaining.length];
        final b = remaining[i];
        final c = remaining[(i + 1) % remaining.length];
        if (cross(polygon[a], polygon[b], polygon[c]) >= -1e-8) continue;
        if (remaining.any(
          (j) =>
              j != a &&
              j != b &&
              j != c &&
              cross(polygon[a], polygon[b], polygon[j]) <= 0 &&
              cross(polygon[b], polygon[c], polygon[j]) <= 0 &&
              cross(polygon[c], polygon[a], polygon[j]) <= 0,
        )) {
          continue;
        }
        triangles.addAll([a, b, c]);
        remaining.removeAt(i);
        clipped = true;
        break;
      }
      if (!clipped) throw StateError('Invalid waterfront polygon');
    }
    return triangles..addAll(remaining);
  }
}
