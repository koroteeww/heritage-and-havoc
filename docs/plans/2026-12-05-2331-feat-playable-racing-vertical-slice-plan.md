---
title: Playable Racing Vertical Slice - Plan
type: feat
date: 2026-12-05
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-plan-bootstrap
execution: code
---

# Playable Racing Vertical Slice - Plan

## Goal Capsule

- **Objective:** When the user wakes up, they can launch the game on this laptop, pick one of five era sports cars and one of four venues, and race five AI opponents or smash cars in a crash arena, with music, visible crash damage and steady frame rate.
- **Means:** Godot 4.7.2 project in `game/`, cars generated procedurally in Forma (KTD3), tracks generated from one curve each (KTD5), vendored Easy-Vehicle-Physics for driving (KTD4), shader-based dents (KTD7).
- **Authority:** Requirements (R-IDs) win on product behavior. KTDs win on mechanism. Units override neither. The performance budget in `docs/tech/performance-budget.md` is binding (R16).
- **Execution profile:** autonomous overnight run by the main session plus subagents. Work lands as small commits pushed straight to `main` after every unit or meaningful sub-step (R18). No pull requests.
- **Priority order and cut line:** something playable must exist at every commit. Build in this order: (1) U1, U4, U5 and the minimal U7 menu path with the GEVP demo car as a placeholder car, so a full race starts from the menu; (2) U2 first Halden car swapped in; (3) U6 damage and derby; (4) U8 music; (5) U3 remaining cars, one refinement pass each, a second pass only if time remains; (6) U9 polish. If a car unit is stopped, the demo car or whichever Halden cars are finished ship in its place.
- **Stop conditions:** stop a unit and move on (recording why) when a step fails twice the same way; stop the whole run only if the game no longer launches and the last good commit cannot be restored. Never spend money beyond the user's existing Suno credits (R15).
- **Who finishes:** this session builds, tests, reviews and pushes everything; the user plays and judges in the morning.

---

## Product Contract

### Summary

Build a first playable vertical slice: five era cars shaped after one famous German sports-car line, three themed circuits plus a figure-8 crash arena, AI opponents, crash damage, menus, HUD and original music. It runs from a launcher on the dev laptop at the "High" preset.

### Problem Frame

The repo holds research and decisions but no game. The user wants to wake up to something they can actually play and enjoy, built in one unattended night. The feel they want is the late-90s sports-car career racer (scenic European roads, era progression, car condition), mixed with destruction racing (crashes that visibly wreck cars). The laptop is weak (MX130 GPU, 4-core 1.6 GHz CPU), so every choice has to fit the measured budget.

### Requirements

**Cars**
- R1. Five drivable cars, one per era: 1950s spyder, 1960s classic fastback coupe, 1970s mid-engine targa, 1980s front-engine transaxle coupe, modern-era coupe. Each shape follows the real reference model's proportions as closely as the tools allow.
- R2. Cars carry fictional names under one fictional maker and no real badges, logos or model names anywhere in the game or repo assets.
- R3. Each car is 40–60k triangles at LOD0 with separate body, glass, lights, bumpers and four wheels, within the per-part budget in `docs/tech/performance-budget.md`.
- R4. Cars differ in handling and speed by era, so the modern car is clearly the fastest and the spyder the lightest and twitchiest.

**Tracks**
- R5. Three race circuits with distinct moods taken from the reference video's scenery: an Alpine pass at dusk, a coastal cliff road at sunset, an old town at night. Layouts are original.
- R6. One figure-8 crash arena where cars meet at the crossing.
- R7. Each circuit is a closed loop of 1.5–3 km with elevation changes, guard rails or walls, roadside scenery and a start/finish line.

**Racing**
- R8. Race mode: player plus five AI opponents, 3 laps, countdown start, live position and lap display, finish order and results screen.
- R9. AI opponents follow the track, brake for corners, recover when stuck or flipped, and finish races at a competitive but beatable pace.
- R10. A car that is flipped, stuck or far off track can be reset to the track (manual key for the player, automatic for AI).
- R11. Laps only count when the car passes the checkpoints in order; driving backwards over the line does not count.

**Crashes**
- R12. Collisions visibly dent the car body where they hit, harder hits dent more, and severe hits knock off bumpers and shatter glass.
- R13. Damage reduces engine power and steering; a fully wrecked car stops and is out.
- R14. Crash Derby mode in the arena: player plus five AI cars attack each other; last car running wins, with a points tally for hits dealt.

**Presentation**
- R15. Original instrumental music made in Suno (menu, race, derby), using the user's existing credits only; engine sound and crash sounds in play.
- R16. Main menu, mode select, car select (era-based), track select, pause (resume, restart, quit to menu), results, and a settings screen with the five quality presets from `docs/tech/performance-budget.md`. The "High" preset holds 60 FPS at 1080p in a six-car race on this laptop.
- R17. A HUD with speed, gear, RPM, position, lap, lap time and damage, in the spirit of small analog gauges.

**Delivery**
- R18. Every completed step is committed and pushed to `main` on GitHub so progress is visible in the morning.
- R19. A one-click launcher and a README section explain how to play and what was built.

### Key Decisions

- **Shapes close to the real cars, names fictional.** The user asked for cars as close as possible to one famous German sports-car line, in a public repo. Governs R1, R2.
- **Godot 4.7.2 instead of Unity** (session-settled: user-approved — chosen over Unity with Unity-MCP: the weak GPU, small SSD and slow C# reloads made Unity the heavier choice). Governs R16.
- **MIT for code, all rights reserved for assets** (session-settled: user-directed — chosen over GPL-3.0 + CC BY-SA and over no licence: keeps the option to sell). Governs the licence of everything committed under R18.

### Scope Boundaries

- No career mode, money, garage upgrades or repair shop in this slice.
- No multiplayer, online features, replays or photo mode.
- No Windows export build: Godot export templates are a large download, and the launcher runs the project directly (R19).
- No crash challenges with driver ejection (ragdoll); only Crash Derby (R14).
- No Chinese EV cars yet; the five cars are the German sports-car line (R1).
- No real-time CPU mesh rebuild for dents: considered and rejected because imported meshes are compressed and the CPU is the bottleneck. A per-car shader dent covers R12. Evidence that would change this: shader dents look wrong at grazing angles in playtests.
- No traffic or pedestrians.
- No wheel-wobble damage effect: considered and not built, because no requirement asks for it and it adds unpredictable physics to an unattended build. Evidence that would change this: crashes feel too clean in the morning playtest.

#### Deferred to Follow-Up Work

- Career mode with eras, money and car condition, in the spirit of the reference video's garage and repair screens.
- Modern Chinese EV cars.
- Crash challenges with ragdoll driver ejection.
- Windows export build and installer.

### Success Criteria

- The user can play a full race and a full derby from the menu without a crash, soft lock or console error.
- A six-car race on the "High" preset holds at least 60 FPS average on this laptop, measured by the automated smoke run.
- A side-by-side render of each car next to its reference photo reads as the same kind of car at a glance. Reference photos stay outside the repo; only renders are committed.
- The morning devlog reports game feel honestly: suspension bounce, gear hunting, camera jitter and how crashes read, as observed in recorded test drives.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **Godot project lives in `game/`**, separate from tooling in `tools/`. Keeps Forma sources, Python generators and docs out of Godot's import scan.
- KTD2. **Mobile renderer, Jolt physics, 120 physics ticks per second** (session-settled: user-approved — Mobile chosen over Forward+: measured about 2× the FPS on this laptop, `docs/tech/performance-budget.md`). 120 Hz is what the vehicle addon expects. Fall back to 60 Hz only if the six-car smoke run drops below the budget.
- KTD3. **Cars are generated by a Python script that writes dense lofted cross-sections for Forma, without subdivision** (session-settled: user-approved — Forma chosen over cloud image-to-3D: separate parts for damage and runs locally). Research showed `subsurf` shrinks the body away from the blueprint and breaks glass booleans, while 70–100 points × 100–150 sections stays under 15k body vertices and passes strict mode. Glass is thin sheet panels offset 1–2 cm from the body, not booleans. Wheels are `inst()` parts so pivots sit at the hub. Open cockpits (spyder, targa) are cut with a low-segment box cutter after the loft, relying on strict-mode rollback; if it rolls back twice, ship a closed body with a dark tonneau sheet and note it in the devlog.
- KTD4. **Driving uses vendored Godot-Easy-Vehicle-Physics (MIT) in `game/addons/gevp/`.** AI drives it by setting `throttle_input`, `brake_input`, `steering_input`, `handbrake_input` directly; AI cars have no controller node. Patch `wheel.gd` so an unknown surface group falls back to road grip, because any collider whose first group is not a surface name otherwise crashes the game.
- KTD5. **One `Curve3D` per track drives everything:** road mesh and collision, walls, checkpoints, AI racing line, start grid and race-position progress. Road geometry is generated in code at load (no CSG, which the 4.7 docs call prototype-only). Each car's curve offset is tracked incrementally, searching only within ±30 m of its last offset; the global closest point is used only on spawn and reset, so the figure-8 crossing and close hairpins never make progress jump branches.
- KTD6. **AI follows the track curve with look-ahead steering and a curvature-based target speed**, plus a stuck/flip recovery timer. Chosen over NavigationAgent3D, which the surveyed controller uses with constant throttle and its author calls "barebone". In Derby the AI instead chases the nearest live car, with some bias toward the player. AI pace scales relative to the player's chosen car, so a race in the slowest era car is still winnable (R9) while R4 handling differences stay on the player's car.
- KTD7. **Dents are done in the vertex shader.** Each car gets its own duplicated dent material holding an array of up to 32 impact points (position in car-root local space, radius, depth), shared by body, bumpers, glass and lights (not wheels). The shader also tilts NORMAL by the falloff gradient so dents show in lighting, not only in the silhouette. The CPU writes one entry per impact. Chosen over CPU vertex edits: imported meshes are compressed, shadows use separate meshes, and the CPU is the bottleneck.
- KTD8. **Impact strength is mass × change in velocity along the contact normal**, read in `_integrate_forces` with contact monitoring on. Jolt's `get_contact_impulse()` is only an estimate. `car_base.gd` extends GEVP's `Vehicle` and calls the parent `_integrate_forces` first. Ignored as damage: contacts whose normal points mostly up against `Road` bodies, anything during the countdown, the first 2 s after GO, and 2 s after a reset.
- KTD9. **Detached parts are spawned as RigidBody3D nodes on demand** under the world root with the car's velocity and a short collision exception, and freed after a timeout. Physics changes are deferred out of contact callbacks. Car centre of mass is set explicitly so losing parts does not change handling. A pool was considered and not built: about 12 parts per derby cost nothing measurable to spawn.
- KTD12. **One reset routine serves player and AI:** triggered by the reset key, flipped, stuck (low speed for 3 s) or out of bounds. It places the car on the curve at its tracked offset, facing forward, velocities zeroed, inside the physics step, and makes it non-colliding with cars for 1.5 s. A reset never changes lap or checkpoint state and never repairs damage.
- KTD13. **Every race ends.** A wrecked car (R13) is marked DNF. When the player finishes or is wrecked, Results opens after at most 10 s; cars still running are ranked by progress. When the player is wrecked, a WRECKED banner shows and the camera follows the leading live car until Results.
- KTD10. **Tests use GUT 9.7.1 (vendored in `game/addons/gut/`)** for logic, plus scripted smoke runs: headless for logic, windowed for FPS and screenshots, because headless mode has no renderer.
- KTD11. **Music is generated as instrumentals in Suno and saved as mp3 in `game/audio/music/`.** Instrumental avoids lyrics. If a download needs a paid download credit, use the clip's streaming URL instead. If neither works, ship without that track and say so.

### High-Level Technical Design

Component shape:

```mermaid
flowchart TB
  Menu[Front-end scenes] --> Session[GameSession autoload: chosen mode, car, track, preset]
  Session --> Race[Race scene]
  Race --> Track[TrackBuilder: Curve3D to road, walls, checkpoints, grid, scenery]
  Race --> RM[RaceManager: countdown, checkpoints, laps, positions, finish]
  Race --> Cars[Car scenes x6]
  Cars --> GEVP[GEVP Vehicle + wheels]
  PIn[PlayerController: input + reset key] -->|writes inputs| GEVP
  AI[AIDriver script: look-ahead on Curve3D, derby chase] -->|writes inputs| GEVP
  Cars --> Dmg[DamageModel: impacts, dent shader, detached parts, handling loss]
  RM --> HUD[HUD]
  Dmg --> HUD
  Race --> Music[MusicPlayer autoload]
```

Game state flow:

```mermaid
stateDiagram-v2
  [*] --> MainMenu
  MainMenu --> ModeSelect
  ModeSelect --> CarSelect
  CarSelect --> TrackSelect: Race mode
  CarSelect --> Countdown: Derby mode (arena fixed)
  TrackSelect --> Countdown
  Countdown --> Racing
  Racing --> Paused
  Paused --> Racing: resume
  Paused --> Countdown: restart
  Paused --> MainMenu: quit
  Racing --> Results: player finishes or is wrecked (after at most 10 s), or derby ends
  Results --> Countdown: race again
  Results --> MainMenu
  MainMenu --> Settings
  Settings --> MainMenu
```

Damage data flow: contact in `_integrate_forces` → filters and impact strength (KTD8) → if above the small-tap threshold, write an impact point into the car's dent array (KTD7) and add to the damage total → damage total maps to engine power and steering multipliers on the GEVP vehicle → when thresholds pass, detach a bumper (KTD9) or swap glass to a shattered material → at 100% the car is wrecked, coasts to a stop and is DNF (KTD13).

Car generation pipeline: car spec (dimensions, profile curves, section shapes per car) → Python generator writes `.forma` → Forma builds a strict-mode GLB with named parts → GLB copied into `game/cars/<id>/` → `car.tscn` maps named parts (`body`, `glass`, `wheel_fl` …) onto GEVP wheel nodes and the dent material.

### Output Structure

```text
game/
  project.godot
  addons/gevp/          vendored vehicle physics (MIT, patched wheel.gd)
  addons/gut/           vendored test framework (MIT)
  autoload/             game_session.gd, music_player.gd, settings.gd
  cars/<id>/            car.glb, car.tscn, car_data.tres (5 cars)
  cars/shared/          car_base.gd, damage_model.gd, dent.gdshader, reset_monitor.gd
  ai/                   ai_driver.gd
  tracks/               track_builder.gd, track_def.gd, one folder per track
  race/                 race_manager.gd, race.tscn, hud.tscn
  ui/                   main_menu, mode/car/track select, pause, results, settings
  audio/music/          Suno instrumentals (mp3)
  tests/unit/           GUT tests
  tests/smoke/          smoke_race.gd (scripted autopilot runs)
tools/
  cargen/               Python generator, car specs, glb inspection, silhouette compare
  forma/                generated .forma sources
play.cmd                launcher
```

### Assumptions

These are unconfirmed bets made while the user was asleep; each is cheap to change in the morning.
- The fictional maker is called "Halden", and the cars are Halden 55 Spyder, 64 Coupe, 73 Targa, 85 Transaxle and 19 Coupe.
- The five reference models are the 1955 spyder, the 1964–73 classic rear-engine coupe, the 1970s mid-engine targa, the 1980s transaxle coupe with pop-up lamps, and the current-generation coupe, using public dimensions (length, width, height, wheelbase) and the CC0/public-domain photos kept machine-local under `E:\gamedev\reference\`. The classic coupe has no photo of its own there: it uses the photo of the later wide-body turbo as the closest shape, with arches narrowed to the classic width, and the silhouette score applies only where a side-on outline can be traced.
- Race grids are mixed: the other four era cars plus one duplicate, with AI pace scaled to the player's car (KTD6).
- Car shapes close to the real cars are acceptable in the public repo because names and badges are fictional. This carries legal risk for a commercial release (trade dress); the user decides later.
- "3 or 4 tracks" means three race circuits plus the crash arena.
- Six cars per race (player plus five AI) fits the budget at 120 Hz.
- Pushing straight to `main` after each step is what "push to GitHub each step" means.
- Music: three or four instrumentals in late-90s electronic and guitar-driven racing styles, made with the account's default model.
- Easy-Vehicle-Physics works on Godot 4.7.2 after the surface-group patch; nobody has reported it on 4.7 yet.

### Risks

| Risk | Mitigation |
|---|---|
| GEVP misbehaves on 4.7.2 or Jolt (auto-upshift issue #35, bouncy suspension #33) | U1 drives the demo cars first; tune from the demo settings; smooth road meshes |
| 120 Hz physics with six cars too slow on the i5 | U1 measures six demo cars before any tuning; fall back to 60 Hz with retuned suspension (KTD2) |
| Forma booleans fail on dense bodies | Use sheet glass and arch cuts only (KTD3); strict mode rolls back; retry with fewer segments |
| Shapes look generic, not like the reference cars | Silhouette comparison against side views plus visual review each iteration; at least two refinement passes per car |
| Suno download needs paid download credits | Streaming URL fallback (KTD11) |
| Unattended run breaks the build late at night | Commit and push after every green step; never leave `main` in a non-launching state |
| Public repo with near-replica shapes | No names or badges (R2); risk noted for the user |

### Sources / Research

- Vehicle physics, AI approach, track building and testing: research dossier summarised in KTD4–KTD6 and KTD10; GEVP source at https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics (MIT, last commit 2025-08-17); GUT 9.7.1 supports Godot 4.7.x.
- Crash damage: KTD7–KTD9; Jolt contact-impulse caveat from the Godot Jolt documentation; no reusable Godot 4 car-damage code exists.
- Car modelling: KTD3; Forma 0.4.5 loft is linear, `subsurf` shrinks bodies, `inst()` keeps wheel pivots; experiment files in `E:\gamedev\tools\forma-research\` (machine-local).
- Performance: `docs/tech/performance-budget.md`.
- Mood reference: frames from a full playthrough video of the late-90s sports-car career racer (machine-local), used for scenery, lighting and HUD mood only.

---

## Implementation Units

### U1. Godot project scaffold, vendored physics and test harness

- **Goal:** A launching Godot 4.7.2 project with GEVP and GUT vendored, project settings per KTD2, one GEVP demo car driving on a flat test track, and the physics tick rate locked by measurement.
- **Requirements:** R16, R18, R19
- **Dependencies:** none
- **Files:** `game/project.godot`, `game/addons/gevp/**`, `game/addons/gut/**`, `game/autoload/game_session.gd`, `game/autoload/settings.gd`, `game/tests/unit/test_settings.gd`, `game/tests/unit/test_wheel_surface.gd`, `game/tests/smoke/smoke_drive.tscn`, `game/tests/smoke/smoke_drive.gd`, `THIRD_PARTY.md`, `play.cmd`, `.gitignore`
- **Approach:**
  1. Create the project with Jolt, 120 physics ticks, Mobile renderer and the input map in the controls table below.
  2. Vendor GEVP and GUT at known commits; record both in `THIRD_PARTY.md` with their MIT notices.
  3. Patch `wheel.gd` surface lookup per KTD4.
  4. Settings autoload applies the five presets from the budget doc. A preset whose renderer differs from the running one writes `rendering/renderer/rendering_method` to `game/override.cfg` and asks for a restart, because Godot fixes the renderer at startup. Settings also hold music and effects volume.
  5. `play.cmd` runs a headless import, then launches the game.
  6. Six-car check: six demo cars with contact monitoring on, scripted throttle, 30 s at preset 4. Log physics time and FPS, then lock 120 or 60 Hz per KTD2 before any car tuning.
- **Controls (keyboard / gamepad):** steer A-D or arrows / left stick; throttle W or Up / right trigger; brake and reverse S or Down / left trigger; handbrake Space / A button; reset R / Y button; camera C / right shoulder; pause Esc / Start; menu confirm Enter / A; menu back Esc / B. Every menu screen focuses a default button when it opens.
- **Patterns to follow:** GEVP demo `project.godot` input block; `docs/tech/performance-budget.md` preset table.
- **Test scenarios:**
  - Preset 4 sets 3D scale 1.0, MSAA 2× and 4 shadow splits, and writes `mobile` as the renderer override.
  - Preset 1 lowers 3D scale to 0.67, disables shadows and writes `gl_compatibility` as the renderer override.
  - Wheel surface lookup with an unknown group returns road grip instead of erroring.
  - Smoke: demo car accelerates under scripted throttle for 5 s and covers more than 30 m with no errors in the log.
  - Smoke: six demo cars for 30 s report average FPS and physics time; the result is recorded in `docs/tech/performance-budget.md`.
- **Verification:** GUT suite passes headless; both smokes run clean; `play.cmd` opens the game.

### U2. Car generator pipeline and the first car

- **Goal:** A repeatable spec → Forma → GLB → Godot car scene pipeline, proven on the Halden 64 Coupe (classic fastback), swapped in for the demo car.
- **Requirements:** R1, R2, R3, R4
- **Dependencies:** U1
- **Files:** `tools/cargen/cargen.py`, `tools/cargen/specs/c64_coupe.py`, `tools/cargen/glbinfo.py`, `tools/cargen/silhouette_cmp.py`, `tools/forma/c64_coupe.forma`, `game/cars/shared/car_base.gd`, `game/cars/shared/car_data.gd`, `game/cars/c64_coupe/car.glb`, `game/cars/c64_coupe/car.tscn`, `game/cars/c64_coupe/car_data.tres`, `game/tests/unit/test_car_base.gd`
- **Approach:**
  1. First copy the research generator `gen_fastback.py`, `glbinfo.py` and `silhouette_cmp.py` from the session scratchpad (`ce-plan-research/tools/`) into `tools/cargen/` as the starting point.
  2. Generator takes a spec (dimensions, side profile, plan-view width, section shape family, glass and arch positions) and writes dense loft sections with arc-length-even points (KTD3).
  3. Parts: `body`, `glass` (sheet panels), `lights_front`, `lights_rear`, `bumper_front`, `bumper_rear`, `trim`, `interior`, wheels as `inst()` with exact names. Apply `mat()` after any `add()` so every piece keeps its material.
  4. `car_base.gd` extends GEVP's `Vehicle` (KTD8). It maps GLB wheel nodes onto GEVP wheels (Forma's nose faces −Z in Godot, so +X is the car's right), sets a simple box-and-capsule collision hull and an explicit centre of mass (KTD9).
  5. `car_data.tres` holds name, era, mass, power scale, grip, top speed and paint colours.
- **Execution note:** review renders against the reference photo after every generator change; one refinement pass before moving on, a second only when the priority order allows.
- **Test scenarios:**
  - Generated GLB has nodes `body`, `glass`, `wheel_fl`, `wheel_fr`, `wheel_rl`, `wheel_rr`, with wheel pivots within 2 cm of the hub centre and `_fl`/`_rl` on the car's left.
  - Total GLB triangles between 40k and 60k; body vertices at most 15k as reported by Forma before export.
  - Car scene instantiates, wheels attach on the correct sides, and the car rests level on flat ground after 2 s.
  - Car under full throttle reaches its spec top speed ±15% on a straight in the smoke run.
- **Verification:** strict-mode Forma build passes; tests pass; a render sheet (quad view plus in-game screenshot, no reference photo) is committed under `docs/media/`.

### U3. Remaining four cars

- **Goal:** Halden 55 Spyder, 73 Targa, 85 Transaxle and 19 Coupe built with the U2 pipeline.
- **Requirements:** R1, R2, R3, R4
- **Dependencies:** U2
- **Files:** `tools/cargen/specs/c55_spyder.py`, `tools/cargen/specs/c73_targa.py`, `tools/cargen/specs/c85_transaxle.py`, `tools/cargen/specs/c19_coupe.py`, matching `tools/forma/*.forma`, `game/cars/<id>/car.glb`, `car.tscn`, `car_data.tres`, `game/tests/unit/test_car_roster.gd`
- **Approach:**
  1. One subagent per car writes its spec in its own files only; the main session reviews renders and integrates.
  2. Era features: the spyder has no roof and a low windscreen, the targa has a roll bar (open cockpits per KTD3), the transaxle coupe has flared arches and closed pop-up lamps, the modern coupe has a full-width rear light bar.
  3. Handling tiers per R4 in each `car_data.tres`.
- **Test scenarios:**
  - Every car in the roster passes the U2 node, budget and pivot checks.
  - The roster lists five cars with unique ids, names and ascending era years.
  - Top speeds are strictly ordered by era.
- **Verification:** five cars drive in the smoke run; a line-up render is committed to `docs/media/`.

### U4. Track builder and four venues

- **Goal:** Code-generated tracks from a `Curve3D`: three themed circuits and the figure-8 crash arena.
- **Requirements:** R5, R6, R7, R11
- **Dependencies:** U1
- **Files:** `game/tracks/track_builder.gd`, `game/tracks/track_def.gd`, `game/tracks/alpine_pass/track.tscn`, `game/tracks/riviera_coast/track.tscn`, `game/tracks/old_town/track.tscn`, `game/tracks/crash_arena/track.tscn`, `game/tests/unit/test_track_builder.gd`
- **Approach:**
  1. Builder sweeps a road cross-section (asphalt, kerbs, shoulders) along the curve following its tilt, joins the loop without gaps, makes trimesh collision in the `Road` group, walls or guard rails on both sides, checkpoint areas every ~100 m, a six-slot start grid, and a progress lookup for KTD5.
  2. Grid slots are spaced more than a car length plus 2 m apart and a few cm above the road; cars ignore input until GO.
  3. Scenery from cheap primitives and instancing: rock walls and pines (alpine), stone walls, sea plane and cliffs (coast), building blocks with emissive windows and street lamps (town). Headlights only on the player car at night.
  4. Mood per track: sky, sun angle, fog and colour grading in the spirit of the reference video (pink sunset, blue dusk, night).
  5. Arena: figure-8 with a level crossing built as one flat plate with no second sweep, wall segments skipped within one road width of the crossing, high outer walls, no checkpoints.
- **Test scenarios:**
  - Builder on a known circular curve produces a closed road with matching start and end vertices and no gaps.
  - Each circuit is 1.5–3 km long.
  - Checkpoints are ordered and evenly spaced.
  - Incremental offset tracking along a path through the figure-8 crossing stays continuous (no jump to the other branch).
  - Six grid slots sit on the road behind the start line and do not overlap.
  - A ray along each arena branch through the crossing hits no wall.
- **Verification:** each track loads under 5 s; a screenshot of each is committed; a smoke lap completes on each circuit.

### U5. Race manager, AI drivers and reset

- **Goal:** Full race flow with five AI opponents, playable first with the demo car.
- **Requirements:** R8, R9, R10, R11, R13
- **Dependencies:** U1, U4
- **Files:** `game/race/race.tscn`, `game/race/race_manager.gd`, `game/ai/ai_driver.gd`, `game/race/player_controller.gd`, `game/race/camera_rig.gd`, `game/cars/shared/reset_monitor.gd`, `game/tests/unit/test_race_manager.gd`, `game/tests/unit/test_ai_driver.gd`, `game/tests/unit/test_reset_monitor.gd`, `game/tests/smoke/smoke_race.tscn`, `game/tests/smoke/smoke_race.gd`
- **Approach:**
  1. Race manager: countdown, ordered checkpoints per car, laps, positions from lap plus KTD5 progress, finish order, DNF and results timing per KTD13, wrong-way detection. Lap timers add physics time so pause does not count.
  2. AI per KTD6, with a per-driver skill factor; reset per KTD12.
  3. Player controller writes GEVP inputs; chase camera keeps world-up when the car flips; bumper camera.
- **Test scenarios:**
  - Passing checkpoints 1..N in order then the line adds one lap; the HUD lap number never exceeds the total.
  - Crossing the line backwards or skipping a checkpoint adds no lap.
  - Positions rank a car on lap 2 ahead of a car on lap 1 regardless of progress.
  - Player finishing opens Results within 10 s, ranking unfinished AI by progress.
  - Player wrecked opens Results with the player as DNF; a wrecked AI is DNF and does not hold the race open.
  - Reset places the car on the road at its tracked offset, upright, with zero velocity, and leaves lap and checkpoint state unchanged.
  - AI steering sign: a target point to the car's left gives positive steering (GEVP convention).
  - AI target speed on a straight is higher than in a hairpin of radius 20 m.
  - Smoke: autopilot race of six AI cars on each circuit finishes three laps with no car stuck longer than 10 s.
  - Smoke pace band: AI best laps spread across about 85–100% of a skill-1.0 reference lap in the same car; with the player slot autopiloted in the slowest car, at least one AI finishes behind it.
- **Verification:** smoke race passes on all three circuits; average FPS logged.

### U6. Crash damage and Crash Derby mode

- **Goal:** Visible dents, detached parts, handling loss, wrecking, and the derby mode.
- **Requirements:** R12, R13, R14
- **Dependencies:** U2, U5
- **Files:** `game/cars/shared/damage_model.gd`, `game/cars/shared/dent.gdshader`, `game/race/derby_manager.gd`, `game/tests/unit/test_damage_model.gd`, `game/tests/unit/test_derby_manager.gd`, `game/tests/smoke/smoke_crash.tscn`, `game/tests/smoke/smoke_crash.gd`
- **Approach:**
  1. Impact strength and filters per KTD8; dent material per KTD7 with a ring buffer of 32.
  2. Thresholds: bumper detach (KTD9) and glass shatter (material swap plus particles); damage maps to power and steering multipliers.
  3. Derby: AI chases per KTD6; one point per hit dealt above the dent threshold; last car running wins; a 4-minute limit ends a stalled derby (winner rule under Open Questions).
- **Test scenarios (thresholds in KTD8 impact strength, mass × Δv):**
  - An impact below the tap threshold (a 1,200 kg car at 2 m/s) gives no dent; one at 15 m/s gives a deeper dent than one at 8 m/s.
  - A landing contact against a `Road` body with an upward normal gives no damage.
  - Contacts during the countdown, the first 2 s after GO, or 2 s after a reset give no damage.
  - The 33rd impact overwrites the oldest entry.
  - Damage 100% marks the car wrecked and zeroes throttle.
  - The engine multiplier decreases monotonically with damage and never goes below the wrecked floor.
  - A bumper detaches once and only once.
  - A derby with two cars alive and one wrecked does not end; with one car alive it ends with that car as winner.
  - Smoke: a scripted head-on collision at 60 km/h produces a dent and a detached bumper with no physics explosion (no part faster than 100 m/s).
- **Verification:** a before/after crash screenshot pair, front three-quarter view, shows a lighting change at the impact site; FPS during a six-car derby within budget.

### U7. Front-end, HUD and settings

- **Goal:** Menus, selection screens, HUD, pause and results tying everything together.
- **Requirements:** R8, R14, R16, R17, R19
- **Dependencies:** U4, U5 for the minimal race path; U3 and U6 for the full car list, damage bar and derby screens.
- **Files:** `game/ui/main_menu.tscn`, `game/ui/mode_select.tscn`, `game/ui/car_select.tscn`, `game/ui/track_select.tscn`, `game/ui/settings.tscn`, `game/ui/pause.tscn`, `game/ui/results.tscn`, `game/race/hud.tscn`, `game/race/hud.gd`, `game/tests/unit/test_game_session.gd`
- **Approach:**
  1. Car select lists whatever cars exist in the roster, with a rotating 3D preview and stats bars; track select shows a screenshot and length.
  2. Race HUD: speedometer and tachometer gauges with a digital speed readout, gear, position, lap, lap time, damage bar. Derby HUD hides position, lap and lap time, and shows points, cars alive, time left and a +points popup on each hit.
  3. Event notices, about 2 s each: 3-2-1-GO, WRONG WAY, MISSED CHECKPOINT, lap time on lap complete, FINAL LAP, WRECKED.
  4. Results lists all six cars: race by finish order with DNF, derby by survival order and points; buttons Race again and Menu.
  5. Controls per the U1 table, with button hints for the active device; pause keeps running while the tree is paused, and Restart or Quit always unpause before changing scene.
- **Test scenarios:**
  - The game session carries the chosen car, track and mode into the race scene.
  - Derby mode skips track select and loads the arena.
  - Pause stops the race timer and physics; resume continues from the same time.
  - Restart and Quit leave the next scene unpaused.
  - Restart reloads the same car and track.
  - The settings preset and volumes persist across restarts in the user config file.
- **Verification:** the full menu path walked in a windowed scripted run, with a screenshot of each screen.

### U8. Music and sound

- **Goal:** Original music and in-game sound.
- **Requirements:** R15
- **Dependencies:** U1
- **Files:** `game/audio/music/*.mp3`, `game/autoload/music_player.gd`, `game/audio/sfx/*`, `game/tests/unit/test_music_player.gd`, `docs/audio-credits.md`
- **Approach:**
  1. Generate instrumentals in Suno (KTD11): menu (laid-back electronic with jazz-funk keys), race (driving electronic rock / big beat), derby (aggressive industrial rock), optionally a second race track.
  2. The music player autoload loops tracks, crossfades per scene, skips missing files with a warning, and reads volume from settings.
  3. Engine sound from GEVP's `engine_sound` scene; crash sounds from Suno short sounds or GEVP assets.
- **Test scenarios:**
  - The music player picks the race playlist in the race scene and the menu track in menus.
  - A crossfade never stacks two copies of the same track.
  - A missing track file logs a warning and plays the next one.
- **Verification:** files present and playing in the menu and race runs; the credits doc lists titles and generation date.

### U9. Integration, performance, feel and polish pass

- **Goal:** Everything works together at budget, with known rough edges fixed and game feel checked.
- **Requirements:** R16, all
- **Dependencies:** U3–U8
- **Files:** files across `game/`, `game/tests/smoke/smoke_perf.tscn`, `game/tests/smoke/smoke_perf.gd`, `docs/tech/performance-budget.md`
- **Approach:**
  1. Swap every remaining demo-car reference for the Halden roster.
  2. Run the six-car perf smoke on each venue at preset 4; fix the worst offenders (shadow distance, scenery instancing, physics tick).
  3. Game-feel check: drive one lap per circuit and one derby with recorded scripted input from the chase camera; review the captures for suspension bounce, gear hunting, camera jitter and crash readability; fix what is cheap and log the rest.
  4. Review pass by a subagent over the whole diff; fix confirmed findings.
- **Test scenarios:**
  - Perf smoke: six cars, 60 s, each venue, preset 4 → average FPS ≥ 60 and 1% low ≥ 40.
  - Full regression: all GUT tests and all smoke runs pass.
- **Verification:** numbers recorded in the budget doc; feel observations recorded for the devlog.

### U10. Morning handoff

- **Goal:** The user knows what was built, how to play, and what is rough.
- **Requirements:** R18, R19
- **Dependencies:** U9
- **Files:** `README.md`, `docs/media/*.png`, `docs/devlog/2026-12-06-overnight.md`
- **Approach:** README "How to play" (launcher, the U1 controls table, modes), a screenshot strip, and a devlog listing what shipped, what failed, game-feel observations and open questions.
- **Test expectation:** none -- documentation only.
- **Verification:** README renders on GitHub with images.

---

## Verification Contract

| Gate | Command (from repo root) | Applies to |
|---|---|---|
| Import | `D:\ai_code\godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe --headless --path game --import`, after any asset or script change and before the gates below | all |
| Unit tests | console exe `--headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit` | every unit with code |
| Headless smoke | console exe `--headless --path game --fixed-fps 120 --quit-after <frames> res://tests/smoke/<name>.tscn -- <args>` | U1, U2, U5, U6 |
| Windowed smoke, FPS and screenshots | console exe `--path game --fullscreen res://tests/smoke/<name>.tscn -- shot=<png>` | U2–U9 |
| Car build | Python generator, then `npx forma-3d eval --strict --scene`, then `tools/cargen/glbinfo.py` | U2, U3 |
| Error scan | no `ERROR:` or `SCRIPT ERROR` lines in any smoke log | all |

Each smoke entry is a `.tscn` scene that attaches its `.gd` script.

## Definition of Done

- All R-IDs are met, or listed as not met in the devlog with the reason.
- All GUT tests and smoke runs pass on the final commit, and the final commit is pushed to `main`.
- The "High" preset six-car race and derby hold at least 60 FPS average on this laptop.
- No dead-end or experimental code from abandoned approaches remains in `game/` or `tools/`.
- No real maker names, model names or logos appear in game text, file names or assets (R2).
- README explains how to play; the devlog lists what is rough.

---

## Deferred / Open Questions

### From 2026-12-05 review

- **Derby time-limit winner.** R14 says the last car running wins, but a derby where AI stop finding each other could run forever. Default used tonight: after 4 minutes the derby ends and, among cars still running, the one with the most points wins. The user decides in the morning whether to keep the limit, change it, or drop it.
