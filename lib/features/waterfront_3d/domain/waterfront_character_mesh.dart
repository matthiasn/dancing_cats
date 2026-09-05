import 'dart:math' as math;
import 'dart:typed_data';

import 'package:vector_math/vector_math.dart';

/// Shared, smooth surfaces sculpted once in bind space. The suit is one
/// connected surface across shoulders, elbows, pelvis and knees. Skin weights
/// bend that surface; no independent oval pieces separate during a pose.
class WaterfrontCharacterMesh {
  WaterfrontCharacterMesh(this.positions, this.normals, this.indices);

  /// Marching tetrahedra with shared edge vertices and smooth SDF normals.
  /// Unlike intersecting primitives, this produces a single sewn surface.
  factory WaterfrontCharacterMesh._surface(
    double Function(Vector3) distance,
    Vector3 min,
    Vector3 max,
    double step,
  ) {
    final nx = ((max.x - min.x) / step).ceil() + 1;
    final ny = ((max.y - min.y) / step).ceil() + 1;
    final nz = ((max.z - min.z) / step).ceil() + 1;
    final values = Float32List(nx * ny * nz);
    int id(int x, int y, int z) => (z * ny + y) * nx + x;
    Vector3 position(int index) => Vector3(
      min.x + (index % nx) * step,
      min.y + ((index ~/ nx) % ny) * step,
      min.z + (index ~/ (nx * ny)) * step,
    );
    for (var i = 0; i < values.length; i++) {
      values[i] = distance(position(i));
    }
    final positions = <Vector3>[];
    final normals = <Vector3>[];
    final indices = <int>[];
    final edges = <(int, int), int>{};
    int vertex(int a, int b) {
      final key = a < b ? (a, b) : (b, a);
      return edges.putIfAbsent(key, () {
        final t = values[a] / (values[a] - values[b]);
        final p = position(a) + (position(b) - position(a)) * t;
        const e = 0.001;
        final normal = Vector3(
          distance(p + Vector3(e, 0, 0)) - distance(p - Vector3(e, 0, 0)),
          distance(p + Vector3(0, e, 0)) - distance(p - Vector3(0, e, 0)),
          distance(p + Vector3(0, 0, e)) - distance(p - Vector3(0, 0, e)),
        ).normalized();
        positions.add(p);
        normals.add(normal);
        return positions.length - 1;
      });
    }

    void triangle(int a, int b, int c) {
      if ((positions[b] - positions[a])
              .cross(positions[c] - positions[a])
              .dot(normals[a] + normals[b] + normals[c]) <
          0) {
        indices.addAll([a, c, b]);
      } else {
        indices.addAll([a, b, c]);
      }
    }

    const tetrahedra = [
      [0, 5, 1, 6],
      [0, 1, 2, 6],
      [0, 2, 3, 6],
      [0, 3, 7, 6],
      [0, 7, 4, 6],
      [0, 4, 5, 6],
    ];
    for (var z = 0; z < nz - 1; z++) {
      for (var y = 0; y < ny - 1; y++) {
        for (var x = 0; x < nx - 1; x++) {
          final corners = [
            id(x, y, z),
            id(x + 1, y, z),
            id(x + 1, y + 1, z),
            id(x, y + 1, z),
            id(x, y, z + 1),
            id(x + 1, y, z + 1),
            id(x + 1, y + 1, z + 1),
            id(x, y + 1, z + 1),
          ];
          for (final tet in tetrahedra) {
            final inside = [
              for (final j in tet)
                if (values[corners[j]] < 0) corners[j],
            ];
            if (inside.isEmpty || inside.length == 4) continue;
            final outside = [
              for (final j in tet)
                if (values[corners[j]] >= 0) corners[j],
            ];
            if (inside.length == 2) {
              final a = vertex(inside[0], outside[0]);
              final b = vertex(inside[0], outside[1]);
              final c = vertex(inside[1], outside[0]);
              final d = vertex(inside[1], outside[1]);
              triangle(a, b, c);
              triangle(b, d, c);
            } else {
              final single = inside.length == 1 ? inside : outside;
              final other = inside.length == 1 ? outside : inside;
              triangle(
                vertex(single[0], other[0]),
                vertex(single[0], other[1]),
                vertex(single[0], other[2]),
              );
            }
          }
        }
      }
    }
    return WaterfrontCharacterMesh(positions, normals, indices);
  }

  factory WaterfrontCharacterMesh.clothingPanel(List<Vector3> outline) {
    final points = <Vector3>[];
    final normals = <Vector3>[];
    final indices = <int>[];
    const steps = 6;
    for (var triangle = 1; triangle < outline.length - 1; triangle++) {
      final a = outline[0];
      final b = outline[triangle];
      final c = outline[triangle + 1];
      final vertices = <(int, int), int>{};
      for (var i = 0; i <= steps; i++) {
        for (var j = 0; j <= steps - i; j++) {
          final p = a + (b - a) * (i / steps) + (c - a) * (j / steps);
          var low = 0.0;
          var high = 0.4;
          for (var iteration = 0; iteration < 14; iteration++) {
            final mid = (low + high) / 2;
            if (_suitDistance(Vector3(p.x, p.y, mid)) < 0) {
              low = mid;
            } else {
              high = mid;
            }
          }
          p.z = high + (p.z - 0.22).clamp(0.008, 0.045);
          vertices[(i, j)] = points.length;
          points.add(p);
          normals.add(Vector3(0, 0, 1));
        }
      }
      for (var i = 0; i < steps; i++) {
        for (var j = 0; j < steps - i; j++) {
          indices.addAll([
            vertices[(i, j)]!,
            vertices[(i + 1, j)]!,
            vertices[(i, j + 1)]!,
          ]);
          if (i + j < steps - 1) {
            indices.addAll([
              vertices[(i + 1, j)]!,
              vertices[(i + 1, j + 1)]!,
              vertices[(i, j + 1)]!,
            ]);
          }
        }
      }
    }
    return WaterfrontCharacterMesh(points, normals, indices);
  }

  final List<Vector3> positions;
  final List<Vector3> normals;
  final List<int> indices;

  static final WaterfrontCharacterMesh suit = WaterfrontCharacterMesh._surface(
    _suitDistance,
    Vector3(-1.62, -1.36, -0.34),
    Vector3(1.62, 1.02, 0.34),
    0.045,
  );
  static final WaterfrontCharacterMesh head = WaterfrontCharacterMesh._surface(
    _headDistance,
    Vector3(-0.57, -0.60, -0.37),
    Vector3(0.57, 0.76, 0.41),
    0.028,
  );

  static double _smoothMin(double a, double b, double radius) {
    final h = (0.5 + 0.5 * (b - a) / radius).clamp(0.0, 1.0);
    return b + (a - b) * h - radius * h * (1 - h);
  }

  static double _ellipsoid(Vector3 p, Vector3 r) {
    final q = Vector3(p.x / r.x, p.y / r.y, p.z / r.z);
    return (q.length - 1) * math.min(r.x, math.min(r.y, r.z));
  }

  static double _capsule(
    Vector3 p,
    Vector3 a,
    Vector3 b,
    double r0,
    double r1,
  ) {
    final delta = b - a;
    final t = ((p - a).dot(delta) / delta.length2).clamp(0.0, 1.0);
    return (p - a - delta * t).length - (r0 + (r1 - r0) * t);
  }

  static double _suitDistance(Vector3 p) {
    // Rounded ribcage, narrower waist and a gently flared jacket hem.
    // Elliptical sections avoid the flat front and sides of a rounded box.
    final chest = math.exp(-math.pow((p.y - 0.70) / 0.25, 2));
    final hem = math.exp(-math.pow((p.y + 0.08) / 0.16, 2));
    final width = 0.275 + 0.10 * chest + 0.045 * hem;
    final depth = 0.175 + 0.045 * chest + 0.025 * hem;
    final radial = (Vector2(p.x / width, p.z / depth).length - 1) * depth;
    final cap = math.max(p.y - 0.90, -0.11 - p.y);
    var d =
        Vector2(math.max(radial, 0), math.max(cap, 0)).length +
        math.min(math.max(radial, cap), 0);
    d = _smoothMin(
      d,
      _ellipsoid(p - Vector3(0, -0.08, 0), Vector3(0.35, 0.22, 0.21)),
      0.08,
    );
    for (final side in [-1.0, 1.0]) {
      // One uninterrupted sleeve in the T bind pose, tapering at the cuff.
      d = _smoothMin(
        d,
        _capsule(
          p,
          Vector3(side * 0.34, 0.78, 0),
          Vector3(side * 1.46, 0.78, 0),
          0.175,
          0.105,
        ),
        0.10,
      );
      final thigh = _capsule(
        p,
        Vector3(side * 0.21, -0.05, 0),
        Vector3(side * 0.21, -0.65, 0),
        0.17,
        0.145,
      );
      final shin = _capsule(
        p,
        Vector3(side * 0.21, -0.65, 0),
        Vector3(side * 0.21, -1.17, 0),
        0.145,
        0.125,
      );
      d = _smoothMin(d, _smoothMin(thigh, shin, 0.045), 0.065);
    }
    return d;
  }

  static double _triangleDistance(Vector2 p, Vector2 a, Vector2 b, Vector2 c) {
    double edge(Vector2 u, Vector2 v) {
      final delta = v - u;
      return (p -
              u -
              delta * ((p - u).dot(delta) / delta.length2).clamp(0.0, 1.0))
          .length;
    }

    double cross(Vector2 u, Vector2 v) =>
        (v.x - u.x) * (p.y - u.y) - (v.y - u.y) * (p.x - u.x);
    final inside =
        (cross(a, b) >= 0 && cross(b, c) >= 0 && cross(c, a) >= 0) ||
        (cross(a, b) <= 0 && cross(b, c) <= 0 && cross(c, a) <= 0);
    return math.min(edge(a, b), math.min(edge(b, c), edge(c, a))) *
        (inside ? -1 : 1);
  }

  static double _headDistance(Vector3 p) {
    var d = _ellipsoid(p, Vector3(0.46, 0.38, 0.32));
    // Broad, short throat blends into the jaw as one surface. Its lower
    // end sits inside the collar, including during the head's dance tilt.
    d = _smoothMin(
      d,
      _ellipsoid(p - Vector3(0, -0.36, 0), Vector3(0.23, 0.19, 0.21)),
      0.10,
    );
    for (final side in [-1.0, 1.0]) {
      d = _smoothMin(
        d,
        _ellipsoid(
          p - Vector3(side * 0.25, -0.10, 0.08),
          Vector3(0.22, 0.23, 0.25),
        ),
        0.065,
      );
      final triangle = _triangleDistance(
        Vector2(p.x * side, p.y),
        Vector2(0.14, 0.18),
        Vector2(0.47, 0.19),
        Vector2(0.40, 0.67),
      );
      final ear = math.max(triangle, p.z.abs() - 0.105) - 0.018;
      d = _smoothMin(d, ear, 0.07);
    }
    return d;
  }

  /// Joint order: pelvis, torso, L shoulder/elbow, R shoulder/elbow,
  /// L hip/knee, R hip/knee, waist, chest. Smooth spine weights allow
  /// the jacket itself to bend and twist between pelvis and shoulders.
  static List<(int, double)> weights(Vector3 p) {
    double blend(double a, double b, double value) {
      final t = ((value - a) / (b - a)).clamp(0.0, 1.0);
      return t * t * (3 - 2 * t);
    }

    final weights = <(int, double)>[];
    void spine(double amount) {
      final waist = blend(-0.02, 0.36, p.y);
      final chest = blend(0.32, 0.79, p.y);
      weights.addAll([
        (1, amount * (1 - waist)),
        (10, amount * waist * (1 - chest)),
        (11, amount * waist * chest),
      ]);
    }

    if (p.y > 0.35) {
      final arm = blend(0.29, 0.63, p.x.abs());
      final elbow = blend(0.84, 1.13, p.x.abs());
      final joint = p.x < 0 ? 2 : 4;
      spine(1 - arm);
      weights.addAll([
        (joint, arm * (1 - elbow)),
        (joint + 1, arm * elbow),
      ]);
    } else {
      final leg = blend(0.09, -0.27, p.y);
      final right = blend(-0.13, 0.13, p.x);
      final knee = blend(-0.46, -0.84, p.y);
      spine(1 - leg);
      weights.addAll([
        (6, leg * (1 - right) * (1 - knee)),
        (7, leg * (1 - right) * knee),
        (8, leg * right * (1 - knee)),
        (9, leg * right * knee),
      ]);
    }
    weights
      ..removeWhere((entry) => entry.$2 < 1e-8)
      ..sort((a, b) => b.$2.compareTo(a.$2));
    final selected = weights.take(4).toList();
    final total = selected.fold<double>(0, (sum, entry) => sum + entry.$2);
    return [for (final entry in selected) (entry.$1, entry.$2 / total)];
  }

  /// Flutter Scene's documented 104-byte skinned vertex layout.
  Float32List skinnedVertices() {
    final result = Float32List(positions.length * 26);
    for (var i = 0; i < positions.length; i++) {
      final p = positions[i];
      final n = normals[i];
      final offset = i * 26;
      result
        ..setRange(offset, offset + 6, [p.x, p.y, p.z, n.x, n.y, n.z])
        ..setRange(offset + 10, offset + 14, [1, 1, 1, 1]);
      final skin = weights(p);
      for (var j = 0; j < skin.length; j++) {
        result[offset + 18 + j] = skin[j].$1.toDouble();
        result[offset + 22 + j] = skin[j].$2;
      }
    }
    return result;
  }
}
