import 'dart:math' as math;

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_geography.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_prop_meshes.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_road_mesh.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_timeline.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_water.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_meshes.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// The reference's waterfront composition, built entirely from 3D solids.
/// Static scenery is isolated so it can be instanced without freezing props.
class WaterfrontEnvironment {
  WaterfrontEnvironment(this.kit, {this.deckMaterial, this.waterMaterial}) {
    _buildBanks();
    _buildStage();
    _buildCity();
    _buildBridge();
    _buildYacht();
    _buildHelicopter();
    final waterColor = WaterfrontMeshes.linear(WaterfrontColors.foam);
    final water = PhysicallyBasedMaterial()
      ..baseColorFactor = Vector4(
        waterColor.x * 0.66,
        waterColor.y * 0.66,
        waterColor.z * 0.66,
        1,
      )
      ..roughnessFactor = 0.28
      ..metallicFactor = 0.45;
    kit.box(
      stationary,
      Vector3(0, -0.75, -100),
      Vector3(20000, 0.5, 20000),
      waterMaterial ?? water,
      name: 'lagoon',
    );
    update(0);
  }

  final WaterfrontMeshes kit;
  final Material? deckMaterial;
  final Material? waterMaterial;
  final stationary = Node(name: 'waterfront');
  final yacht = Node(name: 'yacht');
  final moorings = Node(name: 'yacht-moorings');
  final _yachtNavigationLights = <(Node, Vector3, double, double)>[];
  final _mooringLines = <(Node, Vector3, Vector3)>[];
  static final _yachtBerth = Vector3(-16, 0, -16.65);
  final helicopter = Node(name: 'helicopter');
  final rotor = Node(name: 'main-rotor');
  final tailRotor = Node(name: 'tail-rotor');
  final aircraftBeacon = Node(name: 'aircraft-anticollision-beacon');
  final warningLights = Node(name: 'red-obstruction-lights');
  final _beaconMaterial = UnlitMaterial()
    ..baseColorFactor = Vector4(4, 0.006, 0.002, 1);

  void _beacon(Vector3 position) {
    kit.ball(
      warningLights,
      position,
      Vector3.all(0.65),
      _beaconMaterial,
      name: 'red-warning-light',
    );
  }

  void _buildStage() {
    final wood = kit.material(WaterfrontColors.wood);
    final woodLight = kit.material(WaterfrontColors.woodLight);
    final metal = kit.material(WaterfrontColors.ink);
    final gold = kit.material(WaterfrontColors.gold, glow: true);
    final stage = Node(name: 'front-stage');
    stationary.add(stage);
    kit.box(stage, Vector3(0, 0.65, 0), Vector3(28, 1.05, 18), wood);
    for (var i = 0; i < 40; i++) {
      kit.box(
        stage,
        Vector3(-13.65 + i * 0.7, 1.17, 0),
        Vector3(0.675, 0.06, 18),
        deckMaterial ?? (i % 3 == 0 ? woodLight : wood),
      );
      for (var j = 0; j < 3; j++) {
        kit.box(
          stage,
          Vector3(-13.65 + i * 0.7, 1.205, -7 + j * 6 + (i % 2) * 2),
          Vector3(0.67, 0.006, 0.018),
          metal,
        );
      }
    }
    kit.box(stage, Vector3(0, 0.95, 9.02), Vector3(27.8, 0.07, 0.07), gold);
    for (final side in [-1.0, 1.0]) {
      for (final z in [-7.5, -2.0, 4.0]) {
        kit
          ..box(
            stage,
            Vector3(side * 13, 1.9, z),
            Vector3(0.32, 1.4, 0.32),
            woodLight,
          )
          ..ball(stage, Vector3(side * 13, 2.6, z), Vector3.all(0.45), gold);
      }
      kit.box(
        stage,
        Vector3(side * 13, 2.2, -2),
        Vector3(0.18, 0.16, 12),
        wood,
      );
      _palm(stage, side * 11.6, -5.7, side);
      kit.box(
        stage,
        Vector3(side * 6.8, 2.1, -3),
        Vector3(1.3, 1.8, 1),
        metal,
        name: 'speaker',
      );
      for (final y in [1.65, 2.35]) {
        kit.ball(
          stage,
          Vector3(side * 6.8, y, -2.48),
          Vector3(0.83, 0.83, 0.12),
          kit.material(WaterfrontColors.tower),
        );
      }
    }
    // Shore-attached walkway connects the stage's rear corner to the yacht.
    _strip(
      stage,
      Vector3(-11, 1.15, -7),
      Vector3(-16, 1.15, -12),
      2.5,
      0.4,
      woodLight,
    );
    kit.box(
      stage,
      Vector3(-17, 1.15, -12),
      Vector3(20, 0.4, 2.5),
      woodLight,
      name: 'yacht-pier',
    );
    for (final x in [-8.0, -13.0, -18.0, -23.0, -26.0]) {
      kit
        ..box(stage, Vector3(x, 0.6, -12.9), Vector3(0.35, 2.4, 0.35), wood)
        ..ball(
          stage,
          Vector3(x, 1.85, -12.9),
          Vector3(0.45, 0.15, 0.45),
          metal,
        );
    }
    // The venue attaches to the north bank; a path continues inland.
    _strip(
      stage,
      Vector3(10, 0.95, 8),
      Vector3(12, 0.95, 18),
      3,
      0.15,
      woodLight,
    );
  }

  void _palm(Node parent, double x, double z, double lean) {
    final trunk = kit.material(WaterfrontColors.woodLight);
    final leaf = kit.material(WaterfrontColors.leaf);
    var at = Vector3(x, 1.2, z);
    for (var i = 0; i < 8; i++) {
      final next = at + Vector3(lean * 0.16, 1, 0);
      kit.beam(parent, at, next, 0.42 - i * 0.025, trunk);
      at = next;
    }
    for (var i = 0; i < 9; i++) {
      final angle = i * 2 * math.pi / 9;
      var tip = at;
      for (var j = 0; j < 4; j++) {
        final next =
            at +
            Vector3(
              math.cos(angle) * (j + 1) * 0.95,
              0.7 - j * j * 0.19,
              math.sin(angle) * (j + 1) * 0.95,
            );
        kit
            .ball(
              parent,
              (tip + next) * 0.5,
              Vector3(0.55 - j * 0.09, (next - tip).length + 0.3, 0.09),
              leaf,
            )
            .rotation = Quaternion.fromTwoVectors(
          Vector3(0, 1, 0),
          next - tip,
        );
        tip = next;
      }
    }
  }

  void _buildBanks() {
    final ground = kit.material(WaterfrontColors.ground);
    final seawall = kit.material(WaterfrontColors.concrete);
    for (final entry in WaterfrontGeography.banks.entries) {
      kit.land(stationary, 'land-${entry.key}', entry.value, ground);
      // Retaining walls expose the real water/land boundary in aerial views.
      final bank = entry.value;
      for (var i = 0; i < bank.length; i++) {
        final a = bank[i];
        final b = bank[(i + 1) % bank.length];
        _strip(stationary, a, b, 0.65, 1.65, seawall);
      }
    }
    for (final entry in WaterfrontGeography.roads.entries) {
      final road = Node(name: entry.key);
      stationary.add(road);
      _road(road, entry.value, width: entry.key.contains('street') ? 4 : 6.2);
    }
    for (final landing in [
      WaterfrontGeography.ikoyiLanding,
      WaterfrontGeography.lekkiLanding,
    ]) {
      // Circular junctions join the bridge ramps to the avenues on each bank.
      for (var i = 0; i < 48; i++) {
        Vector3 at(int step) =>
            landing +
            Vector3(
              7 * math.cos(step * math.pi / 24),
              0.015,
              7 * math.sin(step * math.pi / 24),
            );
        _strip(
          stationary,
          at(i),
          at(i + 1),
          4.6,
          0.15,
          kit.material(WaterfrontColors.road),
        );
      }
      kit.ball(
        stationary,
        landing + Vector3(0, 0.22, 0),
        Vector3(9, 0.5, 9),
        ground,
      );
    }
  }

  /// A horizontal-width ribbon segment; pitch follows the approach's grade.
  void _strip(
    Node parent,
    Vector3 a,
    Vector3 b,
    double width,
    double depth,
    Material material,
  ) {
    final delta = b - a;
    final length = delta.length;
    kit
            .box(
              parent,
              (a + b) * 0.5 - Vector3(0, depth / 2, 0),
              Vector3(width, depth, length + 0.06),
              material,
            )
            .rotation =
        Quaternion.axisAngle(Vector3(0, 1, 0), math.atan2(delta.x, delta.z)) *
        Quaternion.axisAngle(Vector3(1, 0, 0), -math.asin(delta.y / length));
  }

  void _road(Node parent, List<Vector3> path, {double width = 6.2}) {
    final asphalt = kit.material(WaterfrontColors.road);
    final marking = kit.material(WaterfrontColors.cream);
    final road = WaterfrontRoadMesh(path, width);
    kit
      ..sculpt(parent, road.asphalt, asphalt, name: 'joined-pavement')
      ..sculpt(parent, road.markings, marking, name: 'inlaid-lane-markings');
  }

  void _buildCity() {
    final stone = kit.material(WaterfrontColors.stone);
    final glass = kit.material(WaterfrontColors.glass, roughness: 0.28);
    final walls = [
      kit.material(WaterfrontColors.concrete),
      kit.material(WaterfrontColors.tower),
      kit.material(WaterfrontColors.limestone),
      kit.material(WaterfrontColors.terracotta),
    ];
    final roofs = [kit.material(WaterfrontColors.roof), stone];
    final windows = [
      kit.material(WaterfrontColors.gold, glow: true),
      kit.material(WaterfrontColors.teal, glow: true),
    ];
    final rng = math.Random(42);
    var index = 0;
    // Predominantly low-rise blocks, with a taller cluster inland on Ikoyi.
    // Parcel corners and road clearance prevent buildings growing in water
    // or across avenues. The performance venue has its own clear parcel.
    for (var east = -330.0; east < 1070; east += 42) {
      for (var south = -280.0; south < 740; south += 44) {
        final at = WaterfrontGeography.point(
          east + rng.nextDouble() * 8,
          south + rng.nextDouble() * 8,
        );
        final width = 5.0 + rng.nextDouble() * 4;
        final depth = 6.0 + rng.nextDouble() * 4;
        if (at.x.abs() < 44 && at.z > -16 && at.z < 33) continue;
        if (WaterfrontGeography.distanceToRoad(at) <
            math.max(width, depth) / 2 + 4.5) {
          continue;
        }
        if (![-1.0, 1.0].every(
          (x) => [-1.0, 1.0].every(
            (z) => WaterfrontGeography.isLand(
              at + Vector3(x * (width / 2 + 2), 0, z * (depth / 2 + 2)),
            ),
          ),
        )) {
          continue;
        }
        final tall = east < 120 && south < 150 && index % 3 == 0;
        final height = tall ? 19.0 + rng.nextInt(29) : 3.0 + rng.nextInt(9);
        final building = Node(
          name: 'building-${tall ? 'tower' : 'low'}-${index++}',
          localTransform: Matrix4.translation(at),
        );
        stationary.add(building);
        final style = index % 4;
        final tiers = <(double, double, double, double)>[
          if (tall && style == 0) ...[
            (0, height * 0.65, width, depth),
            (height * 0.65, height * 0.23, width * 0.78, depth * 0.78),
            (height * 0.88, height * 0.12, width * 0.52, depth * 0.56),
          ] else if (tall && style == 1) ...[
            (0, height * 0.15, width, depth),
            (height * 0.15, height * 0.85, width * 0.65, depth * 0.72),
          ] else if (!tall && style == 2) ...[
            (0, height * 0.65, width, depth),
            (height * 0.65, height * 0.35, width * 0.64, depth * 0.72),
          ] else
            (0, height, width, depth),
        ];
        final facade = tall
            ? [
                glass,
                kit.material(WaterfrontColors.blueGlass),
                walls[0],
                walls[1],
              ][style]
            : walls[index % walls.length];
        for (final tier in tiers) {
          final (bottom, rise, w, d) = tier;
          kit
            ..box(
              building,
              Vector3(0, bottom + rise / 2, 0),
              Vector3(w, rise, d),
              facade,
            )
            ..box(
              building,
              Vector3(0, bottom + rise + 0.12, 0),
              Vector3(w + 0.25, 0.24, d + 0.25),
              roofs[index % 2],
            );
          for (
            var floor = bottom + 1.5;
            floor < bottom + rise - 0.3;
            floor += 2.8
          ) {
            for (final side in [-1.0, 1.0]) {
              if (style == 2) {
                // Apartment balconies and broad dark glazing bands break up
                // the pinprick-window grid used by the office towers.
                kit
                  ..box(
                    building,
                    Vector3(0, floor, side * (d / 2 + 0.025)),
                    Vector3(w * 0.82, 1.1, 0.05),
                    glass,
                  )
                  ..box(
                    building,
                    Vector3(0, floor - 0.7, side * (d / 2 + 0.18)),
                    Vector3(w * 0.9, 0.16, 0.55),
                    walls[0],
                  );
              } else {
                for (var cell = 0; cell < 3; cell++) {
                  final lit = rng.nextDouble() > 0.4;
                  final window = lit
                      ? windows[(index + cell) % windows.length]
                      : glass;
                  kit
                    ..box(
                      building,
                      Vector3(
                        (cell - 1) * w / 3.4,
                        floor,
                        side * (d / 2 + 0.03),
                      ),
                      Vector3(w * 0.16, 1.25, 0.06),
                      window,
                    )
                    ..box(
                      building,
                      Vector3(
                        side * (w / 2 + 0.03),
                        floor,
                        (cell - 1) * d / 3.4,
                      ),
                      Vector3(0.06, 1.25, d * 0.16),
                      window,
                    );
                }
              }
            }
          }
          if (tall && style == 3) {
            for (final side in [-1.0, 1.0]) {
              kit.box(
                building,
                Vector3(side * w * 0.36, bottom + rise / 2, d / 2 + 0.1),
                Vector3(0.35, rise, 0.2),
                walls[0],
              );
            }
          }
        }
        if (tall && style == 1) {
          kit
            ..shape(
              building,
              kit.cone,
              Vector3(0, height + 1.0, 0),
              Vector3(width * 0.65, 2, depth * 0.72),
              roofs[0],
            )
            ..beam(
              building,
              Vector3(0, height + 1.8, 0),
              Vector3(0, height + 3.0, 0),
              0.12,
              stone,
            );
        } else if (!tall && style == 3) {
          kit.shape(
            building,
            kit.cone,
            Vector3(0, height + 0.75, 0),
            Vector3(width, 1.5, depth),
            kit.material(WaterfrontColors.terracotta),
          );
        }
        if (tall) {
          _beacon(at + Vector3(0, height + (style == 1 ? 3.2 : 1.6), 0));
        }
        if (index % 3 == 0) {
          kit.box(
            building,
            Vector3(0, height + 0.7, 0),
            Vector3(1.2, 1, 1.3),
            stone,
          );
          final tree = at + Vector3(width / 2 + 1.5, 1.8, 0);
          kit.ball(
            stationary,
            tree,
            Vector3(3, 4, 3),
            kit.material(WaterfrontColors.leaf),
          );
        }
      }
    }
  }

  void _buildBridge() {
    final concrete = kit.material(WaterfrontColors.concrete);
    final cable = kit.material(WaterfrontColors.white);
    final lamp = kit.material(WaterfrontColors.gold, glow: true);
    final path = WaterfrontGeography.bridge;
    final bridge = Node(name: 'lekki-ikoyi-link-bridge');
    stationary.add(bridge);
    final deck = WaterfrontRoadMesh([
      for (final p in path) p - Vector3(0, 0.13, 0),
    ], 7.6);
    kit.sculpt(
      bridge,
      deck.slab(0.85),
      concrete,
      name: 'continuous-bridge-deck',
    );
    for (var i = 1; i < path.length; i++) {
      final a = path[i - 1];
      final b = path[i];
      final delta = b - a;
      final side = Vector3(delta.z, 0, -delta.x).normalized();
      for (final sign in [-1.0, 1.0]) {
        final edge = side * (3.65 * sign);
        _strip(
          bridge,
          a + edge + Vector3(0, 0.7, 0),
          b + edge + Vector3(0, 0.7, 0),
          0.18,
          0.5,
          concrete,
        );
        if (i % 4 == 0) {
          final base = b + edge;
          final tip = base + Vector3(0, 5, 0);
          kit
            ..beam(bridge, base, tip, 0.085, cable)
            ..beam(
              bridge,
              tip,
              tip - side * sign * 1.4 + Vector3(0, 0.35, 0),
              0.075,
              cable,
            )
            ..ball(
              bridge,
              tip - side * sign * 1.4 + Vector3(0, 0.3, 0),
              Vector3(0.55, 0.12, 0.3),
              lamp,
            );
        }
      }
      if (i % 4 == 0 && !WaterfrontGeography.isLand(b)) {
        // Support the underside, never extend the pier through the asphalt.
        // Deck top is b.y - 0.13 and its thickness is 0.85.
        final pierTop = b.y - 0.98;
        const pierBottom = -0.6;
        kit
          ..box(
            bridge,
            Vector3(b.x, (pierTop + pierBottom) / 2, b.z),
            Vector3(1.8, pierTop - pierBottom, 4.6),
            concrete,
            name: 'bridge-pier',
          )
          ..box(bridge, Vector3(b.x, 0, b.z), Vector3(3.5, 0.9, 6), concrete);
      }
    }
    _road(bridge, path);
    // The deck lands at ground level, with solid abutments inside both banks.
    for (final entry in [
      ('ikoyi-abutment', path.first),
      ('lekki-abutment', path.last),
    ]) {
      kit.box(
        bridge,
        entry.$2 - Vector3(0, 0.83, 0),
        Vector3(8, 1.4, 8),
        concrete,
        name: entry.$1,
      );
    }
    final pylon = Node(
      name: 'split-crown-pylon',
      localTransform: Matrix4.translation(WaterfrontGeography.pylon),
    );
    // Deck heading at the pylon: the cross section is perpendicular to it.
    final forward = path[1] - path[0];
    pylon.rotation = Quaternion.axisAngle(
      Vector3(0, 1, 0),
      math.atan2(forward.x, forward.z),
    );
    bridge.add(pylon);
    for (final side in [-1.0, 1.0]) {
      kit
        ..box(pylon, Vector3(side * 5.2, 0, 0), Vector3(3.5, 1.2, 5), concrete)
        ..beam(
          pylon,
          Vector3(side * 5.2, 0.3, 0),
          Vector3(side * 0.9, 26, 0),
          1.1,
          concrete,
        )
        ..beam(
          pylon,
          Vector3(side * 0.9, 26, 0),
          Vector3(side * 1.7, 31, 0),
          1.1,
          concrete,
        );
      // 7 stays in each of four fans: 28 stays, as in the reference.
      for (var i = 1; i <= 7; i++) {
        for (final direction in [-1.0, 1.0]) {
          kit.beam(
            pylon,
            Vector3(side * (0.95 + i * 0.11), 26 - i * 0.85, 0),
            Vector3(
              side * 3.3,
              WaterfrontGeography.deckTop + 0.1,
              direction * (7 + i * 3.7),
            ),
            0.085,
            cable,
          );
        }
      }
    }
    for (final side in [-1.0, 1.0]) {
      final tip = pylon.localTransform.transformed3(
        Vector3(side * 1.7, 31.6, 0),
      );
      _beacon(tip);
    }
    for (final height in [18.0, 22.0, 26.0]) {
      final halfWidth = 5.2 - 4.3 * height / 26;
      kit.beam(
        pylon,
        Vector3(-halfWidth, height, 0),
        Vector3(halfWidth, height, 0),
        0.8,
        concrete,
      );
    }
    // Toll canopy sits on the Lekki approach, leaving the roadway continuous.
    final toll = path[path.length - 7];
    kit.box(
      bridge,
      toll + Vector3(0, 4, 0),
      Vector3(9, 0.35, 4),
      concrete,
      name: 'lekki-toll-canopy',
    );
    for (final side in [-1.0, 1.0]) {
      kit.box(
        bridge,
        toll + Vector3(side * 4.2, 1.9, 0),
        Vector3(0.25, 4, 0.25),
        concrete,
      );
    }
  }

  void _buildYacht() {
    final hull = kit.material(WaterfrontColors.white, roughness: 0.3);
    final glass = kit.material(WaterfrontColors.glass, roughness: 0.18);
    final deck = kit.material(WaterfrontColors.wood);
    final cabinGlass = PhysicallyBasedMaterial()
      ..baseColorFactor = Vector4(0.022, 0.060, 0.095, 0.55)
      ..alphaMode = AlphaMode.blend
      ..roughnessFactor = 0.14
      ..metallicFactor = 0.12;
    const section = WaterfrontPropMeshes.yachtSection;
    void shell(String name, Material material, List<List<Vector3>> rings) {
      kit.sculpt(
        yacht,
        WaterfrontPropMeshes.shell(rings),
        material,
        name: name,
      );
    }

    // A flared hull with a fine bow and rounded transom; the sheer rises
    // toward the bow instead of ending in a vertical rectangular block.
    final sheer = section(y: 1.85, length: 18, width: 5.7);
    for (final p in sheer) {
      p.y += 0.28 * math.pow(math.max(p.x / 9, 0), 2);
    }
    shell('curved-hull', hull, [
      section(y: -0.45, length: 13, width: 2.5, x: -0.8),
      section(y: 0.05, length: 16.5, width: 4.8, x: -0.3),
      section(y: 0.8, length: 17.7, width: 5.55, x: -0.05),
      sheer,
    ]);
    shell('waterline', glass, [
      section(y: 0.06, length: 16.55, width: 4.85, x: -0.3),
      section(y: 0.20, length: 16.78, width: 5, x: -0.25),
    ]);
    shell('teak-deck', deck, [
      section(y: 1.87, length: 17.1, width: 5.15, x: -0.15),
      section(y: 1.90, length: 17.1, width: 5.15, x: -0.15),
    ]);
    shell('swept-cabin-glazing', cabinGlass, [
      section(y: 1.91, length: 11.4, width: 4.5, x: -1.3, bow: false),
      section(y: 2.1, length: 11.1, width: 4.45, x: -1.4, bow: false),
      section(y: 3.05, length: 8.3, width: 3.75, x: -2, bow: false),
    ]);
    shell('cabin-roof', hull, [
      section(y: 3.02, length: 10.4, width: 4.4, x: -1.7, bow: false),
      section(y: 3.17, length: 10.5, width: 4.45, x: -1.7, bow: false),
      section(y: 3.3, length: 9.9, width: 4.1, x: -1.8, bow: false),
    ]);
    shell('flybridge-glazing', cabinGlass, [
      section(y: 3.29, length: 6.4, width: 3.15, x: -2.6, bow: false),
      section(y: 4, length: 4.8, width: 2.65, x: -3, bow: false),
    ]);
    shell('flybridge-canopy', hull, [
      section(y: 3.98, length: 6.6, width: 3.6, x: -2.65, bow: false),
      section(y: 4.1, length: 6.7, width: 3.6, x: -2.65, bow: false),
      section(y: 4.21, length: 6.1, width: 3.25, x: -2.7, bow: false),
    ]);
    _buildYachtLighting(hull, deck);
    final rail = section(y: 2.52, length: 17.2, width: 5.35);
    for (var i = 0; i < rail.length; i++) {
      final p = rail[i];
      p.y += 0.28 * math.pow(math.max(p.x / 9, 0), 2);
    }
    for (var i = 0; i < rail.length; i++) {
      kit.beam(yacht, rail[i], rail[(i + 1) % rail.length], 0.035, hull);
      if (i % 4 == 0) {
        kit.beam(yacht, rail[i] - Vector3(0, 0.65, 0), rail[i], 0.035, hull);
      }
    }
    kit
      ..beam(yacht, Vector3(-3, 4.15, 0), Vector3(-3.7, 5.65, 0), 0.11, hull)
      ..beam(yacht, Vector3(-4.4, 5.4, 0), Vector3(-2.7, 5.4, 0), 0.10, hull)
      ..ball(yacht, Vector3(-3.7, 5.75, 0), Vector3(0.55, 0.36, 0.55), hull);

    // Fenders hang on the near side against the stage-side berth.
    for (final x in [-5.0, -1.0, 3.0]) {
      kit.ball(
        yacht,
        Vector3(x, 0.85, 2.98),
        Vector3(0.45, 1.1, 0.45),
        hull,
        name: 'yacht-fender',
      );
      kit.beam(
        yacht,
        Vector3(x, 2.45, 2.65),
        Vector3(x, 1.35, 2.98),
        0.045,
        deck,
      );
    }
    // Bow/stern lines stay fixed to their bollards while the boat gently bobs.
    for (final ends in [
      (Vector3(5, 1.95, 1.85), Vector3(-8, 1.85, -12.9)),
      (Vector3(-5, 1.9, 2.4), Vector3(-23, 1.85, -12.9)),
      (Vector3(1, 1.9, 2.7), Vector3(-18, 1.85, -12.9)),
    ]) {
      final line = kit.beam(moorings, ends.$1, ends.$2, 0.065, deck);
      _mooringLines.add((line, ends.$1, ends.$2));
    }
  }

  void _buildYachtLighting(Material hull, Material deck) {
    final warm = UnlitMaterial()..baseColorFactor = Vector4(2.2, 1.15, 0.42, 1);
    final upholstery = kit.material(WaterfrontColors.cream);
    final dark = kit.material(WaterfrontColors.ink);
    for (final side in [-1.0, 1.0]) {
      kit
        ..box(
          yacht,
          Vector3(-2.5, 2.12, side * 1.25),
          Vector3(4.2, 0.36, 0.62),
          upholstery,
          name: 'salon-sofa',
        )
        ..box(
          yacht,
          Vector3(-2.5, 2.39, side * 1.48),
          Vector3(4.2, 0.36, 0.17),
          upholstery,
          name: 'salon-seat-back',
        )
        ..box(
          yacht,
          Vector3(-2.5, 2.98, side * 0.95),
          Vector3(3.8, 0.035, 0.07),
          warm,
          name: 'salon-ceiling-light',
        )
        ..box(
          yacht,
          Vector3(-3, 3.96, side * 0.72),
          Vector3(2.2, 0.035, 0.055),
          warm,
          name: 'flybridge-ceiling-light',
        );
    }
    kit
      ..box(
        yacht,
        Vector3(-2.1, 2.25, 0),
        Vector3(1.8, 0.10, 1),
        deck,
        name: 'salon-table',
      )
      ..box(yacht, Vector3(-2.1, 2.07, 0), Vector3(0.18, 0.34, 0.18), hull)
      ..box(
        yacht,
        Vector3(-4.9, 2.45, 0),
        Vector3(0.12, 0.9, 2.6),
        upholstery,
        name: 'salon-partition',
      );
    final lower = WaterfrontPropMeshes.yachtSection(
      y: 2.10,
      length: 11.1,
      width: 4.45,
      x: -1.4,
      bow: false,
    );
    final upper = WaterfrontPropMeshes.yachtSection(
      y: 3.05,
      length: 8.3,
      width: 3.75,
      x: -2,
      bow: false,
    );
    for (var i = 0; i < lower.length; i += 8) {
      kit.beam(yacht, lower[i], upper[i], 0.065, hull);
    }
    for (final position in [Vector3(-2.5, 2.87, 0), Vector3(-3, 3.85, 0)]) {
      yacht.add(
        Node(
          name: 'yacht-interior-light',
          localTransform: Matrix4.translation(position),
        )..addComponent(
          SpotLightComponent(
            SpotLight(
              color: Vector3(1, 0.67, 0.34),
              intensity: 18,
              range: 5,
              direction: Vector3(0, -1, 0),
              innerConeAngle: 0.65,
              outerConeAngle: 1.2,
            ),
          ),
        ),
      );
    }
    void navigation(
      String name,
      Vector3 at,
      Vector3 color,
      double from,
      double to,
    ) {
      kit.box(
        yacht,
        at - Vector3(0, 0.07, 0),
        Vector3(0.32, 0.13, 0.22),
        dark,
        name: '$name-housing',
      );
      final emitter = kit.ball(
        yacht,
        at,
        Vector3.all(0.16),
        UnlitMaterial()
          ..baseColorFactor = Vector4(color.x * 5, color.y * 5, color.z * 5, 1),
        name: name,
      );
      _yachtNavigationLights.add((emitter, at, from, to));
    }

    // Bow is +X: port is -Z and starboard +Z. Steady sector lights.
    const sideArc = math.pi * 5 / 8;
    navigation(
      'yacht-port-red',
      Vector3(1.5, 3.17, -2.04),
      Vector3(1, 0.006, 0.001),
      -sideArc,
      0,
    );
    navigation(
      'yacht-starboard-green',
      Vector3(1.5, 3.17, 2.04),
      Vector3(0.004, 1, 0.035),
      0,
      sideArc,
    );
    navigation(
      'yacht-masthead-white',
      Vector3(-3.48, 5.42, 0),
      Vector3(1, 0.93, 0.78),
      -sideArc,
      sideArc,
    );
    // The stern sector wraps around +/- pi; handled by the visibility sampler.
    navigation(
      'yacht-stern-white',
      Vector3(-8.5, 2.36, 0),
      Vector3(1, 0.93, 0.78),
      sideArc,
      -sideArc,
    );
  }

  void _buildHelicopter() {
    final body = kit.material(WaterfrontColors.gold, roughness: 0.35);
    final glass = kit.material(WaterfrontColors.glass, roughness: 0.15);
    final metal = kit.material(WaterfrontColors.ink);
    kit
      ..ball(helicopter, Vector3.zero(), Vector3(3, 2.5, 5.4), body)
      ..ball(helicopter, Vector3(0, 0.3, 1.55), Vector3(2.8, 1.9, 2.8), glass)
      ..beam(helicopter, Vector3(0, 0, -1.7), Vector3(0, 0.8, -7), 0.45, body)
      ..box(helicopter, Vector3(0, 1.3, -6.8), Vector3(0.22, 2.7, 1.2), body)
      ..box(helicopter, Vector3(0, 0.8, -5.5), Vector3(3, 0.12, 1), body);
    for (final side in [-1.0, 1.0]) {
      kit
        ..beam(
          helicopter,
          Vector3(side, -0.7, 1),
          Vector3(side * 1.7, -1.9, 1),
          0.13,
          metal,
        )
        ..beam(
          helicopter,
          Vector3(side, -0.7, -1),
          Vector3(side * 1.7, -1.9, -1),
          0.13,
          metal,
        )
        ..box(
          helicopter,
          Vector3(side * 1.7, -1.9, 0),
          Vector3(0.18, 0.18, 5),
          metal,
        );
    }
    kit.beam(helicopter, Vector3(0, 1, 0), Vector3(0, 2.1, 0), 0.18, metal);
    helicopter.add(rotor);
    kit
      ..box(rotor, Vector3.zero(), Vector3(12, 0.09, 0.3), metal)
      ..box(rotor, Vector3.zero(), Vector3(0.3, 0.09, 12), metal);
    helicopter.add(tailRotor);
    kit
      ..box(tailRotor, Vector3.zero(), Vector3(0.08, 2.3, 0.18), metal)
      ..box(tailRotor, Vector3.zero(), Vector3(0.08, 0.18, 2.3), metal);
    helicopter.add(aircraftBeacon);
    kit.ball(
      aircraftBeacon,
      Vector3(0, 1.3, -1),
      Vector3.all(0.25),
      _beaconMaterial,
    );
  }

  void update(double seconds, {Vector3? observer}) {
    // A steady half-second flash, then 1.5 seconds completely dark. Hide the
    // emitters while off so fog cannot turn a black mesh into a visible dot.
    warningLights.visible = seconds % 2 < 0.5;
    // The aircraft uses a separate 60 flashes/minute anticollision beacon.
    aircraftBeacon.visible = seconds % 1 < 0.15;
    // Average support at four waterline points: short chop is damped by the
    // hull length while the boat heaves, pitches and rolls with the same swell.
    double height(double x, double z) => WaterfrontWater.waveAt(
      _yachtBerth.x + x,
      _yachtBerth.z + z,
      seconds,
    ).height;
    final bowPort = height(4, -1.8);
    final bowStarboard = height(4, 1.8);
    final sternPort = height(-4, -1.8);
    final sternStarboard = height(-4, 1.8);
    final heave = (bowPort + bowStarboard + sternPort + sternStarboard) / 4;
    final pitch = math.atan2(
      (bowPort + bowStarboard - sternPort - sternStarboard) / 2,
      8,
    );
    final roll = -math.atan2(
      (bowStarboard + sternStarboard - bowPort - sternPort) / 2,
      3.6,
    );
    yacht.localTransform =
        Matrix4.translation(_yachtBerth + Vector3(0, heave, 0))
          ..rotateZ(pitch)
          ..rotateX(roll);
    if (observer != null) {
      final localEye = Matrix4.inverted(
        yacht.localTransform,
      ).transformed3(observer);
      for (final light in _yachtNavigationLights) {
        final direction = localEye - light.$2;
        final bearing = math.atan2(direction.z, direction.x);
        light.$1.visible = light.$3 <= light.$4
            ? bearing >= light.$3 && bearing <= light.$4
            : bearing >= light.$3 || bearing <= light.$4;
      }
    }
    for (final line in _mooringLines) {
      final boatEnd = yacht.localTransform.transformed3(line.$2);
      final delta = line.$3 - boatEnd;
      line.$1.localTransform = Matrix4.compose(
        (boatEnd + line.$3) * 0.5,
        Quaternion.fromTwoVectors(Vector3(0, 1, 0), delta),
        Vector3.all(1),
      );
      line.$1.children.single.scale = Vector3(0.065, delta.length, 0.065);
    }
    helicopter.localTransform =
        Matrix4.translation(WaterfrontTimeline.aircraft(seconds))
          ..rotateY(WaterfrontTimeline.aircraftYaw(seconds))
          ..rotateZ(0.12);
    rotor.localTransform = Matrix4.translation(Vector3(0, 2.1, 0))
      ..rotateY(seconds * 23);
    tailRotor.localTransform = Matrix4.translation(Vector3(0.3, 1.3, -6.8))
      ..rotateX(seconds * 31);
  }
}
