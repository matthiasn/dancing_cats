import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_character_mesh.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_timeline.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_cat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

import 'waterfront_test_meshes.dart';

void main() {
  test(
    'inward hand gestures clear the front of the jacket across every routine',
    () {
      for (var lane = 0; lane < 3; lane++) {
        final cat = WaterfrontCat(testMeshes(), lane: lane);
        Vector3? previousLeft;
        for (
          var frame = 0;
          frame < WaterfrontDancePose.duration * 12;
          frame++
        ) {
          cat.update(frame / 12);
          final toChest = Matrix4.inverted(cat.chest.globalTransform);
          for (var i = 0; i < 2; i++) {
            final hand = toChest
                .multiplied(cat.elbows[i].globalTransform)
                .transformed3(Vector3(0, -WaterfrontDancePose.handDistance, 0));
            expect(hand.z, greaterThan(0.15));
            if (hand.x.abs() < 0.5) {
              // Jacket depth plus the paw's rear extent, with a margin.
              expect(
                hand.z,
                greaterThan(0.40),
                reason: 'lane $lane, frame $frame, hand $i',
              );
            }
            if (i == 0) {
              if (previousLeft != null) {
                expect((hand.z - previousLeft.z).abs(), lessThan(0.20));
              }
              previousLeft = hand;
            }
          }
        }
      }
    },
  );

  test(
    'the jacket bends through the spine and the throat stays in the collar',
    () {
      final cat = WaterfrontCat(testMeshes(), lane: 1);
      final skin = cat.clothing.skin!;
      final mesh = WaterfrontCharacterMesh.suit;
      Vector3 nearest(double y) => mesh.positions.reduce((a, b) {
        double distance(Vector3 p) =>
            p.x.abs() + (p.y - y).abs() + (p.z - 0.20).abs();
        return distance(a) < distance(b) ? a : b;
      });
      final low = nearest(0.12);
      final high = nearest(0.78);
      Vector3 deform(Vector3 p) {
        final result = Vector3.zero();
        for (final weight in WaterfrontCharacterMesh.weights(p)) {
          final matrix = skin.joints[weight.$1]!.globalTransform.multiplied(
            skin.inverseBindMatrices[weight.$1],
          );
          result.add(matrix.transformed3(p) * weight.$2);
        }
        return result;
      }

      final distances = <double>[];
      final collar = descendants(
        cat.root,
      ).singleWhere((node) => node.name == 'collar-band');
      for (final seconds in [
        1.0,
        4.0,
        7.0,
        12.0,
        20.0,
        28.0,
        36.0,
        44.0,
        52.0,
        60.0,
      ]) {
        cat.update(seconds);
        distances.add((deform(high) - deform(low)).length);
        final chestInverse = Matrix4.inverted(cat.chest.globalTransform);
        final collarTop = chestInverse
            .multiplied(collar.children.single.globalTransform)
            .transformed3(Vector3(0, 0.5, 0))
            .y;
        final throatBase = WaterfrontCharacterMesh.head.positions
            .map((p) => cat.head.localTransform.transformed3(p).y)
            .reduce((a, b) => a < b ? a : b);
        // The integrated throat remains tucked into the collar without
        // sinking the whole jaw into the jacket or opening a detached gap.
        expect(throatBase - collarTop, inInclusiveRange(-0.14, -0.02));
        expect(cat.head.parent, cat.chest);
        expect(
          cat.shoulders.every((joint) => joint.parent == cat.chest),
          isTrue,
        );
      }
      distances.sort();
      // A rigid torso would preserve this distance to float precision.
      // Deformation amplitude now comes from the shared source choreography.
      expect(distances.last - distances.first, greaterThan(0.0001));
      final overlays = descendants(
        cat.root,
      ).where((node) => ['shirt', 'lapel', 'tie'].contains(node.name));
      expect(overlays, hasLength(4));
      expect(overlays.every((node) => identical(node.skin, skin)), isTrue);
    },
  );

  test('the real joint hierarchy plants feet and keeps shoes level', () {
    final cat = WaterfrontCat(testMeshes(), lane: 1);
    for (var frame = 0; frame < WaterfrontDancePose.duration * 12; frame++) {
      final seconds = frame / 12;
      cat.update(seconds);
      final pose = WaterfrontDancePose(seconds, 1);
      for (var i = 0; i < 2; i++) {
        final ankle = cat.ankles[i].globalTransform;
        final position = ankle.getTranslation();
        final leg = i == 0 ? pose.leftLeg : pose.rightLeg;
        expect(
          position.y - WaterfrontLegPose.shoeHeight,
          closeTo(WaterfrontLayout.stageTop + leg.lift, 1e-5),
        );
        final target = i == 0 ? pose.leftFoot : pose.rightFoot;
        expect(position.z, closeTo(1 + target.z, 1e-5));
        expect(position.x, closeTo(target.x, 1e-5));
        final up = ankle.getRotation().transformed(Vector3(0, 1, 0));
        expect(up.y, closeTo(1, 1e-5));
      }
    }
  });

  test(
    'seek updates arms, head and tail reproducibly without rebuilding meshes',
    () {
      final cat = WaterfrontCat(testMeshes(), lane: 0);
      final originalNodes = descendants(cat.root).toList();
      cat.update(0.71);
      final arm = cat.elbows[0].globalTransform.clone();
      final head = cat.head.globalTransform.clone();
      final tail = cat.tail.globalTransform.clone();
      cat.update(1.5);
      expect(cat.elbows[0].globalTransform, isNot(arm));
      expect(cat.head.globalTransform, isNot(head));
      expect(cat.tail.globalTransform, isNot(tail));
      cat.update(0.71);
      expect(cat.elbows[0].globalTransform, arm);
      expect(cat.head.globalTransform, head);
      expect(cat.tail.globalTransform, tail);
      expect(descendants(cat.root).toList(), originalNodes);
      expect(
        cat.root.position.x,
        closeTo(-3 + WaterfrontDancePose(0.71, 0).position.x, 1e-5),
      );
    },
  );
}
