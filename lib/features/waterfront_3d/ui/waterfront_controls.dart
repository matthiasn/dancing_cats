import 'package:flutter/material.dart';

/// Transport for the 3D performance and its optional local soundtrack.
class WaterfrontControls extends StatelessWidget {
  const WaterfrontControls({
    required this.paused,
    required this.reducedMotion,
    required this.onPause,
    required this.onReplay,
    required this.onStage,
    required this.onDroneShow,
    this.audioAvailable = false,
    this.muted = false,
    this.onMute,
    super.key,
  });

  final bool paused;
  final bool reducedMotion;
  final VoidCallback onPause;
  final VoidCallback onReplay;
  final VoidCallback onStage;
  final VoidCallback onDroneShow;
  final bool audioAvailable;
  final bool muted;
  final VoidCallback? onMute;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: paused ? 'Resume (Space)' : 'Pause (Space)',
                  onPressed: reducedMotion ? null : onPause,
                  icon: Icon(paused ? Icons.play_arrow : Icons.pause),
                ),
                IconButton(
                  tooltip: 'Replay flyover (R)',
                  onPressed: reducedMotion ? null : onReplay,
                  icon: const Icon(Icons.replay),
                ),
                IconButton(
                  tooltip: 'Return to stage (S)',
                  onPressed: onStage,
                  icon: const Icon(Icons.theater_comedy_outlined),
                ),
                IconButton(
                  tooltip: 'Drone show (D)',
                  onPressed: onDroneShow,
                  icon: const Icon(Icons.auto_awesome),
                ),
                if (reducedMotion) const Text('Reduced motion'),
                if (audioAvailable)
                  IconButton(
                    tooltip: muted ? 'Unmute music' : 'Mute music',
                    onPressed: onMute,
                    icon: Icon(muted ? Icons.volume_off : Icons.volume_up),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
