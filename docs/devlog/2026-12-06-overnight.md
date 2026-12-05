# Overnight build, 2026-12-05 → 06

Goal for the night: wake up to a game you can actually play. Five era cars shaped after one famous German sports-car line, three or four roads, AI opponents, crash damage, music, with every step pushed to GitHub.

Plan: [docs/plans/2026-12-05-2331-feat-playable-racing-vertical-slice-plan.md](../plans/2026-12-05-2331-feat-playable-racing-vertical-slice-plan.md). It was reviewed by six reviewers before any code was written.

## What shipped

| Area | Status |
|---|---|
| Godot 4.7.2 project, Jolt at 120 Hz, Mobile renderer, 5 quality presets | done |
| 5 cars: Halden 55 Spyder, 64 Coupe, 73 Targa, 85 Transaxle, 19 Coupe | done, 43–52k triangles each, generated from code |
| 3 circuits (Alpine Pass, Riviera Coast, Old Town) + figure-8 Crash Arena | done |
| Race mode: 5 AI opponents, 3 laps, positions, wrong-way, resets, results | done |
| AI: racing line, corner speeds, overtaking, pace tied to your car | done |
| Crash damage: shader dents, dulled paint, bumpers fall off, glass shatters, power and steering loss, wrecks | done |
| Crash Derby: rams, points per hit, last car running wins | done |
| Menus, car select with 3D preview, track select, settings, pause, results, HUD with analog gauges | done |
| Music: 6 original Suno instrumentals | made, **not in the game yet** (see Open questions) |
| Sound: engine note that follows the revs, crash thumps scaled by impact | done |
| Automated checks: 97 unit tests, race / derby / crash / menu smoke runs | passing |

## Numbers

- Six-car race at 1920×1080, High preset: 58 FPS with vsync. With vsync off: 137 FPS on Alpine Pass, 205 in Old Town and 265 in the derby.
- AI pace in a two-lap race against an autopiloted Spyder: 91–99% of the reference lap, and at least one AI finished behind the slowest car.
- Crash smoke: two coupes nose to nose at about 40 km/h. Both dent, both front bumpers come off, and no part exceeds 11 m/s.

## Bugs found and fixed by the automated runs

- Cars face −Z in Godot, but placement, AI steering, camera and front/rear damage assumed +Z: cars started backwards. Found from the first race screenshot.
- Every AI drove nose to tail. Fixed with overtaking lanes and the fastest drivers at the front of the grid.
- In the derby, cars chased targets straight through the arena walls and got pinned. They now drive the figure-8 in both directions and ram cars only when they are close and in front.
- Making the AI pace follow your car also slowed its cornering. Now only its top speed is capped.
- The race used offset 0 as the start line, not the track's real start line, so cars drove most of a lap before the race clock started.
- MISSED CHECKPOINT flashed at the start, and the chase camera fell 10–15 m behind at speed.
- The menus were drawn at zero size in one corner.

## Code review at the end of the night

Four reviewers (correctness, testing, maintainability, performance) read the whole overnight diff, and an independent validator confirmed each of their 8 bug findings. The review also caught that engine and crash sounds were never actually wired in. All nine are fixed in `9f7e466`:

- A derby ended after the player drove three laps of the arena. Derby now ignores laps and wrong-way, and ends only when one car is left or time runs out.
- Taking the other branch at the figure-8 crossing teleported the car back. Wrecked cars on their roofs were also put back onto the racing line.
- AI cars pulled halfway out to overtake and then hovered behind the car ahead. They now commit to the passing lane.
- MISSED CHECKPOINT appeared after reversing over a checkpoint. 59.999 s showed as 0:60.00. Volume set with keys or a gamepad was not saved.

Left for later (structure, not bugs): the smoke-test harness inside the race scene, the car and track select screens sharing a copied carousel, and some thin tests (damage immunity, derby time limit, handling loss).

## Rough edges you will notice

- **Open-top cars are closed.** Forma could not cut the cockpit out of the Spyder and Targa bodies without breaking the mesh, so both have a dark tonneau cover with the seat tops showing. The plan named this fallback.
- **Glass is opaque dark**, so you never see the interiors.
- **Shapes are a first pass.** The 19 Coupe's headlamps sit a bit proud of the wings. The 64 Coupe's nose has a faint crease. The 85 Transaxle's side and rear come from memory, because there was no reference photo of them.
- **Bumpers that fall off** are the black or chrome strips; the painted nose and tail are part of the body.
- **The Spyder is light and nervous.** At full grip it spun on long straights in testing, so its grip is tuned down. Watch AI Spyders.
- **No human has driven it yet.** Everything was tested with the autopilot driving the player's car. Steering feel, braking and camera on a keyboard are the first things to try.
- **Old Town:** a few windows flicker where two building blocks overlap on bends.

## Open questions for you

1. **Music downloads.** Each song download uses one Suno download credit (you have 9). Say yes, and I'll download one take each of menu, race and derby (3 credits) or all six (6 credits) into `game/audio/music/`. Until then you hear only engines and crashes.
2. **Derby time limit.** After 4 minutes, the surviving car with the most points wins. Keep it, change it, or drop it?
3. **Car shapes and the public repo.** The names are fictional and there are no badges, but the shapes deliberately follow a real car line. That is fine for a personal prototype; a commercial release needs a design review.

## Process notes

- Subagents built the four tracks and each car in parallel, in separate git worktrees. Each branch was reviewed against its screenshots and test output before merging.
- One mistake on my side: I force-closed all Godot processes once while stopping a hung test, which killed two car workers' test runs. They reran them. I now stop only my own process.
