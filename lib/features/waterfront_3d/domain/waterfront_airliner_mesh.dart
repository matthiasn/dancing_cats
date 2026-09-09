import 'dart:math' as math;

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_character_mesh.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_prop_meshes.dart';
import 'package:vector_math/vector_math.dart';

/// Closed longitudinal contours form the 747 nose, upper-deck hump and nacelles.
abstract final class WaterfrontAirlinerMesh {
  static List<Vector3> _ring(double x, double y, double ry, double rz) => [
    for (var i = 0; i < 64; i++)
      Vector3(
        x,
        y + ry * math.cos(i * math.pi / 32),
        -rz * math.sin(i * math.pi / 32),
      ),
  ];

  static const radialSegments = 64;

  /// Keep crew and instruments at aircraft scale, high above the main deck.
  static final flightDeckTransform = Matrix4.translation(Vector3(5.4, 1, 0))
    ..scaleByDouble(0.6, 0.6, 0.6, 1);
  static Vector3 cabinPoint(Vector3 point) =>
      Matrix4.inverted(flightDeckTransform).transformed3(point);

  // The glass is a shallow band in a round upper crown. Below its sill the
  // cross-section swells into the broad main-deck nose, rather than continuing
  // the windshield's slope down to a sharp wedge.
  static List<Vector3> _cockpitRing(
    double x, {
    bool front = false,
    bool rake = false,
  }) {
    final width = (front ? 0.035 : 1.15) * 0.6;
    final topX = 5.4 + x * 0.6;
    final sillX = topX + (front || rake ? 0.24 : 0);
    const sillY = 1.78;
    const glassTop = 2.08;
    final crown = front ? 2.13 : 2.30;
    final radiusZ = front ? 1.18 : 1.55;
    final radiusY = front ? 1.48 : 1.70;
    final sillAngle = math.asin(width / radiusZ);
    final centerY = sillY - radiusY * math.cos(sillAngle);
    return [
      for (var i = 0; i < radialSegments; i++)
        (() {
          final mirrored = i <= 32 ? i : 64 - i;
          final side = i <= 32 ? -1.0 : 1.0;
          if (mirrored <= 8) {
            final angle = mirrored / 8 * math.pi / 2;
            return Vector3(
              topX,
              glassTop + (crown - glassTop) * math.cos(angle),
              side * width * math.sin(angle),
            );
          }
          if (mirrored <= 12) {
            final u = (mirrored - 8) / 4;
            return Vector3(
              topX + (sillX - topX) * u,
              glassTop + (sillY - glassTop) * u,
              side * width,
            );
          }
          final u = (mirrored - 12) / 20;
          final angle = sillAngle + (math.pi - sillAngle) * u;
          // Radome projects ahead of the flight deck; its belly stays rounded.
          final bulge = math.sin(u * math.pi);
          return Vector3(
            sillX + (front ? 0.85 : 0.08) * bulge,
            centerY + radiusY * math.cos(angle),
            side * radiusZ * math.sin(angle),
          );
        })(),
    ];
  }

  static List<Vector3> _noseShoulder() {
    final flightDeck = _cockpitRing(15.25, front: true);
    return [
      for (var i = 0; i < radialSegments; i++)
        (() {
          final mirrored = i <= 32 ? i : 64 - i;
          if (mirrored <= 12) {
            return Vector3(
              14.815,
              1.78,
              (i <= 32 ? -1 : 1) *
                  0.021 *
                  math.sin(mirrored / 12 * math.pi / 2),
            );
          }
          return flightDeck[i] + Vector3(0.025, 0, 0);
        })(),
    ];
  }

  static List<Vector3> _noseRing(double x, double radius) {
    final start = math.asin(0.021 / 1.18);
    return [
      for (var i = 0; i < radialSegments; i++)
        (() {
          final mirrored = i <= 32 ? i : 64 - i;
          final angle = mirrored <= 12
              ? start * mirrored / 12
              : start + (math.pi - start) * (mirrored - 12) / 20;
          return Vector3(
            x,
            0.08 + radius * math.cos(angle),
            (i <= 32 ? -1 : 1) * radius * math.sin(angle),
          );
        })(),
    ];
  }

  static final WaterfrontCharacterMesh _closedFuselage =
      WaterfrontPropMeshes.shell([
        _ring(-17, 0.1, 0.12, 0.12),
        _ring(-15, 0, 0.55, 0.55),
        _ring(-12, 0, 1.05, 1.1),
        _ring(-9, 0, 1.45, 1.5),
        _ring(-3, 0, 1.55, 1.55),
        _ring(3, 0, 1.55, 1.55),
        _ring(6, 0.1, 1.65, 1.55),
        _ring(8, 0.5, 2.05, 1.6),
        _cockpitRing(11),
        _cockpitRing(12.6),
        _cockpitRing(14.15, rake: true),
        _cockpitRing(15.25, front: true),
        _noseShoulder(),
        for (var i = 0; i <= 16; i++)
          _noseRing(
            15.9 + 1.1 * i / 16,
            math.max(0.06, 1.03 * math.sqrt(1 - math.pow(i / 16, 2))),
          ),
      ]);

  static final List<List<Vector3>> cockpitWindowBorders = [
    for (var row = 8; row <= 10; row++)
      for (final start in [8, 52])
        [
          _closedFuselage.positions[row * radialSegments + start],
          _closedFuselage.positions[row * radialSegments + start + 4],
          _closedFuselage.positions[(row + 1) * radialSegments + start + 4],
          _closedFuselage.positions[(row + 1) * radialSegments + start],
        ],
  ];

  static final List<List<Vector3>> cockpitWindows = [
    for (final border in cockpitWindowBorders)
      (() {
        final center = border.fold(Vector3.zero(), (sum, p) => sum + p) / 4;
        return [for (final point in border) center + (point - center) * 0.975];
      })(),
  ];

  static final WaterfrontCharacterMesh fuselage = WaterfrontCharacterMesh(
    _closedFuselage.positions,
    _closedFuselage.normals,
    [
      for (var i = 0; i < _closedFuselage.indices.length; i += 3)
        if (!_windowTriangle(i)) ..._closedFuselage.indices.sublist(i, i + 3),
    ],
  );

  static bool _windowTriangle(int index) {
    final quad = index ~/ 6;
    final row = quad ~/ radialSegments;
    final column = quad % radialSegments;
    return row >= 8 &&
        row <= 10 &&
        ((column >= 8 && column < 12) || (column >= 52 && column < 56));
  }

  /// Place cabin windows on the actual loft rather than a constant-width tube.
  static Vector3 sideWindowPoint(double x, double y, double side) {
    var width = 0.0;
    for (var i = 0; i < _closedFuselage.indices.length; i += 3) {
      final a = _closedFuselage.positions[_closedFuselage.indices[i]];
      final b = _closedFuselage.positions[_closedFuselage.indices[i + 1]];
      final c = _closedFuselage.positions[_closedFuselage.indices[i + 2]];
      final ab = b - a;
      final ac = c - a;
      final determinant = ab.x * ac.y - ab.y * ac.x;
      if (determinant.abs() < 1e-8) continue;
      final u = ((x - a.x) * ac.y - (y - a.y) * ac.x) / determinant;
      final v = (ab.x * (y - a.y) - ab.y * (x - a.x)) / determinant;
      if (u >= -1e-6 && v >= -1e-6 && u + v <= 1.000001) {
        width = math.max(width, (a.z + u * ab.z + v * ac.z).abs());
      }
    }
    return Vector3(x, y, side * (width + 0.008));
  }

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
