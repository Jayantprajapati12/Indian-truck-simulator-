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
| Supabase | Auth client, profile/save REST calls, owner-only RLS, explicit Data API grants, save table primary key, publishable key | CODE + DB CONFIG PRESENT; live auth and two-device sync unverified |
| Database catalog | 20 trucks, 25 horns, 20 accessories, 12 cargo types, 5 trailers, 23 routes and 23 active missions seeded; authenticated client fetches and maps mission rows into job offers | PARTIAL; live auth/runtime fetch and gameplay validation still pending |
| Android performance | Mobile renderer and quality settings | NOT DEVICE-VERIFIED; no FPS/RAM/thermal measurements |
| Regression suite | 31 test scripts and manual-only Android workflow | NOT RUN AGAINST LATEST INTEGRATION |
| APK | Debug export preset exists | NOT BUILT/ARTIFACT NOT VERIFIED |
| Release package | No separate release preset or release signing configuration found | NOT MET |

## Verified Supabase details
- `players.id` is UUID primary key; `display_name` is non-null with default.
- `player_saves.user_id` is UUID primary key and foreign key to `players.id`; `save_data` is non-null JSONB; `updated_at` is non-null with a default.
- RLS policies restrict profile and save insert/select/update to authenticated users where the row id/user_id equals `auth.uid()`.
- Explicit Data API grants were missing initially and have now been added: catalog/route/mission/leaderboard read for `anon` and `authenticated`; player-owned tables CRUD for `authenticated`; leaderboard insert for `authenticated`.
- A live privilege query verified anonymous SELECT only on public catalog/route/mission/leaderboard tables, no anonymous writes, and no anonymous SELECT on player-owned tables.
- Current Supabase migrations include `20270101165133_grant_data_api_table_privileges`, `20270101165330_seed_madhya_pradesh_routes_and_missions`, and `20270101165352_balance_route_mission_cargo_assignments`.
- Added 23 regional routes and 23 linked missions across Madhya Pradesh and nearby states; verified all missions reference existing route and cargo rows, with no incomplete links.
- Routes and missions retain public read-only RLS policies; no anonymous write permissions were granted.
- Client profile insert payload (`id`, `display_name`) matches required player columns.
- Client save upsert uses `on_conflict=user_id`, matching the primary key.
- Latest Supabase security issue check returned no warning-level findings; security/performance/health checks reported complete.
- Live email confirmation settings, real account login, token refresh on an actual session and cross-device sync remain unverified.
- On app launch, a saved session is now checked against Supabase Auth `/user`; if valid, profile check, mission-catalog fetch and cloud sync are attempted.
- After successful sign-in/sign-up, the client requests active mission rows with related cargo and route fields; Career validates and maps them into delivery job templates. If the request fails or data is malformed, built-in local templates remain available.

## Confirmed integration changes in this audit phase
- Career state was added to the cloud payload, including balance, active trip, trucks, drivers, accessories and horn loadouts. Re-login to the same account downloads a newer cloud snapshot when available; logout now attempts a final sync before clearing the session.
- Career saves update the shared GameSave timestamp and queue cloud sync through GameSave.
- Sync code suppresses sync recursion when applying/downloading a cloud save and queues a follow-up if a local save happens during an active sync.
- Android Internet permission changed from false to true to permit the optional Supabase REST/Auth client.
- Supabase HTTP requests now wait for the single shared `HTTPRequest` node instead of rejecting concurrent callers; bounded wait timeout is 25 seconds.
- Concurrent manual sync requests now queue one follow-up sync
- Saved-session startup validation and remote mission-catalog loading were added; neither has yet been exercised on a real Android device or real account.
- Sign-out now forces a final cloud save sync first and pauses sign-out if that sync fails; local data remains on-device. This protects the latest balance/career state from being skipped by the debounce timer, but the behavior still needs runtime validation.
- Added the Data API privilege migration to the GitHub feature branch.
- GitHub Android workflow remains manual-only; no test, export or APK build was started in this audit phase.

## Highest-priority source work still possible
1. Validate live email confirmation, sign-in, token refresh and two-device sync with a controlled account; real account/device validation cannot be established by source or SQL inspection alone.
2. Connect local save/career state with settings and actual runtime save triggers; prevent partial or stale snapshots.
3. Connect the seeded Supabase route/mission catalogue to the game's route selection and delivery runtime; finish destination navigation and AI lane topology.
4. Continue physics review with finite-safe inputs, consistent units and focused regression assertions.
5. Replace placeholder vehicle/trailer/cargo/environment geometry with licensed, real 3D assets and LODs.
6. Integrate recorded/licensed audio and complete audio routing.
7. Complete the career loop, cargo restraint/load/unload and location-aware service gameplay.

## Validation gate
Do not mark any item complete based only on source presence. The 31 regression tests, Godot import/startup, APK export/install, Supabase live sign-in/two-device round-trip and target-phone performance checks remain separate gates. Do not push to `main`.
