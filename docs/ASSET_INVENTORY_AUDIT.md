# 3D Asset Inventory Audit

## Scope
Repository inventory for the work branch. This records committed assets and distinguishes procedural prototypes from production-authored vehicle art. No APK/game build or Android-device validation is included.

## Verified repository contents
- `assets/icon.svg` and `assets/icons/*.svg`: UI artwork.
- `assets/models/LICENSES.md`: records a candidate Indian decorated truck GLB source and its stated CC0 1.0 license, while explicitly noting that the candidate source model itself is not included.
- `assets/models/generated/`: 18 committed procedural GLB prototypes: five truck blockouts (one base design plus four variants), one box-trailer prototype and 12 cargo props. These are not 20 distinct production-authored truck models or five distinct production trailer models.
- `assets/textures/truck/`: three committed 2048x2048 PNG maps (albedo, tangent-space normal and roughness) for the primary procedural truck paint material, plus SVG paint-pattern source artwork. These maps do not provide authored UV texture coverage for every truck profile.
- `scenes/truck.tscn` and `scenes/trailer.tscn`: retain physics/collision nodes and procedural fallback geometry; generated GLBs are loaded through `GeneratedVehicleVisualLoader`.
- `tools/blender/generate_hd_vehicle_assets.py`: source for the procedural prototype generator. Do not run it as part of the current no-generation task.

## Runtime integration status
- Truck GLB loading is integrated through `scripts/generated_vehicle_visual_loader.gd`; the loader restores legacy procedural visuals when no model is selected or loading fails.
- Four of the 20 career truck profiles have explicit GLB keys. The remaining profiles do not have distinct committed model assets and should not be assigned misleading model aliases just to increase a completion count.
- The trailer scene loads the single box-trailer prototype. Four other production trailer types are not represented by distinct committed models.
- The 12 cargo GLBs are prototypes; their existence alone does not prove that every cargo type has been visually integrated and reviewed in gameplay.
- Headless regression coverage checks the loader, representative truck/trailer scenes and truck-profile data. It does not prove visual fidelity or Android performance.

## Integration gate for each incoming model
1. Record the exact source URL, creator, license text/version, attribution obligations and redistribution permission.
2. Commit the actual source asset; a URL, screenshot, license note or placeholder is not an integrated asset.
3. Verify model units, scale, forward/up axes, origin and wheel pivot locations.
4. Create simplified collision proxies; do not rely on high-poly render meshes for vehicle physics.
5. Check material and texture references, texture dimensions, compression suitability and missing-resource paths.
6. Add LODs or reduced variants where appropriate for mobile hardware.
7. Verify the imported scene in Godot and on target hardware only after the required runtime/build authorization.

## Current decision
Do not download or integrate the candidate model automatically: its listing and license note alone do not establish that the file is currently obtainable or that its embedded contents match the stated terms. The committed GLBs and 2K maps are useful procedural prototypes, but they do not close the production fleet, trailer or fleet-wide PBR requirements.
