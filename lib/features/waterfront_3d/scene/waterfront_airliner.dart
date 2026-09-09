import 'dart:math' as math;

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_airliner.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_airliner_mesh.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_cat.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_cockpit.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_meshes.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// Independent background traffic, with a four-engine 747 silhouette.
class WaterfrontAirliner {
  WaterfrontAirliner(WaterfrontMeshes kit) {
    root
      ..add(body)
      ..add(trails);
    body
      ..add(cockpit)
      ..add(airframe)
      ..add(beacons)
      ..add(strobes);
    final white = kit.material(WaterfrontColors.white, roughness: 0.4);
    final navy = kit.material(WaterfrontColors.suit);
    final glass = kit.material(WaterfrontColors.ink, roughness: 0.3);
    kit.sculpt(
      airframe,
      WaterfrontAirlinerMesh.fuselage,
      white,
      name: '747-upper-deck-fuselage',
    );
    for (final side in [-1.0, 1.0]) {
      kit
        ..sculpt(
          airframe,
          WaterfrontAirlinerMesh.foil([
            Vector3(3, -0.45, side * 1.3),
            Vector3(-6, 0.45, side * 15),
            Vector3(-8, 0.45, side * 15),
            Vector3(-4.5, -0.45, side * 1.3),
          ], Vector3(0, 0.13, 0)),
          white,
          name: 'swept-wing',
        )
        ..sculpt(
          airframe,
          WaterfrontAirlinerMesh.foil([
            Vector3(-11.5, 0.8, side * 0.8),
            Vector3(-15, 1.6, side * 6),
            Vector3(-17, 1.6, side * 6),
            Vector3(-15, 0.8, side * 0.8),
          ], Vector3(0, 0.09, 0)),
          white,
          name: 'tailplane',
        );
      for (var engine = 0; engine < 2; engine++) {
        final at = Vector3(
          engine == 0 ? 0 : -3.4,
          -1.65,
          side * (engine == 0 ? 5.8 : 10.4),
        );
        final node = Node(
          name: 'engine-${side < 0 ? 'port' : 'starboard'}-$engine',
          localTransform: Matrix4.translation(at),
        );
        airframe.add(node);
        kit
          ..sculpt(node, WaterfrontAirlinerMesh.nacelle, white, name: 'nacelle')
          ..ball(node, Vector3(1.82, 0, 0), Vector3(0.07, 1.12, 1.12), glass)
          ..box(node, Vector3(-0.4, 1, 0), Vector3(1.4, 1.7, 0.2), white);
        _exhausts.add(at + Vector3(-1.8, 0, 0));
      }
      for (var i = 0; i < 29; i++) {
        kit.ball(
          airframe,
          WaterfrontAirlinerMesh.sideWindowPoint(-9 + i * 0.75, 0.5, side),
          Vector3(0.24, 0.28, 0.06),
          glass,
        );
      }
      for (var i = 0; i < 7; i++) {
        kit.ball(
          airframe,
          WaterfrontAirlinerMesh.sideWindowPoint(7.5 + i * 0.7, 1.65, side),
          Vector3(0.23, 0.26, 0.07),
          glass,
        );
      }
      kit.ball(
        strobes,
        Vector3(-7, 0.6, side * 15),
        Vector3.all(0.27),
        kit.material(WaterfrontColors.white, glow: true),
      );
    }
    kit.sculpt(
      airframe,
      WaterfrontAirlinerMesh.foil([
        Vector3(-10.8, 1.1, 0),
        Vector3(-14.6, 7.8, 0),
        Vector3(-17, 7.8, 0),
        Vector3(-15.8, 0.5, 0),
      ], Vector3(0, 0, 0.13)),
      navy,
      name: 'blue-tail-fin',
    );
    for (final y in [-1.65, 2.2]) {
      kit.ball(
        beacons,
        Vector3(2, y, 0),
        Vector3.all(0.28),
        UnlitMaterial()..baseColorFactor = Vector4(4, 0.006, 0.002, 1),
      );
    }
    for (var segment = 0; segment < trailSegments; segment++) {
      final material = UnlitMaterial()..alphaMode = AlphaMode.blend;
      _trailMaterials.add(material);
      for (var engine = 0; engine < 4; engine++) {
        _trailNodes.add(
          kit.ball(trails, Vector3.zero(), Vector3.all(1), material),
        );
      }
    }
    _buildCockpit(kit);
    update(0);
  }

  void _buildCockpit(WaterfrontMeshes kit) {
    final trim = kit.material(WaterfrontColors.ink);
    final upholstery = kit.material(WaterfrontColors.suit);
    WaterfrontCockpit.build(kit, cockpit);
    for (var index = 0; index < 2; index++) {
      final z = index == 0 ? -0.57 : 0.57;
      kit
        ..box(
          cockpit,
          Vector3(13.30, 1.14, z),
          Vector3(0.13, 0.65, 0.43),
          upholstery,
          name: 'pilot-seat-back',
        )
        ..box(
          cockpit,
          Vector3(13.5, 0.97, z),
          Vector3(0.50, 0.10, 0.43),
          upholstery,
          name: 'pilot-seat',
        );
      final pilot = WaterfrontCat(kit, lane: index == 0 ? 0 : 2);
      final mount = Node(
        name: '747-pilot-$index',
        localTransform: Matrix4.translation(Vector3(13.5, 1.04, z))
          ..rotateY(math.pi / 2)
          ..scaleByDouble(0.32, 0.32, 0.32, 1),
      );
      cockpit.add(mount..add(pilot.root));
      pilots.add(pilot);
      kit
        ..beam(
          cockpit,
          Vector3(14.4, 0.65, z),
          Vector3(13.78, 1.14, z),
          0.055,
          trim,
        )
        ..beam(
          cockpit,
          Vector3(13.78, 1.14, z - 0.14),
          Vector3(13.78, 1.14, z + 0.14),
          0.055,
          trim,
        );
      for (final side in [-1.0, 1.0]) {
        kit.beam(
          cockpit,
          Vector3(13.78, 1.14, z + side * 0.14),
          Vector3(13.78, 1.19, z + side * 0.14),
          0.055,
          trim,
        );
      }
    }
    cockpit.add(
      Node(localTransform: Matrix4.translation(Vector3(14.9, 1.95, 0)))
        ..addComponent(
          SpotLightComponent(
            SpotLight(
              color: Vector3(1, 0.83, 0.65),
              intensity: 2.8,
              range: 5,
              direction: Vector3(-1, -0.35, 0),
              innerConeAngle: 0.6,
              outerConeAngle: 1.2,
            ),
          ),
        ),
    );
  }

  static const trailSegments = 18;
  final cockpit = Node(
    name: '747-cockpit',
    localTransform: WaterfrontAirlinerMesh.flightDeckTransform,
  );
  final List<WaterfrontCat> pilots = [];
  final root = Node(name: '747-pass');
  final body = Node(name: 'boeing-747');
  final airframe = Node(name: '747-airframe');
  final trails = Node(name: '747-contrails');
  final beacons = Node(name: '747-red-beacons');
  final strobes = Node(name: '747-wing-strobes');
  final List<Vector3> _exhausts = [];
  final List<Node> _trailNodes = [];
  final List<UnlitMaterial> _trailMaterials = [];

  void update(double seconds) {
    final sample = WaterfrontAirlinerFlight.sample(seconds);
    root.visible = sample != null;
    if (sample == null) return;
    body
      ..visible = sample.opacity > 0
      ..localTransform = WaterfrontAirlinerFlight.transform(sample);
    for (final pilot in pilots) {
      pilot.seatPilot(seconds);
    }
    beacons.visible = sample.beacon > 0;
    strobes.visible = sample.strobe > 0;
    // Four separate wakes track earlier engine positions. The gap behind each
    // nozzle preserves the source artwork's delayed contrail formation.
    for (var segment = 0; segment < trailSegments; segment++) {
      final age = 1.5 + segment * 0.45;
      final older = seconds - age - 0.45;
      final a = older < 0 ? null : WaterfrontAirlinerFlight.sample(older);
      final b = seconds - age < 0
          ? null
          : WaterfrontAirlinerFlight.sample(seconds - age);
      final strength =
          (1 - segment / trailSegments) * sample.trailOpacity * 0.3;
      _trailMaterials[segment].baseColorFactor = Vector4(
        0.4,
        0.55,
        0.72,
        strength,
      );
      for (var engine = 0; engine < 4; engine++) {
        final node = _trailNodes[segment * 4 + engine]
          ..visible = a != null && b != null && a.opacity > 0 && b.opacity > 0;
        if (!node.visible) continue;
        final start = WaterfrontAirlinerFlight.transform(
          a!,
        ).transformed3(_exhausts[engine]);
        final end = WaterfrontAirlinerFlight.transform(
          b!,
        ).transformed3(_exhausts[engine]);
        final delta = end - start;
        final width = 0.1 + segment * 0.035;
        node.localTransform = Matrix4.compose(
          (start + end) * 0.5,
          Quaternion.fromTwoVectors(Vector3(0, 1, 0), delta),
          Vector3(width, delta.length + 0.15, width),
        );
      }
    }
  }
}
