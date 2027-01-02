# 3D Asset Inventory Audit

## Scope
Source-only inventory of the work branch. No Godot import, build, test, runtime or device validation was performed for this inventory.

## Verified repository contents
- `assets/icon.svg` and `assets/icons/*.svg`: UI artwork only.
- `assets/models/LICENSES.md`: records a candidate Indian decorated truck GLB source and its stated CC0 1.0 license, while explicitly noting that the model is not included in the repository.
- `scenes/truck.tscn`: truck chassis/cabin and wheel visuals use primitive BoxMesh/CylinderMesh resources plus runtime-generated procedural detail.
- `scenes/trailer.tscn`: trailer deck/cargo and wheels use primitive BoxMesh/CylinderMesh resources.
- `assets/textures/truck/` contains generic 2048x2048 paint albedo, normal and roughness SVG maps, plus small PNG exports (albedo 2,996 bytes; roughness 741 bytes). The SVGs are procedural repeating paint-surface patterns, not truck-specific UV-authored texture sets. Their presence does not constitute production vehicle texture coverage.
- No production GLB/glTF/FBX/OBJ model files or authored, vehicle-specific texture image sets were found in the audited asset tree.
- `tools/blender/generate_hd_vehicle_assets.py` now contains a procedural Blender source generator for one generic truck and one box trailer. It is not an exported asset: no generated GLB files, vehicle-specific baked texture maps, Godot import validation or runtime proof are present. The generator's wheel axle orientation and shared-material lifetime issues were corrected; CI now includes a Python syntax-only check. A second CI job now installs Blender 4.3.2, runs the generator, checks the truck, trailer and 12 cargo-family GLB outputs are non-empty and publishes them as a workflow artifact. The generator source now creates 12 separate cargo-family blockout GLBs (steel coils, cement bags, timber, grain, container, vehicles, machinery, pipes, bricks, fertilizer, electronics and refrigerated goods). This pipeline is pending its first successful run; these are procedural blockout assets, not final authored UV/PBR production assets, and they do not yet prove Godot import compatibility or replace the runtime primitive scenes.

## Integration gate for each incoming model
1. Record the exact source URL, creator, license text/version, attribution obligations and redistribution permission.
2. Commit the actual source asset; a URL, screenshot, license note or placeholder is not an integrated asset.
3. Verify model units, scale, forward/up axes, origin and wheel pivot locations.
4. Create simplified collision proxies; do not rely on high-poly render meshes for vehicle physics.
5. Check material and texture references, texture dimensions, compression suitability and missing-resource paths.
6. Add LODs or reduced variants where appropriate for mobile hardware.
7. Verify the imported scene in Godot and on target hardware only after the required runtime/build authorization.

## Current decision
Do not download or integrate the candidate model automatically: its listing and license note alone do not establish that the file is currently obtainable or that its embedded contents match the stated terms. The generic paint maps are acknowledged above, but no production 3D asset integration or high-detail texture coverage is claimed.
