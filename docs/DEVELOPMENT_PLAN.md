# Development Roadmap

## Milestone 1 — Playable prototype
- [x] Godot 4 project configuration
- [x] Basic 3D road and placeholder truck
- [x] Keyboard steering, acceleration, and braking
- [x] On-screen touch buttons for steering, acceleration, braking, and horn
- [ ] Verify the project in the Godot editor and fix any runtime issues

## Milestone 2 — Driving foundation
- Replace placeholder truck geometry with a proper modular truck model
- Add wheel visuals, suspension feel, steering response, reverse, handbrake, and camera modes
- Add road boundaries and collision handling
- Add engine, horn, indicator, and braking audio

## Milestone 3 — Indian road environment
- Build reusable highway, village, city, bridge, and ghat road pieces
- Add signs, lane markings, toll areas, fuel stations, and dhabas
- Add day/night and weather

## Milestone 4 — Traffic and journeys
- Add traffic vehicles and basic lane-following AI
- Add route selection and trips
- Add cargo, trailer attachment, fuel, and trip completion

## Milestone 5 — Career and garage
- Add truck garage, customization, upgrades, and ownership
- Add driver hiring and trip assignments
- Add revenue, expenses, and local save data

## Architecture decisions
- Godot handles rendering, physics, input, and gameplay.
- The game should remain playable offline with local saves.
- Supabase is optional for future cloud backup or account-linked features; it is not required for the first playable build.
- Keep assets modular and optimize textures, meshes, and draw calls for Android hardware.

## Scope note
A full open-world simulator is a multi-stage project. The current repository is only the first prototype scaffold and must be tested in Godot before it can be called playable.
