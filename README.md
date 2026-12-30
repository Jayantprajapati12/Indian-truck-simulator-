# Indian Truck Simulator

An Android-focused Indian truck driving simulator prototype built with Godot 4.3.

## Current systems in code
- Continuous streamed Indian roads and procedural village, city and farmland scenery.
- Truck controller with different power, torque, cargo capacity, axle count and top speed profiles.
- Fifteen truck profiles grouped into A, B, C and D freight classes, including Indian, European and North American brands.
- Category freight rates: A ₹190/km, B ₹155/km, C ₹125/km and D ₹95/km, with cargo-weight contribution.
- Automatic transmission by default, optional manual gear selection, forward/reverse toggle, brake, handbrake, steering wheel and left/right touch buttons.
- Separate Save / Resume panel and Garage panel. Offline save includes vehicle condition, position, active delivery, career and driver dispatch state.
- Garage tabs for engine oil, brake, tyre, engine, gearbox and suspension maintenance; accessories; class-based fleet; and drivers.
- Poor maintenance affects fuel use, estimated average, tyre grip, braking, engine torque, gearbox efficiency and suspension response.
- Accessories currently include premium tyres, LED headlights, front bull bar, roof accessory bar and mirror upgrade.
- Company driver hire, category-priced rental drivers, driver assignment and timed remote dispatches on additional owned trucks.
- Remote driver trip timers use real elapsed time and settle after the game is reopened.
- 100 generated freight contracts, capacity filtering, cargo mass and active trip progress.
- Day/night, rain/fog prototypes, headlights, basic traffic, trailer and on-foot villager interaction.

## Open in Godot
1. Open the repository folder in Godot 4.3 or later.
2. Let Godot import the project.
3. Run the main scene.

## Validation and release status
The latest code validation workflow imports/parses the project and starts the main scene headlessly. This is not the same as testing the game on an Android phone. The Android export preset and APK release pipeline have not yet been configured; no APK is claimed as built.

## Known limitations
- The fifteen profiles still use a shared placeholder base truck mesh with profile-based body length, axle layout and paint; they are not fifteen fully modeled brand-specific vehicles.
- Remote driver dispatch uses a saved travel-time/economy calculation, not a second live 3D truck simulation.
- Freight route distances and completion are career progression data; full road-network navigation and destination depots remain future work.
- Traffic, trailer physics, cargo shift, NPC behavior, lighting and mobile touch layout need real-device testing.
- The game is an evolving prototype, not a bug-free finished release.
