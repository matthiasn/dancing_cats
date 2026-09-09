import 'dart:math' as math;
import 'dart:ui';

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_airliner_mesh.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_meshes.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// Procedural 747-400-inspired flight deck. +X forward, two crew abreast.
/// All fixtures are static in the aircraft frame; pilot skins remain separate.
abstract final class WaterfrontCockpit {
  static void build(WaterfrontMeshes kit, Node cockpit) {
    final fixtures = Node(name: '747-flight-deck-fixtures');
    cockpit.add(fixtures);
    final trim = kit.material(WaterfrontColors.ink);
    final shell = kit.material(WaterfrontColors.white, roughness: 0.4);
    final panel = kit.material(const Color(0xFF796F63));
    final lining = kit.material(const Color(0xFFB8AEA0));
    final rubber = kit.material(const Color(0xFF25272B));
    final metal = kit.material(WaterfrontColors.stone, roughness: 0.35);
    Material lamp(Color color) =>
        UnlitMaterial()..baseColorFactor = WaterfrontMeshes.linear(color);
    final white = lamp(const Color(0xFFCACDC3));
    final amber = lamp(const Color(0xFFD4A35C));
    final cyan = lamp(const Color(0xFF68BDCB));
    final green = lamp(const Color(0xFF73B895));
    final sky = lamp(const Color(0xFF3F78A8));
    final earth = lamp(const Color(0xFF825D39));
    final glass = PhysicallyBasedMaterial()
      ..baseColorFactor = Vector4(0.15, 0.22, 0.26, 0.055)
      ..alphaMode = AlphaMode.blend
      ..roughnessFactor = 0.18;

    for (
      var bay = 0;
      bay < WaterfrontAirlinerMesh.cockpitWindows.length;
      bay++
    ) {
      final pane = WaterfrontAirlinerMesh.cockpitWindows[bay]
          .map(WaterfrontAirlinerMesh.cabinPoint)
          .toList();
      final border = WaterfrontAirlinerMesh.cockpitWindowBorders[bay]
          .map(WaterfrontAirlinerMesh.cabinPoint)
          .toList();
      final inset = pane;
      for (var i = 0; i < border.length; i++) {
        final j = (i + 1) % border.length;
        // Both sides of the reveal are visible from the exterior and cabin.
        final points = [border[i], inset[i], inset[j], border[j]];
        final inward =
            (points[1] - points[0]).cross(points[2] - points[0]).normalized() *
            -0.012;
        kit
          ..panel(fixtures, 'windscreen-skin-reveal', points, shell)
          ..panel(
            fixtures,
            'windscreen-inner-reveal',
            [for (final point in points.reversed) point + inward],
            lining,
          );
      }
      kit.panel(fixtures, 'flat-windscreen', pane.reversed.toList(), glass);
      for (var i = 0; i < 4; i++) {
        final a = pane[i];
        final b = pane[(i + 1) % 4];
        kit
          ..beam(fixtures, a, b, 0.020, rubber)
          // Thin metal retainers inside the black rubber seals.
          ..beam(
            fixtures,
            a + Vector3(0, 0.006, 0),
            b + Vector3(0, 0.006, 0),
            0.009,
            metal,
          );
      }
      if (bay >= 4) {
        final bottom = pane.where((p) => p.y < 1.55).toList();
        final a = bottom[0] * 0.25 + bottom[1] * 0.75;
        final b = bottom[0] * 0.70 + bottom[1] * 0.30 + Vector3(0, 0.09, 0);
        kit
          ..beam(fixtures, a, b, 0.018, rubber)
          ..beam(
            fixtures,
            b,
            b + (bottom[1] - bottom[0]) * 0.32,
            0.022,
            rubber,
          );
      }
    }

    void box(String name, Vector3 at, Vector3 size, Material material) =>
        kit.box(fixtures, at, size, material, name: name);
    void line(
      Vector3 a,
      Vector3 b,
      Material material, [
      double width = 0.009,
    ]) => kit.beam(fixtures, a, b, width, material);

    box(
      'flight-deck-floor',
      Vector3(13.4, -0.11, 0),
      Vector3(3, 0.12, 2.45),
      rubber,
    );
    box(
      'rear-pressure-bulkhead',
      Vector3(11.95, 0.90, 0),
      Vector3(0.12, 1.80, 2.12),
      lining,
    );
    box(
      'flight-deck-door',
      Vector3(12.02, 0.85, 0),
      Vector3(0.035, 1.68, 0.65),
      panel,
    );
    box(
      'door-latch',
      Vector3(12.05, 0.96, 0.23),
      Vector3(0.04, 0.025, 0.1),
      metal,
    );
    // Panel face slopes away from the crew; screens sit on its aft face.
    kit
        .box(
          fixtures,
          Vector3(14.57, 0.70, 0),
          Vector3(0.38, 0.85, 2.12),
          panel,
          name: 'main-instrument-panel',
        )
        .rotation = Quaternion.axisAngle(
      Vector3(0, 0, 1),
      -0.13,
    );
    box(
      'padded-glareshield',
      Vector3(14.39, 1.14, 0),
      Vector3(0.58, 0.10, 2.22),
      rubber,
    );
    box(
      'autopilot-mode-control-panel',
      Vector3(14.24, 1.075, 0),
      Vector3(0.11, 0.14, 1.42),
      panel,
    );
    // Autopilot readouts and separate rotary selectors across the glareshield.
    for (var i = 0; i < 5; i++) {
      final z = -0.54 + i * 0.27;
      box(
        'mode-readout',
        Vector3(14.179, 1.102, z),
        Vector3(0.012, 0.044, 0.15),
        trim,
      );
      for (var digit = 0; digit < 3; digit++) {
        final dz = z - 0.048 + digit * 0.047;
        for (final y in [1.086, 1.103, 1.119]) {
          line(
            Vector3(14.17, y, dz),
            Vector3(14.17, y, dz + 0.024),
            amber,
            0.004,
          );
        }
        line(
          Vector3(14.17, 1.086, dz + 0.024),
          Vector3(14.17, 1.119, dz + 0.024),
          amber,
          0.004,
        );
      }
      kit.ball(
        fixtures,
        Vector3(14.16, 1.055, z),
        Vector3(0.045, 0.038, 0.038),
        metal,
      );
    }

    // Six distinct CRT-style screens: two flight/navigation pairs and two
    // central engine/system displays. No generic glowing rectangles.
    for (var screen = 0; screen < 6; screen++) {
      final z = [-0.85, -0.47, 0.0, 0.0, 0.47, 0.85][screen];
      final displayOffset = screen == 3 ? -0.34 : 0.0;
      box(
        'display-bezel',
        Vector3(14.338, 0.82 + displayOffset, z),
        Vector3(0.08, 0.34, 0.325),
        rubber,
      );
      box(
        'flight-display',
        Vector3(14.29, 0.82 + displayOffset, z),
        Vector3(0.012, 0.285, 0.272),
        trim,
      );
      if (screen == 0 || screen == 5) {
        box(
          'attitude-sky',
          Vector3(14.28, 0.872 + displayOffset, z),
          Vector3(0.009, 0.105, 0.20),
          sky,
        );
        box(
          'attitude-ground',
          Vector3(14.28, 0.768 + displayOffset, z),
          Vector3(0.009, 0.10, 0.20),
          earth,
        );
        line(
          Vector3(14.268, 0.82 + displayOffset, z - 0.10),
          Vector3(14.268, 0.82 + displayOffset, z + 0.10),
          white,
        );
        for (var tick = -2; tick <= 2; tick++) {
          final width = tick.isEven ? 0.045 : 0.027;
          line(
            Vector3(14.265, 0.82 + tick * 0.031 + displayOffset, z - width),
            Vector3(14.265, 0.82 + tick * 0.031 + displayOffset, z + width),
            white,
            0.004,
          );
        }
        line(
          Vector3(14.25, 0.82 + displayOffset, z - 0.05),
          Vector3(14.25, 0.82 + displayOffset, z + 0.05),
          amber,
          0.012,
        );
      } else if (screen == 1 || screen == 4) {
        for (final radius in [0.055, 0.10]) {
          for (var segment = 0; segment < 16; segment++) {
            final a = segment * math.pi / 8;
            final b = (segment + 1) * math.pi / 8;
            line(
              Vector3(
                14.27,
                0.80 + radius * math.cos(a),
                z + radius * math.sin(a),
              ),
              Vector3(
                14.27,
                0.80 + radius * math.cos(b),
                z + radius * math.sin(b),
              ),
              green,
              0.003,
            );
          }
        }
        line(
          Vector3(14.26, 0.73 + displayOffset, z),
          Vector3(14.26, 0.89 + displayOffset, z + 0.03),
          cyan,
          0.006,
        );
      } else {
        for (var row = 0; row < 3; row++) {
          for (var engine = 0; engine < 4; engine++) {
            final ey = 0.90 - row * 0.075 + displayOffset;
            final ez = z - 0.095 + engine * 0.062;
            for (var arc = 0; arc < 6; arc++) {
              final a = arc * math.pi / 4;
              final b = (arc + 1) * math.pi / 4;
              line(
                Vector3(
                  14.27,
                  ey + 0.022 * math.cos(a),
                  ez + 0.022 * math.sin(a),
                ),
                Vector3(
                  14.27,
                  ey + 0.022 * math.cos(b),
                  ez + 0.022 * math.sin(b),
                ),
                white,
                0.003,
              );
            }
            line(
              Vector3(14.26, ey, ez),
              Vector3(14.26, ey + 0.013, ez + 0.013),
              green,
              0.004,
            );
          }
        }
      }
      for (var key = 0; key < 5; key++) {
        box(
          'display-function-key',
          Vector3(14.28, 0.651 + displayOffset, z - 0.11 + key * 0.055),
          Vector3(0.016, 0.013, 0.027),
          metal,
        );
      }
    }

    box(
      'center-pedestal',
      Vector3(13.64, 0.34, 0),
      Vector3(1.35, 0.66, 0.40),
      panel,
    );
    box(
      'throttle-quadrant',
      Vector3(13.73, 0.72, 0),
      Vector3(0.47, 0.12, 0.38),
      rubber,
    );
    for (var engine = 0; engine < 4; engine++) {
      final z = -0.135 + engine * 0.09;
      line(Vector3(13.85, 0.79, z), Vector3(13.58, 0.79, z), metal, 0.012);
      line(Vector3(13.74, 0.78, z), Vector3(13.61, 0.94, z), metal, 0.025);
      box(
        'engine-throttle-handle',
        Vector3(13.60, 0.945, z),
        Vector3(0.08, 0.045, 0.07),
        lining,
      );
    }
    for (final x in [13.15, 14.1]) {
      box(
        'flight-management-computer',
        Vector3(x, 0.69, 0),
        Vector3(0.31, 0.035, 0.34),
        rubber,
      );
      box(
        'fmc-screen',
        Vector3(x + 0.075, 0.713, 0),
        Vector3(0.10, 0.01, 0.23),
        trim,
      );
      for (var row = 0; row < 4; row++) {
        line(
          Vector3(x + 0.045 + row * 0.018, 0.721, -0.08),
          Vector3(x + 0.045 + row * 0.018, 0.721, 0.05),
          green,
          0.004,
        );
        for (var col = 0; col < 5; col++) {
          box(
            'fmc-key',
            Vector3(x - 0.12 + row * 0.035, 0.718, -0.12 + col * 0.06),
            Vector3(0.023, 0.012, 0.035),
            metal,
          );
        }
      }
    }
    // Overhead panel, system banks and individual guarded switches.
    box(
      'overhead-console',
      Vector3(13.15, 2.06, 0),
      Vector3(1.35, 0.08, 0.67),
      panel,
    );
    for (var row = 0; row < 7; row++) {
      for (var col = 0; col < 5; col++) {
        final x = 12.58 + row * 0.185;
        final z = -0.25 + col * 0.125;
        box(
          'overhead-system-bank',
          Vector3(x, 2.009, z),
          Vector3(0.18, 0.025, 0.104),
          rubber,
        );
        line(
          Vector3(x - 0.03, 1.99, z),
          Vector3(x + 0.015, 1.95, z),
          metal,
          0.014,
        );
        box(
          'overhead-annunciator',
          Vector3(x + 0.045, 1.99, z),
          Vector3(0.028, 0.009, 0.045),
          (row + col) % 5 == 0 ? amber : white,
        );
      }
    }
    for (final side in [-1.0, 1.0]) {
      box(
        'sidewall-console',
        Vector3(13.4, 0.59, side * 1.02),
        Vector3(1.55, 0.23, 0.20),
        panel,
      );
      box(
        'padded-window-sill',
        Vector3(13.4, 0.93, side * 1.08),
        Vector3(1.9, 0.09, 0.15),
        rubber,
      );
      box(
        'seat-headrest',
        Vector3(13.16, 1.48, side * 0.57),
        Vector3(0.17, 0.23, 0.40),
        lining,
      );
      for (final rail in [-0.19, 0.19]) {
        box(
          'seat-track',
          Vector3(13.4, -0.035, side * 0.57 + rail),
          Vector3(0.95, 0.035, 0.026),
          metal,
        );
      }
      for (final pedal in [-0.12, 0.12]) {
        box(
          'rudder-pedal',
          Vector3(14.28, 0.09, side * 0.57 + pedal),
          Vector3(0.10, 0.16, 0.17),
          rubber,
        );
      }
    }
    kit.instanceStatic(fixtures);
  }
}
