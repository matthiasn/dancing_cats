import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_geography.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_timeline.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_water.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_environment.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

import 'waterfront_test_meshes.dart';

void main() {
  test(
    'bridge lands on banks and neighborhoods stay on land off roads',
    () {
      final environment = WaterfrontEnvironment(testMeshes());
      final nodes = descendants(environment.stationary).toList();
      final towers = nodes
          .where((node) => node.name.startsWith('building-'))
          .toList();
      expect(towers.length, greaterThan(150));
      expect(
        nodes.where((node) => node.name.startsWith('land-')),
        hasLength(3),
      );
      for (final name in ['ikoyi-abutment', 'lekki-abutment']) {
        final abutment = nodes.singleWhere((node) => node.name == name);
        expect(WaterfrontGeography.isLand(abutment.position), isTrue);
        final top = abutment.children.single.globalTransform.transformed3(
          Vector3(0, 0.5, 0),
        );
        expect(top.y, lessThan(WaterfrontGeography.roadTop - 0.1));
      }
      final piers = nodes.where((node) => node.name == 'bridge-pier');
      expect(piers, isNotEmpty);
      for (final pier in piers) {
        final top = pier.children.single.globalTransform.transformed3(
          Vector3(0, 0.5, 0),
        );
        final nearest = WaterfrontGeography.bridge.reduce(
          (a, b) =>
              Vector2(a.x - top.x, a.z - top.z).length2 <
                  Vector2(b.x - top.x, b.z - top.z).length2
              ? a
              : b,
        );
        expect(top.y, closeTo(nearest.y - 0.98, 1e-4));
      }
      expect(WaterfrontGeography.isLand(environment.yacht.position), isFalse);
      for (final tower in towers) {
        expect(WaterfrontGeography.isLand(tower.position), isTrue);
        expect(
          WaterfrontGeography.distanceToRoad(tower.position),
          greaterThan(7),
        );
        for (final mesh in descendants(
          tower,
        ).where((node) => node.mesh != null)) {
          final top = mesh.globalTransform.transform3(Vector3.all(0.5));
          expect(top.y, lessThanOrEqualTo(WaterfrontLayout.maxTowerHeight));
        }
      }
    },
  );

  test(
    'moored yacht follows swell across its hull and keeps both rope ends attached',
    () {
      final environment = WaterfrontEnvironment(testMeshes());
      const t = 3.25;
      environment.update(t);
      final heights = [
        for (final x in [-4.0, 4.0])
          for (final z in [-1.8, 1.8])
            WaterfrontWater.waveAt(-16 + x, -16.65 + z, t).height,
      ];
      expect(
        environment.yacht.position.y,
        closeTo(heights.reduce((a, b) => a + b) / 4, 1e-6),
      );
      final transform = environment.yacht.localTransform.clone();
      final up =
          transform.transformed3(Vector3(0, 1, 0)) - environment.yacht.position;
      expect(up.x.abs() + up.z.abs(), greaterThan(1e-5));
      expect(up.y, greaterThan(0.99));
      final boatEnds = [
        Vector3(5, 1.95, 1.85),
        Vector3(-5, 1.9, 2.4),
        Vector3(1, 1.9, 2.7),
      ];
      final pierEnds = [
        Vector3(-8, 1.85, -12.9),
        Vector3(-23, 1.85, -12.9),
        Vector3(-18, 1.85, -12.9),
      ];
      for (var i = 0; i < 3; i++) {
        final rope =
            environment.moorings.children[i].children.single.globalTransform;
        expect(
          (rope.transformed3(Vector3(0, -0.5, 0)) -
                  transform.transformed3(boatEnds[i]))
              .length,
          lessThan(1e-4),
        );
        expect(
          (rope.transformed3(Vector3(0, 0.5, 0)) - pierEnds[i]).length,
          lessThan(1e-4),
        );
      }
      environment
        ..update(40)
        ..update(t);
      expect(environment.yacht.localTransform, transform);
    },
  );

  test(
    'yacht cabin lights are retained and navigation sectors follow its heading',
    () {
      final environment = WaterfrontEnvironment(testMeshes());
      final nodes = descendants(environment.yacht).toList();
      expect(
        nodes.where((n) => n.name == 'yacht-interior-light'),
        hasLength(2),
      );
      final port = nodes.singleWhere((n) => n.name == 'yacht-port-red');
      final starboard = nodes.singleWhere(
        (n) => n.name == 'yacht-starboard-green',
      );
      final mast = nodes.singleWhere((n) => n.name == 'yacht-masthead-white');
      final stern = nodes.singleWhere((n) => n.name == 'yacht-stern-white');
      environment.update(3);
      void observe(Vector3 local) => environment.update(
        3,
        observer: environment.yacht.localTransform.transformed3(local),
      );
      observe(Vector3(30, 4, -30));
      expect(port.visible, isTrue);
      expect(starboard.visible, isFalse);
      expect(mast.visible, isTrue);
      expect(stern.visible, isFalse);
      observe(Vector3(30, 4, 30));
      expect(port.visible, isFalse);
      expect(starboard.visible, isTrue);
      observe(Vector3(-30, 4, 0));
      expect(port.visible, isFalse);
      expect(starboard.visible, isFalse);
      expect(mast.visible, isFalse);
      expect(stern.visible, isTrue);
    },
  );

  test('aircraft, both rotors, boat animate from the same clock', () {
    final environment = WaterfrontEnvironment(testMeshes());
    final boat = environment.yacht.localTransform.clone();
    final rotor = environment.rotor.globalTransform.clone();
    final tail = environment.tailRotor.globalTransform.clone();
    environment.update(3.25);
    expect(environment.yacht.localTransform, isNot(boat));
    expect(environment.rotor.globalTransform, isNot(rotor));
    expect(environment.tailRotor.globalTransform, isNot(tail));
    expect(environment.helicopter.position, WaterfrontTimeline.aircraft(3.25));
    environment.update(0);
    expect(environment.yacht.localTransform, boat);
    expect(environment.rotor.globalTransform, rotor);
    expect(environment.tailRotor.globalTransform, tail);
  });
}
