import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_geography.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_timeline.dart';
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
