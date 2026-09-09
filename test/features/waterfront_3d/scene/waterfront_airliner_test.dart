import 'package:dancing_cats/features/scenery/layers/distant_jet_layer.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_airliner.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_airliner_mesh.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_airliner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

import 'waterfront_test_meshes.dart';

void main() {
  test(
    'opening pass reuses source timing, crosses the skyline and replays',
    () {
      final jet = WaterfrontAirliner(testMeshes());
      expect(jet.root.visible, isFalse);
      expect(
        descendants(jet.airframe).where((n) => n.name.startsWith('engine-')),
        hasLength(4),
      );
      jet.update(5);
      final first = jet.body.localTransform.clone();
      expect(jet.body.visible, isTrue);
      final source = sampleDistantJet(5)!;
      expect(jet.body.position, WaterfrontAirlinerFlight.position(source));
      for (var t = 5.0; t < 60; t += 1) {
        jet.update(t);
        expect(jet.body.position.y, greaterThan(65));
        expect(jet.body.position.z, lessThan(-300));
        expect(
          jet.body.position.x,
          greaterThanOrEqualTo(first.getTranslation().x),
        );
      }
      jet.update(65);
      expect(jet.body.visible, isFalse);
      jet.update(120);
      expect(jet.root.visible, isFalse);
      jet.update(5);
      expect(jet.body.localTransform, first);
      jet.update(5 + WaterfrontAirlinerFlight.cycle);
      expect(jet.body.position.x, closeTo(first.getTranslation().x, 1e-4));
    },
  );

  test(
    'all four wakes follow historical positions; aircraft lights go dark',
    () {
      final jet = WaterfrontAirliner(testMeshes())..update(8.2);
      expect(jet.beacons.visible, isTrue);
      expect(jet.strobes.visible, isTrue);
      final wakes = jet.trails.children.where((n) => n.visible).toList();
      expect(wakes.length, greaterThan(4));
      for (final wake in wakes) {
        expect(wake.position.x, lessThan(jet.body.position.x));
      }
      jet.update(8.6);
      expect(jet.beacons.visible, isFalse);
      expect(jet.strobes.visible, isFalse);
    },
  );

  test('two seated pilots follow the aircraft and reproduce a paused pose', () {
    final jet = WaterfrontAirliner(testMeshes())..update(22);
    expect(jet.pilots, hasLength(2));
    final heads = [
      for (final pilot in jet.pilots) pilot.head.globalTransform.clone(),
    ];
    final inverse = Matrix4.inverted(jet.cockpit.globalTransform);
    final localHeads = [
      for (final head in heads) inverse.transformed3(head.getTranslation()),
    ];
    expect(localHeads[0].z, closeTo(-0.57, 1e-5));
    expect(localHeads[1].z, closeTo(0.57, 1e-5));
    for (final head in localHeads) {
      expect(head.x, inInclusiveRange(13, 14));
      expect(head.y, inInclusiveRange(1.4, 1.7));
    }
    jet.update(23);
    expect(jet.pilots.first.head.globalTransform, isNot(heads.first));
    jet.update(22);
    for (var i = 0; i < 2; i++) {
      expect(jet.pilots[i].head.globalTransform, heads[i]);
      expect(jet.pilots[i].tail.visible, isFalse);
    }
    expect(WaterfrontAirlinerMesh.cockpitWindows, hasLength(6));
    expect(
      jet.cockpit.children.where((n) => n.name == '747-flight-deck-fixtures'),
      hasLength(1),
    );
  });

  test(
    'six windscreen panes are flat, mirrored and above the instrument panel',
    () {
      final panes = WaterfrontAirlinerMesh.cockpitWindows;
      expect(panes, hasLength(6));
      for (final pane in panes) {
        expect(pane, hasLength(4));
        final normal = (pane[1] - pane[0])
            .cross(pane[2] - pane[0])
            .normalized();
        for (final vertex in pane) {
          expect((vertex - pane[0]).dot(normal).abs(), lessThan(1e-5));
          expect(vertex.y, inInclusiveRange(1.78, 2.08));
        }
      }
      for (var bay = 0; bay < 3; bay++) {
        final port = panes[bay * 2];
        final starboard = panes[bay * 2 + 1];
        for (final vertex in port) {
          expect(
            starboard.any(
              (p) => (p - Vector3(vertex.x, vertex.y, -vertex.z)).length < 1e-5,
            ),
            isTrue,
          );
        }
      }
    },
  );

  test('fuselage and nacelle have valid outward surfaces and unit normals', () {
    for (final mesh in [
      WaterfrontAirlinerMesh.fuselage,
      WaterfrontAirlinerMesh.nacelle,
    ]) {
      var volume = 0.0;
      for (var i = 0; i < mesh.indices.length; i += 3) {
        final a = mesh.positions[mesh.indices[i]];
        final b = mesh.positions[mesh.indices[i + 1]];
        final c = mesh.positions[mesh.indices[i + 2]];
        expect((b - a).cross(c - a).length, greaterThan(1e-6));
        volume += a.dot(b.cross(c)) / 6;
      }
      expect(volume, greaterThan(0));
      for (final normal in mesh.normals) {
        expect(normal.length, closeTo(1, 1e-5));
      }
    }
    final hull = WaterfrontAirlinerMesh.fuselage.positions;
    final upperDeck = hull
        .where((p) => p.x > 7 && p.x < 12)
        .map((p) => p.y)
        .reduce((a, b) => a > b ? a : b);
    final mainDeck = hull
        .where((p) => p.x > -4 && p.x < 4)
        .map((p) => p.y)
        .reduce((a, b) => a > b ? a : b);
    expect(upperDeck - mainDeck, greaterThan(0.8));
  });
}
