# Six Remaining Deliverables — Indian Truck Simulator

This list preserves the six concrete deliverables the user identified on 2026-12-30. It is separate from the broader ten-workstream engineering register. A source change does not mark a deliverable complete unless its acceptance conditions are met.

## 1. Fifteen distinct high-detail truck models — IN PROGRESS / ASSET-BLOCKED
- Added deterministic profile-driven cab silhouette variation for the first fifteen catalogue entries; cab mesh resolution increased from 24 to 32 cross-section segments.
- Added catalogue-specific 3D fascia, grille, emblem, mirror-arm, side-marker, step/stripe/intake and roof-visor/light geometry. These are lightweight procedural details, not fifteen authored high-detail OEM models.
- Verified distinct authored high-detail truck model assets integrated: 0 of 15. Do not describe these procedural variants as production 3D models.
- Added docs/TRUCK_MODEL_ASSET_INTEGRATION_PLAN.md with fifteen catalogue-to-model targets, per-asset metadata requirements and import/runtime acceptance gates.
- Remaining: obtain fifteen distinct model assets with verified redistribution rights; import, optimize, and integrate them; verify wheel pivots, scale, collision proxies, materials and mobile LODs.
- Do not count profile labels, paint colours or axle variants as fifteen production models.

## 2. HD textures, normal maps and roughness maps — IN PROGRESS / ASSET-BLOCKED
- Truck paint shader supports an authored PBR set: albedo/base-colour, tangent-space normal and roughness textures, with independent UV tiling and normal strength.
- Material loading is all-or-nothing: texture mode is enabled only when all three expected files exist and load successfully; otherwise procedural paint remains active.
- Current source paths: assets/textures/truck/paint_albedo.svg, paint_normal.svg, and paint_roughness.svg. Each SVG declares a 2048×2048 canvas and uses repeating layered paint-flake/micrograin patterns; the normal and roughness SVGs also have 2048×2048 canvases.
- The controller loads the complete SVG PBR set only when all three files exist and load; otherwise it keeps procedural paint. Earlier 128×128 PNG starter maps remain in the folder but are no longer selected by the loader.
- These remain procedural vector-generated maps, not scanned/artist-authored HD materials. The normal SVG pattern is a subtle stylized pattern, not a physically calibrated tangent-space normal bake; roughness is a repeating stylized value pattern. Godot import, tangent-space, UV and visual validation remain outstanding.
- Remaining: replace the stylized normal/roughness patterns with physically coherent authored maps, validate normal-map interpretation and truck UV/tangent basis, set import compression, create trailer/environment map sets, and verify mobile memory/performance.

## 3. Higher-detail roads, cities, villages and mountain environments — IN PROGRESS
- Road grade alignment and streamed-world details have source-level improvements.
- Village road links use deterministic shallow quadratic curves assembled from connected road sections; each section has a matching surface-friction sensor.
- Added a drivable gorge bridge on route profile 14: deck-side concrete parapets, steel top rails, six support piers, expansion-joint visuals and gorge water below the carriageway.
- Added a rock tunnel on route profile 15: collidable retaining walls and roof, portal crowns/piers, interior ceiling and seven ceiling lamps linked to night mode.
- Bridge and tunnel geometry is included in road-grade transform handling so it follows the segment grade. Regression assertions cover bridge supports/rails/water and tunnel walls/roof/lighting; assertions have not been executed.
- Remaining: improve main-corridor curves and cross-segment banking, replace the remaining box-based junction prototypes with continuous junction geometry, add region-specific city/village and mountain assets, and validate visual/collision continuity.
- Runtime appearance, vehicle clearance and performance remain unverified.

## 4. Trailer suspension and loaded-trailer physics — IN PROGRESS
- Corrected suspension ray geometry: the ray begins above the wheel anchor, so its origin offset must be subtracted from measured hit distance to recover anchor-to-contact length.
- Updated regression assertions for full bounded compression, zero compression at rest length, and invalid settings. These assertions have not been executed.
- Added longitudinal cargo centre-of-mass support and static axle-load transfer: rearward payload centres increase rear axle share, forward centres increase front axle share; per-wheel sprung mass follows axle share.
- Added dynamic axle-load transfer based on measured longitudinal deceleration and centre-of-mass height: braking transfers normal load forward; acceleration transfers it rearward.
- Added lateral wheel-load transfer based on chassis lateral acceleration, centre-of-mass height and track width. Each of the four suspension supports now receives a distinct combined front/rear and left/right sprung-mass share; the transfer is bounded and conserves total axle load.
- Added regression assertions for static left/right balance, cornering load transfer, combined braking/cornering transfer and invalid-input fallback. These assertions have not been executed.
- Capped terrain-normal amplification of suspension support force to three times static per-wheel load to prevent steep-contact force spikes.
- Added regression assertions for centred/rearward/forward static cargo load distribution and braking/acceleration dynamic transfer. These assertions have not been executed.
- Remaining: validate loaded/empty ride height, per-wheel brake-force distribution, uneven/banked roads, downhill braking, articulation and rollover behaviour. Runtime tuning is still required.

## 5. Crash, rollover and recovery system — IN PROGRESS
- Existing collision damage and crane rollover recovery were present.
- Added an affordability check so crane recovery cannot proceed without the displayed ₹5,000 fee.
- Recovery now refuses to start while a trailer is attached, avoiding a crane lift that would fight the live hitch joint; the player is told to detach it first.
- Recovery entry conditions are centralized in a pure guard covering fee, confirmed rollover, trailer detachment and duplicate recovery; regression assertions were added but not executed.
- Recovery now persists the full driving state after the lift rather than only position and rotation.
- Added a finite-safe, bounded crane recovery pose calculation that preserves heading, applies a controlled lift height and rejects invalid coordinates before the truck is repositioned; regression assertions cover valid, bounded and invalid poses. Tests have not been executed.
- Corrected the severe collision engine-start lockout threshold: the previous 85% threshold was unreachable because collision damage is capped at 25%.
- Collision damage now rejects non-finite impact-speed telemetry before calculating or saving damage; regression assertions cover NaN and infinite impact speeds. Tests have not been executed.
- Remaining: validate crash severity/damage progression, recovery placement and save-state consistency in runtime.

## 6. Real-phone FPS and temperature testing — BLOCKED / AUTHORIZATION REQUIRED
- No verified target-phone FPS, frame-time, memory or thermal measurements are available.
- Requires explicit authorization before running builds, tests, CI or device validation. Do not mark complete without actual measurements on the target phone.

## Validation restrictions
- Work only on `feature/indian-horns-garage-upgrades`; do not push to `main`.
- Do not run tests, CI, Godot exports, Android builds or APK generation without explicit user authorization.
- No runtime/device validation is claimed in this register.
