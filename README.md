# Indian Truck Simulator

An Android-focused Indian truck driving simulator prototype built with Godot 4.3.

## Current systems in code
- Procedural environment detail pass: layered multi-clump tree canopies with visible branches, village-house roof parapets/door trim, multi-floor city windows and facade bands; farmer NPCs have restrained idle work-like arm motion.
- Continuous streamed Indian roads and procedural village, city and farmland scenery, with crop rows, lightly animated farmer figures, streetlight poles and illuminated house windows.
- Driving navigation HUD adds a local T-junction distance cue and warns when a side road is close; it deliberately does not claim turn-by-turn destination routing because the current road world is a repeating procedural layout rather than a surveyed GPS road graph.
- FOG and COLD weather add low-cost near-field mist particles on top of distance fog. This is a mobile-friendly atmospheric approximation, not true volumetric fog.
- Graphics: 1920×1080 logical design viewport, 4× 3D MSAA, FXAA, anisotropic texture filtering and LOW / MEDIUM / HIGH / ULTRA quality presets; ULTRA increases shadow distance, glow and particle detail. These settings are not a promise of native 1080p output on every phone.
- Mobile GPU scaling is now controlled by the quality preset: LOW 72%, MEDIUM 82%, HIGH 90%, ULTRA 100% 3D render scale, with matching shadow distance, fog density, glow and MSAA adjustments. This reduces pixel shading load on weaker Android GPUs; actual frame rate and thermal behaviour still require device profiling.
- Truck exterior detail pass includes PBR metallic paint, glazing, grille slats, lamps, mirror faces, cabin dashboard/seats/steering wheel, chassis rails, wheel guards, splash flaps, roof markers and rear tow plate.
- Truck cab and chassis use generated rounded multi-segment meshes for softer edge highlights; truck and trailer wheel cylinders use 48 radial segments and four rings for smoother silhouettes. These remain runtime-generated meshes, not externally authored high-poly GLB assets.
- Truck controller with different power, torque, cargo capacity, axle count and top speed profiles;
- Transmission safety validates every configured gear ratio, replaces non-finite or non-positive ratios with safe values, restores default ratios for an empty gearbox definition and clamps the selected gear to the available range. Regression coverage is registered in the manual Godot workflow; ignition can be switched on/off and restarted after recoverable engine stalls.
- Fifteen truck profiles grouped into A, B, C and D freight classes, including Indian, European and North American brands.
- Category freight rates: A ₹190/km, B ₹155/km, C ₹125/km and D ₹95/km, with cargo-weight contribution.
- Mobile driving HUD uses 20 dedicated SVG dashboard icons for steering, accelerator, brake, parking brake, indicators, hazard, headlights, weather, direction, interaction, dhaba, fuel, engine, cruise control, gearbox and horn; touch controls retain explanatory tooltips. Automatic transmission by default, optional manual gear selection, forward/reverse toggle, brake and handbrake.
- Cruise control can be enabled above 20 km/h in forward gear from the cruise-control icon or the mapped keyboard shortcut; it holds the captured speed, applies limited downhill braking, and disengages on driver throttle/brake input, reverse selection or engine shutdown.
- Hazard warning lights toggle from the hazard-warning icon or the mapped keyboard shortcut. Both front and rear indicator lamps flash together; hazards stay latched until toggled off and temporarily take priority over left/right turn-indicator commands.
- Separate Save / Resume panel and Garage panel. Offline save includes vehicle condition, position, active delivery, career and driver dispatch state.
- Offline save validation now rejects non-finite numeric values, clamps vehicle/career fields and saved transforms, removes duplicate or malformed owned-truck IDs, and restores the starter truck if the saved fleet list is empty. A dedicated regression script is registered in the manual validation workflow.
- Graphics settings now accept only LOW/MEDIUM/HIGH/ULTRA presets and 30/60 FPS caps; invalid runtime requests are ignored instead of silently changing to a different setting. A regression script covers normalization and invalid-value rejection.
- Graphics quality scaling now applies distinct LOW/MEDIUM/HIGH/ULTRA particle budgets to dust, water splash, mud splash and tyre spray; ULTRA no longer falls through to the HIGH particle count.
- Particle and tyre-track budgets now use one shared four-preset quality mapping, with regression assertions for LOW, MEDIUM, HIGH and ULTRA.
- Local save hardening: numeric vehicle/career values are clamped, non-finite values fall back safely, saved position/rotation vectors are bounded, owned-truck IDs are cleaned and de-duplicated, and invalid weather states reset to CLEAR before saving/loading.
- Garage tabs for engine oil, brake, tyre, engine, gearbox and suspension maintenance; accessories; class-based fleet; and drivers.
- Poor maintenance affects fuel use, estimated average, tyre grip, braking, engine torque, gearbox efficiency and suspension response; pothole zones apply localized grip/suspension penalties and contribute to puncture risk.
- Accessories currently include premium tyres, LED headlights, front bull bar, roof accessory bar and mirror upgrade.
- Company driver hire, category-priced rental drivers, driver assignment and timed remote dispatches on additional owned trucks.
- Remote driver trip timers use real elapsed time and settle after the game is reopened.
- 100 generated freight contracts, capacity filtering, cargo mass and active trip progress.
- Day/night with directional sunlight, blue moonlight and a visible moon disc, softened shadows, switchable streetlights and warm house lights; light drizzle, fog, cold mist, snowfall, light roadside snow cover, reflective rain puddles, wet/snow-tinted road materials, animated wipers and speed-responsive tyre spray.
- Indian traffic mix prototypes: cars, buses, goods carriers, motorcycles and tractors, with forward obstacle braking, side-clearance-checked outer-shoulder avoidance, bounded traffic recycling, rotating wheels, night headlights, rear brake lamps and timed red/amber/green signal response at village T-junctions.
- Traffic lateral avoidance now checks both the adjacent side strip and the forward shoulder corridor before moving, then uses bounded CharacterBody velocity rather than directly teleporting the vehicle sideways; recycled vehicles reset their base lane, temporary avoidance offset and cooldown so old manoeuvres cannot leak into a new spawn lane.
- Streamed T-junction geometry and warnings, city weighbridges with cargo-capacity checks, toll plazas with ₹150 crossing fee, roadside diesel station props with paid refuelling, and dhaba meal service.
- Player turn indicators automatically cancel after steering returns to centre following a turn; traffic vehicles flash indicators during shoulder avoidance.
- Player truck and trailer now share distance-aware braking at red/amber signals; opposing village signal phases avoid simultaneous green; front/rear indicator lamps, brake lamps and reverse lamps respond to vehicle state; trailer brake lamps illuminate under braking; cabin digital instruments display live speed, RPM, gear and fuel.
- Delivery completion requires the truck and attached trailer to be parked inside a marked destination bay, aligned with the bay and stationary; only then is the load unloaded and the contract settled. The driving HUD shows destination, completed route distance and remaining contract distance.
- Trailer load-dependent cargo sway, raycast-based independent axle spring/damper forces, visible trailer leaf-spring packs and shock absorbers at all four wheel positions, trailer braking response, cargo-specific crate/bag/steel-coil visuals, visible cargo restraint straps and restoring force to limit load shift.
- Collision damage is intentionally light and forgiving: only relative-speed impacts above 22 km/h add a small amount (maximum 2.5% per event at the 120 km/h cap, with accumulated condition loss capped at 25%); static road/terrain contacts are excluded. Damage persists in offline saves and can be repaired with full engine service at a city workshop.
- City truck workshops have a forecourt and service point; the garage panel requires the truck to be stopped near a workshop.
- Procedurally synthesized diesel engine loop, air-brake and gear-change effects, plus three selectable synthesized horn tones (single-tone, dual-tone and air-horn style); all remain synthesized placeholders pending recorded/engineered vehicle audio.
- Toggleable cabin camera with procedural dashboard, steering wheel, instrument display, centre console and seats.
- Procedural PBR terrain shader with multi-scale surface noise, bump-derived normal detail and roughness variation; truck paint also has procedural micro-normal/roughness detail. Tangent-space normal vectors are encoded in the expected 0–1 range so the shader detail does not invert or bias the surface normals.
- Added procedural foliage and plaster/masonry PBR shaders for layered tree canopies and village house walls/roofs; truck exterior now includes rotating tyre-tread blocks, mirror support arms, fuel-tank straps, step grip bars and visible windscreen-wiper hardware. Building shaders now add subtle vertex displacement, procedural roughness variation, cavity-style ambient occlusion and restrained clearcoat; foliage adds low-intensity AO/clearcoat. The world environment now uses mobile-safe distance fog, a local cubemap reflection probe and the existing filmic colour grading. The sky remains procedural, not an HDRI texture; true volumetric fog and planar reflections are not enabled in the mobile renderer.
- Off-road dust plume on loose surfaces and persistent short tyre-track marks on dirt, mud and gravel; cinematic filmic tone mapping, restrained glow and contrast/saturation grading.
- Off-road water-splash particle feedback on flooded-road and wet-mud surfaces, plus graphics-quality-scaled exhaust, dust, splash and tyre-track effects.
- Compact live mini-map with player heading and nearby traffic markers; pause menu with explicit resume and save-before-exit controls, plus lifecycle autosave on app pause/focus loss.
- Procedural long winding village loop roads, narrow residential alleys and short connecting lanes, with drivable collision surfaces and surface-specific handling; the mini-map draws the village loop and alley layout. World streaming now only rebuilds its chunk window when the truck crosses a segment boundary, reuses preloaded terrain/building/foliage shader resources, and distance-culls non-road scenery meshes beyond 260 m while preserving road and collision geometry.

## Open in Godot
1. Open the repository folder in Godot 4.3 or later.
2. Let Godot import the project.
3. Run the main scene.

## Validation and release status

A manual-only Godot validation workflow is configured to import and parse the project, start the main scene headlessly, and run regression tests for career management, offline save type/range validation and save-version compatibility, graphics settings, truck damage, transmission gear bounds, traffic signal timing and lamp initialization, traffic vehicle spawn parameters, trailer brake/cargo input validation, world-streamed T-junction generation, turn indicators, hazard lights, player signal braking, opposing traffic phase, weather and horn behavior, delivery unloading, and shallow-water resistance.

The GitHub Actions Android validation run for commit `50b6bf6` completed successfully on 2026-12-31: Godot import/parse, headless main-scene startup, all 16 regression tests, Android export configuration, debug APK export and artifact upload passed. The generated debug APK is published as the `IndianTruckSimulator-Android-debug` workflow artifact (14-day retention). CI success does not replace installation, graphics, controls, performance or lifecycle testing on a physical Android phone; those checks remain outstanding.

## Known limitations
- The current fleet has 20 profiles (12 Indian and 8 European), with distinct procedural Indian/European cab silhouettes, profile badges, per-truck horn loadouts and visible axle suspension details. These are still procedural models, not 20 separately authored brand-accurate high-detail vehicle assets.
- Remote driver dispatch uses a saved travel-time/economy calculation, not a second live 3D truck simulation.
- Freight route distances and completion remain career progression data. Destination parking is a generated local parking bay rather than a surveyed real-world depot, and the game does not yet have a full road-network navigation graph or GPS-accurate depot coordinates. Madhya Pradesh regional signs and additional Chhindwara corridors are included, but route geometry is not a surveyed map.
- Timed red/amber/green signals now control basic traffic stopping at village T-junctions. Cross-traffic right-of-way, safe overtaking and fully planned multi-lane route changes remain incomplete. Traffic vehicles are recycled within a bounded corridor to maintain a continuous ambient stream.
- Trailer spring forces, restrained cargo shift and braking are simulation approximations and need runtime tuning.
- Visible trailer suspension hardware now follows the independent axle compression estimate, but the trailer still uses a single rigid-body chassis with spring forces rather than a fully articulated multi-axle physical suspension rig. Cargo restraint and shift remain simplified approximations.
- Flooded-road and wet-mud resistance is a stable shallow-water drag approximation with splash particles and accumulated visual mud; it is not a full fluid solver, buoyancy model, deformable mud simulation or per-wheel water displacement.
- The mini-map is a local road/traffic overview with nearby junction branches, not a full GPS route graph; contract destinations still lack world-coordinate depot navigation.
- Synthesized engine/horn/brake/gear sounds are placeholders, not recorded vehicle audio.
- Crane recovery now animates a cable and hook, but the lift is not a physically tensioned winch simulation.
- Farmer and crop visuals, night lighting and weather effects are procedural prototypes; farmer animation is idle-only, with no walking, work tasks or traffic-aware navigation. Lighting quality and mobile touch layout need real-device testing.
- The sky is procedural rather than a captured HDRI; true volumetric light shafts, screen-space ambient occlusion and camera motion blur are not enabled in the mobile renderer profile. Terrain tracks are visual marks, not deforming collision geometry.
- Important graphics limitation: current trucks and scenery are still procedural low-poly/blockout geometry with shader-based surface detail. No authored high-resolution PBR texture set, photogrammetry, HDRI capture, or brand-specific high-detail GLB vehicle/environment asset pack is included yet. The ULTRA preset improves rendering quality but cannot turn placeholder geometry into photorealistic assets.
- The game is an evolving prototype, not a bug-free finished release.
