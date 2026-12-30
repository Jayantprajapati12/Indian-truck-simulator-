# Indian Truck Simulator

An Android-focused Indian truck driving simulator prototype built with Godot 4.

## Current code foundations
- Continuous streamed highway and procedural rural, village, city and farmland scenery
- Multiple road-surface types, collidable potholes and speed breakers
- Truck controller with automatic transmission, fuel use, load mass and basic tyre/suspension response
- Basic two-way traffic with obstacle braking
- Rain/fog prototypes, wet-weather grip adjustment and controllable headlights
- Cargo trailer with wheel visuals, collision shapes and braking response
- Offline career save and delivery-contract foundation

## Open in Godot
1. Open the repository folder in Godot 4.3 or later.
2. Let Godot import the project.
3. Run the main scene.

## Important status
This is still a prototype. The truck, traffic, trailer and scenery use placeholder geometry. Many systems are foundations and have not yet been runtime-tested on an Android device. Detailed models, complete traffic/junction AI, audio, route navigation, garage UI, fuel stations, realistic weather interaction and final performance tuning remain future work.

The project is designed to remain playable offline. Routine code changes do not require an APK export.


### New prototype systems
- Local autosave/resume snapshot for truck position and active career state; moving trucks are restored stopped and shifted toward the roadside (Android behavior still needs real-device testing).
- 100 generated freight contracts with cargo-weight filtering by truck capacity.
- Four engine/capacity profiles and a garage prototype with oil, brake and tyre service, premium tyres and LED headlights.
- These are code prototypes, not a finished or runtime-verified game. Different truck profiles currently share one placeholder truck model.
