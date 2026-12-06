# Prompt: Heritage & Havoc, iteration 2

Paste this into a new Claude Code session in `D:\ai_code\gamedev`. It can run without me watching.

---

You are continuing **Heritage & Havoc**, an original Godot 4 racing game. The first playable build (MVP) works and is fun. Your job is to make it better looking, better driving and more dramatic in crashes, and to add more cars. Work autonomously. Repeat this cycle: **plan → build → test → review**. Push to GitHub (`main`, repo koroteeww/heritage-and-havoc) after each finished step.

## Read first

- `docs/devlog/2026-12-06-overnight.md`: what shipped, the known rough edges, and the bugs already fixed.
- `docs/plans/2026-12-05-2331-feat-playable-racing-vertical-slice-plan.md`: how things are built and the key technical decisions (KTD).
- `docs/tech/performance-budget.md`: triangle and preset budgets for this laptop.
- `docs/research/3d-model-pipeline.md` and `tools/cargen/cargen.py`: how the cars are generated.

## Inspiration video

A machine-local video under `D:/ytdlp/` is a gameplay video of a classic 2000-era sports-car racing game. Use it **for mood and quality targets only**: lighting, colour grading, roadside detail density, camera height and FOV, the feeling of speed, how crashes look and sound, and menu presentation.

- Extract frames with ffmpeg into the scratchpad, for example one frame every 10 s plus extra frames around crashes. Check whether ffmpeg is installed before installing anything.
- Write what you learn into `docs/research/look-and-feel.md` as concrete targets (for example "trees every 5–15 m both sides, varied heights" or "camera 1.6 m up, 5.5 m back, FOV 70 that widens with speed").
- Do not copy track layouts, car liveries, UI layouts, logos, music or any asset from it.

## Goals

### 1. Tracks: layout and driving quality

- Give the three circuits real character: elevation changes, cambered corners, crests, and a mix of fast sweepers and tight hairpins.
- Add kerbs, run-off areas, barriers and armco that hold a car properly (no snagging, no launching).
- Fix the Old Town window flicker where building blocks overlap on bends.
- Check that the AI racing line and checkpoints still work after every layout change (existing unit tests plus smoke runs).

### 2. Track graphics

- Road shader: asphalt detail, lane and edge markings, patches, darker racing line, wet or dusty variants per track.
- Terrain beside the road instead of flat ground: grass, rock and sand blended by slope.
- Scenery placed with MultiMesh and LODs: trees, rocks, fences, lamp posts, spectators or parked cars, buildings with variety.
- Sky and lighting per track: time of day, sun angle, fog, distant mountains or sea, and a reflection probe for car paint.
- Stay within the budget: **at least 50 FPS at 1080p on the High preset**, measured by the smoke harness on every track. The MX130 is limited by resolution and fill rate, so watch overdraw and transparency.

### 3. Physics and handling

- No human had driven the game before the MVP, so build the handling for a **keyboard** first:
  - speed-sensitive steering with smoothing
  - steering assist that settles the car after a slide
  - optional ABS and traction control
- Tune tyre grip curves and weight transfer per car, so each era feels different: light and twitchy early cars, planted modern cars.
- Fix the Spyder spinning on straights properly, not only by lowering its grip.
- Make braking distances and top speeds believable for each era.
- Log telemetry (speed, slip, steering input) in smoke runs so tuning is measured, not guessed.

### 4. Crashes

- Deeper body deformation that lasts: dented panels, crumpled bonnet and doors, a bent wheel that changes handling.
- Effects: sparks when metal scrapes walls, glass particles, smoke from a damaged engine, flying debris that stays on the road for a while.
- More crash sounds (scrape, glass, heavy hit, light tap) chosen by impact type and strength.
- Rollovers should look and feel right. An optional short slow-motion replay camera on big hits, with a setting to turn it off.
- Keep crash physics stable: no parts flying off at absurd speeds (the current limit is 11 m/s per part, see the crash smoke test).

### 5. More cars

Add at least **five** new cars. Keep the fictional **Halden** brand and the naming style of the existing cars (`55 Spyder`, `64 Coupe`, `73 Targa`, `85 Transaxle`, `19 Coupe`). They follow the same German sports-car maker the current roster is based on:

- **More generations of the rear-engined flagship coupe:**
  - the late-80s generation
  - the last air-cooled generation from the mid-90s (wide hips, smooth front)
  - the first water-cooled generation from the late 90s
  - a late-2000s model
  - a wide-body turbo variant of one of these
- **The maker's compact crossover SUV (2014 onward):** a "Halden Crossover", for fun in races and especially in the derby.
- Use the existing pipeline (`tools/cargen`, the 3D tool chosen in the research doc). Each car gets reference photos, a model within the triangle budget, LODs, paint colours, a `CarData` entry with era-correct specs, and a car-select entry.
- If time remains, fix the known model issues: a real open cockpit on the Spyder and Targa, see-through glass with a simple interior, and the 19 Coupe headlamps.

### 6. Opponent names and personality

AI drivers already have names (`AI_NAMES` in `game/race/race.gd`), but they appear only on the results screen. Make them part of the race:

- A name tag above each AI car (Label3D that fades with distance, hidden when far or behind the camera).
- A live standings panel on the HUD: position, name, car, and the gap to the car ahead.
- A larger name pool (15–20 fictional names from many countries), each with a short persona: aggression, consistency and a preferred era. Persona feeds the AI (overtaking boldness, mistakes, ramming in the derby).
- Names must be fictional and must not match real racing drivers.

## Rules

- **Engine:** Godot 4.7.2 at `D:\ai_code\godot\4.7.2`.
  - Console exe for import and tests:
    - Import: `--headless --path game --import`
    - Tests: `-s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit`
  - GUI exe for windowed smoke runs: `res://race/race.tscn --windowed -- autopilot=1 seconds=N track=<id> laps=N derby=1 shot=<path>`. Track ids: `alpine_pass`, `riviera_coast`, `old_town`, `crash_arena`.
- Cars face **−Z**. Jolt runs at 120 Hz.
- **Never kill Godot processes by image name.** Stop only the process you started; parallel workers may be running tests.
- Large downloads go to `E:\gamedev\`.
- **Public repo:** real car brands, model names and real game names stay out of committed text, code and assets. Cars are Halden, with no real badges.
- Paid tools or APIs: follow the global CLAUDE.md rules (pilot first, $5 cap per run). Ask before spending Suno credits.
- Every feature gets unit tests where logic is testable, and a smoke run with a screenshot where it is visual. Look at the screenshots yourself before calling a step done.
- Keep something playable at every commit. If a step fails twice the same way, record why in the devlog and move on.

## Process

1. Run `/ce-plan` for this iteration, then `/ce-doc-review` on the plan. Order the work by what the player feels most:
   1. handling
   2. opponent names
   3. crashes
   4. track graphics
   5. new cars
   6. track layouts
2. Build with `/ce-work`. Put independent parts (each new car, each track's graphics) in parallel subagents, each in its own git worktree. Review each branch against its screenshots and test output before merging.
3. After each unit: run all unit tests plus smoke runs on every track and the derby, check FPS, commit and push.
4. At the end: run `/ce-code-review` on the whole iteration, fix what it confirms, and write `docs/devlog/<date>-iteration-2.md`. Cover what shipped, the before and after numbers (FPS, lap times, AI pace), the rough edges and open questions.

## Done when

- Every track runs at ≥ 50 FPS on High, and the scenery is clearly richer in screenshots.
- At least five new Halden cars are drivable and selectable, with AI using them.
- AI names show above the cars and in the live standings.
- Crashes show lasting dents, sparks, debris and varied sounds.
- Handling on a keyboard has been tuned with telemetry, and the Spyder no longer spins on straights.
- All tests pass, the code review has no open P1 findings, and everything is pushed.
