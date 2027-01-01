# Indian Truck Simulator — Master Specification Audit

Audit basis: feature branch source tree and scene/configuration inspection. This is a source-only audit; it is not a runtime, test, build or device certification.

## Repository snapshot
- Branch: `feature/indian-horns-garage-upgrades`
- Files in recursive Git tree at audit start: 97.
- Godot project declares version 4.3 and the Mobile renderer.
- Main scene: `scenes/menu.tscn`.
- Autoloads: GameSave, Career, GameSettings, SupabaseClient.
- Android export preset: Android Debug, ARM64 only.
- Android Internet permission was changed to enabled for the optional Supabase client; this still requires a future exported-manifest check.

## Specification status

| Area | Source evidence | Audit status |
|---|---|---|
| 15 distinct production trucks | 15+ catalogue profiles, one procedural truck visual/chassis system; no production GLB/glTF/FBX/OBJ assets | NOT MET — 0/15 authored assets verified |
| HD PBR texture pipeline | 2048 SVG procedural paint maps and shader support; no authored production texture pack | PARTIAL |
| Garage / truck catalogue | Purchase, ownership, selection, service, accessories and horn functions in Career/menu | SOURCE FOUNDATION; full visual customization not verified |
| Cargo and trailer | Cargo types and procedural cargo visuals; single trailer scene and four-point suspension prototype | PARTIAL |
| Engine / gearbox / braking | RPM, torque curve, gear ratios, manual/automatic, ABS approximation and wear state in truck controller | SOURCE FOUNDATION; no calibrated vehicle validation |
| Vehicle physics | Surface response, mass/load, suspension and damage systems exist | PARTIAL; tuning/runtime evidence missing |
| Tyres / mud / water | Wear, puncture and surface contamination hooks; puddle/ford sensors and spray/weather hooks | PARTIAL; water is an approximation |
| Mobile controls | Touch controls, steering modes and camera input code exist | SOURCE FOUNDATION; target-screen usability unverified |
| Seven cameras | Camera modes and cabin side-look implementation exist in main script/tests | SOURCE IMPLEMENTED; timing/visibility/runtime validation missing |
| Roads and environment | Streamed procedural roads, villages, city props, farms, hills, bridge, tunnel, weather | PARTIAL; not a high-detail authored regional world |
| Continuous GPS / route map | Abstract route graph and mini-map helpers | NOT MET; no destination-connected surveyed route/navigation loop |
| AI traffic | Signal compliance, obstacle braking, shoulder-yield and indicators | PARTIAL; no complete lane graph/overtaking planner |
| Weather | Nine state identifiers/procedural visual effects and wiper/washer code | PARTIAL; weather and fluid interactions are approximations |
| Horns and audio | Horn catalogue/loadouts and generated sound placeholders | PARTIAL; recorded/licensed vehicle audio absent |
| Accessories and lighting | Accessory catalogue, truck visual detail and lighting/indicator code | SOURCE FOUNDATION; not all items are authored 3D assets |
| Maintenance / fuel | Fuel, condition, wear and service actions | SOURCE FOUNDATION; full location-based service loop needs verification |
| Career / delivery | Job templates, trip accounting, driver hiring/dispatch, ownership and save state | SOURCE FOUNDATION; end-to-end gameplay not verified |
| Hired drivers | Driver records, assignment and remote dispatch code | SOURCE FOUNDATION; behavioural simulation and economy validation missing |
| Save / resume | Versioned local saves, crash recovery and cloud payload hooks | SOURCE FOUNDATION; full interrupted-save and device round-trip unverified |
| Settings | Graphics/audio/control settings and persistence | SOURCE FOUNDATION; phone safe-area/readability unverified |
| Supabase | Auth client, profile/save REST calls, owner-only RLS, save table primary key, publishable key | CODE + DB CONFIG PRESENT; live auth and two-device sync unverified |
| Database catalog | Catalog tables, indexes and limited seed catalog entries | PARTIAL; compare all requested catalog breadth against actual rows |
| Android performance | Mobile renderer and quality settings | NOT DEVICE-VERIFIED; no FPS/RAM/thermal measurements |
| Regression suite | 31 test scripts and manual-only Android workflow | NOT RUN AGAINST LATEST INTEGRATION |
| APK | Debug export preset exists | NOT BUILT/ARTIFACT NOT VERIFIED |
| Release package | No separate release preset or release signing configuration found | NOT MET |

## Verified Supabase details
- `players.id` is UUID primary key; `display_name` is non-null with default.
- `player_saves.user_id` is UUID primary key and foreign key to `players.id`; `save_data` is non-null JSONB; `updated_at` is non-null with a default.
- RLS policies restrict profile and save insert/select/update to authenticated users where the row id/user_id equals `auth.uid()`.
- Client profile insert payload (`id`, `display_name`) matches required player columns.
- Client save upsert uses `on_conflict=user_id`, matching the primary key.
- Security issue check previously returned no reported security issues.
- Live email confirmation settings, real account login and cross-device sync remain unverified.

## Confirmed integration changes in this audit phase
- Career state was added to the cloud payload, including balance, active trip, trucks, drivers, accessories and horn loadouts.
- Career saves update the shared GameSave timestamp and queue cloud sync through GameSave.
- Sync code suppresses sync recursion when applying/downloading a cloud save and queues a follow-up if a local save happens during an active sync.
- Android Internet permission changed from false to true to permit the optional Supabase REST/Auth client.
- GitHub Android workflow remains manual-only; no test, export or APK build was started in this audit phase.

## Highest-priority source work still possible
1. Fix and review Supabase sync correctness and local save atomicity; add bounded error handling and profile/session recovery.
2. Connect local save/career state with settings and actual runtime save triggers; prevent partial or stale snapshots.
3. Finish connected road/route/destination architecture and AI lane topology.
4. Continue physics review with finite-safe inputs, consistent units and focused regression assertions.
5. Replace placeholder vehicle/trailer/cargo/environment geometry with licensed, real 3D assets and LODs.
6. Integrate recorded/licensed audio and complete audio routing.
7. Complete the career loop, cargo restraint/load/unload and location-aware service gameplay.

## Validation gate
Do not mark any item complete based only on source presence. The 31 regression tests, Godot import/startup, APK export/install, Supabase live sign-in/two-device round-trip and target-phone performance checks remain separate gates. Do not push to `main`.
