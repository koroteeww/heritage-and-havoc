---
title: Heritage & Havoc iteration 2 - Plan
type: feat
date: 2026-12-06
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-plan-bootstrap
execution: code
origin: docs/prompts/2026-12-06-next-iteration.md
---

# Heritage & Havoc iteration 2 - Plan

## Goal Capsule

- **Objective:** When the owner next launches the game, driving on a keyboard feels controllable and different per era. Rivals have names and characters visible during the race. Crashes look and sound violent and leave lasting damage. The tracks look like places rather than test strips. There are at least five more Halden cars to pick from. Everything still runs at 50 FPS or more on the laptop.
- **Means:** Tune the vendored vehicle model per car instead of replacing it (KTD1, KTD2). Add one impact event that feeds pooled effects and sounds (KTD7, KTD8). Generate the new cars through the existing cargen pipeline (KTD14). Change track geometry and look through the track generator and builder (KTD12, KTD13).
- **Authority:** the owner's brief `docs/prompts/2026-12-06-next-iteration.md` wins on product behaviour. This plan wins on how. The repo's verification commands win over prose claims of "done".
- **Execution profile:** one long autonomous run with no questions to the owner. Each finished unit is committed and pushed straight to `main`, with no pull requests (KTD18). Independent units run in parallel subagents, each in its own git worktree, and the orchestrator merges them.
- **Stop conditions:**
  - A unit that fails twice the same way is stopped. The reason goes into the devlog and the run moves on. Car units instead ship the KTD14 fallback body and record it. U14 proceeds with whatever units landed and names the skipped ones.
  - The whole run stops only if the game no longer launches and the last good commit cannot be restored.
  - No money is spent: no Suno credits and no paid APIs.
- **Who finishes:** the orchestrating session. It runs the final code review, writes the devlog and pushes.

---

## Product Contract

### Summary

Iteration 2 makes the first playable build better to drive, watch and crash. Keyboard handling is reshaped and tuned per car with measured telemetry. Twelve or more named AI rivals get personalities that change how they race, with name tags and a live standings panel. Crashes gain persistent dents, sparks, glass, smoke, debris, varied sounds, real rollovers and an optional slow-motion crash camera. The three circuits get kerbs, run-off and richer scenery and lighting, and the five-car roster grows to at least ten.

### Problem Frame

The overnight MVP works and is fun, but it was never driven by a human before release. Its handling is the vehicle addon's defaults with one grip tweak, and the lightest car spins on straights. AI drivers have names nobody sees until the results screen. Crashes produce one synthesised thump and dents that fade after 32 hits. The tracks are bare: walls stand right at the road edge, kerbs are paint, and the scenery is sparse. The roster has one car per era, and the owner wants more generations of the flagship coupe and a crossover to smash in the derby.

The owner plays this for fun, not for release. The bar is "feels good on this laptop", measured where it can be: frame rate, telemetry and screenshots.

### Requirements

**Handling**
- R1. Keyboard steering is shaped for digital input: it ramps in, returns smoothly, and its maximum angle shrinks with speed so a full tap at 200 km/h does not spin the car.
- R2. ABS, traction control and stability assist can each be switched on or off in Settings. All three are on by default.
- R3. Each car has its own tuning (grip, suspension, centre of mass, inertia, assists), so early cars feel light and lively and modern cars feel planted.
- R4. The 55 Spyder drives straight at full throttle on every circuit without spinning. Grip is not the only thing changed to get there.
- R5. Braking distances and top speeds are plausible for each car's era. Top speed stays within ±15% of the car's stated figure.
- R6. Smoke runs can log handling telemetry (speed, steering input and output, slip, yaw rate, assist activity) from a scripted driver that uses the same input shaping as the keyboard.

**Rivals**
- R7. A pool of at least 15 fictional drivers from many countries, each with aggression, consistency and a preferred era. Names are unique within one event and must not match real racing drivers.
- R8. A driver's persona changes how they race: how boldly they overtake, how often they make small mistakes, and how hard they ram in the derby.
- R9. A name tag floats above each AI car. It fades with distance and is hidden when far away or behind the camera.
- R10. The HUD shows live standings during a race: position, driver name, car, and the gap to the car ahead in seconds. In the derby it shows points and cars still running.

**Crashes**
- R11. Body damage lasts for the whole event. Repeated hits in one area deepen the dent instead of erasing older dents.
- R12. Heavy front-corner hits can bend a wheel, which shows on the car and pulls the steering.
- R13. Contacts produce effects matched to the contact: sparks on metal scrapes along walls, glass fragments when glass breaks, smoke from a badly damaged engine, and debris that stays on the road for a while.
- R14. Crash sounds vary by impact type and strength: light tap, heavy hit, scrape (continuous while scraping) and glass.
- R15. A car hit hard enough can roll over. Wrecks may stay on their roofs, while live cars are still recovered by the existing reset rules.
- R16. On big hits involving the player, an optional slow-motion crash camera plays for about two seconds. A setting turns it off.
- R17. Crash physics stays stable: no detached part moves faster than 30 m/s, and the crash smoke run reports the maximum part speed.

**Tracks**
- R18. The three circuits have raised kerbs, run-off areas beside the road that the car can drive on, and barriers that hold a car without snagging or launching it.
- R19. Layouts gain character (crests, cambered corners, a mix of sweepers and hairpins) while staying 1.5–3 km long, with the AI line and checkpoints still working.
- R20. The Old Town window flicker is gone.
- R21. Each track has a distinct mood: a sun near the horizon, a colour cast, matching depth fog, and a skyline (mountains or sea).
- R22. The road surface shows markings, patches, wear and a darker racing line. The ground beside the road blends grass, rock and sand by slope. Roadside objects are dense near the road and thin out with distance.
- R23. Every track and the derby run at 50 FPS or more average at 1920×1080 on the High preset, with vsync off and the countdown excluded.

**Cars**
- R24. At least five new Halden cars are drivable, selectable and used by the AI:
  - four more generations of the rear-engined flagship coupe: late-80s, mid-90s air-cooled, late-90s water-cooled and late-2000s
  - a wide-body turbo variant
  - a compact crossover SUV from 2014 onward
- R25. Each new car has era-correct specs, paint choices, a model within the triangle budget, and a car-select entry.
- R26. A race grid mixes eras instead of always taking the oldest cars.

**Repo**
- R27. Committed text, code and assets name no real car maker, real model or real game. Cars are Halden with no real badges.

### Key Decisions

- **The game is for personal play, not release.** Design review of car shapes is out of scope. Governs R24, R27. (session-settled: user-directed — chosen over a commercial-release design review: the owner said "its more game for me then for release")
- **The derby keeps its 4-minute time limit.** Governs R10. (session-settled: user-directed — chosen over changing or dropping it: the owner answered "yes" to keeping it)
- **Fictional brand names only in the public repo.** Governs R27. (session-settled: user-approved — chosen over real names at repo creation because the repo is public and the marks are trademarked)
- **The inspiration video is for mood targets only.** Governs R21, R22. Layouts, liveries, UI and assets are not copied, and the targets live in `docs/research/look-and-feel.md`.

### Success Criteria

- A screenshot of each circuit at the same spot, before and after, shows clearly denser roadside detail and a distinct colour mood.
- Telemetry from a scripted full-throttle straight and a step-steer at 150 km/h shows the Spyder's yaw rate settling within 1.5 s with no heading change above 20°.
- The race smoke on every track reports average FPS ≥ 50 and 1%-low FPS ≥ 35, with vsync off.

### Scope Boundaries

- No career mode, championship, money or upgrades.
- No online or split-screen multiplayer.
- No weather or night-race changes beyond what each track already has.
- No new tracks. Only the three circuits and the arena are improved.
- No full rewind replay: the crash camera is live slow motion (KTD11).
- No real interiors beyond a simple dark cabin seen through glass, and only if U16 has time.

#### Deferred to Follow-Up Work

- A full rewind replay that re-plays recorded car transforms on ghost copies.
- Real open cockpits for the Spyder and Targa, see-through glass, and the 19 Coupe headlamp fix (U16, only if time remains).
- Splitting `track_scenery.gd` into one file per theme.

#### Considered and not built

- **Terrain3D heightmaps.** A procedural road would need hand sculpting and seam work. Strips generated from the road spline do the job (KTD12). Revisit if the owner wants free-roam terrain.
- **CPU mesh deformation on impact.** Vertex-shader dents already cover the visible effect at lower cost. Revisit if dents look too shallow on the crossover.
- **Reflection probes on Low or Very Low.** Low-end presets skip them. One update-once probe on High and above is enough.
- **Per-checkpoint timestamps for exact gaps.** The distance gap divided by the follower's speed is accurate enough for a HUD (KTD6).

---

## Planning Contract

### Key Technical Decisions

- KTD1. **Tune the vendored vehicle model per car instead of replacing it.**
  - The addon already has speed-scaled steering rate, slip assist, countersteer, yaw stability, traction control and ABS.
  - New `CarData` fields carry each car's overrides, with defaults that keep current behaviour. `CarBase._apply_data()` applies them, so existing `.tres` files still load.
  - Vendored code is patched only for an ABS on/off switch, and only if setting the pulse time to 0 does not work. The patch is documented like the existing `wheel.gd` surface patch.
  - The airborne upright torque is controlled from our code through the `CarData` upright-assist scale (KTD10), with no vendored patch.
- KTD2. **One place combines everything that scales steering and power.**
  - A handling composer on the car multiplies the base values from `CarData` and the car scene by factors from damage and persona, then writes the result to the vehicle once per physics tick.
  - Speed-sensitive steering lock is not a composer factor. It lives only in the input shaper (KTD3), so it applies once, to the player and the scripted driver, and never to AI cars.
  - `DamageModel` writes factors, never absolute values.
  - This ends the current "last writer wins" overwrite in `DamageModel._apply_handling()`.
- KTD3. **Keyboard input passes through a pure input shaper.**
  - Static functions map digital keys to steering targets: ramp-in, return speed, and a speed-dependent maximum angle.
  - `PlayerController` and a new scripted driver both use them.
  - Smoke telemetry therefore exercises the same code the player does (R6). Pure functions are easy to unit test, like `AIDriver.steering_for`.
- KTD4. **Smoke harness and spawning move out of `race.gd` first.**
  - A `RaceSpawner` builds cars and their attached nodes. A `SmokeHarness` parses smoke arguments, prints results and sets the exit code.
  - `race.gd` keeps only scene flow.
  - This removes the busiest merge hot spot before parallel work starts. It also adds what the FPS gate needs:
    - a vsync-off argument
    - FPS measured from the green light
    - a 1%-low figure
    - a non-zero exit when the gate fails
- KTD5. **Personas are const data in one roster script.**
  - About 18 entries: name, country, aggression, consistency and preferred era, each from 0 to 1.
  - A seeded pick gives unique names per event and prefers drivers whose era matches their car.
  - The persona maps onto existing `AIDriver` knobs: skill offset, overtake look-ahead and gap thresholds, a small steering noise or late-braking term, and derby player bias and ram speed.
  - The pace band (AI at 88–99% of the player's reference) is re-checked by `SMOKE_PACE`.
- KTD6. **Name tags and standings.**
  - Name tags are `Label3D` (billboard, fixed size). Opacity is set in script from camera distance and the facing test, because the Mobile renderer's support for visibility-range fade is unverified.
  - The standings panel is HUD controls rebuilt at 5 Hz from `RaceManager.standings()`.
  - Gap = race-distance difference ÷ the follower's speed, clamped and smoothed.
- KTD7. **One rich impact event.**
  - `DamageModel` emits `impact` for every non-ground contact: world position, normal, normal Δv, tangential speed, the other body, and a kind (tap, hit, heavy, scrape or glass).
  - The kind comes from a pure classifier. Thresholds on normal Δv:
    - tap: 3 to under 7 m/s
    - hit: 7 to under 12 m/s
    - heavy: 12 m/s or more
    - scrape: under 3 m/s normal with tangential speed of 4 m/s or more
    - glass: an impact on an intact glass part
  - "Heavy impact" everywhere in this plan (bent wheel, rollover window, crash camera) means kind `heavy`.
  - The existing `hit` signal stays unchanged for `CarSounds`, `DerbyManager` and their tests.
  - Ground contact is decided by a shared list of surface groups (`Road`, `Kerb`, `Grass`, `Dirt`) defined in `RaceUtil`, plus a roof-down test, so run-off and roof landings score correctly.
- KTD8. **Effects come from one pooled manager under the race root.**
  - Long-lived `GPUParticles3D` emitters (sparks, glass, smoke) fire with `emit_particle()` at the impact point.
  - Debris uses a capped pool of 24 bodies that freeze once at rest and disappear after 60 s, oldest first.
  - Sounds are synthesised in code, like the existing crash sound: one stream per impact kind (tap, hit, heavy, glass) plus a looping scrape whose volume follows tangential speed. No new audio files or licences are needed.
  - GPU or CPU particles are chosen by measurement on the laptop. GPU is the default.
- KTD9. **Dents last by merging, not by growing the buffer.**
  - A new impact within one radius of an existing dent deepens and widens that slot. Only distinct new areas take a free slot, and the shallowest dent is replaced when all 32 are used.
  - The depth cap rises from 0.16 m to 0.25 m on body panels.
  - A bent wheel sets that wheel's toe and visual camber after a heavy hit near its corner. The steering pull goes through the composer (KTD2).
- KTD10. **Rollovers are allowed by dropping the airborne upright torque after heavy hits.**
  - The upright assist is scaled from our code per car, covering both `stability_upright_spring` and `stability_upright_damping`. The damping term alone stops a roll, so both must drop. They drop to zero for 3 s after a heavy impact, and to zero permanently for wrecks.
  - Jumps over crests still land upright the rest of the time.
- KTD11. **The crash camera is live slow motion, not a rewind replay.**
  - `Engine.time_scale` drops to 0.3 for about 2 s of real time while the camera orbits the impact. Engine and effect sounds have their pitch scaled to match.
  - Damage-immunity timers move from wall-clock time to physics time, so slow motion does not shorten them.
  - Rewind replay would need ghost copies of deformed cars and is deferred.
  - A cooldown of at least 8 s stops chained triggers in the derby.
- KTD12. **Track looks are built procedurally from the road spline.**
  - Road shader: patches, wear, a darker racing line and edge breakup, driven by the existing metre-based UVs, with a per-track surface variant.
  - Land: wider side strips with vertex-coloured slope blending.
  - Scenery: denser near rows of instanced trees, rocks, fences, posts and signs every 10–30 m, with `visibility_range` set on each instanced batch.
  - Sky and lighting: per-track golden-hour parameters from `docs/research/look-and-feel.md`, depth fog tinted to the sky, and one update-once reflection probe on High and Ultra.
  - The renderer is fill-limited on the MX130, so alpha foliage and transparent overlays stay minimal and the road markings live in the road shader.
- KTD13. **The track generator stays the single source of track layout.**
  - Layout changes go into `tools/tracks/gen_tracks.gd`, which regenerates every `track_def.tres`. Nobody hand-edits the `.tres` files.
  - New per-point arrays (run-off width, kerb on/off) join `tilt_degrees`.
  - Kerbs become a raised separate body in group `Kerb`. Run-off becomes a collider in `Grass` or `Dirt`, and walls move back to the run-off edge.
  - The vehicle addon's unknown-group fallback treats new groups as `Road` unless surface entries are added. Add `Grass` and `Dirt` entries with lower grip.
- KTD14. **New cars use the existing cargen pipeline.**
  - Ids and names: `c89_coupe` (89 Coupe), `c95_coupe` (95 Coupe), `c95_turbo` (95 Turbo), `c98_coupe` (98 Coupe), `c08_coupe` (08 Coupe), `c16_crossover` (16 Crossover).
  - The turbo variant imports the 95 Coupe's profile tables from a shared helper module and widens them, so the two do not diverge.
  - Reference photos are CC0 or public-domain images saved machine-local under `E:\gamedev\reference\` and never committed.
  - A car whose model fails its checks twice ships with the closest working body and is recorded in the devlog.
- KTD15. **The roster tests and opponent pick change before any new car lands (U1).**
  - The roster test accepts at least five cars, with era year non-decreasing and top speed checked per car against a plausible range, instead of strictly rising.
  - `CarCatalog.opponent_ids()` samples a mixed-era grid with a seed instead of slicing the oldest.
- KTD16. **The Old Town flicker is fixed by spacing buildings apart.**
  - The town placer keeps an occupancy grid of building footprints (2D boxes) and skips or shifts any block that would overlap another.
  - Setbacks become deterministic per index, so neighbouring blocks never share a face plane.
- KTD17. **Real names leave committed text.** The existing plan and research docs that name the real maker and models are edited to say "the reference sports-car line" and Halden ids. Machine-local folder names are not changed.
- KTD18. **Every finished unit is committed and pushed straight to `main`, with no pull requests.** (session-settled: user-directed — chosen over PR review: the owner asked to "push to GitHub each step" and iteration 1 did the same)

### High-Level Technical Design

Handling composition, one write per physics tick:

```mermaid
flowchart TB
  K[Keyboard / gamepad] --> S[InputShaper pure fns, incl. speed-sensitive steer lock]
  SD[Scripted driver for smoke] --> S
  S -->|steer target, throttle, brake| PC[PlayerController]
  D[CarData + car.tscn base values] --> HC[Handling composer]
  DM[DamageModel factors: power, steer, bent-wheel pull] --> HC
  P[Persona factor for AI] --> HC
  PC --> V[GEVP Vehicle inputs]
  HC -->|max_torque, max_steering_angle, assists| V
  V --> T[Telemetry node: TELEMETRY lines when enabled]
```

Impact event fan-out:

```mermaid
flowchart TB
  C[Jolt contacts on car] --> DM[DamageModel]
  DM -->|ground groups or roof test| X[ignored]
  DM -->|impact pos, normal, dv, tangential, other, kind| FX[CrashFx pool: sparks, glass, smoke, debris]
  DM --> SND[CarSounds: tap, heavy, glass, scrape loop]
  DM --> CAM[Slow-mo crash camera, player only, setting on]
  DM -->|hit unchanged| DER[DerbyManager points]
  DM --> DENT[dent shader merge slots]
  DM --> HC[Handling composer factors]
```

Unit dependency and parallel waves:

```mermaid
flowchart TB
  U1[U1 foundations] --> U2[U2 handling]
  U1 --> U3[U3 rivals]
  U1 --> U4[U4 impact + effects + sounds]
  U1 --> U8[U8..U12 new cars: models]
  U2 -->|handling tuning + smoke_handling| U8
  U2 --> U5[U5 deformation, bent wheel, rollovers]
  U4 --> U5
  U5 --> U6[U6 slow-mo crash camera]
  U1 --> U7[U7 track layouts, kerbs, run-off, Old Town]
  U1 --> U13[U13 track graphics + mood]
  U7 -->|final step: land strips + scenery corridor| U13
  U2 --> U14[U14 integration tuning pass]
  U3 --> U14
  U6 --> U14
  U8 --> U14
  U13 --> U14
  U14 --> U16[U16 optional model polish]
  U16 --> U15[U15 review, docs, devlog]
```

### Assumptions

- Reading "slow-motion replay camera" as live slow motion at the moment of impact, not a rewind (KTD11).
- Name tags are on in races and in the derby, with no setting to hide them.
- The grid stays at six cars (the player plus five AI), as in the MVP. The larger driver pool gives variety across events.
- Crash camera controls: player input stays live, the HUD stays visible, and a steering or throttle press ends the camera early (U6). The devlog asks the owner whether a full rewind replay is wanted next.
- Car select gets an index readout ("4 / 11"). Paint stays random per spawn, as in the MVP.
- Gaps in the standings panel can be approximate (within about 0.3 s).
- Run-off is 3–8 m wide depending on the corner. Run-off is grass or dirt that slows the car, not gravel traps that trap it.
- The crossover's top speed is about 230 km/h and the wide-body turbo's about 290 km/h. Specs come from public era figures rounded for a fictional brand.
- The turbo variant counts as one of the five-plus new cars, so six new cars are planned. Five is the floor.
- If a new car's top speed is lower than an older car's (the crossover), car select still sorts by era year.
- GPU particles perform acceptably on the MX130. If measurement says otherwise, CPU particles are used with the same pool interface.

### Risks

| Risk | Mitigation |
|---|---|
| Parallel worktrees conflict in `race.gd`, `roster.gd`, `track_builder.gd`, `track_scenery.gd` and `gen_tracks.gd` | U1 extracts `race.gd`. Track units run in sequence (U7 then U13). Car units only add roster lines, which merge trivially. |
| Handling or persona changes move AI pace out of the 88–99% band | U14 re-runs `SMOKE_PACE` on every track and tunes skill offsets. |
| Particles, denser scenery and the probe push FPS under 50 | The FPS gate is part of U13 and U14 verification. Scenery density and particle counts are exported, so they can be dialled down. |
| Forma fails on new body shapes (the crossover's height) | Two tries, then fall back to a scaled existing body for that car and record it (KTD14). |
| Godot import is slow in each fresh worktree, and the GPU is shared for FPS runs | Workers run unit tests and single screenshots. The orchestrator runs FPS gates one at a time on `main`. |
| Workers kill each other's Godot runs | Rule: never stop Godot by image name; stop only your own process id. |
| Raised kerbs or run-off colliders launch cars | Kerb height is at most 6 cm with a ramped profile, run-off is coplanar with the road edge, and `smoke_track` checks clearance and launches. |

---

## Implementation Units

| U-ID | Title | Key files | Depends on |
|---|---|---|---|
| U1 | Foundations: spawner, smoke harness, FPS gate, CarData fields, composer, roster test | `game/race/race.gd`, `game/race/race_spawner.gd`, `game/race/smoke_harness.gd`, `game/cars/shared/car_base.gd`, `car_data.gd`, `game/race/car_catalog.gd`, `game/race/race_util.gd`, tests | — |
| U2 | Keyboard handling, assists, per-car tuning, telemetry, Spyder fix, camera feel | `game/race/input_shaper.gd`, `player_controller.gd`, `game/race/telemetry.gd`, `game/tests/smoke/smoke_handling.*`, `game/cars/*/car_data.tres`, `car.tscn`, `settings.gd`, `camera_rig.gd` | U1 |
| U3 | Rivals: personas, name tags, standings | `game/race/driver_roster.gd`, `game/ai/ai_driver.gd`, `game/race/hud.gd`, `race_spawner.gd` | U1 |
| U4 | Impact event, crash effects pool, crash sounds | `damage_model.gd`, `game/race/crash_fx.gd`, `car_sounds.gd` | U1 |
| U5 | Lasting dents, bent wheel, rollovers | `damage_model.gd`, `dent.gdshader`, `car_base.gd` composer | U2, U4 |
| U6 | Slow-motion crash camera | `camera_rig.gd`, `game/race/crash_cam.gd`, `settings.gd`, `damage_model.gd` timers | U5 |
| U7 | Track layouts, kerbs, run-off, barriers, Old Town fix | `tools/tracks/gen_tracks.gd`, `track_def.gd`, `track_builder.gd`, `track_scenery.gd` (`_town`), wheel surfaces | U1 |
| U8 | 89 Coupe | `tools/cargen/specs/c89_coupe.py`, `game/cars/c89_coupe/*` | U1 (model), U2 (tuning, handling smoke) |
| U9 | 95 Coupe and 95 Turbo | `tools/cargen/specs/c95_*.py`, shared helper, `game/cars/c95_*/*` | U1 (model), U2 (tuning, handling smoke) |
| U10 | 98 Coupe | `tools/cargen/specs/c98_coupe.py`, `game/cars/c98_coupe/*` | U1 (model), U2 (tuning, handling smoke) |
| U11 | 08 Coupe | `tools/cargen/specs/c08_coupe.py`, `game/cars/c08_coupe/*` | U1 (model), U2 (tuning, handling smoke) |
| U12 | 16 Crossover | `tools/cargen/specs/c16_crossover.py`, `game/cars/c16_crossover/*` | U1 (model), U2 (tuning, handling smoke) |
| U13 | Track graphics and mood | `road.gdshader`, `track_scenery.gd`, `track_builder.gd` environment, `track_def.gd` mood fields, `gen_tracks.gd` mood values | U1; U7 for its final step only |
| U14 | Integration tuning pass | all `car_data.tres`, `driver_roster.gd`, scenery density exports | U2, U3, U6, U8–U12 (or their recorded fallbacks), U13 |
| U16 | Optional model polish | car specs for c55, c73, c19 | U14 |
| U15 | Review, naming scrub, docs, devlog | `docs/**`, `docs/media/**` | U16 (or U14 when U16 is skipped) |

### U1. Foundations: spawner, smoke harness, FPS gate, CarData fields, composer, roster test

- **Goal:** remove the shared hot spots and add the hooks every later unit needs, with no change in how the game plays.
- **Requirements:** R6, R23, R26; KTD2, KTD4, KTD7 (ground groups), KTD15.
- **Dependencies:** none.
- **Files:**
  - `game/race/race.gd`
  - new `game/race/race_spawner.gd`, new `game/race/smoke_harness.gd`
  - `game/cars/shared/car_base.gd`, `game/cars/shared/car_data.gd`
  - `game/race/car_catalog.gd`, `game/race/race_util.gd`
  - `game/cars/shared/damage_model.gd` (writes factors to the composer)
  - tests: `game/tests/unit/test_car_roster.gd`, `test_race_spawner.gd`, `test_handling_composer.gd`, `test_car_catalog.gd`
- **Approach:**
  1. Move car building from `race.gd` into `RaceSpawner`: the car, `DamageModel`, `CarSounds`, `ResetMonitor`, the controller, names and skill. Move smoke argument parsing, result prints and exit codes into `SmokeHarness`.
  2. Keep `seconds=N` as the smoke trigger, and add the smoke arguments `novsync=1`, `preset=N`, `min_fps=N` and `min_low=N` (default 35):
     - FPS is measured from the green light.
     - Print `avg_fps` and `low1_fps` on every run.
     - Exit non-zero when `avg_fps < min_fps` or `low1_fps < min_low`.
  3. Add a handling composer to `CarBase`: base values captured once, named factors multiplied, one write per tick. `DamageModel` sets its factor instead of overwriting.
  4. Add new `CarData` fields with defaults that keep current behaviour: assist strengths, suspension overrides, inertia multiplier, centre-of-mass offset, upright-assist scale, steer lock at speed.
  5. Add `RaceUtil.GROUND_GROUPS` and use it in `DamageModel.is_ground_contact`.
  6. Change the roster test and `opponent_ids` (KTD15).
- **Patterns to follow:** pure static helpers as in `AIDriver`; `CarBase._apply_data()`; the existing `SMOKE_*` line format.
- **Test scenarios:**
  - A spawner given 6 car ids and a player id builds 6 cars, gives the player the controller, gives the AI unique names, and attaches `DamageModel`, `CarSounds` and `ResetMonitor` to each.
  - Composer with base steer 40°, damage factor 0.6 and persona factor 0.5 writes 12°. Changing only the damage factor back to 1.0 writes 20°, so nothing compounds.
  - `DamageModel` at 50 damage leaves base values untouched and sets factors only.
  - The roster accepts 5–12 cars with non-decreasing era years. Every car's top speed is within 120–330 km/h.
  - `opponent_ids("c64_coupe", 5)` with a 10-car pool returns five ids that are not all from the five oldest, and the same seed gives the same list.
  - A contact against `Grass` with an upward normal counts as ground. A contact against `Road` with the car's up vector pointing down counts as an impact.
  - `CarData` loaded from an existing `.tres` that lacks the new fields has the defaults.
- **Verification:**
  - All unit tests pass.
  - A race smoke on `alpine_pass` with `seconds=400 novsync=1 min_fps=50` prints the new FPS fields and exits 0. The orchestrator runs it on `main` after merge (see Verification Contract).
  - Behaviour is unchanged: positions and `SMOKE_PACE` are within the previous band.

### U2. Keyboard handling, assists, per-car tuning, telemetry, Spyder fix, camera feel

- **Goal:** the car feels controllable on a keyboard, different per era, and is tuned against measurements.
- **Requirements:** R1–R6; KTD1, KTD3.
- **Dependencies:** U1.
- **Files:**
  - new `game/race/input_shaper.gd`, `game/race/player_controller.gd`
  - new `game/race/scripted_driver.gd`, new `game/race/telemetry.gd`
  - new `game/tests/smoke/smoke_handling.tscn` and `.gd`
  - `game/cars/*/car_data.tres`, `game/cars/*/car.tscn`
  - `game/autoload/settings.gd`, `game/ui/settings_menu.gd`
  - `game/race/camera_rig.gd`
  - `game/addons/gevp/scripts/vehicle.gd`, only if an ABS switch patch is needed (documented)
  - tests: `test_input_shaper.gd`, `test_settings.gd` additions
- **Approach:**
  1. Build the input shaper (KTD3) and wire `PlayerController` through it.
  2. Build the scripted driver. It plays a named input script (`straight_full`, `step_steer_150`, `brake_100_to_0`, `slalom`) through the shaper.
  3. Add the telemetry node. It prints `TELEMETRY t speed steer_in steer_out yaw_rate slip_f slip_r tcs abs stab` at 20 Hz.
  4. Build `smoke_handling` on a flat test strip. It reports pass or fail for:
     - no spin on `straight_full`: heading change < 5°
     - `step_steer_150` settles: yaw rate within 10% of steady state by 1.5 s, heading overshoot < 20°
     - braking distance from 100 km/h to 0 (script `brake_100_to_0`) within the era band: under 50 m for cars before 1975, under 42 m for 1975–1999, under 37 m for 2000 onward
  5. Tune each car through its `CarData` overrides. For the Spyder:
     - diagnose with telemetry in the research order: inertia, rear toe-in, centre of mass, lateral force cap, diff
     - restore grip towards 1.0 once stable
  6. Settings: ABS, traction control and stability toggles under a "Driving" group in `settings_menu.gd`, reachable from the main menu and the pause menu. They are saved to `user://settings.cfg` and applied to the player's car immediately through the composer, so no wait for the next race.
  7. ABS activity for telemetry and tests is read without patching vendored code: any wheel whose `abs_enable_time` is greater than `vehicle.delta_time`.
  8. Camera feel from `docs/research/look-and-feel.md`:
     - about 1.7 m high and 5.5 m back
     - FOV that widens with speed
     - yaw lag of 10–20° in corners
- **Execution note:** measure before tuning. Record before and after telemetry numbers per car in the devlog.
- **Patterns to follow:** `AIDriver.steering_for` (pure); `smoke_car.gd` (pass/fail and exit code); `Settings.set_volumes` persistence.
- **Test scenarios:**
  - Shaper: holding left from rest for 0.1 s gives a partial steer, and the target reaches 1.0 within the ramp time.
  - Shaper: releasing returns to 0 faster than it ramped in.
  - Shaper: the maximum steer at 200 km/h is at most 35% of the maximum at rest.
  - Shaper: left and right pressed together give 0.
  - Shaper: with a gamepad's analog input the result passes through unshaped apart from the speed lock.
  - Settings: toggling ABS off persists and reloads. Under a full brake from 100 km/h, the front wheels stay locked (spin near 0) with ABS off, and ABS pulses with it on.
  - `smoke_handling` for every car passes all three checks. The Spyder passes `straight_full` at full grip ≥ 0.95.
  - `smoke_car` still holds every car's top speed within ±15%.
- **Verification:**
  - `smoke_handling` passes for all cars.
  - Telemetry before and after is recorded in the devlog.
  - Unit tests pass.

### U3. Rivals: personas, name tags, standings

- **Goal:** rivals are recognisable characters during the race.
- **Requirements:** R7–R10; KTD5, KTD6.
- **Dependencies:** U1.
- **Files:**
  - new `game/race/driver_roster.gd`, `game/race/race_spawner.gd`
  - `game/ai/ai_driver.gd`, `game/race/hud.gd`
  - new `game/race/name_tag.gd`
  - `game/race/derby_manager.gd` (HUD text only, if needed)
  - tests: `test_driver_roster.gd`, `test_ai_driver.gd` additions, `test_hud_standings.gd`
- **Approach:**
  1. Create the roster: about 18 invented names checked against well-known real racing drivers.
  2. The spawner picks by seed, preferring an era match.
  3. Map persona values onto the AI knobs (KTD5):
     - aggression → overtake look-ahead and gap thresholds, plus derby `PLAYER_BIAS` and `RAM_SPEED`
     - consistency → chance of a small mistake per corner (a late brake or a wide line)
  4. Name tag: `Label3D` child about 1.6 m above the roof, showing the name and a country code. Script fades it between 25 and 80 m and hides it behind the camera.
  5. HUD standings panel at the top right, below the existing damage bar, rebuilt at 5 Hz:
     - the top 8 rows, plus the player's row when the player is outside them
     - the player's row highlighted
     - the leader's row shows the lap count instead of a gap
     - finished and wrecked cars are marked
     - in the derby the same panel lists points and alive or wrecked, and the derby label stays top-left
  6. Name tags use depth testing, so walls and scenery hide them. A wrecked car's tag greys out.
- **Patterns to follow:** `hud.gd` code-built layout with `_place()`; `choose_lane()` pure-function testing style.
- **Test scenarios:**
  - Picking 5 drivers from a seed gives 5 unique names. The same seed gives the same names.
  - A car of era 1995 is driven by a persona whose preferred era is within ±15 years when one is available.
  - Higher aggression gives a longer overtake look-ahead and a lower gap threshold from the pure lane function.
  - Consistency 1.0 gives zero mistake chance. Consistency 0.0 gives the documented maximum chance per corner.
  - Standings gap: car B 30 m behind car A at 30 m/s shows +1.0 s. A stopped follower shows a clamped value, not infinity.
  - Derby panel lists points in descending order and marks wrecked cars.
  - With 12 cars and the player 11th, the panel shows rows 1–8 plus the player's highlighted row.
  - Name-tag opacity is 1 at 20 m and 0 at 90 m, and the tag is hidden when behind the camera.
- **Verification:**
  - Unit tests pass.
  - A race screenshot shows tags above two or more cars and the standings panel.
  - `SMOKE_PACE` stays within 88–99%.

### U4. Impact event, crash effects pool, crash sounds

- **Goal:** every kind of contact looks and sounds like what it is.
- **Requirements:** R13, R14, R17; KTD7, KTD8.
- **Dependencies:** U1.
- **Files:**
  - `game/cars/shared/damage_model.gd`
  - new `game/race/crash_fx.gd`, `game/cars/shared/car_sounds.gd`
  - `game/race/race_spawner.gd` (adds `CrashFx` once)
  - `game/tests/smoke/smoke_crash.gd` (part-speed gate lowered to 30 m/s, scrape scenario)
  - tests: `test_impact_kind.gd`, `test_crash_fx.gd`, `test_car_sounds.gd` additions
- **Approach:**
  1. Add the `impact` signal and the pure `classify(dv, tangential, part_hit)` (KTD7). Emit for scrapes below the 3 m/s tap threshold too, throttled per car to 20 Hz.
  2. `CrashFx` pool:
     - sparks on `scrape` and `hit` against walls or cars
     - glass shards when glass shatters
     - smoke when damage exceeds 60, from the engine end
     - debris pool (KTD8)
  3. Sounds:
     - pick a synthesised stream by kind
     - the scrape loop's volume and pitch follow tangential speed and stop 0.15 s after contact ends
     - volume scaled by `Settings.sfx_volume`
- **Patterns to follow:** `CarSounds.crash_stream()` static synthesis cache; the existing glass `CPUParticles3D` as a starting point.
- **Test scenarios:**
  - `classify` cases:
    - dv 2, tangential 6 → scrape
    - dv 4 → tap
    - dv 9 → hit
    - dv 16 → heavy
    - glass part hit with glass intact → glass
  - Impact against a `Road` floor contact emits nothing.
  - The debris pool holds at most 24 bodies. Spawning a 25th frees the oldest first. Resting debris is frozen.
  - The sound picker returns a different stream per kind. The scrape loop stops when no scrape impact arrives for 0.15 s.
  - `smoke_crash`: both cars dent, a bumper detaches, and the max detached-part speed, measured relative to the car it came from, is ≤ 30 m/s. The scrape scenario (a car sliding along a wall) prints at least one scrape impact and spark emission.
- **Verification:**
  - `smoke_crash` passes on two cars.
  - A screenshot shows sparks in the wall-scrape scenario.
  - The orchestrator's derby FPS gate on `main` after merge stays ≥ 50 with vsync off.

### U5. Lasting dents, bent wheel, rollovers

- **Goal:** damage accumulates visibly and changes the car, and big crashes can roll it.
- **Requirements:** R11, R12, R15; KTD9, KTD10, KTD2.
- **Dependencies:** U2, U4.
- **Files:**
  - `game/cars/shared/damage_model.gd`, `game/cars/shared/dent.gdshader`
  - `game/cars/shared/car_base.gd` (upright scale, wheel toe)
  - `game/cars/shared/reset_monitor.gd` (roof-landing interplay)
  - tests: `test_damage_model.gd` additions, `test_reset_monitor.gd` additions
- **Approach:**
  1. Merge rule for dent slots, and a higher depth cap on body panels.
  2. Bent wheel: on a heavy impact within 0.6 m of a front wheel, set that wheel's toe offset and visual camber. The pull goes into the composer's steer bias.
  3. Upright assist: scale to zero for 3 s after a heavy impact, and permanently for wrecks.
- **Test scenarios:**
  - Two impacts 0.2 m apart produce one slot with greater depth than either alone.
  - 40 impacts at distinct spots keep the deepest 32.
  - A heavy front-left impact gives the front-left wheel non-zero toe and a non-zero steer bias. A rear impact bends nothing.
  - After a heavy impact the upright scale is 0, and it returns to the car's value after 3 s. A wrecked car's stays 0.
  - The reset monitor still resets a live flipped car after 2 s and leaves a wreck.
- **Verification:**
  - Unit tests pass.
  - A derby smoke screenshot shows a car with multiple dents.
  - A forced side impact at 100 km/h in `smoke_crash` (new rollover scenario) rolls the struck car at least 90°.

### U6. Slow-motion crash camera

- **Goal:** big player crashes become a moment to watch.
- **Requirements:** R16; KTD11.
- **Dependencies:** U5.
- **Files:**
  - new `game/race/crash_cam.gd`, `game/race/camera_rig.gd`
  - `game/autoload/settings.gd`, `game/ui/settings_menu.gd`
  - `game/cars/shared/damage_model.gd` (immunity on physics time)
  - `game/cars/shared/car_sounds.gd` (pitch follows time scale)
  - tests: `test_crash_cam.gd`, `test_damage_model.gd` immunity test update
- **Approach:**
  1. Trigger on a heavy impact involving the player, when the setting is on and the 8 s cooldown has passed.
  2. Ease time scale to 0.3, orbit the impact point for 2 s of real time, then ease back.
  3. The pause menu still works during slow motion, and time scale is always restored when leaving the race.
  4. Player input stays live and the HUD stays visible. Any steering or throttle key press ends the camera early, blending back to the chase camera over about 0.3 s.
  5. The toggle sits in the Settings "Driving" group from U2.
- **Test scenarios:**
  - A heavy player impact with the setting on starts the cam. With the setting off, or for an AI-only impact, nothing happens.
  - A second heavy impact within 8 s does not retrigger.
  - Leaving the race scene mid-slow-mo restores `Engine.time_scale` to 1.
  - Immunity of 1.5 s lasts 1.5 s of physics time under time scale 0.3.
- **Verification:**
  - Unit tests pass.
  - A smoke run with a forced heavy player impact prints `SMOKE_SLOWMO start/end` and ends with time scale 1.

### U7. Track layouts, kerbs, run-off, barriers, Old Town fix

- **Goal:** circuits have character and real edges.
- **Requirements:** R18–R20; KTD13, KTD16.
- **Dependencies:** U1.
- **Files:**
  - `tools/tracks/gen_tracks.gd`, `game/tracks/track_def.gd`, `game/tracks/track_builder.gd`
  - `game/tracks/track_scenery.gd` (`_town`, `_house` only)
  - `game/tracks/*/track_def.tres` (regenerated)
  - `game/cars/shared/car_base.gd` or the surface tables for the `Grass`/`Dirt` entries
  - `game/race/race_util.gd` (`car_transform_at` honours road pitch and tilt)
  - previews `game/tracks/*/preview.png`
  - tests: `test_track_builder.gd` additions, `test_town_placement.gd`
- **Approach:**
  1. Rework the point lists for crests, a hairpin or two and longer sweepers. Camber up to 8° where corners are fast.
  2. Add per-point run-off width and kerb flags.
  3. Build raised ramped kerbs as their own body, run-off strips with colliders, and walls moved to the run-off edge with continuous joints so they don't snag.
  4. Town placement uses an occupancy grid.
  5. Make the AI corner-speed model aware of crests: cap speed before crests by vertical curvature.
- **Execution note:** after each layout change, run the track builder tests and a two-lap AI race on that track before touching the next one.
- **Test scenarios:**
  - Every circuit is 1.5–3 km. Checkpoints are ordered. Grid slots are on the road.
  - A ray down at the run-off midpoint hits a `Grass` or `Dirt` collider. A ray down at the kerb hits `Kerb`.
  - Kerb top is at most 6 cm above the road.
  - A car driven along each wall at 100 km/h and 10° incidence keeps sliding (no stop at joints), in a builder-level physics test or a smoke scenario.
  - The town placer, given 300 blocks, produces no two footprints that overlap.
  - `car_transform_at` on a 6° cambered point returns an up vector tilted to match the road.
  - A two-lap autopilot race on each circuit: all cars finish, no `MISSED CHECKPOINT`, `SMOKE_PACE` within 88–99%.
- **Verification:** builder tests pass, AI races finish on all three circuits, and an Old Town screenshot taken along the bend shows no flicker.

### U8. 89 Coupe

- **Goal:** add the late-80s generation of the flagship coupe.
- **Requirements:** R24, R25; KTD14.
- **Dependencies:** U1 for the model. U2 must be merged before the handling-tuning step and the `smoke_handling` check. This applies to U9–U12 as well.
- **Files:**
  - `tools/cargen/specs/c89_coupe.py`, `tools/forma/c89_coupe.forma`
  - `game/cars/c89_coupe/car.glb`, `car.tscn`, `car_data.tres`
  - `game/cars/roster.gd`
  - renders `docs/media/cars/c89_coupe_quad.png`, `_ingame.png`
- **Approach:**
  1. Hunt CC0 or public-domain reference photos (front, side, rear) into `E:\gamedev\reference\`.
  2. Start the spec from the closest existing coupe spec.
  3. Generate, check the silhouette against the references, and tune.
  4. Write `car_data.tres` with era specs (about 250 hp, 260 km/h, 1,350 kg) and the per-car handling overrides from U2's method.
  5. Register the car.
- **Patterns to follow:** `tools/cargen/specs/c85_transaxle.py` and `c19_coupe.py`; the `test_car_roster.gd` part-name contract.
- **Test scenarios:**
  - The roster tests pass with the car included: parts present, 40–60k triangles, wheel pivots at the hubs.
  - `smoke_car` holds top speed within ±15%.
  - `smoke_handling` passes.
  - `smoke_crash` with this car dents it and detaches a bumper.
- **Verification:** tests and smokes pass, and the renders look like the reference era shape at quad view.

### U9. 95 Coupe and 95 Turbo

- **Goal:** add the mid-90s air-cooled coupe and its wide-body turbo variant.
- **Requirements:** R24, R25; KTD14.
- **Dependencies:** U1.
- **Files:**
  - `tools/cargen/specs/c95_coupe.py`, `c95_turbo.py`
  - new shared helper `tools/cargen/specs/_c95_shared.py`
  - `game/cars/c95_coupe/*`, `game/cars/c95_turbo/*`
  - `game/cars/roster.gd`, renders
- **Approach:**
  1. Same pipeline as U8.
  2. The turbo reuses the coupe tables through the helper. It gets wider rear arches, a fixed rear wing and bigger tyres.
  3. Specs: about 285 hp / 270 km/h for the coupe, and about 408 hp / 290 km/h with stronger brakes for the turbo.
- **Test scenarios:** same as U8, for both cars. The turbo's body is at least 6 cm wider at the rear arches than the coupe's.
- **Verification:** same as U8.

### U10. 98 Coupe

- **Goal:** add the first water-cooled generation.
- **Requirements:** R24, R25; KTD14.
- **Dependencies:** U1.
- **Files:** `tools/cargen/specs/c98_coupe.py`, `game/cars/c98_coupe/*`, `game/cars/roster.gd`, renders.
- **Approach:**
  1. Same pipeline as U8.
  2. Shape cues: smoother teardrop headlamps and a longer, lower body.
  3. Specs: about 300 hp, 280 km/h.
- **Test scenarios:** same as U8.
- **Verification:** same as U8.

### U11. 08 Coupe

- **Goal:** add the late-2000s model.
- **Requirements:** R24, R25; KTD14.
- **Dependencies:** U1.
- **Files:** `tools/cargen/specs/c08_coupe.py`, `game/cars/c08_coupe/*`, `game/cars/roster.gd`, renders.
- **Approach:**
  1. Same pipeline as U8.
  2. Specs: about 345 hp, 290 km/h, wider tyres.
- **Test scenarios:** same as U8.
- **Verification:** same as U8.

### U12. 16 Crossover

- **Goal:** add a tall, heavy crossover that is fun in the derby.
- **Requirements:** R24, R25; KTD14.
- **Dependencies:** U1.
- **Files:** `tools/cargen/specs/c16_crossover.py`, `game/cars/c16_crossover/*`, `game/cars/roster.gd`, renders.
- **Approach:**
  1. Same pipeline as U8. New profile values for a roofline about 1.62 m high and more ground clearance.
  2. Specs: about 340 hp, 230 km/h, 1,850 kg, with a higher centre of mass so rollovers look right.
  3. The car-select stat bars clamp so heavy cars don't overflow.
- **Test scenarios:**
  - Same as U8.
  - Its body is at least 0.25 m taller than the 19 Coupe.
  - In `smoke_crash` it pushes a lighter coupe further than the reverse pairing does.
- **Verification:** same as U8.

### U13. Track graphics and mood

- **Goal:** each circuit looks like a place with its own mood.
- **Requirements:** R21–R23; KTD12.
- **Dependencies:** U1 for the road shader, mood, sky, fog, probe and shadow steps. U7 must be merged before the land-strip and scenery-corridor step, which runs last. Both units edit `track_builder.gd`, `track_scenery.gd` and `gen_tracks.gd`, so U13's branch rebases on U7 before that step.
- **Files:**
  - `game/tracks/road.gdshader`, `game/tracks/track_scenery.gd`, `game/tracks/track_builder.gd` (`_build_environment`)
  - `game/tracks/track_def.gd` (mood fields)
  - `tools/tracks/gen_tracks.gd` (mood values), regenerated `track_def.tres`
  - `game/autoload/settings.gd` (probe and shadow per preset)
  - `docs/media/tracks/*`
  - tests: `test_track_builder.gd` additions, `test_track_scenery.gd`
- **Approach:**
  1. Road shader:
     - patches and wear from noise over the metre UVs
     - racing-line darkening following the AI line offset baked into a vertex attribute
     - edge breakup
  2. Mood per track from the look-and-feel targets:
     - golden-hour sun 0–10° above the horizon
     - colour cast
     - tinted fog from about 150–250 m
     - skyline meshes for distant mountains or sea
  3. One `ReflectionProbe` with update-once on High and Ultra.
  4. Shadow distance and splits per preset.
  5. After U7 merges: land strips widen and blend by slope, and scenery adds near rows of posts, signs, fences and rocks every 10–30 m, denser tree rows, and per-batch `visibility_range` by object size, all outside the road-plus-run-off corridor.
- **Execution note:** run the FPS gate after each of the five steps above, not only at the end.
- **Test scenarios:**
  - Scenery produces at least N instances per 100 m near the road on each circuit (thresholds set from the look-and-feel doc). No scenery instance lies within the road plus run-off corridor.
  - Every `MultiMeshInstance3D` has a non-zero `visibility_range_end`.
  - The environment for each track has fog enabled with a colour close to the horizon colour (distance in RGB < 0.15).
  - Preset Low creates no reflection probe. High creates one.
  - FPS gate on all four venues: avg ≥ 50 and 1%-low ≥ 35, vsync off, High, 1080p.
- **Verification:**
  - FPS gate passes on all venues.
  - Before and after screenshots of each circuit from the same camera point are saved to `docs/media/tracks/`.

### U14. Integration tuning pass

- **Goal:** everything works together at the right pace and frame rate.
- **Requirements:** R5, R8, R23, R26.
- **Dependencies:** U2, U3, U6, U8–U12, U13.
- **Files:** `game/cars/*/car_data.tres`, `game/race/driver_roster.gd`, scenery density exports, `game/race/race_spawner.gd` skill mapping.
- **Approach:**
  1. Run a full race on every circuit with a mixed-era grid of the new roster, and a derby.
  2. Re-tune AI skill and persona offsets so pace stays within 88–99%.
  3. Check the crossover in the derby.
  4. Check that no car fails `smoke_handling`.
  5. Add an index readout ("4 / 11") to car select (`game/ui/car_select.gd`).
- **Test expectation:** none beyond the existing suites. This unit is measurement and tuning against U1–U13's gates.
- **Verification:** every gate in the Verification Contract passes on `main`.

### U15. Review, naming scrub, docs, devlog

- **Goal:** iteration 2 is reviewed, documented and clean.
- **Requirements:** R27; KTD17.
- **Dependencies:** U16, or U14 when U16 is skipped. The orchestrating session owns this unit.
- **Files:**
  - `docs/plans/2026-12-05-2331-feat-playable-racing-vertical-slice-plan.md`, `docs/research/3d-model-pipeline.md` (naming scrub)
  - new `docs/devlog/2026-12-06-iteration-2.md`
  - `docs/audio-credits.md` (synthesised sounds), `README.md` (controls, settings)
- **Approach:**
  1. Run `ce-code-review` on the iteration's diff and fix confirmed findings.
  2. Scrub real names from committed text.
  3. Write the devlog: what shipped, before and after numbers (FPS, lap times, AI pace, Spyder telemetry), rough edges, open questions.
- **Test expectation:** none -- documentation and review fixes. Fixes from review carry their own tests.
- **Verification:** the code review reports no open P1 findings, `rg` over committed text finds none of the real maker or model names, and everything is pushed.

### U16. Optional model polish

- **Goal:** fix known model issues, if time remains.
- **Requirements:** none mandatory (Scope Boundaries).
- **Dependencies:** U14. It runs before U15, so the final review covers it.
- **Files:** `tools/cargen/specs/c55_spyder.py`, `c73_targa.py`, `c19_coupe.py`, and their generated cars.
- **Approach:** in order:
  1. 19 Coupe headlamp seating
  2. a simple dark cabin with semi-transparent glass
  3. the open cockpit cut
- **Test scenarios:** the roster tests pass and `smoke_car` passes for each touched car.
- **Verification:** renders reviewed and committed, or the attempt recorded in the devlog when it fails twice.

---

## Verification Contract

| Gate | Command (from repo root) | Applies to | Pass signal |
|---|---|---|---|
| Import | `D:\ai_code\godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe --headless --path game --import` | every unit, fresh worktree | exit 0 |
| Unit tests | `...console.exe --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit` | every unit | "All tests passed" |
| Car smoke | `...win64.exe --path game res://tests/smoke/smoke_car.tscn --windowed -- car=<id> seconds=40` | U2, U8–U12, U14 | exit 0 |
| Handling smoke | `...win64.exe --path game res://tests/smoke/smoke_handling.tscn --windowed -- car=<id>` | U2, U8–U12, U14 | exit 0, `SMOKE_RESULT handling … pass` |
| Crash smoke | `...win64.exe --path game res://tests/smoke/smoke_crash.tscn --windowed -- car=<id> shot=<prefix>` | U4, U5, U8–U12 | exit 0, detached-part speed relative to its car ≤ 30 m/s |
| Track smoke | `...win64.exe --path game res://tests/smoke/smoke_track.tscn --windowed -- track=<id> shot=<png>` | U7, U13 | exit 0 |
| Race FPS gate | `...win64.exe --path game res://race/race.tscn --resolution 1920x1080 --windowed -- autopilot=1 track=<id> laps=2 seconds=400 novsync=1 min_fps=50 min_low=35 shot=<png>` for `alpine_pass`, `riviera_coast` and `old_town`; plus `track=crash_arena derby=1 seconds=300`. The High preset must be active (the default), or forced with a `preset=4` smoke argument added in U1. | U1, U4, U13, U14 (run by the orchestrator on `main` after merge) | exit 0, all cars finish |
| Pace | the same race run | U3, U7, U14 | every `SMOKE_PACE` within 88–99% |

- FPS gates run one at a time on the orchestrator's checkout, never in parallel with other Godot windows. Worker units record unit tests, non-FPS smokes and single screenshots only.
- Screenshots are viewed before a unit is called done.

## Definition of Done

- Every unit's Verification holds, and every gate above passes on `main`.
- At least five new Halden cars are drivable, selectable and seen in AI grids.
- Name tags and standings show in races. Crashes show lasting dents, sparks, debris and varied sounds.
- Handling is tuned with telemetry, and the Spyder passes `smoke_handling` at grip ≥ 0.95.
- The code review has no open P1 findings, and the devlog is written.
- Cleanup: no dead-end code from abandoned attempts remains in the diff, stale agent worktrees are pruned, and no debug prints run outside smoke flags.
- Everything is pushed to `main`.

## Appendix

### Sources

- `docs/prompts/2026-12-06-next-iteration.md`: the owner's brief.
- `docs/research/look-and-feel.md`: mood, camera and roadside targets from the reference video.
- `docs/devlog/2026-12-06-overnight.md`: MVP state and known rough edges.
- `game/addons/gevp/scripts/vehicle.gd` (`process_steering`, `process_stability`, `process_axle_drive`): existing assists, and where the ABS and upright torque live.
- `game/cars/shared/damage_model.gd` (`_apply_handling`, `is_ground_contact`, `apply_impact`): overwrite and ground-filter behaviour this plan changes.
- `game/tracks/track_scenery.gd` (`_town`, `_add`, `_flush`): scenery batching and the overlap cause of the flicker.
- Godot docs: `Engine.time_scale` scales the physics delta but not audio and does not reduce step count, which shaped KTD11. The Mobile renderer has a 24-bit depth buffer and caps of 8 decals and 8 probes per mesh, which shaped KTD12.
- Godot Easy Vehicle Physics (MIT): the vendored addon whose assists KTD1 tunes.
- Terrain3D (MIT): considered for terrain and not used (Scope Boundaries).
