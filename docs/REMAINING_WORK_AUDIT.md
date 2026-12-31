Traffic signal selection now measures lateral distance relative to each vehicle's travel direction instead of assuming every road runs along the global Z axis; regression assertions cover both travel axes and signals ahead/behind.

# Indian Truck Simulator — historical requirements audit

This audit consolidates requirements recoverable from project conversations and repository source. It does not claim every past chat message was available line-by-line.

## Implemented foundations (source exists; runtime validation may remain outstanding)
- Offline career, local save/resume, autosave and save-schema protection.
- Truck driving foundation, multiple performance profiles, maintenance, fuel, trailer coupling and delivery contracts.
- Procedural roads, streamed scenery, village/city/rural prototypes, weather prototypes and mixed traffic.
- Basic collision/damage, rollover detection and crane recovery prototype.
- Garage, fleet, accessories, drivers and remote dispatch economy.
- Basic route graph/junction options, bounded shortest-path search over the abstract graph, and local HUD guidance bounded by the active delivery distance (not full GPS routing).
- Traffic shoulder-yield manoeuvres now require clear lateral, forward and rearward ray checks; this reduces unsafe merges but does not implement lane-graph route following or overtaking.
- Traffic lane-centre correction, horn proximity checks, shoulder offsets and recycled lane placement now use a travel-direction-relative lateral axis, so X-axis routes no longer apply their lateral correction along world X.
- Mobile graphics presets, controls remapping, mini-map and shared UI theme.

## Explicitly not complete
| Requirement | Current verified state | Remaining work |
|---|---|---|
| 15 distinct high-detail trucks | Profiles exist, but they share a placeholder truck model | Import/create 15 genuinely distinct, licensed, optimized 3D truck assets and interiors |
| High-quality texture pipeline | Procedural PBR shaders exist; no authored HD texture pack is present | Add licensed albedo, normal, roughness, metallic and ambient-occlusion maps |
| Detailed trailer and cargo assets | Procedural prototype geometry | Author distinct trailer types, cargo models, functional wheel/contact rigs and restraint details |
| Cars, buses, buildings and environment | Mostly procedural placeholder geometry | Replace with authored models, material sets, LODs and collision proxies |
| Recorded vehicle audio | Audio is synthesized placeholder output | Record or license engine RPM/load layers, horns, air brakes, gears, indicators, tyres, rain and ambient traffic |
| Destination-aware navigation | Bounded route graph and local junction choices only | Connect destination selection, route search, streamed geometry, turn instructions and arrival triggers |
| Traffic AI | Obstacle braking, shoulder-yield prototype and signal compliance | Add lane graph, route following, safe overtaking, opposing-lane checks, intersection right-of-way and pedestrian-safe zones |
| Trailer physics | Single chassis with raycast suspension/braking approximations | Tune articulation, axle/wheel contact, brake distribution, load shift and rollover behaviour against measured references |
| Weather and water | Visual weather, wet grip and bounded water resistance prototypes | Add robust visibility, puddle depth/interaction, water effects and surface transitions |
| Damage and recovery | Forgiving damage model and animated crane prototype | Add component-specific damage and physically coupled recovery only if justified |
| Android performance | Mobile renderer and quality caps exist | Measure FPS, frame time, memory, thermal behaviour and streaming on target OPPO A78 5G |
| UI typography | Shared tokens and semantic label variations exist | Add licensed font assets only after license review; verify scaling/readability on device |
| Release package | No current release build is verified | Build, test, profile and package only after explicit user authorization |

## Asset and scope constraints
- The assets/models directory contains only LICENSES.md; no imported truck GLB/GLTF/FBX/OBJ/BLEND model assets were found there.
- A source reference in a license note is not an imported asset and does not establish permission to redistribute a model.
- The 500–800 MB target must come from real, useful assets and audio, not filler files.
- Do not claim photorealism, calibrated physics, recorded audio, complete GPS or device validation until actually delivered and verified.

## Validation restrictions
- Source edits and repository reads are allowed.
- Do not run tests, CI, Godot exports, Android builds or APK generation without explicit authorization.
- Do not push changes to main; keep work on the feature branch.

## Latest source-only improvements
- Added bounded breadth-first route search (`find_route_path`) over the abstract junction graph using an adjacency index, with missing-node and malformed-graph guards. Four-way crossroads now expose both left and right branch nodes and rejoin edges. It is not connected to destination selection, real road geometry or GPS.
- Added rear-approach clearance checks to all three AI shoulder-yield paths (player obstruction, slower traffic and horn request), plus helper-level regression assertions. Assertions have not been executed.


### Horizontal traffic heading on graded roads
- `scripts/traffic_vehicle.gd`: `sanitize_travel_direction` now projects input onto the X-Z road plane before normalization. Road grade is handled by the road surface/collision system, not by the traffic lane heading; this keeps the lateral axis unit-length and prevents AI vehicles from receiving unintended vertical travel velocity.
- `tests/traffic_vehicle_test.gd`: added assertions for a direction containing vertical grade and for a vertical-only invalid heading fallback.
- Validation status: assertions were added but not executed; no build or CI was run.


### Direction-relative traffic recycling
- `scripts/main.gd`: traffic pool recycling now projects vehicle positions onto the player's horizontal driving direction, preserving the original near-rear / far-forward corridor for both same-direction and oncoming traffic. Recycled vehicles spawn ahead along the player's road corridor, retain their existing travel direction, and receive a lane offset relative to that direction.
- `scripts/traffic_vehicle.gd`: `should_recycle_traffic` now accepts signed forward-axis distance, rejects non-finite input, and preserves the existing 155 m rear / 920 m forward corridor limits.
- `tests/traffic_vehicle_test.gd`: added assertions for passed-behind, too-far-ahead, in-corridor and invalid-distance cases.
- Validation status: assertions were added but not executed; no build or CI was run.


### Surface-contact physics input hardening
- `scripts/truck_controller.gd`: road-surface friction and suspension values are now finite-checked and clamped at both direct surface assignment and overlapping sensor-contact entry. Empty surface names fall back to Asphalt; invalid mud-contamination input falls back safely instead of propagating NaN into tyre-grip calculations.
- `tests/surface_contact_test.gd`: added regression assertions for non-finite friction/suspension values, out-of-range suspension values and malformed sensor contact inputs.
- Validation status: assertions were added but not executed; no build or CI was run.


### Trailer cargo and brake input hardening
- `scripts/trailer_controller.gd`: runtime brake input now rejects non-finite values; cargo loading revalidates chassis/capacity bounds before mass and centre-of-mass updates; invalid centre-of-mass reference heights use safe defaults; trailer brake-load gain is sanitized at initialization.
- `tests/trailer_controller_test.gd`: added assertions for malformed centre-of-mass heights and non-finite runtime brake input.
- Validation status: test assertions added but not executed; no build or CI was run.


### Weather and off-road particle lifecycle
- `scripts/main.gd`: rain, snow and near-field fog emitters now stop when their transition has fully faded, while remaining active during fade-out. This avoids continuously running weather particle emitters when the selected/current weather has no corresponding effect.
- Dust emission now excludes `Wet mud`; wet-mud splash is selected through a dedicated surface predicate so muddy spray is not mixed with dry dust.
- Validation status: source changes committed; no tests, build, CI or device validation were run.


### Surface-dependent mud pickup
- `scripts/main.gd`: mud accumulation now uses separate pickup rates for wet mud, dry dirt/farm tracks, loose gravel and flooded/river surfaces. Speed and delta inputs are finite-checked and bounded; rain washes accumulated mud away on non-dirty surfaces.
- `tests/weather_horn_test.gd`: added regression assertions for relative pickup rates, rain wash-off and invalid numeric inputs.
- Validation status: assertions were added but not executed; no build, CI or device validation was run.


### Wetness-aware off-road dust
- `scripts/main.gd`: off-road dust strength now scales with vehicle speed, surface type and current weather wetness (including weather fade transitions), instead of switching solely on the weather state label. Dry dirt produces a stronger trail than loose gravel; wet conditions suppress dust smoothly.
- `tests/weather_horn_test.gd`: added assertions for surface-relative dust strength, wet-weather suppression, low-speed cutoff and invalid numeric inputs.
- Validation status: assertions were added but not executed; no build, CI or device validation was run.


### Wetness-scaled mud splash
- `scripts/main.gd`: wet-mud particle emission now uses actual weather wetness and accumulated truck contamination instead of a constant fully-wet input. Emission is suppressed until the truck has picked up some mud; particle count, velocity and spread scale with calculated spray strength.
- `tests/weather_horn_test.gd`: added an assertion that higher wetness/contamination produces stronger mud spray. Assertions have not been executed.
- Validation status: source and test changes committed; no tests, build, CI or device validation were run.


### Differential mud coverage on body and tyres
- `scripts/main.gd`: accumulated mud now uses separate opacity levels for lower body overlays and rotating tyre patches. Tyre patches become more visible than the body coating as contamination rises, instead of applying one identical alpha value to every surface.
- Validation status: source change committed; no tests, build, CI or device validation were run.


### Bounded mud-overlay opacity calculation
- `scripts/main.gd`: added a reusable finite-safe mud visual alpha helper. Contamination and per-surface coverage are clamped to 0–1 before material opacity is calculated, preventing invalid or out-of-range values from producing invalid overlay transparency.
- `tests/weather_horn_test.gd`: added regression assertions for body/tyre opacity scaling, clamping and invalid numeric inputs. Assertions have not been executed.
- Validation status: source, test and audit updates committed; no tests, build, CI or device validation were run.


### Safe shoulder direction for centered traffic lanes
- `scripts/traffic_vehicle.gd`: AI shoulder-yield paths now use a finite-safe lane-sign helper. A centered or near-centered lane offset does not guess a shoulder side or start a lane-change cooldown; positive/negative lane offsets retain their existing outer-shoulder direction.
- `tests/traffic_vehicle_test.gd`: added assertions for positive, negative, centered, near-centered and non-finite lane offsets. Assertions have not been executed.
- Validation status: source, regression assertions and audit updated; no tests, build, CI or device validation were run.


### Trailer suspension ray compression correction
- `scripts/trailer_controller.gd`: corrected the suspension contact calculation to use the ray's actual `ray_data.start` point; the prior reference used an undeclared `ray_start` identifier. Added a finite-safe, bounded compression helper and routed all four axle contacts through it.
- `tests/trailer_controller_test.gd`: added regression assertions for compressed contact, full-rest contact, invalid suspension settings and invalid ray coordinates. Assertions have not been executed.
- Validation status: source, regression assertions and audit updated; no tests, build, CI or device validation were run.


### Trailer physics non-finite runtime input guard
- `scripts/trailer_controller.gd`: trailer physics now rejects non-finite frame delta values. Brake-force calculation returns zero when either horizontal velocity component is non-finite, preventing NaN velocity from propagating into force vectors.
- `tests/trailer_controller_test.gd`: added a regression assertion for non-finite horizontal velocity. Assertions have not been executed.
- Validation status: source, regression assertion and audit updated; no tests, build, CI or device validation were run.
