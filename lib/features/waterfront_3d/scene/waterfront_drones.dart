import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_drone_show.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_meshes.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// One retained GPU batch, with per-instance light colour and world position.
/// These are depth-tested scene geometry, visible from every camera angle.
class WaterfrontDrones {
  WaterfrontDrones(WaterfrontMeshes kit)
    : batch = InstancedMesh(
        geometry: kit.sphere,
        material: UnlitMaterial()..baseColorFactor = Vector4(5, 5, 5, 1),
      ) {
    root.add(Node()..addComponent(InstancedMeshComponent(batch)));
    for (var i = 0; i < WaterfrontDroneShow.count; i++) {
      batch.addInstance(Matrix4.identity());
    }
    update(0);
  }

  final root = Node(name: 'drone-show');
  final InstancedMesh batch;

  void update(double seconds, {bool reducedMotion = false}) {
    final drones = WaterfrontDroneShow.sample(
      seconds,
      reducedMotion: reducedMotion,
    );
    batch.updateInstanceTransforms((transforms) {
      for (var i = 0; i < drones.length; i++) {
        final drone = drones[i];
        transforms[i]
          ..setIdentity()
          ..translateByVector3(drone.position)
          ..scaleByDouble(drone.diameter, drone.diameter, drone.diameter, 1);
        final light = drone.brightness;
        final warm = i % 5 == 0;
        batch.setInstanceColor(
          i,
          light > 0
              ? Vector4(
                  light,
                  light * (warm ? 0.82 : 0.94),
                  light * (warm ? 0.58 : 1),
                  1,
                )
              : Vector4(0.002, 0.003, 0.004, 1),
        );
      }
    }, recomputeWinding: false);
  }
}
