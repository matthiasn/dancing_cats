import 'dart:math' as math;

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_character_mesh.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_prop_meshes.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_timeline.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_meshes.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// Tailored, skinned clothing and a sculpted head. Rigid accessories follow
/// the same skeleton; sleeves and trousers remain continuous while dancing.
class WaterfrontCat {
  WaterfrontCat(WaterfrontMeshes kit, {required this.lane}) {
    final suit = kit.material(WaterfrontColors.suit);
    final lapel = kit.material(WaterfrontColors.glass);
    final fur = kit.material(
      lane == 2 ? WaterfrontColors.stone : WaterfrontColors.fur,
    );
    final cream = kit.material(WaterfrontColors.cream);
    final white = kit.material(WaterfrontColors.white);
    final ink = kit.material(WaterfrontColors.ink);
    final red = kit.material(WaterfrontColors.red);
    final gold = kit.material(WaterfrontColors.gold);
    root.add(torso);
    torso.add(waist);
    waist.add(chest);
    chest.add(head);
    final chestDetails = Node(
      localTransform: Matrix4.translation(Vector3(0, -0.58, 0)),
    );
    chest.add(chestDetails);
    root.add(tail);
    for (var i = 0; i < 2; i++) {
      chest.add(shoulders[i]);
      shoulders[i].add(elbows[i]);
      root.add(hips[i]);
      hips[i].add(knees[i]);
      knees[i].add(ankles[i]);
    }
    // Capture T-pose inverse binds before placing the cat in the world.
    final skin = Skin();
    _bindPose();
    skin.joints.addAll([
      root,
      torso,
      shoulders[0],
      elbows[0],
      shoulders[1],
      elbows[1],
      hips[0],
      knees[0],
      hips[1],
      knees[1],
      waist,
      chest,
    ]);
    skin.inverseBindMatrices.addAll([
      for (final joint in skin.joints) Matrix4.inverted(joint!.globalTransform),
    ]);
    clothing = kit.sculpt(
      root,
      WaterfrontCharacterMesh.suit,
      suit,
      name: 'continuous-suit',
      skin: skin,
    );

    for (final side in [-1.0, 1.0]) {
      final collar = [
        Vector3(side * 0.04, 0.85, 0.275),
        Vector3(side * 0.21, 0.90, 0.255),
        Vector3(side * 0.17, 0.74, 0.27),
      ];
      kit.panel(
        chestDetails,
        'collar',
        side > 0 ? collar.reversed.toList() : collar,
        white,
      );
    }
    // Shirt and shaped lapels lie on the jacket face rather than hovering.
    kit.panel(
      root,
      'shirt',
      [
        Vector3(-0.22, 0.86, 0.231),
        Vector3(0, 0.30, 0.237),
        Vector3(0.22, 0.86, 0.231),
      ],
      white,
      skin: skin,
    );
    for (final side in [-1.0, 1.0]) {
      final points = [
        Vector3(side * 0.06, 0.83, 0.248),
        Vector3(side * 0.24, 0.88, 0.235),
        Vector3(side * 0.32, 0.67, 0.242),
        Vector3(side * 0.20, 0.62, 0.247),
        Vector3(side * 0.22, 0.51, 0.247),
        Vector3(side * 0.025, 0.22, 0.246),
      ];
      kit.panel(
        root,
        'lapel',
        side > 0 ? points.reversed.toList() : points,
        lapel,
        skin: skin,
      );
    }
    kit
      ..panel(
        root,
        'tie',
        [
          Vector3(-0.045, 0.77, 0.26),
          Vector3(-0.055, 0.37, 0.26),
          Vector3(0, 0.29, 0.26),
          Vector3(0.055, 0.37, 0.26),
          Vector3(0.045, 0.77, 0.26),
        ],
        red,
        skin: skin,
      )
      ..ball(
        chestDetails,
        Vector3(0, 0.80, 0.258),
        Vector3(0.11, 0.10, 0.035),
        red,
      );
    for (final y in [0.08, 0.21]) {
      kit.ball(
        torso,
        Vector3(0.025, y, 0.232),
        Vector3(0.043, 0.043, 0.02),
        gold,
      );
    }
    kit
      ..box(
        torso,
        Vector3(0.23, 0.40, 0.228),
        Vector3(0.15, 0.025, 0.016),
        lapel,
      )
      ..ball(
        chestDetails,
        Vector3(0, 0.90, 0),
        Vector3(0.36, 0.16, 0.34),
        white,
        name: 'collar-band',
      )
      ..sculpt(
        head,
        WaterfrontCharacterMesh.head,
        fur,
        name: 'head-with-integrated-ears',
      );
    for (final side in [-1.0, 1.0]) {
      final ear = [
        Vector3(side * 0.25, 0.30, 0.125),
        Vector3(side * 0.423, 0.29, 0.125),
        Vector3(side * 0.391, 0.575, 0.125),
      ];
      kit
        ..panel(
          head,
          'inner-ear',
          side > 0 ? ear : ear.reversed.toList(),
          cream,
        )
        ..ball(
          head,
          Vector3(side * 0.19, 0.025, 0.292),
          Vector3(0.285, 0.30, 0.08),
          cream,
        )
        ..ball(
          head,
          Vector3(side * 0.18, 0.023, 0.331),
          Vector3(0.15, 0.205, 0.035),
          ink,
        )
        ..ball(
          head,
          Vector3(side * 0.16, 0.078, 0.35),
          Vector3(0.042, 0.052, 0.016),
          white,
        )
        ..ball(
          head,
          Vector3(side * 0.11, -0.165, 0.304),
          Vector3(0.265, 0.18, 0.105),
          cream,
        )
        ..beam(
          head,
          Vector3(side * 0.08, 0.225, 0.261),
          Vector3(side * 0.19, 0.242, 0.252),
          0.027,
          ink,
        )
        ..beam(
          head,
          Vector3(side * 0.19, 0.242, 0.252),
          Vector3(side * 0.29, 0.195, 0.249),
          0.027,
          ink,
        );
      for (var line = 0; line < 3; line++) {
        kit.beam(
          head,
          Vector3(side * 0.24, -0.15 - line * 0.022, 0.30),
          Vector3(side * 0.50, -0.11 - line * 0.065, 0.27),
          0.009,
          ink,
        );
      }
    }
    kit
      ..ball(head, Vector3(0, -0.245, 0.265), Vector3(0.23, 0.105, 0.10), cream)
      ..panel(head, 'nose', [
        Vector3(-0.063, -0.115, 0.37),
        Vector3(0, -0.178, 0.38),
        Vector3(0.063, -0.115, 0.37),
      ], ink)
      ..beam(
        head,
        Vector3(0, -0.17, 0.369),
        Vector3(0, -0.208, 0.357),
        0.012,
        ink,
      )
      ..beam(
        head,
        Vector3(-0.065, -0.205, 0.353),
        Vector3(0, -0.22, 0.36),
        0.012,
        ink,
      )
      ..beam(
        head,
        Vector3(0, -0.22, 0.36),
        Vector3(0.065, -0.205, 0.353),
        0.012,
        ink,
      );

    for (var i = 0; i < 2; i++) {
      final side = i == 0 ? -1.0 : 1.0;
      kit
        ..box(
          elbows[i],
          Vector3(0, -0.485, 0),
          Vector3(0.22, 0.105, 0.22),
          white,
        )
        ..ball(
          elbows[i],
          Vector3(0, -0.585, 0),
          Vector3(0.25, 0.29, 0.185),
          fur,
        )
        ..ball(
          elbows[i],
          Vector3(-side * 0.105, -0.55, 0.015),
          Vector3(0.13, 0.17, 0.145),
          fur,
        )
        ..sculpt(
          ankles[i],
          WaterfrontPropMeshes.shoeUpper,
          red,
          name: 'sneaker-upper',
        )
        ..sculpt(
          ankles[i],
          WaterfrontPropMeshes.shoeSole,
          white,
          name: 'rounded-sole',
        );
      for (var lace = 0; lace < 3; lace++) {
        kit.box(
          ankles[i],
          Vector3(0, 0.139 - lace * 0.012, 0.035 + lace * 0.04),
          Vector3(0.14, 0.018, 0.016),
          cream,
        );
      }
    }
    // Overlapping short tail links read as a continuous curved tail.
    var segment = tail;
    for (var i = 0; i < 8; i++) {
      final next = Node(
        localTransform: Matrix4.translation(Vector3(0, 0, -0.14))
          ..rotateX(-0.16),
      );
      segment.add(next);
      kit.ball(
        next,
        Vector3.zero(),
        Vector3(0.14, 0.14, 0.27),
        i % 3 == 0 ? lapel : fur,
      );
      segment = next;
    }
    update(0);
  }

  final int lane;
  final Node root = Node(name: 'dancing-cat');
  final Node torso = Node(name: 'torso');
  final Node waist = Node(name: 'waist');
  final Node chest = Node(name: 'chest');
  final Node head = Node(name: 'head');
  final Node tail = Node(name: 'tail');
  late final Node clothing;
  final shoulders = [Node(name: 'left-shoulder'), Node(name: 'right-shoulder')];
  final elbows = [Node(name: 'left-elbow'), Node(name: 'right-elbow')];
  final hips = [Node(name: 'left-hip'), Node(name: 'right-hip')];
  final knees = [Node(name: 'left-knee'), Node(name: 'right-knee')];
  final ankles = [Node(name: 'left-ankle'), Node(name: 'right-ankle')];

  void _bindPose() {
    waist.position = Vector3(0, 0.20, 0);
    chest.position = Vector3(0, 0.38, 0);
    for (var i = 0; i < 2; i++) {
      final side = i == 0 ? -1.0 : 1.0;
      shoulders[i].localTransform = Matrix4.translation(
        Vector3(side * 0.44, 0.20, 0),
      )..rotateZ(side * math.pi / 2);
      elbows[i].position = Vector3(0, -0.54, 0);
      hips[i].position = Vector3(side * 0.21, 0, 0);
      knees[i].position = Vector3(0, -WaterfrontLegPose.length, 0);
      ankles[i].position = Vector3(0, -WaterfrontLegPose.length, 0);
    }
  }

  /// A seated flight-deck pose in the cat's local frame (+Z forward).
  void seatPilot(double seconds) {
    root.localTransform = Matrix4.identity();
    torso.localTransform = Matrix4.identity();
    waist.localTransform = Matrix4.translation(Vector3(0, 0.20, 0));
    chest.localTransform = Matrix4.translation(Vector3(0, 0.38, 0));
    head.localTransform = Matrix4.translation(Vector3(0, 0.85, 0))
      ..rotateY(0.08 * math.sin(seconds * 0.55 + lane));
    tail.visible = false;
    for (var i = 0; i < 2; i++) {
      final side = i == 0 ? -1.0 : 1.0;
      shoulders[i].localTransform = Matrix4.translation(
        Vector3(side * 0.44, 0.20, 0),
      )..rotateX(-0.55);
      elbows[i].localTransform = Matrix4.translation(Vector3(0, -0.54, 0))
        ..rotateX(-1.02);
      hips[i].localTransform = Matrix4.translation(Vector3(side * 0.21, 0, 0))
        ..rotateX(-math.pi / 2);
      knees[i].localTransform = Matrix4.translation(
        Vector3(0, -WaterfrontLegPose.length, 0),
      )..rotateX(math.pi / 2);
      ankles[i].localTransform = Matrix4.translation(
        Vector3(0, -WaterfrontLegPose.length, 0),
      );
    }
  }

  void update(double seconds) {
    final pose = WaterfrontDancePose(seconds, lane);
    root.localTransform = Matrix4.translation(
      Vector3(
        WaterfrontLayout.dancerXs[lane] + pose.position.x,
        WaterfrontLayout.stageTop + pose.hipHeight,
        (lane == 1 ? 1 : 0) + pose.position.z,
      ),
    )..rotateY(pose.heading);
    torso.localTransform = Matrix4.identity()..rotateZ(pose.rootLean);
    waist.localTransform = Matrix4.translation(Vector3(0, 0.20, 0))
      ..rotateZ(pose.waistLean);
    chest.localTransform = Matrix4.translation(Vector3(0, 0.38, 0))
      ..rotateZ(pose.chestLean);
    // A short throat is sculpted into the jaw and seated inside the collar.
    head.localTransform = Matrix4.translation(Vector3(0, 0.85, 0))
      ..rotateZ(pose.headTilt);
    tail.localTransform = Matrix4.translation(Vector3(0, -0.07, -0.23))
      ..rotateY(pose.tail);
    for (var i = 0; i < 2; i++) {
      final side = i == 0 ? -1.0 : 1.0;
      shoulders[i].localTransform =
          Matrix4.translation(
              Vector3(side * 0.44, 0.20, 0),
            )
            ..rotateZ(i == 0 ? pose.leftArm : pose.rightArm)
            ..rotateX(-WaterfrontDancePose.armForwardTilt);
      elbows[i].localTransform = Matrix4.translation(Vector3(0, -0.54, 0))
        ..rotateZ(i == 0 ? pose.leftElbow : pose.rightElbow)
        ..rotateX(-(i == 0 ? pose.leftElbowPitch : pose.rightElbowPitch));
      final leg = i == 0 ? pose.leftLeg : pose.rightLeg;
      hips[i]
        ..position = Vector3(side * 0.21, 0, 0)
        ..rotation = leg.hipRotation;
      knees[i]
        ..position = Vector3(0, -WaterfrontLegPose.length, 0)
        ..rotation = leg.kneeRotation;
      ankles[i]
        ..position = Vector3(0, -WaterfrontLegPose.length, 0)
        ..rotation = leg.ankleRotation;
    }
  }
}
