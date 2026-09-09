import 'dart:io';
import 'dart:math' as math;

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_drone_show.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_timeline.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_airliner.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_cat.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_drones.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_environment.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_meshes.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_water_surface.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// GPU owner. Build once, then update retained transforms and water buffers.
class WaterfrontScene {
  WaterfrontScene._(this.sky, this.waterMaterial, Material? teak) {
    final kit = WaterfrontMeshes.gpu();
    environment = WaterfrontEnvironment(
      kit,
      deckMaterial: teak,
      waterMaterial: waterMaterial,
    );
    airliner = WaterfrontAirliner(kit);
    kit.instanceStatic(airliner.airframe);
    drones = WaterfrontDrones(kit);
    water = WaterfrontWaterSurface(waterMaterial);
    kit.instanceStatic(environment.stationary);
    scene
      ..add(environment.stationary)
      ..add(environment.yacht)
      ..add(environment.moorings)
      ..add(environment.helicopter)
      ..add(airliner.root)
      ..add(environment.warningLights)
      ..add(drones.root)
      ..add(water.root)
      ..directionalLight = DirectionalLight(
        direction: Vector3(-0.5, -1, -0.6),
        color: Vector3(0.55, 0.66, 0.85),
        intensity: 1.3,
      );
    skyLighting = SkyEnvironment(sky);
    scene.environmentSettings = EnvironmentSettings(
      skybox: Skybox(sky),
      skyEnvironment: skyLighting,
      toneMapping: ToneMappingMode.aces,
      exposure: 1.05,
      environmentIntensity: 2.2,
      bloomEnabled: true,
      bloomIntensity: 0.20,
      fogEnabled: true,
      fogDensity: 0.004,
      fogStart: 55,
      fogHeight: 1.5,
      fogHeightFalloff: 0.05,
      fogMaxOpacity: 0.70,
      fogColor: WaterfrontMeshes.linear(WaterfrontColors.horizon).xyz,
      ambientOcclusionEnabled: true,
      ambientOcclusionIntensity: 0.7,
      screenSpaceReflectionsMaxDistance: 220,
      screenSpaceReflectionsThickness: 1.2,
      screenSpaceReflectionsStride: 3,
      screenSpaceReflectionsMaxSteps: 80,
      screenSpaceReflectionsResolutionScale: 0.5,
      vignetteEnabled: true,
      vignetteIntensity: 0.22,
    );
    // A soft audience-side key keeps faces readable against the night sky.
    scene.add(
      Node(localTransform: Matrix4.translation(Vector3(0, 7, 8)))..addComponent(
        SpotLightComponent(
          SpotLight(
            color: Vector3(1, 0.85, 0.68),
            intensity: 180,
            range: 30,
            direction: Vector3(0, -4, -8),
            innerConeAngle: 0.45,
            outerConeAngle: 0.9,
            shadowMapResolution: 2048,
            shadowNormalBias: 0.012,
            shadowDepthBias: 0.002,
            shadowSoftness: 1.5,
          ),
        ),
      ),
    );
    for (var lane = 0; lane < 3; lane++) {
      final cat = WaterfrontCat(kit, lane: lane);
      cats.add(cat);
      scene.add(cat.root);
      final light = SpotLight(
        color: WaterfrontMeshes.linear(
          [
            WaterfrontColors.teal,
            WaterfrontColors.gold,
            WaterfrontColors.violet,
          ][lane],
        ).xyz,
        intensity: 150,
        range: 22,
        direction: Vector3(0, -5, 6),
        innerConeAngle: 0.2,
        outerConeAngle: 0.55,
      );
      stageLights.add(light);
      scene.add(
        Node(
          localTransform: Matrix4.translation(
            Vector3(WaterfrontLayout.dancerXs[lane], 7.5, -6),
          ),
        )..addComponent(SpotLightComponent(light)),
      );
    }
    sample(0);
  }

  static Future<WaterfrontScene> load() async {
    await Scene.initializeStaticResources();
    const materials = 'lib/features/waterfront_3d/materials';
    final diagnostic = Platform.environment['WATERFRONT_MATERIALS'] ?? 'all';
    final sky = diagnostic == 'all' || diagnostic == 'sky'
        ? await loadFmatSky('$materials/blue_hour.fmat')
        : GradientSkySource(
            zenithColor: WaterfrontMeshes.linear(WaterfrontColors.sky).xyz,
            horizonColor: WaterfrontMeshes.linear(WaterfrontColors.horizon).xyz,
            groundColor: WaterfrontMeshes.linear(WaterfrontColors.water).xyz,
            sunColor: Vector3.zero(),
          );
    final water = diagnostic == 'all' || diagnostic == 'water'
        ? await loadFmatMaterial('$materials/water.fmat')
        : (PhysicallyBasedMaterial()
            ..baseColorFactor = WaterfrontMeshes.linear(WaterfrontColors.foam)
            ..roughnessFactor = 0.28
            ..metallicFactor = 0.45);
    final teak = diagnostic == 'all' || diagnostic == 'teak'
        ? await loadFmatMaterial('$materials/teak.fmat')
        : null;
    return WaterfrontScene._(sky, water, teak);
  }

  final Scene scene = Scene();
  final Material waterMaterial;
  final ShaderSkySource sky;
  late final SkyEnvironment skyLighting;
  int? _skyLightInterval;
  late final WaterfrontEnvironment environment;
  late final WaterfrontAirliner airliner;
  late final WaterfrontDrones drones;
  late final WaterfrontWaterSurface water;
  final List<WaterfrontCat> cats = [];
  final List<SpotLight> stageLights = [];
  WaterfrontCameraPose pose = WaterfrontTimeline.camera(0);

  void sample(double seconds, {bool reducedMotion = false}) {
    final source = sky;
    if (source is PreprocessedSky) {
      source.parameters.setFloat('seconds', seconds);
      // Refresh reflections occasionally; visible clouds move every frame.
      final interval = (seconds / 8).floor();
      if (_skyLightInterval != interval) {
        _skyLightInterval = interval;
        skyLighting.invalidate();
      }
    }
    final stage = WaterfrontTimeline.camera(seconds);
    final framing = WaterfrontDroneShow.framing(
      seconds,
      reducedMotion: reducedMotion,
    );
    pose = WaterfrontCameraPose(
      stage.eye + (Vector3(0, 5.8, 18) - stage.eye) * framing,
      stage.target + (Vector3(0, 10, -65) - stage.target) * framing,
      stage.fov + (0.90 - stage.fov) * framing,
    );
    drones.update(seconds, reducedMotion: reducedMotion);
    environment.update(seconds, observer: pose.eye);
    airliner.update(seconds);
    water.update(seconds);
    for (final cat in cats) {
      cat.update(seconds);
    }
    for (var i = 0; i < stageLights.length; i++) {
      // Gentle continuous breathing, never full-body flashing.
      stageLights[i].intensity = 150 + 18 * math.sin(seconds * 2 + i);
    }
  }

  /// Keep horizontal composition intact in narrow windows by widening the
  /// vertical lens. Desktop uses the authored cinematic field of view.
  PerspectiveCamera camera(double aspectRatio) => PerspectiveCamera(
    position: pose.eye,
    target: pose.target,
    fovRadiansY:
        2 *
        math.atan(math.tan(pose.fov / 2) * math.max(1, (16 / 9) / aspectRatio)),
    // The cockpit tracking shot stays outside the nose, with its subjects
    // beyond one metre; retain depth precision for the distant bridge.
    fovNear: 1,
    fovFar: 1800,
  );

  void dispose() => scene.root.removeAll();
}
