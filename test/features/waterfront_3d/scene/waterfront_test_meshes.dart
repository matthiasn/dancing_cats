import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_meshes.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// CPU-only bounds permit real hierarchy/transform tests without GPU uploads.
WaterfrontMeshes testMeshes() {
  Geometry unit() => UnskinnedGeometry()
    ..setLocalBounds(Aabb3.minMax(Vector3.all(-0.5), Vector3.all(0.5)), null);
  return WaterfrontMeshes(
    cube: unit(),
    sphere: unit(),
    cone: unit(),
    surfaceGeometry: (points, indices) => unit(),
    characterGeometry: (data, {required skinned}) => unit(),
  );
}

Iterable<Node> descendants(Node node) sync* {
  yield node;
  for (final child in node.children) {
    yield* descendants(child);
  }
}
