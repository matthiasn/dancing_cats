import 'package:dancing_cats/features/waterfront_3d/ui/waterfront_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('transport dispatches pause, replay and stage actions', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WaterfrontControls(
            paused: false,
            reducedMotion: false,
            onPause: () => events.add('pause'),
            onReplay: () => events.add('replay'),
            onStage: () => events.add('stage'),
            onDroneShow: () => events.add('drones'),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Pause (Space)'));
    await tester.tap(find.byTooltip('Replay flyover (R)'));
    await tester.tap(find.byTooltip('Return to stage (S)'));
    await tester.tap(find.byTooltip('Drone show (D)'));
    expect(events, ['pause', 'replay', 'stage', 'drones']);
  });

  testWidgets('reduced motion disables moving-camera controls', (tester) async {
    final events = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WaterfrontControls(
            paused: true,
            reducedMotion: true,
            onPause: () => events.add('pause'),
            onReplay: () => events.add('replay'),
            onStage: () => events.add('stage'),
            onDroneShow: () => events.add('drones'),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Resume (Space)'));
    await tester.tap(find.byTooltip('Replay flyover (R)'));
    await tester.tap(find.byTooltip('Return to stage (S)'));
    expect(events, ['stage']);
    expect(find.text('Reduced motion'), findsOneWidget);
  });
}
