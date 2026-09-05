import 'dart:math' as math;

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_character_mesh.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_prop_meshes.dart';
import 'package:vector_math/vector_math.dart';

/// Closed longitudinal contours form the 747 nose, upper-deck hump and nacelles.
abstract final class WaterfrontAirlinerMesh {
  static List<Vector3> _ring(double x, double y, double ry, double rz) => [
    for (var i = 0; i < 32; i++)
      Vector3(
        x,
        y + ry * math.cos(i * math.pi / 16),
        -rz * math.sin(i * math.pi / 16),
      ),
  ];

  static final WaterfrontCharacterMesh fuselage = WaterfrontPropMeshes.shell([
    _ring(-17, 0.1, 0.12, 0.12),
    _ring(-15, 0, 0.55, 0.55),
    _ring(-12, 0, 1.05, 1.1),
    _ring(-9, 0, 1.45, 1.5),
    _ring(-3, 0, 1.55, 1.55),
    _ring(3, 0, 1.55, 1.55),
    _ring(6, 0.1, 1.65, 1.55),
    _ring(8, 0.5, 2.05, 1.6),
    _ring(11, 0.6, 2, 1.6),
    _ring(14, 0.45, 1.7, 1.4),
    _ring(16, 0.05, 0.95, 0.9),
    _ring(17, -0.1, 0.12, 0.12),
  ]);

  static final WaterfrontCharacterMesh nacelle = WaterfrontPropMeshes.shell([
    _ring(-1.8, 0, 0.45, 0.45),
    _ring(-1.1, 0, 0.7, 0.7),
    _ring(0.8, 0, 0.8, 0.8),
    _ring(1.7, 0, 0.7, 0.7),
    _ring(1.8, 0, 0.64, 0.64),
  ]);

  /// A thin solid wing/fin with separately shaded faces and outward winding.
  static WaterfrontCharacterMesh foil(
    List<Vector3> outline,
    Vector3 halfThickness,
  ) {
    final positions = <Vector3>[];
    final normals = <Vector3>[];
    final indices = <int>[];
    final lower = [for (final p in outline) p - halfThickness];
    final upper = [for (final p in outline) p + halfThickness];
    final center =
        outline.fold(Vector3.zero(), (sum, p) => sum + p) /
        outline.length.toDouble();
    void face(List<Vector3> outlinePoints) {
      var points = outlinePoints;
      var normal = (points[1] - points[0]).cross(points[2] - points[0]);
      final midpoint =
          points.fold(Vector3.zero(), (sum, p) => sum + p) /
          points.length.toDouble();
      if (normal.dot(midpoint - center) < 0) {
        points = points.reversed.toList();
        normal = -normal;
      }
      normal.normalize();
      final start = positions.length;
      positions.addAll(points);
      normals.addAll([for (final _ in points) normal.clone()]);
      for (var i = 1; i < points.length - 1; i++) {
        indices.addAll([start, start + i, start + i + 1]);
      }
    }

    face(lower);
    face(upper);
    for (var i = 0; i < outline.length; i++) {
      final j = (i + 1) % outline.length;
      face([lower[i], lower[j], upper[j], upper[i]]);
    }
    return WaterfrontCharacterMesh(positions, normals, indices);
  }
}
