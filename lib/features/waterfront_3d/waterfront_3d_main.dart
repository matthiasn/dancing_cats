/// Standalone addition. The original lib/main.dart remains the 2D player.
/// fvm flutter run --enable-flutter-gpu -d linux \
///   -t lib/features/waterfront_3d/waterfront_3d_main.dart
library;

import 'dart:async';
import 'dart:io';

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_drone_show.dart';
import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_timeline.dart';
import 'package:dancing_cats/features/waterfront_3d/runtime/waterfront_audio.dart';
import 'package:dancing_cats/features/waterfront_3d/scene/waterfront_scene.dart';
import 'package:dancing_cats/features/waterfront_3d/ui/waterfront_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart';
import 'package:media_kit/media_kit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  runApp(const Waterfront3dApp());
}

class Waterfront3dApp extends StatelessWidget {
  const Waterfront3dApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    home: const WaterfrontPlayer(),
  );
}

class WaterfrontPlayer extends StatefulWidget {
  const WaterfrontPlayer({super.key});

  @override
  State<WaterfrontPlayer> createState() => _WaterfrontPlayerState();
}

class _WaterfrontPlayerState extends State<WaterfrontPlayer>
    with WidgetsBindingObserver {
  final _playback = WaterfrontPlayback();
  WaterfrontScene? _world;
  WaterfrontAudio? _audio;
  Object? _error;

  // Native capture seam: pin the entire scene, not just the camera.
  static final double? _captureTime = double.tryParse(
    Platform.environment['WATERFRONT_TIME'] ?? '',
  );
  static final bool _hideControls =
      Platform.environment['WATERFRONT_HIDE_CONTROLS'] == '1';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_boot());
  }

  Future<void> _boot() async {
    try {
      final world = await WaterfrontScene.load();
      if (!mounted) {
        world.dispose();
        return;
      }
      final capture = _captureTime;
      if (capture == null) {
        try {
          _audio = await WaterfrontAudio.open();
        } on Object catch (error) {
          debugPrint('WATERFRONT_AUDIO_UNAVAILABLE $error');
        }
        if (!mounted) {
          await _audio?.dispose();
          world.dispose();
          return;
        }
        // Let the audience start the soundtrack after the first frame is ready.
        _playback.paused = _audio != null;
      }
      if (capture != null && capture.isFinite && capture >= 0) {
        _playback
          ..seconds = capture
          ..paused = true;
      }
      world.sample(
        _playback.sampleTime,
        reducedMotion: _playback.reducedMotion,
      );
      setState(() => _world = world);
      debugPrint('WATERFRONT_READY time=${_playback.sampleTime}');
    } on Object catch (error, stack) {
      debugPrint('WATERFRONT_ERROR $error\n$stack');
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playback.reducedMotion = MediaQuery.disableAnimationsOf(context);
    _playback.synchronize();
    _world?.sample(
      _playback.sampleTime,
      reducedMotion: _playback.reducedMotion,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      _playback.active = state == AppLifecycleState.resumed;
      _playback.synchronize();
    });
    _syncAudio();
  }

  void _syncAudio() {
    final audio = _audio;
    if (audio == null) return;
    unawaited(_playback.running ? audio.play() : audio.pause());
  }

  void _pause() {
    if (_playback.reducedMotion) return;
    setState(() {
      _playback.paused = !_playback.paused;
      _playback.synchronize();
    });
    _syncAudio();
  }

  void _replay() {
    if (_playback.reducedMotion) return;
    setState(() {
      _playback.replay();
      _world?.sample(
        _playback.sampleTime,
        reducedMotion: _playback.reducedMotion,
      );
    });
    unawaited(_seekAudio(0));
  }

  Future<void> _seekAudio(double seconds) async {
    await _audio?.seek(seconds);
    if (mounted) _syncAudio();
  }

  void _stage() {
    setState(() {
      _playback.seconds = WaterfrontTimeline.duration;
      _playback.synchronize();
      _world?.sample(
        _playback.sampleTime,
        reducedMotion: _playback.reducedMotion,
      );
    });
    unawaited(_seekAudio(WaterfrontTimeline.duration));
  }

  void _droneShow() {
    setState(() {
      _playback.seconds = WaterfrontDroneShow.previewTime;
      _playback.synchronize();
      _world?.sample(
        _playback.sampleTime,
        reducedMotion: _playback.reducedMotion,
      );
    });
    unawaited(_seekAudio(WaterfrontDroneShow.previewTime));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _world?.dispose();
    unawaited(_audio?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final world = _world;
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'The 3D waterfront could not start.\n'
                'Run with --enable-flutter-gpu on Flutter 3.47 or newer.',
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: () {
                  setState(() => _error = null);
                  unawaited(_boot());
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (world == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: Focus(
        autofocus: true,
        onKeyEvent: (_, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          if (event.logicalKey == LogicalKeyboardKey.space) {
            _pause();
          } else if (event.logicalKey == LogicalKeyboardKey.keyR) {
            _replay();
          } else if (event.logicalKey == LogicalKeyboardKey.keyS) {
            _stage();
          } else if (event.logicalKey == LogicalKeyboardKey.keyD) {
            _droneShow();
          } else {
            return KeyEventResult.ignored;
          }
          return KeyEventResult.handled;
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final aspect = constraints.maxWidth / constraints.maxHeight;
                  // SceneView 0.23 owns a SingleTickerProvider: toggling
                  // autoTick tries to create a second ticker on resume.
                  // Mute the original ticker instead, retaining the GPU view.
                  return TickerMode(
                    enabled: _playback.running,
                    child: SceneView(
                      world.scene,
                      onTick: (elapsed, _) {
                        _playback.tick(elapsed);
                        final audio = _audio;
                        if (audio != null) _playback.seconds = audio.seconds;
                        world.sample(
                          _playback.sampleTime,
                          reducedMotion: _playback.reducedMotion,
                        );
                      },
                      cameraBuilder: (_) => world.camera(aspect),
                    ),
                  );
                },
              ),
            ),
            if (!_hideControls)
              const Positioned(
                top: 16,
                left: 16,
                child: SafeArea(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(10),
                      child: Text(
                        'Lekki–Ikoyi, Lagos\nMap layout © OpenStreetMap contributors',
                        style: TextStyle(fontSize: 12, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            if (!_hideControls)
              WaterfrontControls(
                paused: _playback.paused,
                reducedMotion: _playback.reducedMotion,
                onPause: _pause,
                onReplay: _replay,
                onStage: _stage,
                onDroneShow: _droneShow,
                audioAvailable: _audio != null,
                muted: _audio?.muted ?? false,
                onMute: () async {
                  await _audio?.toggleMute();
                  if (mounted) setState(() {});
                },
              ),
          ],
        ),
      ),
    );
  }
}
