import 'dart:math' as math;

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_character_mesh.dart';
import 'package:vector_math/vector_math.dart';

/// Mitered pavement ribbon. Paint replaces asphalt faces instead of sitting
/// above them, so neither curved joins nor distant markings can z-fight.
class WaterfrontRoadMesh {
  WaterfrontRoadMesh(List<Vector3> path, double width) {
    final left = _left;
    final right = _right;
    Vector3 side(int segment) {
      final delta = path[segment + 1] - path[segment];
      return Vector3(delta.z, 0, -delta.x).normalized();
    }

    for (var i = 0; i < path.length; i++) {
      final before = side(math.max(0, i - 1));
      final after = side(math.min(i, path.length - 2));
      final miter = (before + after).normalized();
      final offset = miter * (width / 2 / miter.dot(after).clamp(0.5, 1.0));
      left.add(path[i] - offset);
      right.add(path[i] + offset);
    }
    final asphaltBuilder = _Surface();
    final paintBuilder = _Surface();
    final halfPaint = 0.045 / width;
    for (var i = 1; i < path.length; i++) {
      Vector3 at(double along, double across) {
        final a = left[i - 1] + (right[i - 1] - left[i - 1]) * across;
        final b = left[i] + (right[i] - left[i]) * across;
        return a + (b - a) * along;
      }

      void band(
        _Surface builder,
        double start,
        double end,
        double lo,
        double hi,
      ) {
        builder.quad(at(start, lo), at(end, lo), at(start, hi), at(end, hi));
      }

      band(asphaltBuilder, 0, 1, 0, 0.5 - halfPaint);
      band(asphaltBuilder, 0, 1, 0.5 + halfPaint, 1);
      final dashes = math.max(1, (path[i] - path[i - 1]).length ~/ 3);
      for (var j = 0; j < dashes * 2; j++) {
        band(
          j.isEven ? paintBuilder : asphaltBuilder,
          j / (dashes * 2),
          (j + 1) / (dashes * 2),
          0.5 - halfPaint,
          0.5 + halfPaint,
        );
      }
    }
    asphalt = asphaltBuilder.mesh;
    markings = paintBuilder.mesh;
  }

  late final WaterfrontCharacterMesh asphalt;
  late final WaterfrontCharacterMesh markings;
  final List<Vector3> _left = [];
  final List<Vector3> _right = [];

  /// A continuous concrete deck, including its sides and underside.
  WaterfrontCharacterMesh slab(double depth) {
    final surface = _Surface();
    for (final mesh in [asphalt, markings]) {
      final offset = surface.points.length;
      surface.points.addAll(mesh.positions);
      surface.normals.addAll(mesh.normals);
      surface.indices.addAll(mesh.indices.map((i) => i + offset));
    }
    final drop = Vector3(0, depth, 0);
    for (var i = 1; i < _left.length; i++) {
      final a = _left[i - 1];
      final b = _left[i];
      final c = _right[i - 1];
      final d = _right[i];
      surface
        ..quad(b, a, b - drop, a - drop)
        ..quad(c, d, c - drop, d - drop)
        ..quad(a - drop, c - drop, b - drop, d - drop);
    }
    surface
      ..quad(_left.first, _right.first, _left.first - drop, _right.first - drop)
      ..quad(_right.last, _left.last, _right.last - drop, _left.last - drop);
    return surface.mesh;
  }
}

class _Surface {
  final List<Vector3> points = [];
  final List<Vector3> normals = [];
  final List<int> indices = [];

  void quad(Vector3 a, Vector3 b, Vector3 c, Vector3 d) {
    final offset = points.length;
    final normal = (b - a).cross(c - a).normalized();
    points.addAll([a, b, c, d]);
    normals.addAll([normal, normal, normal, normal]);
    indices.addAll([
      offset,
      offset + 1,
      offset + 2,
      offset + 2,
      offset + 1,
      offset + 3,
    ]);
  }

  WaterfrontCharacterMesh get mesh =>
      WaterfrontCharacterMesh(points, normals, indices);
}
