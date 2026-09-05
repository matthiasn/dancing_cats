import 'dart:math' as math;

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_character_mesh.dart';
import 'package:vector_math/vector_math.dart';

/// Curved, closed prop surfaces built from horizontal contour rings.
abstract final class WaterfrontPropMeshes {
  static double _signedPower(double value, double power) =>
      value.sign * math.pow(value.abs(), power);

  static List<Vector3> yachtSection({
    required double y,
    required double length,
    required double width,
    double x = 0,
    bool bow = true,
  }) => [
    for (var i = 0; i < 64; i++)
      (() {
        final angle = i * math.pi / 32;
        final c = math.cos(angle);
        final s = math.sin(angle);
        return Vector3(
          x + length * 0.5 * _signedPower(c, bow && c > 0 ? 0.85 : 0.35),
          y,
          width *
              0.5 *
              _signedPower(s, 0.7) *
              (bow ? 1 - 0.5 * math.max(c, 0) : 1),
        );
      })(),
  ];

  static List<Vector3> _shoeSection(
    double y,
    double width,
    double length,
    double z,
  ) => [
    for (var i = 0; i < 40; i++)
      Vector3(
        width * 0.5 * _signedPower(math.sin(i * math.pi / 20), 0.8),
        y,
        z + length * 0.5 * _signedPower(math.cos(i * math.pi / 20), 0.7),
      ),
  ].reversed.toList();

  static final WaterfrontCharacterMesh shoeSole = shell([
    _shoeSection(-0.12, 0.29, 0.49, 0.11),
    _shoeSection(-0.105, 0.34, 0.55, 0.11),
    _shoeSection(-0.065, 0.34, 0.55, 0.11),
    _shoeSection(-0.048, 0.31, 0.52, 0.11),
  ]);

  static final WaterfrontCharacterMesh shoeUpper = shell([
    _shoeSection(-0.056, 0.31, 0.51, 0.11),
    _shoeSection(0, 0.32, 0.50, 0.10),
    _shoeSection(0.065, 0.28, 0.40, 0.065),
    _shoeSection(0.12, 0.22, 0.27, 0.01),
    _shoeSection(0.14, 0.18, 0.21, -0.005),
  ]);

  /// Smooth side normals, with separate flat end caps at the first/last ring.
  static WaterfrontCharacterMesh shell(List<List<Vector3>> rings) {
    final count = rings.first.length;
    assert(
      rings.every((ring) => ring.length == count),
      'Contour rings must have matching vertex counts',
    );
    final points = [for (final ring in rings) ...ring];
    final normals = [for (final _ in points) Vector3.zero()];
    final indices = <int>[];
    void triangle(int a, int b, int c) {
      indices.addAll([a, b, c]);
      final normal = (points[b] - points[a]).cross(points[c] - points[a]);
      for (final i in [a, b, c]) {
        normals[i].add(normal);
      }
    }

    for (var row = 0; row < rings.length - 1; row++) {
      for (var i = 0; i < count; i++) {
        final a = row * count + i;
        final b = row * count + (i + 1) % count;
        triangle(a, a + count, b);
        triangle(b, a + count, b + count);
      }
    }
    for (final top in [false, true]) {
      final ring = top ? rings.last : rings.first;
      final center = ring.fold<Vector3>(Vector3.zero(), (sum, p) => sum + p)
        ..scale(1 / count);
      final start = points.length;
      points.addAll([center, ...ring]);
      normals.addAll([for (var i = 0; i <= count; i++) Vector3.zero()]);
      for (var i = 0; i < count; i++) {
        final a = start + 1 + i;
        final b = start + 1 + (i + 1) % count;
        triangle(start, top ? b : a, top ? a : b);
      }
    }
    for (final normal in normals) {
      normal.normalize();
    }
    return WaterfrontCharacterMesh(points, normals, indices);
  }
}
