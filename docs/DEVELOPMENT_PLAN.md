> **Master remaining-work register:** Use [docs/MASTER_REMAINING_WORK.md](MASTER_REMAINING_WORK.md) as the single stable count of 10 major workstreams. Small fixes belong inside those workstreams and do not increase the count.

Traffic signal selection now measures lateral distance relative to each vehicle's travel direction instead of assuming every road runs along the global Z axis; regression assertions cover both travel axes and signals ahead/behind.

# Indian Truck Simulator — implementation roadmap

## Implemented in source (runtime and physical-device validation outstanding)
- [x] Shared UI typography tokens and semantic display/section/body/caption/micro label variations applied across the main menu, driving HUD and major panels; uses the bundled Godot font, with runtime visual validation still outstanding.
- [x] Godot 4 Android-oriented project using the mobile GL Compatibility renderer
- [x] VehicleBody3D truck foundation with four wheel nodes, steering, torque-curve engine and automatic six-speed transmission
- [x] Fuel consumption, cargo/load mass adjustment, refuelling API and basic wear variables
- [x] Touch controls, chase/cabin camera toggle, day/night toggle and separate headlight controls
- [x] Continuous streamed road sections with forward generation and behind-player cleanup
- [x] Procedural rural, village, city and farmland scenery, houses with warm window/interior lights, streetlights, crop rows, lightly animated farmer figures, shopfronts, signs, dhaba and parked vehicle placeholders
- [x] Highway surface types: asphalt, patched asphalt, rough asphalt and loose gravel; surface-dependent friction and suspension settings
- [x] Collidable recessed pothole sections and raised speed breakers
- [x] Dirt, gravel and stone-like side-road foundations; junction route options and a bounded planning graph exist, but destination-aware GPS routing is not implemented
- [x] Animated water shader and pond/canal/bridge foundations
- [x] Basic two-way traffic with forward obstacle detection, braking response and timed signal compliance at village T-junctions; AI now brakes against the nearest lane-aligned signal only
- [x] AI traffic vehicles have physical collision shapes for obstacle-ray detection, traffic-to-traffic contact and player collision reporting; runtime braking and collision behaviour still require validation
- [x] Bounded ambient traffic recycling to keep a finite moving traffic pool around the player
- [x] Side-clearance ray check before outer-shoulder avoidance; common mirror and bumper detail on procedural traffic models
- [x] Light drizzle, fog and cold mist, snowfall particles, light roadside snow cover, reflective rain puddles, wet/snow-tinted road materials, wet-weather grip response, animated wipers and speed-responsive tyre spray (prototype)
- [x] Offline ConfigFile save foundation
- [x] Cargo trailer with four wheel visuals, braking response, pin-joint hitch, visible cargo restraint straps and restoring force to limit cargo shift
- [x] Trailer suspension prototype now includes static sprung-load support at rest, compression/damping response, chassis-aligned raycasts on banked/graded roads, chassis-up force direction and rejection of steep side contacts; per-wheel ground contact and real-world tuning still require runtime validation
- [x] RPM, fuel, load, road surface, weather and career HUD indicators
- [x] Offline contract board and career accounting foundation, including delivery progress, payouts, hired-driver roster and truck ownership data
- [x] Basic on-foot exit/return mode with a local villager conversation prompt
- [x] Connected rough village shortcut branches with ruts, roadwork barricades, cones and dug-up road patches
- [x] Long parallel kachha shortcut segments with low-grip surface sensors, deeper ruts and muddy puddle visuals
- [x] Contract cargo is loaded onto the trailer when accepted and unloaded on delivery; empty and loaded trailer mass affects the truck
- [x] Prototype exterior accessory geometry: bull bar, mirrors and roof bar
- [x] Procedural 3D truck exterior detail pass: glazing, grille, lamps, steps, fuel tanks, exhaust stacks and metallic wheel hubs
- [x] Toggleable procedural cabin interior with dashboard, steering wheel, instrument display, centre console and seats
- [x] Day/night lighting with sunlight, moonlight, visible moon disc, softened directional shadows, switchable street/house lights, player and AI traffic headlights, rear brake lamps, reverse lamps and trailer brake lamps
- [x] Three selectable synthesized horn styles: single-tone, dual-tone and air-horn style
- [x] Diesel exhaust smoke particle prototype, load/throttle-responsive particle density and engine-off shutoff
- [x] Procedural terrain PBR noise, bump-derived normal detail and roughness variation; truck paint micro-normal detail
- [x] Procedural foliage and plaster/masonry PBR shaders applied to tree canopies and village buildings; extra rotating tyre tread blocks, mirror arms, fuel straps, step grips and wiper hardware on the player truck
- [x] Off-road dust trail and persistent visual tyre-track marks on loose surfaces
- [x] Speed-triggered water-splash particles on flooded-road and wet-mud surfaces; LOW/MEDIUM/HIGH quality caps for exhaust, dust, splash and tyre-track effects
- [x] Compact live mini-map with player heading and nearby traffic markers; pause/resume menu and save-before-exit action, with lifecycle autosave on application pause or focus loss
- [x] Add a 1920×1080 logical viewport, 4× 3D MSAA, FXAA, anisotropic texture filtering and LOW / MEDIUM / HIGH / ULTRA graphics profiles; tune shadows, glow and particle counts by profile
- [x] Persist master volume, validated UI scale and complete control-event bindings; saved remapped actions are restored before gameplay defaults are registered, preventing old keys from being re-added; reset restores project defaults. Menu and in-game settings expose bounded UI-scale sliders (runtime visual validation remains outstanding)
- [x]  Extend the procedural truck exterior with PBR paint, cabin glazing/interior, chassis rails, wheel guards, splash flaps, roof markers and rear towing details
- [x] Build drivable long winding village loop roads, narrow residential alleys and short connector lanes with surface sensors; render village road layout on mini-map
- [x] Reduce world-streaming CPU work by updating chunk windows only on segment changes; preload shared shader resources and distance-cull non-road scenery meshes while keeping road/collision geometry available
- [x] Lightweight ambient farmer idle animation (head/arm/body sway; no pathfinding or work-task AI)
- [x] Cinematic filmic tone mapping with restrained glow and color grading
- [x] Left/right indicator lamp blink visuals tied to the truck indicator state
- [x] Automatic player turn-indicator cancellation after steering returns to centre; traffic avoidance indicators
- [x] Player and trailer red/amber signal braking; opposing signal phase safety; live cabin speed/RPM/gear/fuel readout; front/rear turn lamps, brake lamps and reverse lamps
- [x] Stop-to-unload delivery completion with regression test; live destination/progress/remaining-distance HUD
- [x] Per-delivery procedural road profile seed with varied surface/width/settlement/roadwork/junction patterns and route-seeded roadside randomness (not a surveyed GPS route graph)
- [x] Delivery active-play timer with a 15-minute minimum; per-contract target duration scales with route gameplay distance and payout (up to 120 minutes), with offer-board estimate and live navigation HUD clock
- [x] Per-trip seeded starting weather and automatic weather rotation every approximately 3–5 active minutes with gradual transitions
- [x] Distinct procedural road-width classes for single-lane village roads, narrow kachha/gravel lanes, two-lane highways, four-lane arterials and six-lane expressways, with width-matched lane markings
- [x] Procedural four-way crossroads alongside T-junctions, village alleys, rough and unpaved shortcuts, and larger village homes (visual prototypes; not surveyed real-world road geometry)
- [x] Procedural steep uphill/downhill ghat grades and banked road sections with matching rotated road collision, plus rocky roadside markers on selected unsealed climbs
- [x] Temporary farm-access tracks with deep wheel ruts and a low-grip dirt contact sensor
- [x] Shallow river-ford crossing prototype with submerged stone bed, approach ramps and water-surface grip/suspension contact response
- [x] Throttle-dependent grip reduction on loose surfaces for controlled wheel slip, with separate surface sensor values
- [x] Loaded uphill grade requests lower automatic gears and increases engine fuel-load demand; downhill grade increases engine braking without double-counting gravity
- [x] Speed-responsive dust from dirt/gravel/potholes/temporary tracks, water spray from river fords and puddles, and accumulated mud overlays on truck body and detected axle tyres
- [x] Mixed 3D traffic prototypes with cars, buses and light goods vehicles
- [x] Rollover detection with an on-screen crane recovery action, visible crane prototype and recovery fee

- Procedural diesel engine, horn, air-brake and gear-change sound effects (placeholder synthesis, not recorded vehicle audio)
- Roadside diesel station props and paid refuelling interaction; city weighbridges with cargo-capacity checks; toll plaza props with one-time ₹150 crossing fee; dhaba meal purchase and driver energy

- [x] Traffic obstacle-braking helper now clamps distance, braking strength and following-gap inputs and safely handles non-finite values; full route-aware lane changes and intersection right-of-way remain open.
- [x] Streamed junctions expose deterministic straight/left/right route choices and a bounded main-corridor/branch/rejoin graph; a bounded breadth-first shortest-path helper now finds paths through an adjacency-indexed graph; four-way crossroads expose both left and right branch nodes and rejoin edges. Destination selection, streamed road geometry and GPS are not connected.
- [x] AI shoulder-yield checks now verify lateral, forward and rearward clearance before moving toward the shoulder; this is a local safety gate, not route-aware lane changing or overtaking.
- [x] Driving HUD reads the streamed junction helper and displays straight/left/right options only when the next generated junction falls within the active delivery's remaining distance; this is bounded local guidance, not destination-aware GPS pathfinding.
- [x] Fog and wet-road conditions reduce AI traffic target speed through separate bounded factors (dense fog floor 0.62, fully wet road floor 0.82); this is a conservative gameplay response, not sensor-based visibility or measured tyre-water physics.
- [x] World wetness and snow-cover setters now sanitize non-finite inputs and clamp finite intensity values; regression assertions cover NaN, infinity and out-of-range values.
- [x] Wet-weather traction now sanitizes non-finite wetness input and exposes a bounded friction multiplier helper with dry/half/full-wet regression assertions; this remains a gameplay grip approximation, not measured tyre-water physics.
- [x] Career save files now carry an explicit schema version; legacy unversioned saves are treated as version 1 and normalized through existing ID migrations, while unknown future versions are protected from overwrite.
- [x] Career save schema validation is centralized and has regression assertions for legacy, current, future and invalid version values.
- [x] Career truck resale API: blocks sale of the selected/starter truck and trucks assigned to remote dispatch; returns 55% of catalogue price and persists the updated fleet/balance; garage sale UI includes confirmation and disables invalid sale states

## Remaining major work
1. Validate and tune vehicle/trailer physics on-device; improve trailer brake distribution and stable articulation. Cargo restraint straps and a restoring force now limit load shift, but their parameters still need on-device tuning.
2. Replace placeholder truck, trailer, cars, buses and buildings with detailed original 3D models, interiors, mirrors, lights, materials and optimized LODs.
3. Replace synthesized placeholder audio with recorded/engineered diesel RPM/load layers, gear changes, air brakes, horns, indicators, tyre/road noise, rain and ambient traffic.
4. Expand traffic AI: add route-aware lane discipline, safe overtaking, full intersection right-of-way and pedestrian-safe zones. Traffic vehicles now follow a bounded shoulder-yield/braking prototype with indicators; timed red/amber/green lights make traffic slow and stop at village T-junction approaches. Cross-traffic right-of-way and opposing-lane overtaking remain intentionally unimplemented.
5. Build a complete navigable road network and route guidance: connected route graph, city streets, village links, NPC route choices and destination triggers. The HUD now scans the same seeded segment rules as the streamed world and reports the next generated T-junction/crossroad distance; this is local junction guidance, not a route graph or GPS navigation. Toll plaza visuals and a one-time crossing fee are implemented, and city weighbridges check cargo against the selected truck's payload capacity.
6. Add weather depth: current rain/fog, wet-road visuals and wipers are prototypes; add puddle physics, more detailed tyre spray, changing visibility, weather transitions and water interaction.
7. Add mountain/ghat roads, elevation, curves, bridges, tunnels, drainage, roadworks and roadside details.
8. Complete career gameplay: deeper accessory customization, expanded cargo selection/loading, service-centre location enforcement for each repair action and operating expenses. Truck resale API and a confirmation-based garage sale interface are present; paid fuel-station refuelling, driver assignment and parallel hired-driver trips are implemented.
9. Complete save migration/versioning and accessibility. Graphics quality, FPS, volume, UI-scale and in-game keyboard remapping/reset controls are now present; settings runtime validation remains outstanding.
10. Profile frame time, memory and chunk generation on the target Android phone; optimize before increasing world density.

## Known limitations
- The procedural truck exterior/interior, traffic vehicle bodies and recovery crane are low-poly prototype geometry, not authored high-detail vehicle assets; no photorealistic texture packs or unique truck GLB models have been added yet.
- The sky is procedural rather than a captured HDRI; true volumetric light shafts, screen-space ambient occlusion and camera motion blur are not enabled in the mobile renderer profile. Dynamic tyre tracks are visual marks, not deforming collision geometry.
- Crane recovery animates a cable and hook and rights the truck for ₹5,000, but the hook is not physically attached and cable tension/winch forces are not simulated.
- Exhaust smoke, indicator lamp flashing, snowfall, puddles and tyre spray are prototype visual effects; synthesized diesel, horn, air-brake and gear-change audio still needs recorded/engineered samples and lighting needs visual and performance tuning on a real Android device.
- All current scenery and vehicle models are prototype placeholder geometry, not photorealistic assets.
- Traffic obstacle braking, side-clearance checks and signal compliance are simple ray-based prototypes; bounded recycling maintains a finite ambient pool, not a fully simulated traffic network. Timed red/amber/green signals are present at village T-junctions, but cross-traffic right-of-way, overtaking and safe lane changes are not implemented.
- Rain/fog/cold/snow, wet-road and snow-tinted materials, reflective puddles, animated wipers and speed-responsive tyre spray are prototypes. Puddle physics, deeper water interaction and changing road-water depth are not implemented.
- Potholes have collision geometry and localized grip/suspension and puncture-risk sensors; impact and suspension response still need in-game tuning.
- Collision damage uses relative impact speed, excludes static road/terrain contact, adds at most 2.5% per event at the 120 km/h cap and caps accumulated condition loss at 25%. It is intentionally forgiving and is not a structural crash simulation.
- Trailer wheels are visual-only; independent raycast spring/damper forces act at four axle points, but wheel-ground contact geometry, load shift/tipping and multi-axle braking remain approximations.
- On-foot mode and villager dialogue are prototype interactions; farmer figures only perform idle animation and do not walk, work or react to traffic.
- Accessory geometry is currently visual placeholder geometry, not a garage customization system.
- Side roads are physically connected prototype branches, but are not yet connected to a navigable route graph; NPC dialogue does not yet calculate a real route or dynamically reroute the truck.
- Contract distances are career data; there is no complete route/destination system yet to guarantee that each named city trip is geographically represented.
- The engine, tyre and drivetrain calculations are approximations, not calibrated real-truck telemetry.
- Grade-aware transmission logic is a gameplay model: the physics engine supplies gravity on rotated road collision, automatic gear selection responds to uphill grade and payload, and fuel demand/engine braking scale with grade. It is not a calibrated diesel ECU, turbo/boost, clutch-temperature or engine-stall simulation. Wheel slip is approximated by reducing VehicleWheel3D friction under high throttle on low-grip surfaces; there is no full tyre contact-patch or deformable-terrain solver.
- Dust, water spray and mud buildup are speed/surface-triggered particle and overlay effects. Mud patches are visual overlays on tyre meshes and lower body panels, not a physically simulated mud layer; water spray has no fluid mass, wheel-by-wheel displacement or splash interaction with nearby geometry.

## Engineering rules
- Keep the game playable offline; cloud services remain optional.
- Keep mobile performance and storage use in scope for every asset/system.
- Do not claim runtime validation, photorealism, complete simulation or a finished APK until those have actually been tested.
- Do not trigger APK exports/builds as part of routine feature coding; validate only when explicitly needed.


## Persistent driving, fleet and garage systems
- Added a versioned local save (version 3), value clamping on load, a local autosave snapshot every five seconds and on Android application pause / window close. The snapshot stores truck position, rotation, fuel, engine state and maintenance condition, while career saving retains active delivery progress.
- On relaunch, a truck previously moving above the save threshold is restored stopped and offset toward the roadside; a previously stopped truck resumes at its saved location. This is an initial safe-resume approximation and still needs device testing for Android lifecycle behavior and roadside placement.
- Added 100 generated freight contracts across ten route pairs and ten cargo categories. Contract previews filter loads by the selected truck's rated capacity.
- Added four engine/capacity profiles, purchase options, a garage service panel, oil/brake/tyre/engine wear, tyre replacement, premium tyre grip and LED headlight upgrades.
- Visual detail pass: tyre tread is now a three-row, 24-block staggered radial pattern batched into MultiMesh instances; raised sidewall bead rings, rim lips and ventilation details are generated for each wheel. Rear axles receive a second visual tyre per side with its own batched tread, metal rim, ring and lug details. These rear dual tyres are visual-only; the existing VehicleWheel3D contact patches still provide the physics, so this is not a calibrated dual-wheel tyre simulation.
- Cab exterior pass: added a framed split windscreen, side-window seals and pillars, separate headlamp housings/lenses, grille perimeter trim, bumper end caps, door panel seams and lower sill trim. These are additional procedural MeshInstance3D details on the existing cab silhouette, not an imported high-poly truck body or texture set.
- Cabin interior pass: added clutch/brake/accelerator pedal faces, gear knob, parking-brake lever, HVAC vents and slats, dashboard control knobs/switches, gauge needles and warning lamps, seat headrests/bolsters/belts, and interior door pulls/window cranks. These are static visual details; the added switches and gauges are not yet wired to functional vehicle telemetry or controls.
- Vehicle lighting detail pass: added separate headlamp housings, rear lamp housings, front amber side markers and rear red running markers. Rear brake and reverse states now also drive low-range OmniLight3D spill near the rear lamps; existing headlight SpotLight3D, emissive lenses, brake/reverse emissive lamps and indicator flashing remain in place. The lighting is still a stylized real-time approximation and needs in-game visual/performance tuning on target Android hardware.
- Mirror visibility pass: added separate main mirror shells and reflective-looking metallic faces on both sides, lower convex mirror assemblies and a small interior rear-view mirror, with regression assertions for each assembly. These faces use a metallic material but are not live render-to-texture mirrors; they do not display a dynamically rendered rear camera view.
- Animated windshield wipers: removed duplicate static cab wiper meshes and consolidated both arm/blade assemblies under animated pivots. Sweep rate and travel scale with smoothed rain wetness; the arms return toward their parked position as rain fades. Visual-only: no windshield water film or shader clearing is simulated.
- Water handling pass: shallow puddles now apply low rolling resistance, wet mud a moderate penalty, and flooded-road / river-ford contacts stronger resistance. The resistance is bounded and increases with vehicle speed and a relative surface-immersion factor; these factors are gameplay tuning values, not measured water depths or fluid-dynamics simulation. Existing surface friction still controls tyre grip, while splash particles remain visual effects.
- Tyre spray follow-up: wheel spray, road splash and mud spray particle counts and launch speeds now scale with truck speed and the current wetness / contacted surface category. Flooded roads and river fords produce stronger spray than shallow puddles; dry surfaces suppress water spray. This remains a GPU particle visual effect, not displaced water, tyre-specific fluid interaction or measured splash height.
- Limitations: purchased truck profiles currently change performance and rated cargo capacity but still use the same placeholder truck model; accessory inventory is limited; driver-specific maintenance, detailed engine component failures, tyre models and cargo dynamics remain unfinished. Regression scripts are present in the repository, but no current build, CI run, test execution or physical-device validation is claimed for this implementation pass.


## Separate save, garage, freight classes and driver management
- Added a dedicated Save / Resume panel separate from the Garage. Manual local save is available, while the five-second checkpoint and application-pause save remain active.
- Garage is split into Service, Accessories, Fleet A-D and Drivers tabs.
- Fleet classes and freight rates: A ₹190/km, B ₹155/km, C ₹125/km and D ₹95/km. Current grouping: A = Volvo FH16, Scania S770, MAN TGX; B = BharatBenz 4228T, Ashok Leyland 4825, Mercedes-Benz Actros; C = DAF XF, Iveco S-Way, Renault Trucks T, Volvo FM; D = Tata 4018, Eicher Pro. Contract gross payout is calculated from the selected truck class plus cargo weight.
- Service options include engine oil, brakes, tyres, engine, gearbox and suspension. Repair and accessory-install actions recheck that the truck is stopped near a workshop at the moment of purchase, not only when the garage panel was opened. Tyre grip, braking force, engine output, gearbox efficiency, suspension response and estimated fuel average are affected by wear. Fuel consumption increases as engine, oil and tyre condition deteriorate.
- Accessory shop currently includes premium tyres, LED headlights, front bull bar, roof accessory bar and mirror upgrade. Purchased accessory ownership is saved and restored.
- Driver options include hiring a company driver (₹15,000 hiring fee, ₹1,800 per completed trip), reserving a category-priced rental driver for the player's next delivery (A ₹6,500, B ₹5,200, C ₹4,000, D ₹3,000), and assigning hired drivers to the next player delivery.
- Remote dispatch can send an available hired driver on another owned truck. Each dispatch stores the truck, route, class, estimated duration and costs; completion is settled against real elapsed time and remains saved while the game is closed.
- Saved remote-driver dispatch records are validated on load: invalid truck references, missing fields, non-finite or negative values and unreasonable financial values are discarded before settlement. Duplicate truck or driver assignments are also removed, preserving one active dispatch per owned truck and driver. Dispatch distance, duration, future schedule and driver-cost values also have explicit bounds. Career saves also sanitize balances, totals, owned truck IDs, hired-driver records, accessories, rental-driver data and active-trip fields before writing or after loading.
- These are gameplay/economy prototypes. Remote driver dispatches use estimated travel-time calculations rather than a simulated second 3D vehicle on the road. Accessory geometry and vehicle profiles still need richer model assets and on-device visual testing.


## Traffic protection and terrain deformation follow-up
- Player truck is a protected traffic obstacle: AI vehicles brake early and may move toward the outer shoulder only after side and forward clearance checks.
- Mud contamination is retained on tyres and reduces grip progressively; clean-road/rain exposure gradually washes it away.
- Dirt/mud tyre paths use shallow rut-profile meshes as a visible deformation prototype. These are not runtime collision-mesh deformation.
- Full fluid dynamics, deformable collision terrain, authored high-detail vehicle/world GLB assets, image-based PBR maps and calibrated real-vehicle physics/audio still require production assets and measured tuning.


## Brake thermal behaviour follow-up
- Service-brake temperature now rises with braking input and vehicle speed, and cools toward ambient temperature with additional airflow cooling while moving.
- Brake torque begins fading above 260°C and is bounded to retain at least 55% of nominal service-brake force at the upper temperature cap. Brake service resets wear and the simulated brake temperature.
- This is a gameplay thermal approximation, not a measured brake-disc thermal model; no temperature sensor UI or wheel-by-wheel brake temperature is implemented. Regression assertions were added but not executed.

- Trailer brake distribution follow-up: the main controller now passes tractor mass into the coupled trailer brake controller. Trailer brake demand receives a bounded gross trailer-to-tractor mass bias (0.88–1.18), so heavier combinations get proportionally more trailer braking while the existing friction cap remains active. This is a gameplay distribution approximation, not a measured pneumatic brake-pressure model or wheel-by-wheel ABS system; regression assertions were added but not run.

- [x] Menu and in-game UI share one theme resource and semantic display/section/body/caption/micro label variations; button sizes and world-space marker size use shared tokens. No third-party font file has been added, so the game uses Godot's bundled default font consistently.
