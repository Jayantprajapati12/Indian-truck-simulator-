# Indian Truck Simulator — implementation roadmap

## Implemented in repository (not yet runtime-verified)
- [x] Godot 4 project scaffold and mobile GL Compatibility renderer
- [x] VehicleBody3D truck with four suspension/traction wheel nodes
- [x] Torque-curve engine model and automatic six-speed transmission logic
- [x] Fuel use, cargo mass adjustment, basic engine/brake wear variables and refuelling API
- [x] Steering, service brake, reverse, handbrake and touch controls
- [x] Basic highway geometry, lane markings and roadside placeholder trees
- [x] Basic moving two-way traffic actors
- [x] Chase/cabin camera toggle and day/night lighting toggle
- [x] Offline ConfigFile career save foundation
- [x] RigidBody3D cargo trailer with configurable cargo mass and pin-joint hitch foundation
- [x] RPM, fuel, load and career distance HUD; indicator controls

## Next implementation blocks
1. Validate truck/trailer articulation and tune stability; add actual trailer wheels and brake response.
2. Add trip contracts, route distance tracking, payout, fuel costs, repair costs and garage economy.
3. Upgrade traffic to lane-following with headway, braking, turn signals and collision avoidance.
4. Build streamed Indian world chunks: towns, villages, tolls, bridges, ghats, signs, fuel stations, dhabas and terrain.
5. Add rain/wet grip, fog, complete day-night cycle and audio.
6. Add detailed truck assets, interior, mirrors, lights, customization and LOD/texture optimization.
7. Run Godot headless validation, then test on target Android phone; export APK only after successful validation.

## Engineering notes
- This is an incremental prototype, not a complete simulator.
- Current visuals are placeholder geometry; detailed authored assets and audio are not yet included.
- VehicleBody3D physics and engine model are approximations; tune against real reference measurements.
- Supabase remains optional; driving and local career saves must work offline.
- Never claim runtime validation or a finished APK until the game has been launched and tested.
