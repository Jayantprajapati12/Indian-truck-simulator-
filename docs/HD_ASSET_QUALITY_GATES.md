# HD Game Quality and Asset Acceptance Plan

This document is the acceptance gate for production-quality art and mobile performance. A large package is not a quality metric by itself; the game must pass visual, gameplay and device tests.

## Current repository baseline (verified 2027-01-02)

- Godot 4.3 project uses the mobile renderer.
- The work branch contains 18 committed procedural GLB prototypes: five truck blockouts (one base plus four variants), one trailer and 12 cargo props. These are not a 20-truck production fleet.
- The primary procedural truck paint material has committed 2048x2048 albedo, tangent-normal and roughness PNGs. The three maps do not provide authored UV texture coverage for all 20 truck profiles.
- Four of the 20 career truck profiles have explicit generated-GLB keys. The remaining 16 do not have distinct committed truck models; mapping them to unrelated prototypes would be misleading.
- Truck and trailer visuals still include procedural/runtime-generated geometry. The GLBs are prototypes, not authored OEM-quality production assets.
- The latest rechecked GitHub Actions run `53257153608` completed all four jobs successfully: generated vehicle asset generation, generated asset validation, validated asset publishing, and Godot validation. The Godot validation included project import/parse, headless main-scene startup, mesh audit and 37 named regression tests. This confirms the CI workflow passed; it does not establish production art quality or Android device performance.
- Headless CI does not prove visual fidelity, realistic physics calibration or Android device performance.

## Production asset acceptance gates

### Trucks (20 profiles: 12 Indian, 8 European)
- Each profile must resolve to a distinct production 3D model or a deliberately shared platform with genuinely distinct cab/body geometry.
- Each model needs authored UVs and suitable PBR albedo/base-colour, tangent-space normal, roughness and metallic maps.
- Cab glass, mirrors, grille, lamps, chassis, wheels, axles, exhaust, mudguards and trim must be separate or sensibly grouped materials/meshes.
- Wheel pivots and steering/rotation axes must be validated in Godot; collision proxies must be simplified and independent of render meshes.
- LOD0/LOD1/LOD2, sensible draw-call budgets, texture mipmaps and mobile texture compression are required.
- Verify model scale, forward axis, origin, material slots, texture licensing and redistribution rights before integration.

### Trailers and cargo
- Five trailer types require distinct production geometry, correct axle/wheel pivots, suspension attachment points and collision proxies.
- Cargo visuals must correspond to the 12 catalogue cargo types; loaded mass must remain driven by gameplay data, not render mesh dimensions.
- Validate loaded/unloaded handling, coupling, braking, rollover and recovery with gameplay tests.

### World and environment
- Build a coherent Indian road environment with authored road/terrain materials, bridges, culverts, villages, towns, ghats, rivers, roadside structures, vegetation, signs and traffic props.
- Use PBR material sets with tiling control, normal/roughness maps, decals and detail meshes where appropriate.
- Add LOD and visibility/occlusion strategy for buildings, vegetation and roadside props; avoid unbounded draw calls.
- Weather and day/night transitions must affect lighting, road wetness, visibility and surface grip consistently.

### Quality and performance gates
- No placeholder primitive truck/trailer body meshes in the release-quality vehicle set.
- No missing textures, pink materials, invalid imports, collision gaps, floating wheels or z-fighting in representative scenes.
- Validate gameplay at low, medium and high Android graphics presets on real target devices.
- Record sustained FPS, frame-time spikes, memory use, thermal behaviour and battery drain on a repeatable test route.
- The final package must remain below the hard 2 GB ceiling; optimize assets without using junk files to inflate size.
- Release only after visual review and device testing; headless regression success is necessary but not sufficient.

## Asset sourcing and licensing rule

Do not import a candidate model merely because a web listing says “free”. Confirm the actual downloadable file, author, exact license, commercial-use rights, redistribution rights and included texture terms. Record source and license per asset. The candidate noted in `assets/models/LICENSES.md` is not present in the repository and is not considered integrated.

## Verified status on 2027-01-02

- GitHub Actions run `53257153608`: all four jobs passed, including generated-asset generation, validation, publishing and Godot validation.
- Godot validation: project import/parse, headless main-scene startup, mesh audit and 37 named regression tests passed.
- Generated assets were successfully published to the work branch in that run; no additional generation or build is required to correct the documentation status.
- Procedural GLB prototypes: 18 committed (five truck blockouts, one trailer, 12 cargo props); they are not 20 distinct production trucks or five production trailers.
- Primary truck paint: three committed 2K maps (albedo, normal and roughness); fleet-wide authored 2K/4K UV texture coverage is not present.
- Explicit truck GLB profile mappings: four of 20.
- Production-authored 20-profile truck fleet: not present.
- Five production trailer models: not present.
- Android visual/performance/thermal validation: not performed.
- Supabase: live database reports 19 applied migrations. The work branch contains the corresponding 19 migration SQL files; the three versions that had previously been flagged as missing were located and verified in the branch. Migration version/file-count mismatch is therefore not a current blocker. No production migration was replayed as part of this verification.
- Supabase advisory findings remain limited to the leaderboard and unused indexes. Leaderboard changes are out of scope; unused indexes are not being dropped without workload evidence.
- No APK/game build, asset generation rerun, branch merge or leaderboard change is part of this work.
