# Truck Model Asset Integration Plan

## Scope and verified baseline
The career catalogue contains more than fifteen truck entries, but these are gameplay profiles, not fifteen distinct high-detail 3D assets. The current player truck is built from procedural meshes and runtime detail geometry. No production truck GLB/glTF/FBX/OBJ assets were present in the audited repository tree.

This plan reserves fifteen distinct model slots. A profile name, paint colour, axle count, badge, or cab-region switch does not count as a separate model.

## Fifteen distinct model slots
The first fifteen catalogue entries are the required asset targets:

| Slot | Existing profile ID | Catalogue vehicle | Visual asset requirement |
|---|---|---|---|
| 01 | starter_truck | Tata 4018 Haulage | Indian conventional haulage cab and matching chassis |
| 02 | bharat_6x2 | BharatBenz 4228T | Indian 6x2 tractor cab |
| 03 | ashok_8x4 | Ashok Leyland 4825 | Heavy 8x4 rigid truck cab/chassis |
| 04 | eicher_pro | Eicher Pro 6048 | Medium/heavy Indian cab-over truck |
| 05 | volvo_fh | Volvo FH16 750 | European long-haul sleeper cab |
| 06 | scania_s | Scania S770 | European high-roof sleeper cab |
| 07 | man_tgx | MAN TGX 18.640 | European long-haul cab |
| 08 | mercedes_actros | Mercedes-Benz Actros | European long-haul cab |
| 09 | daf_xf | DAF XF 530 | European long-haul cab |
| 10 | iveco_sway | Iveco S-Way | European aerodynamic cab |
| 11 | tata_signa_5530 | Tata Signa 5530.S | Indian multi-axle heavy rigid cab |
| 12 | eicher_pro_6035 | Eicher Pro 6035 | Indian medium-duty cab |
| 13 | tata_prima_5530 | Tata Prima 5530.S | Indian premium heavy truck cab |
| 14 | tata_lpt_1918 | Tata LPT 1918 | Indian conventional medium-duty cab |
| 15 | ashok_leyland_3520 | Ashok Leyland 3520 | Indian heavy rigid cab |

These are catalogue labels only. Do not imply manufacturer endorsement or exact OEM fidelity unless source assets and rights support that claim.

## Required asset structure
Each slot must eventually have its own committed model file and matching metadata record:
- assets/models/trucks/<profile_id>/model.glb
- source URL, creator, exact license/version, attribution and redistribution permission
- model units, forward/up axes, origin and scale
- named wheel pivots or documented wheel-position mapping
- material and texture dependencies
- simplified collision proxy specification
- mobile LOD / reduced mesh variant where needed

## Import and runtime integration gates
1. Confirm the downloaded file is the exact asset described by its source and license.
2. Inspect the model before committing; reject missing textures, broken geometry or unclear redistribution rights.
3. Normalize scale and axes; preserve the game's physics chassis and wheel collision nodes separately from render geometry.
4. Mount the imported visual under a dedicated model root so the truck controller can retain existing physics and gameplay nodes.
5. Ensure wheel visuals do not duplicate the controller's live wheel meshes.
6. Add per-model fallback handling without silently substituting another truck's geometry.
7. Verify import, visual fit, collision separation, LODs and memory use only after build/runtime validation is authorized.

## Current status
- Distinct authored truck model assets integrated: **0 of 15 verified**.
- Procedural truck geometry and catalogue profiles exist, but they do not satisfy the fifteen-model requirement.
- No external model was downloaded or integrated in this change.
- Build, import, tests, CI and device validation were not run.
