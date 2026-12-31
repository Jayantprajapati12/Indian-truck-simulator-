# Indian Truck Simulator — Master Remaining Work Register

This is the single stable register. There are **no unstarted major workstreams**. All 10 workstreams have moved into active execution; none is complete merely because it has started. Small fixes, regression assertions and commits belong inside these workstreams; they do not increase the count. A workstream is complete only when its acceptance criteria are met and the required validation is recorded.

## Status key
- **Source work possible now:** can be implemented and reviewed in repository source without running tests/builds.
- **External/runtime blocked:** requires licensed assets, recorded audio, user-provided decisions, or authorized runtime/device validation.
- **Not complete:** a prototype or helper exists, but the acceptance criteria below are not met.

## No unstarted workstreams

### 1. Truck, trailer and vehicle physics — highest priority — IN PROGRESS
**Current source change:** bounded the trailer's acceleration input to cargo inertia/sway calculations (12 m/s² default cap, finite-safe) so abrupt velocity discontinuities cannot inject arbitrarily large cargo forces. Trailer brake-force calculation now clamps configured tyre friction to 0–2.0 before applying the μg limit, preventing extreme inspector/configuration values from producing unbounded deceleration. Corrected suspension compression geometry: because the ray begins 0.12 m above the wheel anchor, the origin offset is subtracted from measured hit distance to recover anchor-to-contact length; this prevents a false extension bias and is covered by regression assertions. Corrected trailer coupling to compare the truck rear and trailer front anchor world positions (1.0 m maximum alignment gap), require heading alignment within 20 degrees and place the PinJoint3D pivot midway between them; the default trailer spawn offset now aligns those anchors for active-delivery restoration. Trailer yaw damping now uses angular velocity relative to its attached tractor, so coordinated truck/trailer turning is not damped as if the trailer were rotating independently; roll and pitch stabilization remain based on absolute trailer angular velocity. Tractor reference is set on attach and cleared on detach. Coupling now also rejects truck/trailer heading differences above 20 degrees (and invalid/zero direction vectors), rather than relying on anchor distance alone. Regression assertions cover orientation rejection, abrupt/invalid cargo acceleration and the brake-force upper bound. Truck dynamics, engine/gearbox, braking/ABS approximations, surface grip, grade response and a four-point raycast trailer suspension prototype exist. These changes are source-only and have not been executed or tuned in-game.

**Remaining tasks**
- Review truck force/torque, braking, steering, tyre grip, suspension and mass calculations for unit consistency, finite-value safety and frame-rate dependence.
- Improve trailer articulation, hitch forces, yaw stability, axle load distribution, wheel-ground contact and multi-axle brake distribution. The current PinJoint3D remains a point-coupling prototype; its relative-yaw damping is a bounded approximation and has not been dynamically tuned; it does not yet model fifth-wheel plate geometry, kingpin locking, air/electrical lines or calibrated hitch force limits.
- Check loaded/empty trailer behaviour, braking downhill, cornering, uneven/banked roads, rollover and recovery interactions.
- Improve pothole, speed-breaker, gravel, mud and shallow-water response without claiming calibrated real-world simulation.
- Add focused regression assertions for discovered defects.

**Acceptance:** no known source-level physics defects remain in reviewed paths; tests/build/device validation are later run only with permission; parameters are tuned using recorded in-game observations. Do not call physics realistic/calibrated before evidence.


## Active work — removed from the remaining count
### 2. AI traffic, road rules and pedestrian safety — IN PROGRESS
**Current source change:** corrected three malformed shoulder-clearance conditional expressions in the traffic controller. They now use valid combined conditions before traffic attempts to move toward the shoulder for player-truck avoidance, slower-traffic avoidance or horn-yield behaviour. Existing regression assertions cover the requirement that lateral, forward and rear clearance must all be free.

**Remaining tasks:** build a connected lane/road topology and route-following for traffic classes; implement safe lane changes/overtaking with front/rear/opposing-lane checks and abort logic; improve intersection priority and cross-traffic handling; add pedestrian-safe zones; improve spawn/recycle and collision response. The current shoulder manoeuvre is a limited clearance check, not a complete lane-change planner.

**Acceptance:** AI decisions are route/lane aware, avoid unsafe merges and handle intersections consistently; runtime behaviour still requires validation. No tests/build have been run.
### 3. Connected roads, destinations and GPS navigation — IN PROGRESS
**Current source change:** added finite-safe world-position to streamed-segment mapping, per-segment progress and segment-distance helpers so route graph indexing can share the world's 120 m segment coordinate convention. Regression assertions cover segment boundaries, progress reset, invalid coordinates and route-node mapping. This is a coordinate bridge only; the current branch graph and mini-map are still abstract and are not a connected surveyed GPS network.

**Remaining tasks:** connect branch edges to actual junction geometry; add destination/depot coordinates and selection; derive turn-by-turn route instructions and rerouting from a shared route; make the mini-map draw that route; add arrival detection and connected city/village/bypass roads.

**Acceptance:** selecting a destination creates a traversable route; navigation, streamed roads and delivery completion agree. Runtime validation has not been performed.



### 4. Truck, trailer, cargo and environment 3D assets — IN PROGRESS
**Source inventory audit:** repository asset tree contains UI SVG icons and an asset-license note; no imported production 3D model files or authored texture sets were found. Truck and trailer scenes currently reference primitive BoxMesh/CylinderMesh placeholders. The Indian decorated truck entry in `assets/models/LICENSES.md` is explicitly a candidate source only, not an integrated asset.

**Remaining tasks:** obtain and verify redistribution rights for actual truck, trailer, cargo and environment models; import optimized GLB/glTF assets; inspect scale, origin, wheel pivots, collision proxies, materials, texture sizes and LODs; replace placeholder geometry only after integration review. Do not claim assets are integrated from a URL or license note.

**Acceptance:** actual licensed asset files are committed, imported and integrated; model scale, pivots, collisions, materials and mobile performance are verified. Runtime validation has not been performed.


### 5. Audio system — IN PROGRESS
**Current source change:** procedural audio generation now sanitizes engine RPM/throttle, clamps generated horn frequencies, bounds generated PCM duration and harmonic count, and converts invalid/non-finite PCM samples to silence. Regression assertions cover invalid values, range clamps and signed 16-bit sample limits.

**Remaining tasks:** recorded/licensed engine RPM/load layers, gear/clutch and air-brake samples, indicators, tyre/road, rain, traffic and environment audio; spatial attenuation and cabin/exterior mix; connect master volume settings to all audio; verify licensing and mobile file size. Existing generated tones remain placeholders, not recorded truck audio.

**Acceptance:** final licensed/recorded audio is integrated and state-responsive; placeholders are not presented as recorded vehicle audio. Runtime validation has not been performed.


### 6. Weather, water and surface interaction — IN PROGRESS
**Current source change:** shallow rain-puddle and river-ford contact sensors now use depth-bounded vertical bands instead of tall one-metre/two-metre volumes. A finite-safe helper clamps configured depth and safety margin; regression assertions cover puddle, ford, NaN and oversized depth inputs.

**Remaining tasks:** improve weather visibility transitions, water depth variation, wheel-specific interaction and spray, drainage, wet-road grip transitions, mud pickup/wash-off and mobile particle budgets. Water remains an approximation, not a fluid simulation.

**Acceptance:** weather state, road response, wheel effects and HUD remain consistent across transitions. No runtime validation has been performed.


### 7. World, roads and regional content — IN PROGRESS
**Current source change:** align the visible road deck, road collision, shoulders, lane markings and surface details to the same segment grade transform. The helper rotates both node basis and local position, preventing road-edge details from remaining flat while the carriageway is sloped.

**Remaining tasks:** continuous curved road geometry, cross-segment grade/bank continuity, bridge/tunnel/retaining-wall expansion, junction/shoulder/sign refinements and regional prop variety.

**Acceptance:** roads and props connect without obvious geometry/collision discontinuities and support the route/navigation system. Runtime validation has not been performed.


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
1. Workstreams 1–10 are active. Continue physics source review and corrections (Workstream 1) alongside the other active workstreams.
3. Continue world and road source work (Workstream 7), then source-level correctness improvements in traffic and navigation (Workstreams 2 and 3).
4. World integration as licensed source assets and decisions become available (Workstream 7).

## Counting rule
The remaining count is now **0** because all 10 workstreams have moved to active execution. Active does not mean completed. A new defect is recorded under its relevant workstream, not added as an extra item. Completion is not claimed merely because code or a test assertion was committed.

## Validation and safety constraints
- Work may continue on the feature branch; do not push to main.
- Do not run tests, CI, Godot exports, Android builds or APK generation without explicit user authorization.
- Do not claim runtime/device validation, photorealistic assets, recorded audio, complete GPS or calibrated real-truck physics without evidence.
- Asset redistribution requires a checked license.
