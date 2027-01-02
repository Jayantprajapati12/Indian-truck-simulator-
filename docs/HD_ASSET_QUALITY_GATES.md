# HD Game Quality and Asset Acceptance Plan

This document is the acceptance gate for production-quality art and mobile performance. A large package is not a quality metric by itself; the game must pass visual, gameplay and device tests.

## Current repository baseline (verified 2027-01-02)

- Godot 4.3 project uses the mobile renderer.
- The work branch contains 18 committed procedural GLB prototypes: five truck blockouts (one base plus four scaled copies), one trailer and 12 cargo props. These are not a 20-truck production fleet.
- The primary truck paint material now has committed 2048x2048 albedo, tangent-normal and roughness PNGs. The latest CI workflow generated, dimension-checked, imported and published these files successfully.
- The three 2K maps cover only the primary procedural truck paint material. They are not authored UV texture sets for the 20 truck profiles and do not close the fleet-wide PBR requirement.
- Truck and trailer visuals still include procedural/runtime-generated geometry. The GLBs are prototypes, not authored OEM-quality production assets.
- Latest GitHub Actions run 53256062811 completed successfully: all four jobs succeeded. The validation job ran its registered regression checks; generated GLBs and 2K paint textures were imported/audited and then published to the work branch.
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

- Automated CI: latest full workflow passed (4/4 jobs); regression and generated-asset validation passed.
- Procedural GLB prototypes: 18 committed (five shared-platform truck blockouts, one trailer, 12 cargo props); the four variants are scaled copies, not distinct production trucks.
- Primary truck paint: 2K albedo, normal and roughness PNGs committed and CI-validated.
- Production-authored 20-profile truck fleet: not present.
- Fleet-wide authored 2K/4K UV texture coverage: not present.
- Five production trailer models: not present.
- Android visual/performance/thermal validation: not performed.
- Supabase: live database reports 19 applied migrations. The work branch tracks 12 SQL files: 11 match applied migration versions, one tracked file is not in the live applied list, and eight applied migration bodies are absent from version control. Their SQL must be recovered from original source/backup; do not guess or replay reconstructed DDL against production.
- No APK build or branch merge is part of this work.
