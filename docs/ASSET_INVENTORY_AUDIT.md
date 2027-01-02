# 3D Asset Inventory Audit

## Scope
Source-only inventory of the work branch. No Godot import, build, test, runtime or device validation was performed for this inventory.

## Verified repository contents
- `assets/icon.svg` and `assets/icons/*.svg`: UI artwork only.
- `assets/models/LICENSES.md`: records a candidate Indian decorated truck GLB source and its stated CC0 1.0 license, while explicitly noting that the model is not included in the repository.
- `scenes/truck.tscn`: truck chassis/cabin and wheel visuals use primitive BoxMesh/CylinderMesh resources plus runtime-generated procedural detail.
- `scenes/trailer.tscn`: trailer deck/cargo and wheels use primitive BoxMesh/CylinderMesh resources.
- `assets/textures/truck/` currently has five source files totalling 7,774 bytes (7.59 KiB): SVG paint patterns and tiny PNG exports (albedo 2,996 bytes; roughness 741 bytes). The SVG canvas/viewBox is not proof of a 2048px raster texture. These files are generic procedural patterns, not a complete authored vehicle UV set. A generator change now creates standalone 2048x2048 albedo, tangent normal and roughness PNGs for the primary truck paint; the CI run must generate, dimension-check, import and publish these files before they can be counted as delivered assets.
- No production GLB/glTF/FBX/OBJ model files or authored, vehicle-specific texture image sets were found in the audited asset tree.
- `tools/blender/generate_hd_vehicle_assets.py` generates one procedural truck, one box trailer and 12 cargo-family GLB blockouts. The 14 GLBs are committed in the branch and total 45,733,228 bytes (43.61 MiB). They are procedural prototypes/blockouts, not 14 distinct authored production trucks. CI checks their generation, import and mesh/material properties; a passing headless check does not prove production visual quality or Android runtime performance.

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
