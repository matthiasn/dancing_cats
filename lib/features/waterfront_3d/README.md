# 3D waterfront

A separate Flutter Scene performance inspired by the original Lagos waterfront:
three suited cats dance on a shore-attached stage beside Five Cowry Creek,
a yacht, and the Lekki–Ikoyi Link Bridge. The bridge connects modeled Ikoyi
and Lekki banks through Alexander Avenue and Admiralty Way, with its curved
Lekki approach, split-crown pylon and waterfront neighborhoods. The fictional
venue faces it across a broad water foreground, with the yacht on audience-right. A visible helicopter circles the skyline while
the camera climbs over the waterfront, sweeps across the city and returns to
the performers. A separate 3D 747 crosses right-to-left during the opening
minute, reusing the original jet timing and climb, with four engine contrails
and flashing red beacons and white wingtip strobes. During the aerial tour,
the camera catches the 747 and holds a close cockpit view at 20–25 seconds:
two of the suited cats sit at the controls behind six flat framed windows.
The flight deck includes paired flight/navigation displays, stacked central
engine displays, four throttle levers, overhead controls and parked wipers. After 42 seconds the camera returns to stage, then eases wider to frame a 3D drone show above the bridge.

The geography follows reference maps and photographs with compressed distances;
the performance venue and buildings are fictional. Map layout © OpenStreetMap
contributors; see the architecture note for source links and ODbL attribution.

Cats have continuous GPU-skinned suits and sculpted heads with integrated ears.
All characters and scenery are procedural 3D geometry. There are no background
plates, billboard characters or downloaded models. The original character
runtime supplies constrained motion; the 3D geometry and renderer are separate.
The original app remains `lib/main.dart`, with its files unchanged.

## Run

```sh
fvm flutter pub get
fvm flutter run --enable-flutter-gpu -d linux \
  -t lib/features/waterfront_3d/waterfront_3d_main.dart
```

Use `-d macos` on macOS. The repository pins Flutter 3.47.2 for Flutter Scene
0.23. The GPU switch is required for this entrypoint.

- **Space** or the pause button pauses/resumes the entire performance.
- **R** or replay restarts the camera tour and choreography together.
- **S** or the stage button jumps to the settled stage camera.
- **D** or the sparkle button jumps to the drone text formation.
- System reduced motion shows a still stage and drone formation and disables playback.
- Hidden/inactive windows suspend the animation clock.

The performance adapts the original move library and constraint runtime into
eight eight-second passages, including separate hook roles for the trio.
Audio, lip-sync and track selection are not connected to this renderer.

The drone show reuses all 280 lights, glyphs and 144-second choreography from
the original scenery: bridge launch, spirals, beam, fan, “Omah Lay”, then “Moving”.
The launch pads sit on the 3D bridge outside the cables; flight has depth and
formations curve gently in space. A 36-second return flight closes the loop.
The show starts automatically with playback. Its clock, camera, water, dancers
and red obstruction lights all pause and seek together.

Drifting cloud banks and a slower high cloud veil animate the blue-hour sky.
The clouds pause and replay with the performance. Warm salon and flybridge
lights glow through the yacht windows; red/green sidelights and white masthead
and stern lights stay attached as the boat rocks. Height-dependent mist softens the background. Red lights
flash on the split pylon crown and tall buildings (0.5 seconds on, 1.5 off).
The creek has a continuously
deforming wave mesh, with travelling crests and changing surface normals.
The moored yacht rises, pitches and rolls gently with those same waves; its
ropes follow the hull while their shore ends remain attached to the bollards.

## Validate and capture

```sh
fvm flutter test test/features/waterfront_3d
fvm flutter build linux --debug \
  -t lib/features/waterfront_3d/waterfront_3d_main.dart
python3 tools/waterfront_3d/capture.py /tmp/waterfront-captures
```

The Linux capture tool requires Pillow, python-xlib, and a real X11/XWayland
display. `--times 0,12,20,27,42` selects exact scene times; `--controls` includes
the transport. It captures the process's own window and retains its console log
beside each PNG. Add `--native-size` to retain the initial window dimensions
and avoid a GPU resize during capture. It waits for nonblank frames during shader startup, which
can take longer on the first run. Captures must stay outside this repository.

For a built **debug** binary, set `FLUTTER_ENGINE_SWITCHES=1` and
`FLUTTER_ENGINE_SWITCH_1=enable-flutter-gpu`; the capture tool does this for you.
`WATERFRONT_TIME=20` pins the camera, cat joints, boat, rotor and water together.
`WATERFRONT_HIDE_CONTROLS=1` hides the transport. These environment switches are
native developer tools, not app settings.

See [the architecture note](../../../docs/waterfront_3d.md) for the model layout,
animation contracts, and the relationship to Lotti's plaza.

Choreography reuses the existing 2D `CharacterScene` constraints and `CatClips`
through `domain/waterfront_choreography.dart`; the original files are unchanged.
