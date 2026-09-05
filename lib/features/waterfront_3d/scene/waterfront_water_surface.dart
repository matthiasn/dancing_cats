import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_water.dart';
import 'package:flutter_scene/scene.dart';

/// Geometric swells and shader ripples share the deterministic scene clock.
class WaterfrontWaterSurface {
  WaterfrontWaterSurface(this.material) {
    geometry = MeshGeometry.fromArrays(
      positions: field.positions,
      normals: field.normals,
      indices: field.indices,
      storage: GeometryStorage.updatable,
    );
    root.mesh = Mesh(geometry, material);
  }

  final Material material;
  final field = WaterfrontWater();
  final root = Node(name: 'moving-water-surface');
  late final MeshGeometry geometry;
  double? _lastTime;

  void update(double seconds) {
    if (_lastTime == seconds) return;
    _lastTime = seconds;
    final surface = material;
    if (surface is PreprocessedMaterial) {
      surface.parameters.setFloat('seconds', seconds);
    }
    field.sample(seconds);
    geometry
      ..updatePositions(field.positions)
      ..updateNormals(field.normals);
  }
}
