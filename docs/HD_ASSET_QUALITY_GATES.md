# HD Game Quality and Asset Acceptance Plan

This document is the acceptance gate for production-quality art and mobile performance. A large APK is not a quality metric by itself; the game must pass visual, gameplay, and device tests.

## Current repository baseline (verified 2027-01-02)

- Godot 4.3 project uses the mobile renderer.
- The repository contains 14 committed procedural GLB prototypes (one truck, one trailer, 12 cargo props), not a 20-truck production model fleet.
- The five original truck texture source files total 7,774 bytes (7.59 KiB); SVG viewBox dimensions do not count as 2K raster textures. The generator has been changed to export 2048x2048 paint albedo, normal and roughness PNGs. Those PNGs are pending CI generation, validation and publication.
- The repository currently has no committed GLB, glTF, FBX, or OBJ production vehicle models.
- Truck and trailer scene roots currently use primitive mesh resources for their main body/deck/cargo forms.
- Existing headless validation passes 34 regression checks, but does not prove visual fidelity or Android device performance.

## Production asset acceptance gates

### Trucks (20 distinct profiles: 12 Indian, 8 European)
- Each profile must resolve to a real, distinct production 3D model or a deliberately shared platform with genuinely distinct cab/body geometry.
- Model must include authored UVs, PBR albedo/base-colour, tangent-space normal, roughness and metallic maps where physically appropriate.
- Cab glass, mirrors, grille, lamps, chassis, wheels, axles, exhaust, mudguards and trim must be separate or sensibly grouped materials/meshes.
- Wheel pivots and steering/rotation axes must be validated in Godot; collision proxies must be simplified and independent of render meshes.
- LOD0/LOD1/LOD2, sensible draw-call budgets, texture mipmaps and mobile texture compression are required.
- Verify model scale, forward axis, origin, material slots, texture licensing and redistribution rights before integration.

### Trailers and cargo
- Five trailer types require distinct production geometry, correct axle/wheel pivots, suspension attachment points and collision proxies.
- Cargo visuals must correspond to the 12 catalogue cargo types; loaded mass remains driven by gameplay data, not render mesh dimensions.
- Validate loaded/unloaded handling, coupling, braking, rollover and recovery with physical gameplay tests.

### World and environment
- Build a coherent Indian road environment with authored road/terrain materials, bridges, culverts, villages, towns, ghats, rivers, roadside structures, vegetation, signs and traffic props.
- Use PBR material sets with tiling control, normal/roughness maps, decals and detail meshes where appropriate.
- Add LOD and visibility/occlusion strategy for buildings, vegetation and roadside props; avoid unbounded draw calls.
- Weather and day/night transitions must affect lighting, road wetness, visibility and surface grip consistently.

### Quality and performance gates
- No placeholder primitive truck/trailer body meshes in the release-quality vehicle set.
- No missing textures, pink materials, invalid imports, collision gaps, floating wheels or z-fighting in representative scenes.
- Validate gameplay at low, medium and high Android graphics presets on real target devices.
- Record sustained FPS, frame-time spikes, memory use, thermal behaviour and battery drain in a repeatable test route.
- Keep the final package size as large as needed for quality, but optimize assets and compression; 700–800 MB or 1–2 GB is not a quality target by itself.
- Release only after visual review and device testing; headless regression success is necessary but not sufficient.

## Asset sourcing and licensing rule

Do not import a candidate model merely because a web listing says “free”. Confirm the actual downloadable file, author, exact license, commercial-use rights, redistribution rights and included texture terms. Record source and license per asset. The current candidate noted in `assets/models/LICENSES.md` is not present in the repository and is not considered integrated.

## Status

- Automated regression baseline: passing on the work branch.
- Production-authored 3D vehicle fleet: not yet present; current GLBs are procedural prototypes.
- 2K paint albedo/normal/roughness PNGs: generator and CI checks updated; delivery remains pending successful CI publication.
- 2K/4K authored UV texture coverage across the fleet: not yet present.
- Production trailer/cargo asset set: not yet present.
- Android visual/performance/thermal validation: not yet performed.
- No APK build is part of this validation workflow.
