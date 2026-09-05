import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_road_mesh.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  test('asphalt and paint cover a joined road once without stacked faces', () {
    final road = WaterfrontRoadMesh([
      Vector3(0, 4, 0),
      Vector3(0, 4, 5),
      Vector3(3, 4, 10),
    ], 6);
    double side(Vector3 a, Vector3 b, Vector3 p) =>
        (b.x - a.x) * (p.z - a.z) - (b.z - a.z) * (p.x - a.x);
    for (var row = 0; row < 65; row++) {
      final z = 0.073 + row * 0.12;
      final center = z <= 5 ? 0.0 : (z - 5) * 0.6;
      for (final x in [-2.3, -0.026, 0.019, 1.27, 2.33]) {
        final p = Vector3(center + x, 4, z);
        var coverage = 0;
        for (final mesh in [road.asphalt, road.markings]) {
          for (var i = 0; i < mesh.indices.length; i += 3) {
            final a = mesh.positions[mesh.indices[i]];
            final b = mesh.positions[mesh.indices[i + 1]];
            final c = mesh.positions[mesh.indices[i + 2]];
            if (side(a, b, p) < 0 && side(b, c, p) < 0 && side(c, a, p) < 0) {
              coverage++;
            }
          }
        }
        expect(
          coverage,
          1,
          reason: 'Road at $p must have exactly one visible face',
        );
      }
    }
  });
}
