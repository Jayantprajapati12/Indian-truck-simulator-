# 3D Asset Inventory Audit

## Scope
Source-only inventory of the feature branch. No Godot import, build, test, runtime or device validation was performed.

## Verified repository contents
- `assets/icon.svg` and `assets/icons/*.svg`: UI artwork only.
- `assets/models/LICENSES.md`: records a candidate Indian decorated truck GLB source and its stated CC0 1.0 license, while explicitly noting that the model is not included in the repository.
- `scenes/truck.tscn`: truck chassis/cabin and wheel visuals use primitive BoxMesh/CylinderMesh resources.
- `scenes/trailer.tscn`: trailer deck/cargo and wheel visuals use primitive BoxMesh/CylinderMesh resources.
- No production GLB/glTF/FBX/OBJ model files or authored texture image sets were present in the audited asset tree.

## Integration gate for each incoming model
1. Record the exact source URL, creator, license text/version, attribution obligations and redistribution permission.
2. Commit the actual source asset; a URL, screenshot, license note or placeholder is not an integrated asset.
3. Verify model units, scale, forward/up axes, origin and wheel pivot locations.
4. Create simplified collision proxies; do not rely on high-poly render meshes for vehicle physics.
5. Check material and texture references, texture dimensions, compression suitability and missing-resource paths.
6. Add LODs or reduced variants where appropriate for mobile hardware.
7. Verify the imported scene in Godot and on target hardware only after the required runtime/build authorization.

## Current decision
Do not download or integrate the candidate model automatically: its listing and license note alone do not establish that the file is currently obtainable or that its embedded contents match the stated terms. No production 3D asset integration is claimed.
