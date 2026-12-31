# Indian Truck Simulator — Master Remaining Work Register

This is the single stable register. There are **6 major workstreams still waiting**. Workstreams 8, 9 and 10 have moved into active execution and are no longer counted as waiting. Small fixes, regression assertions and commits belong inside these workstreams; they do not increase the count. A workstream is complete only when its acceptance criteria are met and the required validation is recorded.

## Status key
- **Source work possible now:** can be implemented and reviewed in repository source without running tests/builds.
- **External/runtime blocked:** requires licensed assets, recorded audio, user-provided decisions, or authorized runtime/device validation.
- **Not complete:** a prototype or helper exists, but the acceptance criteria below are not met.

## The 6 remaining workstreams

### 1. Truck, trailer and vehicle physics — highest priority
**Current state:** Truck dynamics, engine/gearbox, braking/ABS approximations, surface grip, grade response and a four-point raycast trailer suspension prototype exist. Trailer cargo mass/CoM and brake-load logic exist. Recent finite-input and suspension-ray corrections are source changes only; they have not been executed or tuned in-game.

**Remaining tasks**
- Review truck force/torque, braking, steering, tyre grip, suspension and mass calculations for unit consistency, finite-value safety and frame-rate dependence.
- Improve trailer articulation, hitch forces, yaw stability, axle load distribution, wheel-ground contact and multi-axle brake distribution.
- Check loaded/empty trailer behaviour, braking downhill, cornering, uneven/banked roads, rollover and recovery interactions.
- Improve pothole, speed-breaker, gravel, mud and shallow-water response without claiming calibrated real-world simulation.
- Add focused regression assertions for discovered defects.

**Acceptance:** no known source-level physics defects remain in reviewed paths; tests/build/device validation are later run only with permission; parameters are tuned using recorded in-game observations. Do not call physics realistic/calibrated before evidence.

### 2. AI traffic, road rules and pedestrian safety
**Current state:** mixed traffic prototypes, obstacle braking, signals, shoulder clearance, direction-relative lane handling and recycling exist. There is no complete road/lane graph or reliable route-aware behaviour.

**Remaining tasks**
- Add lane/road topology and route-following for cars, buses, goods vehicles, tractors and motorcycles.
- Implement safe lane changes/overtaking with front/rear/opposing-lane checks and abort logic.
- Implement intersection priority, cross-traffic handling, stop/yield rules and signal phase handling.
- Add pedestrian-safe zones and conservative interaction rules.
- Improve traffic spawning, de-spawning, collision response and vehicle variety.

**Acceptance:** AI decisions are route/lane aware, avoid unsafe merges and handle intersections consistently; runtime behaviour still requires validation.

### 3. Connected roads, destinations and GPS navigation
**Current state:** streamed road segments, seeded junctions, a bounded abstract route graph, shortest-path helper and local junction HUD prompts exist. Named career distances are not a surveyed connected map.

**Remaining tasks**
- Connect route graph nodes/edges to actual streamed road segments and junction geometry.
- Add destination/depot coordinates, route selection, turn-by-turn instructions, rerouting and arrival detection.
- Make mini-map and navigation reflect the same route data as the world.
- Add connected city streets, village links, bypasses and branch/rejoin roads.
- Clearly label fictional/compressed route distances rather than implying surveyed GPS accuracy.

**Acceptance:** selecting a destination creates a traversable route; navigation, streamed roads and delivery completion agree.

### 4. Truck, trailer, cargo and environment 3D assets
**Current state:** most vehicles and scenery use procedural placeholder geometry. The models folder has a license note, not imported production truck assets.

**Remaining tasks**
- Create or import licensed, optimized and genuinely distinct Indian truck models and cabins; do not count profile variants as distinct models.
- Add detailed trailers and cargo types, with appropriate collision proxies and physical contact where required.
- Replace placeholder cars, buses, tractors, motorcycles, buildings, props and roadside assets.
- Add authored PBR material/texture sets and appropriate LODs.
- Verify every external asset's license and attribution before redistribution.

**Acceptance:** asset files are actually present in the repository, licensed, integrated, optimized and visible in-game. No asset is counted from a link or placeholder reference alone.

### 5. Audio system
**Current state:** procedural/synthesized placeholder engine, horn, air-brake and gear sounds exist.

**Remaining tasks**
- Replace placeholders with recorded or properly licensed engine RPM/load layers.
- Add gear/clutch, air-brake, horns, indicators, tyre/road, rain, traffic and environment audio.
- Implement speed/load/pitch blending, distance attenuation, cabin/exterior mix and audio settings.
- Verify license/attribution and mobile file size.

**Acceptance:** final audio samples are integrated and state-responsive; synthesized placeholders are no longer presented as recorded vehicle audio.

### 6. Weather, water and surface interaction
**Current state:** rain, fog, snow, wet grip, puddle visuals, wipers, spray, dust and mud accumulation prototypes exist.

**Remaining tasks**
- Improve weather visibility changes and smooth transitions.
- Add puddle depth and wheel interaction, water-depth variation and more convincing spray.
- Improve rain/wet-road transitions, drainage and surface-specific grip response.
- Refine mud pickup/wash-off, tyre/body coverage and particle lifecycle.
- Keep visual effects within mobile performance budgets.

**Acceptance:** weather state, road surface response, vehicle effects and HUD remain consistent across transitions; water remains explicitly an approximation unless a real fluid model is implemented.

### 7. World, roads and regional content — IN PROGRESS
**Current state:** procedural rural/village/city/farm/ghat/ford/roadwork prototypes exist. Geometry is not a complete geographically accurate Madhya Pradesh map. Road-grade alignment has been improved so the main road, its collision, shoulders, road-edge lines, lane markings, surface details and speed breakers receive the same grade transform; source-level regression assertions were added. This is not yet a continuous curved-road or geographically accurate map solution.

**Remaining tasks**
- Expand continuous curved mountain/ghat roads, bridges, tunnels, drainage, retaining walls and roadside protection.
- Improve city streets, village layouts, junction geometry, road shoulders, markings and road signs.
- Add varied regional landmarks, vegetation, buildings and traffic context.
- Improve road mesh/collision continuity across grade, bank and curve transitions.
- Add roadworks, service areas, weighbridges and rest stops where missing or incomplete.

**Acceptance:** roads and props connect without obvious geometry/collision discontinuities and support the route/navigation system.


## Active work — removed from the remaining count

### 7. World, roads and regional content — IN PROGRESS
**Current source change:** align the visible road deck, road collision, shoulders, lane markings and surface details to the same segment grade transform. The helper rotates both node basis and local position, preventing road-edge details from remaining flat while the carriageway is sloped.

**Remaining tasks:** continuous curved road geometry, cross-segment grade/bank continuity, bridge/tunnel/retaining-wall expansion, junction/shoulder/sign refinements and regional prop variety. No runtime validation has been performed.


### 8. Career, economy, garage and service gameplay — IN PROGRESS
**Current state:** contracts, delivery accounting, fuel, tolls, weighbridges, hired drivers, remote dispatch, truck ownership and resale foundations exist. Career ledger settlement uses a shared saturating calculation for manual and remote deliveries, with regression assertions covering overflow boundaries and negative net results.

**Remaining tasks**
- Complete deeper truck/accessory customization with persistent visual and functional effects.
- Expand cargo selection, loading/unloading, cargo restraints and job variety.
- Enforce service-centre locations and meaningful repair/maintenance actions.
- [IN PROGRESS] Complete operating expenses, driver costs, progression and economy balancing; centralize delivery ledger settlement and prevent integer overflow.
- Improve depot, parking, delivery and failure/recovery gameplay loops.

**Acceptance:** career systems form a consistent offline progression loop; costs, ownership, jobs and save data remain consistent.



### 9. Settings, UI, accessibility and save experience — IN PROGRESS
**Current state:** graphics presets, audio volume, UI scale, control remapping, reset, mini-map and versioned local saves exist. Runtime visual validation is outstanding. Settings source hardening is now in progress: malformed setting types fall back safely, restored controls are restricted to existing actions and supported event classes, and a reset-to-defaults UI action is available.

**Remaining tasks**
- [IN PROGRESS] Audit settings input validation, persistence, defaults and invalid/corrupt save handling; harden typed settings and restored input events; add reset-to-defaults UI.
- Verify touch-control layout, scaling, readability and safe-area behaviour on phones.
- Improve menu/HUD consistency, accessibility and control feedback.
- Check save migrations, interrupted saves and backward compatibility.
- Ensure all core play remains offline and no forced login is introduced.

**Acceptance:** settings survive restart, invalid values recover safely, controls remain usable on target screens and saves migrate without data loss.


### 10. Validation, performance and release readiness — IN PROGRESS
**Current state:** Android-oriented project and quality presets exist. No current build, test execution, APK or target-phone performance result is verified.

**Remaining tasks**
- Run static/source review and then authorized regression tests.
- Build/export Android APK and resolve import/export/runtime errors.
- Profile FPS, frame time, memory, thermal behaviour, loading and world-streaming on the target OPPO A78 5G.
- Optimize assets, LODs, shaders, particles, physics and streaming based on measurements.
- Test offline save/resume, controls, career, traffic, weather and delivery end-to-end.
- Prepare release notes and a verified APK only after explicit authorization.

**Acceptance:** authorized tests/build complete, device measurements recorded, critical gameplay flows verified and an installable release artifact is actually produced.

## Execution order
1. Workstreams 8, 9 and 10 are active: career/economy hardening, settings/UI hardening and source-only release-readiness audit; tests/build/CI/device profiling remain blocked pending explicit user authorization.
2. Physics source review and corrections (Workstream 1).
3. Continue world and road source work (Workstream 7), then source-level correctness improvements in traffic, navigation and weather (Workstreams 2, 3, 6).
4. Asset/audio/world integration as licensed source assets and decisions become available (Workstreams 4, 5, 7).

## Counting rule
The remaining count is now **6** because Workstreams 7, 8, 9 and 10 have moved to active execution. Active does not mean completed. A new defect is recorded under its relevant workstream, not added as an extra item. Completion is not claimed merely because code or a test assertion was committed.

## Validation and safety constraints
- Work may continue on the feature branch; do not push to main.
- Do not run tests, CI, Godot exports, Android builds or APK generation without explicit user authorization.
- Do not claim runtime/device validation, photorealistic assets, recorded audio, complete GPS or calibrated real-truck physics without evidence.
- Asset redistribution requires a checked license.
