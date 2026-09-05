import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_character_mesh.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_geography.dart';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// Shared geometry and materials for the independent waterfront model kit.
/// Inject empty geometry in tests; only [WaterfrontMeshes.gpu] uploads meshes.
class WaterfrontMeshes {
  WaterfrontMeshes({
    required this.cube,
    required this.sphere,
    required this.cone,
    required this.surfaceGeometry,
    required this.characterGeometry,
  });

  factory WaterfrontMeshes.gpu() => WaterfrontMeshes(
    cube: CuboidGeometry(Vector3.all(1)),
    sphere: SphereGeometry(segments: 24),
    cone: CylinderGeometry(topRadius: 0, radialSegments: 4),
    characterGeometry: (data, {required skinned}) {
      if (skinned) {
        assert(
          data.positions.length < 65536,
          'Character geometry exceeds 16-bit index capacity',
        );
        return SkinnedGeometry()..uploadVertexData(
          data.skinnedVertices().buffer.asByteData(),
          data.positions.length,
          Uint16List.fromList(data.indices).buffer.asByteData(),
        );
      }
      return MeshGeometry.fromArrays(
        positions: Float32List.fromList([
          for (final p in data.positions) ...[p.x, p.y, p.z],
        ]),
        normals: Float32List.fromList([
          for (final n in data.normals) ...[n.x, n.y, n.z],
        ]),
        indices: data.indices,
      );
    },
    surfaceGeometry: (points, indices) {
      final normal = (points[indices[1]] - points[indices[0]])
          .cross(points[indices[2]] - points[indices[0]])
          .normalized();
      final builder = GeometryBuilder()..normal(normal);
      points.forEach(builder.addVertex);
      for (var i = 0; i < indices.length; i += 3) {
        builder.addTriangle(indices[i], indices[i + 1], indices[i + 2]);
      }
      return builder.build();
    },
  );

  final Geometry cube;
  final Geometry sphere;
  final Geometry cone;
  final Geometry Function(WaterfrontCharacterMesh, {required bool skinned})
  characterGeometry;
  final Map<(WaterfrontCharacterMesh, bool), Geometry> _characters = {};

  Node sculpt(
    Node parent,
    WaterfrontCharacterMesh data,
    Material material, {
    required String name,
    Skin? skin,
  }) {
    final geometry = _characters.putIfAbsent((
      data,
      skin != null,
    ), () => characterGeometry(data, skinned: skin != null));
    final node = Node(name: name, mesh: Mesh(geometry, material))..skin = skin;
    parent.add(node);
    return node;
  }

  Node panel(
    Node parent,
    String name,
    List<Vector3> points,
    Material material, {
    Skin? skin,
  }) {
    if (skin != null) {
      return sculpt(
        parent,
        WaterfrontCharacterMesh.clothingPanel(points),
        material,
        name: name,
        skin: skin,
      );
    }
    final geometry = surfaceGeometry(points, [
      for (var i = 1; i < points.length - 1; i++) ...[0, i, i + 1],
    ]);
    final node = Node(name: name, mesh: Mesh(geometry, material));
    parent.add(node);
    return node;
  }

  final Geometry Function(List<Vector3>, List<int>) surfaceGeometry;

  Node land(Node parent, String name, List<Vector3> points, Material material) {
    final geometry = surfaceGeometry(
      points,
      WaterfrontGeography.triangulate(points),
    );
    final node = Node(name: name, mesh: Mesh(geometry, material));
    parent.add(node);
    return node;
  }

  final Map<(Color, bool, double), Material> _materials = {};

  static Vector4 linear(Color color) {
    double channel(double c) => c <= 0.04045
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    return Vector4(
      channel(color.r),
      channel(color.g),
      channel(color.b),
      color.a,
    );
  }

  Material material(Color color, {bool glow = false, double roughness = 0.7}) =>
      _materials.putIfAbsent((color, glow, roughness), () {
        if (glow) {
          final c = linear(color);
          return UnlitMaterial()
            ..baseColorFactor = Vector4(c.x * 2, c.y * 2, c.z * 2, 1);
        }
        return PhysicallyBasedMaterial()
          ..baseColorFactor = linear(color)
          ..roughnessFactor = roughness
          ..metallicFactor = 0;
      });

  /// Unscaled attachment frame, with scale confined to its mesh child.
  Node shape(
    Node parent,
    Geometry geometry,
    Vector3 at,
    Vector3 size,
    Material material, {
    String? name,
  }) {
    final anchor =
        Node(name: name ?? '', localTransform: Matrix4.translation(at))..add(
          Node(
            mesh: Mesh(geometry, material),
            localTransform: Matrix4.diagonal3(size),
          ),
        );
    parent.add(anchor);
    return anchor;
  }

  Node box(
    Node parent,
    Vector3 at,
    Vector3 size,
    Material material, {
    String? name,
  }) => shape(parent, cube, at, size, material, name: name);

  Node ball(
    Node parent,
    Vector3 at,
    Vector3 size,
    Material material, {
    String? name,
  }) => shape(parent, sphere, at, size, material, name: name);

  /// A solid beam whose long Y axis connects arbitrary endpoints.
  Node beam(
    Node parent,
    Vector3 a,
    Vector3 b,
    double width,
    Material material,
  ) {
    final delta = b - a;
    final length = delta.length;
    final node = box(
      parent,
      (a + b) * 0.5,
      Vector3(width, length, width),
      material,
    );
    if (length > 0) {
      node.rotation = Quaternion.fromTwoVectors(Vector3(0, 1, 0), delta);
    }
    return node;
  }

  /// Consolidate stationary scenery by shared geometry/material identity.
  /// Animated rigs live outside this root and retain their joint hierarchy.
  void instanceStatic(Node root) {
    final batches = <(Geometry, Material), InstancedMesh>{};
    void visit(Node node, Matrix4 parent) {
      final transform = parent.multiplied(node.localTransform);
      final mesh = node.mesh;
      if (mesh != null) {
        for (final primitive in mesh.primitives) {
          batches
              .putIfAbsent(
                (primitive.geometry, primitive.material),
                () => InstancedMesh(
                  geometry: primitive.geometry,
                  material: primitive.material,
                ),
              )
              .addInstance(transform);
        }
      }
      for (final child in node.children) {
        visit(child, transform);
      }
    }

    for (final child in root.children) {
      visit(child, Matrix4.identity());
    }
    root.removeAll();
    for (final batch in batches.values) {
      root.add(Node()..addComponent(InstancedMeshComponent(batch)));
    }
  }
}

/// Scene art colours, deliberately independent of both the old scenery and UI.
abstract final class WaterfrontColors {
  static const sky = Color(0xFF12305C);
  static const horizon = Color(0xFF3A526B);
  static const ground = Color(0xFF344C43);
  static const road = Color(0xFF222C35);
  static const roof = Color(0xFF956E60);
  static const concrete = Color(0xFFB4AA94);
  static const water = Color(0xFF123847);
  static const foam = Color(0xFF355666);
  static const stone = Color(0xFF65798C);
  static const tower = Color(0xFF30465E);
  static const limestone = Color(0xFFB4AD99);
  static const blueGlass = Color(0xFF3B6984);
  static const terracotta = Color(0xFF926854);
  static const glass = Color(0xFF102A42);
  static const wood = Color(0xFF704C38);
  static const woodLight = Color(0xFF987352);
  static const gold = Color(0xFFFFC874);
  static const cream = Color(0xFFFFE9C2);
  static const white = Color(0xFFE7EFF4);
  static const teal = Color(0xFF5ED4B7);
  static const violet = Color(0xFFBF8CEE);
  static const suit = Color(0xFF24365B);
  static const ink = Color(0xFF091322);
  static const red = Color(0xFFC9545F);
  static const fur = Color(0xFFDB974B);
  static const leaf = Color(0xFF24675A);
}
