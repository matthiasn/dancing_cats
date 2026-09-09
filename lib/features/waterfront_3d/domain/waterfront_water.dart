import 'dart:math' as math;
import 'dart:typed_data';

/// A retained height field: crossing wind waves move crests and surface normals.
/// Absolute-time sampling keeps pause, replay and still capture deterministic.
class WaterfrontWater {
  WaterfrontWater() {
    for (var z = 0; z < cells; z++) {
      for (var x = 0; x < cells; x++) {
        final a = z * (cells + 1) + x;
        indices.addAll([
          a,
          a + cells + 1,
          a + 1,
          a + 1,
          a + cells + 1,
          a + cells + 2,
        ]);
      }
    }
    sample(0);
  }

  static const cells = 120;
  static const extent = 300.0;
  static const _waves = [
    (0.22, 0.98, 18.0, 0.12, 1.7),
    (-0.48, 0.88, 9.0, 0.065, 2.1),
    (0.85, 0.53, 6.0, 0.035, 2.6),
  ];
  final positions = Float32List((cells + 1) * (cells + 1) * 3);
  final normals = Float32List((cells + 1) * (cells + 1) * 3);
  final colors = Float32List((cells + 1) * (cells + 1) * 4);
  final List<int> indices = [];

  /// Shared wave displacement and slopes, before the distant mesh edge fade.
  /// Boats sample this same field over their footprint to follow passing swells.
  static ({double height, double dx, double dz}) waveAt(
    double x,
    double z,
    double seconds,
  ) {
    var height = 0.0;
    var dx = 0.0;
    var dz = 0.0;
    for (final wave in _waves) {
      final (wx, wz, length, amplitude, speed) = wave;
      final k = 2 * math.pi / length;
      final phase = k * (wx * x + wz * z) - seconds * speed;
      height += amplitude * math.sin(phase);
      final slope = amplitude * k * math.cos(phase);
      dx += wx * slope;
      dz += wz * slope;
    }
    return (height: height, dx: dx, dz: dz);
  }

  void sample(double seconds) {
    for (var row = 0; row <= cells; row++) {
      final z = 20 - extent + row * extent / cells;
      for (var col = 0; col <= cells; col++) {
        final x = -extent / 2 + col * extent / cells;
        final wave = waveAt(x, z, seconds);
        final height = wave.height;
        var dx = wave.dx;
        var dz = wave.dz;
        final edgeDistance = math.min(
          math.min(col, cells - col),
          math.min(row, cells - row),
        );
        final fade = (edgeDistance / 6).clamp(0.0, 1.0);
        dx *= fade;
        dz *= fade;
        final norm = math.sqrt(1 + dx * dx + dz * dz);
        final i = row * (cells + 1) + col;
        positions.setAll(i * 3, [x, -0.49 + fade * (0.39 + height), z]);
        normals.setAll(i * 3, [-dx / norm, 1 / norm, -dz / norm]);
        // Broad travelling crests catch the cold sky; troughs stay in shadow.
        final crest = ((height + 0.22) / 0.44).clamp(0.0, 1.0);
        final value = 0.66 + fade * (crest * crest * 0.7 - 0.18);
        colors.setAll(i * 4, [value, value, value, 1]);
      }
    }
  }
}
