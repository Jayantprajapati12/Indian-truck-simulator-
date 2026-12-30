# Indian Truck Simulator — implementation roadmap

## Implemented in repository (not yet runtime-verified)
- [x] Godot 4 mobile-compatible project scaffold
- [x] VehicleBody3D truck scene with four wheel/suspension nodes
- [x] Keyboard and touch throttle, brake, steering, reverse and handbrake controls
- [x] Collidable highway surface, lane markings and placeholder roadside trees
- [x] Basic HUD and chase/cabin camera toggle
- [x] Day/night lighting toggle
- [x] Basic traffic vehicle placeholders
- [x] Offline local career save manager foundation

## Remaining engineering work
1. Vehicle simulation: gearbox/clutch, torque curve, differential, ABS/traction control, cargo mass distribution, trailer articulation, damage and service.
2. World: streamed highway chunks, Indian towns/villages, tolls, bridges, ghats, signs, fuel stations, dhabas, terrain, rivers and optimized LOD assets.
3. Traffic: moving lane-following vehicles, overtaking, braking, indicators, horns, traffic rules and collision response.
4. Career: cargo market, contracts, 120–250 km journeys, driver hiring, payroll, parallel jobs, expenses, profit, garage and truck ownership.
5. Environment/audio: complete day-night cycle, rain/wet grip, fog, engine/transmission sounds, horns, indicators, cabin audio and ambience.
6. UI: gear display, map/navigation, mirrors, camera modes, settings, graphics presets, pause menu.
7. Android: touch layout scaling, performance profiling, save/load tests, export templates and signed release build.

## Technical constraints
- Godot handles rendering, gameplay, physics and local saves. Supabase is optional and must never be required for offline driving.
- Use low-poly collision meshes, LOD, texture atlases and chunk streaming for mobile performance.
- Current art is placeholder geometry, not final high-quality truck or world assets.
- VehicleBody3D is a starting vehicle simulation, not a validated real-world truck model. Physics values need tuning against measured behavior.
- Do not claim an APK or tested game until it has actually been exported and run on Android.
