# Indian Truck Simulator — implementation roadmap

## Implemented in repository (not yet runtime-verified)
- [x] Godot 4 project scaffold and mobile GL Compatibility renderer
- [x] VehicleBody3D truck with four suspension/traction wheel nodes
- [x] Torque-curve engine model and automatic six-speed transmission logic
- [x] Fuel use, cargo mass adjustment, basic engine/brake wear variables and refuelling API
- [x] Steering, service brake, reverse, handbrake and touch controls
- [x] Continuous streamed world chunks with overlapping forward visibility and behind-player cleanup
- [x] Asphalt highway, lane markings, shoulders and road-edge markings across streamed sections
- [x] Procedural village, city and farmland roadside layouts with houses, shopfronts, signs, trees, dhaba and parked-car placeholders
- [x] Side-road branches with dirt, gravel and stone-like surfaces and visible aggregate/ruts
- [x] Animated water surface shader and pond/canal/bridge-scene foundations
- [x] Basic moving two-way traffic actors
- [x] Chase/cabin camera toggle and day/night lighting toggle
- [x] Offline ConfigFile career save foundation
- [x] RigidBody3D cargo trailer with configurable cargo mass and pin-joint hitch foundation
- [x] RPM, fuel, load and career distance HUD; indicator controls

- [x] Offline career manager with persistent contract acceptance, distance progress, payout and fuel-budget accounting
- [x] Contract board HUD showing the current offer or active delivery
- [x] Hire/dismiss driver roster foundation
- [x] Truck ownership and purchase economy foundation

## Next implementation blocks
1. Validate truck/trailer articulation and tune stability; add actual trailer wheels and brake response.
2. Add driver assignment and parallel hired-driver trips, route map and actual depot/fuel-stop gameplay.
3. Upgrade traffic to lane-following with headway, braking, turn signals and collision avoidance.
4. Expand the streamed world with authored Indian asset models, working village/city traffic, toll plazas, bridges over water, ghats, road surface decals, drainage, rain puddles and detailed roadside props.
5. Add rain/wet grip, fog, complete day-night cycle and audio.
6. Add detailed truck assets, interior, mirrors, lights, customization and LOD/texture optimization.
7. Run Godot headless validation, then test on target Android phone; export APK only after successful validation.

## Current streamed-world limitations
- Streamed chunks currently use generated placeholder meshes/materials; they are not final photorealistic assets.
- The water shader animates the surface, but no physical water interaction, splash, tyre spray, wet-road grip or rain simulation is implemented yet.
- Village dirt/gravel/stone branches are visual and collision foundations; route navigation and branch junction logic are not implemented.
- Chunk generation is distance-based and should be profiled on the target Android device before increasing scenery density.

## Current contract-system limitation
- Contract progress is connected to measured truck movement, but the present test highway is only 900 metres long. Long-distance contracts cannot be completed until streamed road sections and route-distance scaling are implemented. Do not treat the contract loop as fully playable yet.

## Engineering notes
- This is an incremental prototype, not a complete simulator.
- Current visuals are placeholder geometry; detailed authored assets and audio are not yet included.
- VehicleBody3D physics and engine model are approximations; tune against real reference measurements.
- Supabase remains optional; driving and local career saves must work offline.
- Never claim runtime validation or a finished APK until the game has been launched and tested.
