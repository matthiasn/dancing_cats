# Waterfront 3D architecture

## References and the existing implementations

The original artwork is `assets/images/character/lagos_waterfront.webp`;
the later blue-hour art is under `assets/scenery/`. Its composition places a
broad wooden stage and framing palms nearest the audience, a moored yacht to
the right, then lagoon, bridge and skyline. Performance strips in the sibling
`dancing_cats-docs/images/reviews/` show expressive cats in navy suits, white
shirts and red footwear; `moving_musicality_flagship_hit_12s_v75.png` was reviewed
alongside the waterfront plate.

The existing `lib/features/character` implementation uses a pure-Dart skeletal
rig, procedural choreography and a `CustomPainter`. `lib/features/scenery`
composes bitmap depth layers, shader effects and props around that painter.
The 3D feature imports the character runtime and move library for retargeting.
Neither original module is modified; the 3D geometry and renderer are separate.

The sibling Lotti repository provided architectural reference:
`lib/features/plaza/scene/plaza_scene.dart` retains a Flutter Scene graph,
`plaza_boxes.dart` shares geometry/materials under unscaled attachment nodes,
and `dev_main.dart` initializes static GPU resources before building the world.
Its separate domain layer makes camera paths and layout testable without a GPU.
Lotti's manual frame pacer supports hosted widget surfaces and multiple idle
rates. This scene has no hosted surfaces, so it uses `SceneView`'s frame loop,
muting it through `TickerMode` on pause, reduced motion and lifecycle suspension.
`autoTick` stays enabled: Flutter Scene 0.23 uses a single ticker provider and
cannot recreate its ticker after toggling that flag off and back on. No runtime code
or dependency crosses between the repositories.

## Ownership

```text
waterfront_3d_main.dart      boot, lifecycle, capture time and transport
domain/waterfront_geography.dart
                           creek banks, connected roads, bridge alignment
domain/waterfront_timeline.dart
                           absolute-time camera, aircraft and playback state
domain/waterfront_choreography.dart
                           adapter over existing CharacterScene and CatClips
domain/waterfront_airliner.dart
                           original early 747 pass mapped into world space
domain/waterfront_airliner_mesh.dart
                           upper-deck fuselage, nacelles and swept solid wings
scene/waterfront_airliner.dart
                           retained airframe, aircraft lights and four wakes
domain/waterfront_drone_show.dart
                           original drone choreography mapped into 3D flight
domain/waterfront_water.dart
                           absolute-time wave heights, normals and crest colours
scene/waterfront_drones.dart
                           retained batch of 280 drone lights
scene/waterfront_water_surface.dart
                           updatable water mesh and crest glints
domain/waterfront_road_mesh.dart
                           joined deck and pavement with inlaid markings
scene/waterfront_meshes.dart
                           shared primitives/materials and static instancing
scene/waterfront_environment.dart
                           stage, palms, bridge, city, yacht and helicopter
domain/waterfront_character_mesh.dart
                           continuous sculpted surfaces and skin weights
scene/waterfront_cat.dart   skeleton, inverse binds, face and clothing details
scene/waterfront_scene.dart GPU scene ownership, lighting and camera lens
ui/waterfront_controls.dart independent transport controls
```

`WaterfrontScene.load()` awaits `Scene.initializeStaticResources()`, constructs
the graph once, then samples retained transforms. Stationary objects are grouped
by geometry/material identity into `InstancedMesh` batches. The yacht, helicopter,
rotors and cat rigs remain separate hierarchies. The build hook discovers only
`assets/waterfront_3d/`, so it does not process the old scene's images.

## Coordinates and motion

Coordinates use stage-scale units, Y up. The 28 by 18 stage is centred at the
origin, its top at Y=1.2. The fictional venue sits on the opposing northern
bank and faces southwest across the creek. The geographic plan is rotated
and translated into this performance frame; the bridge and its road landings
keep their relationship. Moving the viewpoint restores the original artwork's
open-water foreground without moving the bridge off its banks.

The yacht sits at (-16, 0, -16.65), on audience-right in the stage cameras,
alongside a jetty attached to the stage. The yacht samples four waterline points from the same wave field as the
creek: their average drives heave and their height differences drive gentle
pitch and roll. Hull-footprint averaging reduces its response to short chop.
The salon and flybridge have warm ceiling strips and interior lights behind
blue-tinted transparent glazing. Steady red port, green starboard, white masthead and
white stern fixtures travel with the yacht; their viewing sectors follow the
boat orientation. Colours and sectors use the [navigation-light definitions](https://navcen.uscg.gov/navigation-rules-amalgamated)
as visual reference.
Hanging fenders fill the narrow berthing gap; three mooring lines connect the gently bobbing hull to fixed
bollards on the pier. The central sightline stays over water
from Z=-16 through Z=-95 before meeting the bridge farther back. The deck
fills the lower frame, palms frame the sides, and the skyline reads behind
the water. An overhead lighting gantry is omitted to keep this view open.

The scene models the **Lekki–Ikoyi Link Bridge across Five Cowry Creek**.
It connects Ikoyi on the west bank to Lekki on the southeast bank; it is not
a mainland–Victoria Island crossing. The straight main span runs from the
Alexander Avenue junction; the approach curves around the Lekki peninsula
and descends to the Admiralty Way junction. Both ends have abutments, circular
junctions and avenues continuing inland. The northern opposing peninsula
preserves the other side of the creek. Ear-clipped land polygons preserve the
concave banks; retaining walls mark their water edges. The remote terrain and
water extend beyond camera clipping so no floating rectangular city slabs show.

This is a **geographically informed, compressed stage setting**, not a GIS or
engineering model. Coastline landmarks, road alignments and the bridge bend are
simplified from the references below. Local roads and blocks are simplified, the venue is fictional, and building heights and bridge
proportions are exaggerated for readability. Low-rise neighborhoods dominate;
a taller cluster sits inland on Ikoyi. Building footprints must stay on land
and clear of roads. The deck reaches Y=4.5, and the split-crown pylon reaches
Y=31, with three crossbeams and 28 stays. Road surfaces share their endpoint
coordinates with the bridge ramps, reaching ground level at each landing.

Geographic and architectural references reviewed:

- [AS+P: Lekki–Ikoyi Link Bridge](https://www.as-p.com/projects/lekki-ikoyi-link-bridge-291)
  — project description and aerial photographs showing both banks and the bend.
- [Julius Berger: bridge and approaches](https://www.julius-berger-int.com/en/references/lekki-ikoyi-link-bridge-in-lagos-nigeria)
  — actual 1.36 km length and 90 m pylon; the scene does not reproduce that scale.
- [Lagos State Office of Diaspora Affairs](https://www.lagosdiaspora.ng/post/lagos-diaspora-destination-lekki-ikoyi-link-bridge)
  — user-supplied destination reference identifying the connection.
- [User-supplied pylon photograph](https://www.traveloffpath.com/wp-content/uploads/2020/08/Lekki-Ikoyi-Bridge-in-Lagos-Nigeria.jpg)
  — tapered legs, flared crown, crossbeams, piers, parapets and streetlights.
- [Local street/shoreline map](https://tzmedia.b-cdn.net/media/images/static-maps/ng/6_44975_3_45472.jpg)
  via [Trek Zone](https://trek.zone/en/nigeria/places/171587/lekki-ikoyi-link-bridge-lagos).
  Map layout **© [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)**,
  available under the [Open Database License](https://opendatacommons.org/licenses/odbl/1-0/).
  The hand-simplified geographic coordinates in `waterfront_geography.dart`
  retain this attribution and ODbL provenance. The running scene displays the
  attribution with its controls. Reference photographs are not bundled assets.

Road asphalt and lane paint occupy adjacent faces of one mitered ribbon.
The bridge's concrete deck is continuous too: overlapping strip boxes and
flattened join spheres have been removed. The camera near plane is one metre
to retain depth precision across the distant bridge. Pier tops terminate at
the deck underside; abutments end below the asphalt. The old supports reached
the pavement plane and caused concrete patches to z-fight with the road.

Buildings mix stepped crowns, slender spires, balcony blocks and pitched roofs.
Their footprints respect the simplified land/road plan, but their architecture
and exact placement are artistic, not a reconstruction of real Lagos buildings.

The camera uses seven authored eye/target/lens keys over 42 seconds. Quintic
interpolation brings velocity and acceleration to zero at each boundary.
The opening frames the pylon beside the stage. The climb clears the bridge,
a tracking detour from 12–32 seconds catches the 747,
holds its cockpit at 20–25 seconds, then rejoins the waterfront tour,
and the final view returns to the trio. From 48–62 seconds it eases wider
to include the drone formations overhead, still keeping the stage in frame. Narrow viewports
widen the vertical field of view to preserve horizontal staging. The helicopter
has its own orbit and tangent-aligned heading, plus spinning main and tail rotors.

The separate background 747 uses the existing `sampleDistantJet` choreography:
a 0.18-second lead-in, then a right-to-left climb over the opening minute.
Its 3D path recedes behind the bridge from Z=-340 to Z=-620, above the
building envelope and the foreground palms. Heading follows the path tangent.
The pass repeats with the 180-second waterfront cycle. A contoured fuselage
includes the upper-deck hump; solid swept wings carry four nacelles, with
horizontal stabilizers and a blue vertical fin completing the silhouette.
The original jet bitmap is a reference only and is not used in the 3D renderer.
The forward upper shell has shallow windscreen openings above a broad,
rounded radome, a curved crown and a thin center pillar. Crew and instruments
are scaled together into the raised flight deck. The windshield has transparent
six flat panes, opaque reveals, rubber seals and wipers. Two retained cat
rigs sit at paired yokes in a lit cockpit with seats, rudder pedals, a sloping
six-display instrument panel, autopilot readouts, four engine throttle levers,
flight-management keypads and overhead switch banks. The fixture geometry is
instanced separately from the pilots. The layout is a procedural visual
interpretation of the [Boeing 747-400 flight deck](https://secure.boeingimages.com/archive/747-400-Flight-Deck-2F3XC557G3I.html),
not a functional cockpit simulator. Their seated pose reuses the
stage cats’ skinned suits and sculpted faces; only their heads turn gently.
The cockpit stays outside static instancing to preserve skinning and its light.
The camera tracks aircraft-local coordinates so the pilots stay framed while
the airliner moves. The close-up retains the one-metre near plane.
Four translucent wakes sample historical engine positions; the airframe is
instanced separately from its moving beacon and strobe nodes. Aircraft flashes
reuse the source timing and disappear completely between pulses.

Cats use a continuous **GPU-skinned suit mesh**, with blended shoulder,
elbow, pelvis, waist, chest and knee weights. Rounded elliptical torso sections
give the jacket a ribcage and waist rather than flat box faces. A shared-edge marching-tetrahedra surface
joins the jacket, sleeves and trousers in a T bind pose. Twelve retained skeleton
nodes and inverse-bind matrices drive Flutter Scene's `SkinnedGeometry` and
`Skin`. The mesh is generated and uploaded once, shared across the trio;
only joint matrices change each frame. Waist and chest joints bend and twist
with a phase offset; the head and shoulders follow the chest. Tessellated shirt,
lapel and tie overlays use those same skin weights, so they follow the jacket
curvature. This prevents visible gaps at joints.

The head is another continuous surface: broad triangular ears merge into the
cheeks, cranium and a short, broad throat seated inside the white collar.
Shallow eyes, a small muzzle, inner-ear panels,
shaped lapels, tie, cuffs, paws and red shoes follow the same rig. The face and
suit silhouette are based on the original character review strip rather than
separate oval limb primitives. Both head and suit have closed, connected meshes.

Shoes use contoured uppers and bevelled, rounded soles, shared across the trio.
The yacht uses curved contour meshes for its flared hull, rising bow, sloped
cabin glazing and thin canopy edges. Its rail follows the deck perimeter.
These prop surfaces are generated once by `waterfront_prop_meshes.dart`;
shoes follow the ankle joints and the yacht retains its bobbing transform.

`waterfront_choreography.dart` adapts the existing `CharacterScene` runtime and
`CatClips` library without modifying their files. Eight passages use the verse,
chorus travel, lead/backup hook roles, Shaku, Azonto, body roll and Buga routines.
Each source cycle is fitted to an eight-second passage in this silent preview;
it is not yet driven by the original audio/performance director.
The existing `blendedClip` performs contact-aware transitions. The shared
runtime resolves support balance, limb IK, joint limits, arm anti-fold,
spine/shoulder follow and contact locking before the 3D adapter reads a frame.

The adapter converts canvas coordinates into stage units and maps the resolved
arm/spine angles onto the skin. The shared `solveTwoBoneIk` and source knee
limits are applied in a forward-facing 3D knee plane. Hip abduction handles
lateral foot placement; the knee has only a flexion axis. Pelvis height stays
inside reachable limits, and ankle compensation keeps the rounded 3D soles on
the stage. This is a retargeted planar performance, not a new motion-capture rig.
Foot pitch/sole flex and facial animation are not yet retargeted.
A 3D shoulder tilt and smooth forearm-depth envelope keep inward paws in front
of the jacket: the source's 2D draw-order overlaps cannot work as depth in 3D.
The source arm angles remain intact; the added pitch deforms the sleeves too.

All animation samples depend on one absolute scene time. Replaying, pausing,
fixed-time captures and reduced motion affect every animated object together.
There is no independent rotor ticker or wall-clock accumulation while hidden.

## Drone show and blue-hour water

`waterfront_drone_show.dart` calls the original `sampleDroneShow` unchanged.
All 280 identities, glyphs, lighting cues and the 144-second launch/beam/fan/text
sequence are shared. Positions map into world space, with launch grids beyond
the bridge's cable fans, cylindrical ascent, a beam with depth, a spreading fan
and gently curved text. Lateral travel is gated above the 31-metre pylon.
A separate 36-second recovery leg traverses above the rigging before landing,
so looping does not teleport drones back to the deck. This is authored visual
choreography, not a collision-certified aircraft flight planner.

`waterfront_drones.dart` retains one instanced sphere batch and updates transforms
and light colours. Drones participate in depth testing, fog and bloom. `D`
seeks to the opening text; reduced motion freezes the final text and wide camera.
The blue-hour sky uses a moving lower cloud bank and a slower high veil,
with gently changing coverage. A shader time uniform follows scene playback;
sky reflections refresh every eight scene seconds through time-sliced baking.
The cold directional fill
and exponential height fog leave
nearby stage lights readable while dissolving the distant city into mist.
Pylon tips and tall rooftops flash red together: 0.5 seconds at constant
brightness, then 1.5 seconds fully off. Hidden emitters produce no fog-lit
dots during the dark interval.
The helicopter's red anticollision beacon uses 0.15 seconds on and 0.85 off.
These visual timings give 30 and 60 flashes/minute respectively, within the
flash-rate ranges in [FAA AC 70/7460-1N, Appendix A](https://www.faa.gov/documentLibrary/media/Advisory_Circular/2026-07-13_AC_70_7460-1N_Obstruction_Marking_and_Lighting_FINAL_CLEAN.pdf)
and [FAA AC 43-217, section 8.2](https://www.faa.gov/documentLibrary/media/Advisory_Circular/AC_43-217.pdf).
The on/off durations are scene choices; these references do not establish the
lighting installation at the actual Lagos bridge.

`waterfront_water.dart` samples three crossing wind waves into a retained grid.
`waterfront_water_surface.dart` updates position, normal and colour buffers in
place, so crests travel across the creek and its reflected light changes.
A retained batch of narrow glints follows the wave heights, making passing
crests visible in the low twilight illumination.
The wave field blends down into the distant flat water beneath the mist.
All sampling uses the shared playback time, including paused native captures.

## Verification boundaries

Tests inject empty geometry with real bounds to exercise the actual node/joint
transforms without uploading GPU buffers. They check foot contact, flat shoes,
mesh sharing, beam endpoints, bank triangulation, dry-land abutments, connected
road endpoints, approach grades, bounded city height, prop motion, camera clearance,
timeline continuity, audience-right yacht framing, the open-water sightline,
closed connected character surfaces, normalized skin weights, spine deformation,
throat overlap inside the collar, hand clearance across all routines,
drone cable clearance and continuous recovery, original text mapping,
wave deformation and reproducibility, playback state
and transport callbacks. GPU appearance and
instancing and skinning require the native harness and captured console logs.
The capture harness waits for nonblank presented pixels: the first skinned
pipeline startup took about 35 seconds on the Linux VM during verification.

This is a stylized procedural recreation. The yacht uses lofted contour meshes
and the water uses an animated wave field; neither is a hydrodynamic simulation. No licensed music or external assets are required.
