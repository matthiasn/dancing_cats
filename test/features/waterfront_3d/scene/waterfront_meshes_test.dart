import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_meshes.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

import 'waterfront_test_meshes.dart';

void main() {
  test(
    'mesh scaling leaves attachments in metres and resources are shared',
    () {
      final kit = testMeshes();
      final root = Node();
      final material = kit.material(WaterfrontColors.gold);
      final a = kit.box(root, Vector3(1, 2, 3), Vector3(7, 8, 9), material);
      final b = kit.box(root, Vector3.zero(), Vector3.all(2), material);
      final child = Node(localTransform: Matrix4.translation(Vector3(0, 1, 0)));
      a.add(child);
      expect(child.globalTransform.getTranslation(), Vector3(1, 3, 3));
      expect(
        a.children.first.mesh!.primitives.first.geometry,
        same(b.children.single.mesh!.primitives.single.geometry),
      );
      expect(kit.material(WaterfrontColors.gold), same(material));
      expect(
        kit.material(WaterfrontColors.gold, glow: true),
        isNot(same(material)),
      );
    },
  );

  test('beams connect their supplied endpoints in all axes', () {
    final kit = testMeshes();
    final a = Vector3(4, 2, 7);
    final b = Vector3(-3, 19, -8);
    final beam = kit.beam(
      Node(),
      a,
      b,
      0.1,
      kit.material(WaterfrontColors.white),
    );
    final transform = beam.children.single.globalTransform;
    expect(
      (transform.transform3(Vector3(0, -0.5, 0)) - a).length,
      lessThan(1e-5),
    );
    expect(
      (transform.transform3(Vector3(0, 0.5, 0)) - b).length,
      lessThan(1e-5),
    );
  });
}
