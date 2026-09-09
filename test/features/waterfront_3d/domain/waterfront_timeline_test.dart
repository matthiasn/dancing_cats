import 'dart:math' as math;
import 'dart:ui';

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_airliner.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_airliner_mesh.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_geography.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_timeline.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  test(
    'tour frames the helicopter and yacht before tracking both cockpit pilots',
    () {
      const size = Size(1600, 900);
      PerspectiveCamera camera(double time) {
        final pose = WaterfrontTimeline.camera(time);
        return PerspectiveCamera(
          position: pose.eye,
          target: pose.target,
          fovRadiansY: pose.fov,
        );
      }

      for (final time in [12.0]) {
        final aircraft = camera(
          time,
        ).worldToScreen(WaterfrontTimeline.aircraft(time), size)!;
        expect(aircraft.dx, inInclusiveRange(80, 1520));
        expect(aircraft.dy, inInclusiveRange(60, 840));
      }
      final yacht = camera(0).worldToScreen(Vector3(-16, 2, -16.65), size)!;
      expect(yacht.dx, inInclusiveRange(950, 1520));
      for (final time in [20.0, 22.0, 25.0]) {
        final transform = WaterfrontAirlinerFlight.transform(
          WaterfrontAirlinerFlight.sample(time)!,
        );
        for (final side in [-1.0, 1.0]) {
          final face = transform.transformed3(
            WaterfrontAirlinerMesh.flightDeckTransform.transformed3(
              Vector3(13.75, 1.51, side * 0.57),
            ),
          );
          final screen = camera(time).worldToScreen(face, size)!;
          expect(screen.dx, inInclusiveRange(200, 1400));
          expect(screen.dy, inInclusiveRange(150, 750));
          final distance = (WaterfrontTimeline.camera(time).eye - face).length;
          expect(distance, inInclusiveRange(1.0, 6.5));
        }
      }
    },
  );

  test(
    'tour clears bridge and skyline, then frames the stage indefinitely',
    () {
      for (var frame = 0; frame <= 42 * 60; frame++) {
        final time = frame / 60;
        final pose = WaterfrontTimeline.camera(time);
        expect(pose.eye.y, greaterThan(4));
        expect((pose.eye - pose.target).length, greaterThan(3));
        if (pose.eye.z < -85) {
          expect(pose.eye.y, greaterThan(WaterfrontLayout.maxTowerHeight + 10));
        }
        if ((Vector2(pose.eye.x, pose.eye.z) -
                    Vector2(
                      WaterfrontGeography.pylon.x,
                      WaterfrontGeography.pylon.z,
                    ))
                .length <
            10) {
          expect(pose.eye.y, greaterThan(WaterfrontLayout.pylonHeight + 5));
        }
        final helicopter = WaterfrontTimeline.aircraft(time);
        expect(helicopter.y, greaterThan(WaterfrontLayout.maxTowerHeight + 5));
        expect((helicopter - pose.eye).length, greaterThan(8));
      }
      final hero = WaterfrontTimeline.camera(42);
      expect(hero.target.x, 0);
      expect(hero.target.z, 0);
      expect(hero.eye.z, 12);
      expect(WaterfrontTimeline.camera(500).eye, hero.eye);
      expect(
        WaterfrontTimeline.camera(-1).eye,
        WaterfrontTimeline.camera(0).eye,
      );
      expect(
        WaterfrontTimeline.camera(double.nan).eye,
        WaterfrontTimeline.camera(0).eye,
      );
    },
  );

  test('shot joins have continuous position and negligible boundary speed', () {
    for (final time in [5.0, 12.0, 35.0, 42.0]) {
      final a = WaterfrontTimeline.camera(time - 0.001);
      final b = WaterfrontTimeline.camera(time + 0.001);
      expect((a.eye - b.eye).length, lessThan(0.00001));
      expect((a.target - b.target).length, lessThan(0.00001));
      expect((a.fov - b.fov).abs(), lessThan(0.00001));
    }
  });

  test(
    'aircraft tracking joins preserve velocity and deterministic seeking',
    () {
      for (final time in [12.0, 15.0, 16.0, 20.0, 25.0, 28.0, 30.0, 32.0]) {
        const dt = 0.0001;
        final before = WaterfrontTimeline.camera(time - dt);
        final at = WaterfrontTimeline.camera(time);
        final after = WaterfrontTimeline.camera(time + dt);
        final incoming = (at.eye - before.eye) / dt;
        final outgoing = (after.eye - at.eye) / dt;
        expect((incoming - outgoing).length, lessThan(0.2));
        expect((after.target - before.target).length, lessThan(0.1));
        WaterfrontTimeline.camera(0);
        expect(WaterfrontTimeline.camera(time).eye, at.eye);
      }
    },
  );

  test(
    'leg IK holds shoe soles at the authored lift through a dance phrase',
    () {
      for (var frame = 0; frame < WaterfrontDancePose.duration * 12; frame++) {
        final pose = WaterfrontDancePose(frame / 12, 1);
        for (var i = 0; i < 2; i++) {
          final leg = i == 0 ? pose.leftLeg : pose.rightLeg;
          final target = i == 0 ? pose.leftFoot : pose.rightFoot;
          final bone = Vector3(0, -WaterfrontLegPose.length, 0);
          final ankle =
              leg.hipRotation.asRotationMatrix().transformed(bone) +
              (leg.hipRotation * leg.kneeRotation)
                  .asRotationMatrix()
                  .transformed(bone) +
              Vector3(i == 0 ? -0.21 : 0.21, 0, 0);
          final actual =
              Quaternion.axisAngle(
                Vector3(0, 1, 0),
                pose.heading,
              ).asRotationMatrix().transformed(ankle) +
              pose.position;
          expect(
            (actual - target - Vector3(0, WaterfrontLegPose.shoeHeight, 0))
                .length,
            lessThan(2e-5),
          );
          final up = (leg.hipRotation * leg.kneeRotation * leg.ankleRotation)
              .asRotationMatrix()
              .transformed(Vector3(0, 1, 0));
          expect(up.y, closeTo(1, 2e-5));
        }
        expect(math.min(pose.leftLeg.lift, pose.rightLeg.lift), 0);
      }
      final start = WaterfrontDancePose(0, 1);
      final loop = WaterfrontDancePose(WaterfrontDancePose.duration, 1);
      expect(loop.leftArm, closeTo(start.leftArm, 1e-8));
      expect(loop.position, start.position);
      expect(WaterfrontDancePose(0.5, 1).leftArm, isNot(start.leftArm));
    },
  );

  test('3D poses reuse source routines, constraints and backup roles', () {
    final passes = WaterfrontDancePose.sourceScene.poseModifierPasses.map(
      (p) => p.id,
    );
    expect(
      passes,
      containsAll([
        'support-balance',
        'limb-ik',
        'joint-limits',
        'contact-lock',
        'spine-distribute',
      ]),
    );
    final lead = WaterfrontDancePose(28, 1);
    final flank = WaterfrontDancePose(28, 0);
    expect(lead.sourceClip.name, 'movingHookLead');
    expect(flank.sourceClip.name, 'movingHookLowCounter');
    expect(lead.leftArm, isNot(closeTo(flank.leftArm, 0.01)));
    for (var lane = 0; lane < 3; lane++) {
      final names = <String>{};
      for (var phrase = 0; phrase < 8; phrase++) {
        final pose = WaterfrontDancePose(phrase * 8 + 4, lane);
        names.add(pose.sourceClip.name);
        final sourceHip = pose.sourceFrame.world['hips']!;
        expect(
          pose.position.x,
          closeTo(sourceHip.tx * WaterfrontDancePose.scale, 1e-5),
        );
        for (final leg in [pose.leftLeg, pose.rightLeg]) {
          expect(leg.kneeFlex, inInclusiveRange(0, 2.7));
          expect(leg.kneeRotation.y, closeTo(0, 1e-8));
          expect(leg.kneeRotation.z, closeTo(0, 1e-8));
        }
      }
      expect(names, hasLength(8));
    }
  });

  test(
    'pause, lifecycle, replay and reduced motion exclude suspended time',
    () {
      final playback = WaterfrontPlayback()
        ..tick(Duration.zero)
        ..tick(const Duration(seconds: 2));
      expect(playback.seconds, 2);
      playback
        ..paused = true
        ..tick(const Duration(seconds: 20));
      expect(playback.seconds, 2);
      playback
        ..paused = false
        ..synchronize()
        ..tick(const Duration(seconds: 30))
        ..tick(const Duration(seconds: 31));
      expect(playback.seconds, 3);
      playback
        ..active = false
        ..tick(const Duration(seconds: 40));
      expect(playback.seconds, 3);
      playback.reducedMotion = true;
      expect(playback.running, isFalse);
      expect(playback.sampleTime, 42);
      playback.replay();
      expect(playback.seconds, 0);
      expect(playback.sampleTime, 42);
    },
  );
}
