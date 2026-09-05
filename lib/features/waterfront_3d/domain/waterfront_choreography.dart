import 'dart:math' as math;

import 'package:dancing_cats/features/character/engine/two_bone_ik.dart';
import 'package:dancing_cats/features/character/model/clip.dart';
import 'package:dancing_cats/features/character/runtime/character_scene.dart';
import 'package:dancing_cats/features/character/samples/cat_in_suit.dart';
import 'package:vector_math/vector_math.dart';

/// Retarget the shared planar IK into the leg's forward bending plane.
/// Lateral foot placement is hip abduction; the knee remains a one-axis hinge.
class WaterfrontLegPose {
  WaterfrontLegPose(Vector3 target, {required this.lift}) {
    final down = math.sqrt(target.x * target.x + target.y * target.y);
    final solution = solveTwoBoneIk(
      shoulderX: 0,
      shoulderY: 0,
      targetX: target.z,
      targetY: down,
      upperLength: length,
      lowerLength: length,
      bendDirection: -1,
    )!;
    final flex = solution.lowerAngle - solution.upperAngle;
    // Reuse the source rig's one-way knee envelope, with its sign converted
    // from canvas rotation to forward flexion around the 3D X axis.
    final limit = WaterfrontDancePose.sourceScene.rig
        .bone(CatBones.legLowerL)!
        .rotationLimit!;
    kneeFlex = -limit.clampAngle(-flex);
    hipRotation =
        Quaternion.axisAngle(
          Vector3(0, 0, 1),
          math.atan2(target.x, -target.y),
        ) *
        Quaternion.axisAngle(
          Vector3(1, 0, 0),
          solution.upperAngle - math.pi / 2,
        );
    kneeRotation = Quaternion.axisAngle(Vector3(1, 0, 0), kneeFlex);
    ankleRotation = (hipRotation * kneeRotation).conjugated();
  }

  static const length = 0.65;
  static const shoeHeight = 0.12;
  final double lift;
  late final double kneeFlex;
  late final Quaternion hipRotation;
  late final Quaternion kneeRotation;
  late final Quaternion ankleRotation;
}

/// Adapter over the original, unchanged 2D character runtime. The shared
/// scene resolves choreography, support balance, IK, anatomical limits,
/// shoulder/spine follow and contact-aware transitions before retargeting.
class WaterfrontDancePose {
  WaterfrontDancePose(double seconds, int lane) {
    final time = (seconds.isFinite ? math.max(0, seconds) : 0) % duration;
    phrase = time ~/ phraseSeconds;
    final local = time % phraseSeconds;
    final clips = _programs[lane];
    final next = clips[phrase];
    sourceClip = local < transitionSeconds
        ? blendedClip(
            from: clips[(phrase + clips.length - 1) % clips.length],
            to: next,
            weight: local / transitionSeconds,
          )
        : next;
    sourceTime = local * next.duration / phraseSeconds;
    sourceFrame = sourceScene.frameAt(
      clip: sourceClip,
      timeSeconds: sourceTime,
    );
    final world = sourceFrame.world;
    double angle(String id) => -math.atan2(world[id]!.b, world[id]!.a);
    double segment(String from, String to) => math.atan2(
      world[to]!.tx - world[from]!.tx,
      world[to]!.ty - world[from]!.ty,
    );
    final hip = world[CatBones.hips]!;
    final left = world[CatBones.footL]!;
    final right = world[CatBones.footR]!;
    // Use the resolved source sole contacts to distinguish the supporting
    // foot from a lifted foot; flattened 3D shoes have their own sole height.
    double soleY(String id) {
      final art = sourceScene.rig.bone(id)!.drawable!;
      return world[id]!.transformPoint(art.dx, art.dy + art.height / 2).y;
    }

    final floor = math.max(soleY(CatBones.footL), soleY(CatBones.footR));
    leftFoot = Vector3(
      left.tx * scale,
      (floor - soleY(CatBones.footL)) * scale,
      0,
    );
    rightFoot = Vector3(
      right.tx * scale,
      (floor - soleY(CatBones.footR)) * scale,
      0,
    );
    final hipPivot = sourceScene.rig.bone(CatBones.legUpperL)!.pivotY;
    final desiredHeight = (floor - hip.ty - hipPivot) * scale;
    position = Vector3(hip.tx * scale, desiredHeight, 0);
    // Keep targets inside the shared IK's soft extension zone. Lowering the
    // pelvis preserves the foot contacts, instead of stretching or sinking it.
    const reach = 2 * WaterfrontLegPose.length * kIkSoftKneeStart - 0.002;
    var safeHeight = desiredHeight;
    for (final entry in [(leftFoot, -0.21), (rightFoot, 0.21)]) {
      final dx = entry.$1.x - position.x - entry.$2;
      final available = math.sqrt(math.max(0.1, reach * reach - dx * dx));
      safeHeight = math.min(
        safeHeight,
        entry.$1.y + WaterfrontLegPose.shoeHeight + available,
      );
    }
    hipHeight = safeHeight;
    position.y = safeHeight;
    heading = 0;
    WaterfrontLegPose leg(Vector3 foot, double side) => WaterfrontLegPose(
      foot +
          Vector3(0, WaterfrontLegPose.shoeHeight, 0) -
          position -
          Vector3(side * 0.21, 0, 0),
      lift: foot.y,
    );
    leftLeg = leg(leftFoot, -1);
    rightLeg = leg(rightFoot, 1);

    rootLean = angle(CatBones.hips);
    waistLean = angle(CatBones.torso) - rootLean;
    chestLean = angle(CatBones.chest) - angle(CatBones.torso);
    final chestAngle = angle(CatBones.chest);
    leftArm = segment(CatBones.armUpperL, CatBones.armLowerL) - chestAngle;
    rightArm = segment(CatBones.armUpperR, CatBones.armLowerR) - chestAngle;
    leftElbow =
        segment(CatBones.armLowerL, CatBones.handL) -
        segment(CatBones.armUpperL, CatBones.armLowerL);
    rightElbow =
        segment(CatBones.armLowerR, CatBones.handR) -
        segment(CatBones.armUpperR, CatBones.armLowerR);
    leftElbowPitch = _forearmClearance(leftArm, leftElbow, -1);
    rightElbowPitch = _forearmClearance(rightArm, rightElbow, 1);
    headTilt = (angle(CatBones.head) - chestAngle).clamp(-0.12, 0.12);
    tail =
        (angle(CatBones.tail0) -
            rootLean +
            sourceScene.rig.bone(CatBones.tail0)!.restRotation) *
        0.4;
  }

  static const phraseSeconds = 8.0;
  static const armForwardTilt = 0.12;
  static const upperArmLength = 0.54;
  static const handDistance = 0.585;

  /// Canvas draw order has no physical depth. Ease inward hand gestures
  /// forward of the jacket, instead of letting the 3D torso occlude them.
  /// Solve the forearm pitch for a depth target, retaining the source's
  /// shoulder elevation and elbow fold. Both cloth and paws follow the joint.
  static double _forearmClearance(double upper, double elbow, double side) {
    final s = math.sin(armForwardTilt);
    final c = math.cos(armForwardTilt);
    final a = s * math.cos(elbow);
    final amplitude = math.sqrt(a * a + c * c);
    final elbowX = side * 0.44 + upperArmLength * math.sin(upper) * c;
    final handX =
        elbowX +
        handDistance *
            (math.sin(elbow) * math.cos(upper) +
                math.cos(elbow) * c * math.sin(upper));
    // Use the entire forearm's projected span. This conservative envelope
    // also covers the shortening of its projection as it pitches forward.
    final distance = elbowX * handX <= 0
        ? 0.0
        : math.min(elbowX.abs(), handX.abs());
    final proximity = ((0.85 - distance) / 0.35).clamp(0.0, 1.0);
    final blend = proximity * proximity * (3 - 2 * proximity);
    final depth = 0.16 + 0.29 * blend;
    final target = (depth - upperArmLength * s) / handDistance;
    return math.asin((target / amplitude).clamp(-1.0, 1.0)) - math.atan2(a, c);
  }

  static const transitionSeconds = 0.65;
  static const double duration = phraseSeconds * 8;
  static final CharacterScene sourceScene = CharacterScene(buildCatInSuitRig());
  static final double scale =
      2 *
      WaterfrontLegPose.length /
      (sourceScene.rig.bone(CatBones.legLowerL)!.pivotY +
          sourceScene.rig.bone(CatBones.footL)!.pivotY);
  static final List<List<Clip>> _programs = [
    for (var lane = 0; lane < 3; lane++)
      [
        CatClips.movingVerseGroove,
        CatClips.movingVerseWindow,
        CatClips.movingChorusTravel,
        [
          CatClips.movingGrooveLowCounter,
          CatClips.movingGroove,
          CatClips.movingGrooveSideAnswer,
        ][lane],
        CatClips.shaku,
        CatClips.azonto,
        CatClips.movingBodyRoll,
        CatClips.buga,
      ],
  ];

  late final Clip sourceClip;
  late final double sourceTime;
  late final CharacterFrame sourceFrame;
  late final int phrase;
  late final Vector3 position;
  late final Vector3 leftFoot;
  late final Vector3 rightFoot;
  late final double heading;
  late final double hipHeight;
  late final double rootLean;
  late final double waistLean;
  late final double chestLean;
  late final double headTilt;
  late final double tail;
  late final double leftArm;
  late final double rightArm;
  late final double leftElbow;
  late final double rightElbow;
  late final double leftElbowPitch;
  late final double rightElbowPitch;
  late final WaterfrontLegPose leftLeg;
  late final WaterfrontLegPose rightLeg;
}
