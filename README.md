# Heritage & Havoc

An original indie racing game built with AI assistance (Claude Code) in **Godot 4.7**: classic sports cars from six decades, scenic European roads in the spirit of late-90s racers, and a crash derby with cars that dent and fall apart.

![Alpine Pass](docs/media/tracks/alpine_pass_after.png)

## How to play

1. Install Godot 4.7.2 (standard build) to `D:\ai_code\godot\4.7.2`, or set the `GODOT_DIR` environment variable to your Godot folder.
2. Double-click **`play.cmd`**. The first start imports the assets, which takes about a minute.

### Modes

- **Race:** you against five named AI rivals over 3 laps. Pick a car, then a road. You start at the back of the grid. The grid mixes eras, and a rival in a quicker car drives a little more carefully, so even the oldest car can win. Each rival has a personality: some overtake boldly, some make small mistakes, some ram harder in the derby. Their names float above their cars, and a live standings panel shows the gaps.
- **Crash Derby:** six cars on a figure-8 arena with a level crossing. Score a point for every damaging hit. The last car running wins; after 4 minutes the surviving car with the most points wins.

### Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Steer | A / D or ← / → | left stick |
| Throttle | W or ↑ | right trigger |
| Brake / reverse | S or ↓ | left trigger |
| Handbrake | Space | A |
| Reset car to the road | R | Y |
| Change camera (chase, far, bumper) | C | right shoulder |
| Pause | Esc | Start |
| Manual gearbox on/off; shift up/down | T; E / Q | back |
| Menus | arrows, Enter, Esc | stick, A, B |

Keyboard steering is shaped for keys: it ramps in, returns quickly, and turns less at high speed so a tap at 200 km/h does not spin you. **Settings → Driving** switches ABS, traction control, stability assist and the slow-motion crash camera on or off (all on by default); changes apply at once, also from the pause menu.

## What is in the game

**Cars.** Eleven cars from one fictional maker, Halden, shaped after one famous German sports-car line from the 1950s to today:

| Car | Era | Character | Top speed |
|---|---|---|---|
| Halden 55 Spyder | 1955 | tiny, light mid-engine roadster | 195 km/h |
| Halden 64 Coupe | 1964 | classic rear-engine fastback | 210 km/h |
| Halden 73 Targa | 1973 | mid-engine targa with roll hoop | 215 km/h |
| Halden 85 Transaxle | 1985 | front-engine transaxle coupe with pop-up lamps | 240 km/h |
| Halden 89 Coupe | 1989 | late-80s rear-engine coupe with smooth bumpers | 260 km/h |
| Halden 95 Coupe | 1995 | last air-cooled coupe, wide smooth hips | 270 km/h |
| Halden 95 Turbo | 1995 | wide-body turbo with a fixed wing, four-wheel drive | 290 km/h |
| Halden 98 Coupe | 1998 | first water-cooled coupe, longer and lower | 280 km/h |
| Halden 08 Coupe | 2008 | wider tyres, muscular hips | 290 km/h |
| Halden 16 Crossover | 2016 | tall, heavy crossover that shoves cars aside in the derby | 230 km/h |
| Halden 19 Coupe | 2019 | modern wide-hipped rear-engine coupe | 300 km/h |

| ![64 Coupe](docs/media/cars/c64_coupe_ingame.png) | ![95 Turbo](docs/media/cars/c95_turbo_ingame.png) | ![16 Crossover](docs/media/cars/c16_crossover_ingame.png) |
|---|---|---|

Each car has its own handling tune (grip, brakes, anti-roll bars, steering), checked by a scripted handling test: a flat-out straight, a held step-steer at 150 km/h, and a 100–0 km/h stop within the braking distance of its era.

Every car is generated from code: a Python script writes dense lofted cross-sections for [Forma](https://github.com/wrong-nebula/forma), which builds a 40–60k triangle model with separate body, glass, lights, bumpers and wheels (`tools/cargen/`).

**Roads.** Three circuits and one arena, generated from a single curve each (`game/tracks/`, `tools/tracks/gen_tracks.gd`). The circuits have crests, banked corners, hairpins, raised kerbs, grass or dirt run-off you can drive on, and barriers you slide along instead of snagging on:

| Road | Length | Mood |
|---|---|---|
| Alpine Pass | 2.2 km | lavender dusk, rock walls, switchback hairpins, a summit crest |
| Riviera Coast | 2.1 km | pink sunset haze above the sea, a headland hairpin |
| Old Town | 1.7 km | blue-hour streets, warm low sun, a hump-backed bridge |
| Crash Arena | 0.5 km | amber-lit figure-8 with a level crossing |

The road surface shows patches, worn paint and a darker racing line; posts, signs, fences, rocks and trees line the road.

| Before | After |
|---|---|
| ![Riviera before](docs/media/tracks/riviera_coast_before.png) | ![Riviera after](docs/media/tracks/riviera_coast_after.png) |

**Crashes.** Hits dent the bodywork where they land, and repeated hits in one place dent it deeper (a per-car shader with up to 32 dents that last the whole event). Paint dulls, bumpers come off and stay on the road, glass shatters, sparks fly when you scrape a wall, and a badly damaged engine smokes. A heavy hit near a front wheel bends it and pulls the steering, and a heavy side hit can roll the car. Each kind of contact has its own sound: tap, hit, heavy crunch, glass, and a scraping loop. Big crashes involving you play a two-second slow-motion camera. A car at 100% damage is wrecked.

| Before | After |
|---|---|
| ![before](docs/media/crash/head_on_before.png) | ![after](docs/media/crash/head_on_after.png) |

**Music.** Six original instrumentals made in Suno: two each for the menu, races and the derby. See [docs/audio-credits.md](docs/audio-credits.md).

## Performance

Built for a modest laptop (i5-8250U, GeForce MX130 2 GB): Mobile renderer, Jolt physics at 120 Hz. With vsync off at 1920×1080 on the "High" preset, a six-car race runs at 115–141 FPS on average (1%-low 95–120) and the derby at about 165–180 FPS; with vsync on it sits at the 60 FPS cap. Five quality presets are in Settings. Details: [docs/tech/performance-budget.md](docs/tech/performance-budget.md).

## For developers

- Unit tests: `Godot_v4.7.2-stable_win64_console.exe --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit`
- Smoke runs (windowed): `res://race/race.tscn -- autopilot=1 laps=1 track=alpine_pass seconds=200` (add `novsync=1 min_fps=50` for the frame-rate gate), `res://tests/smoke/smoke_handling.tscn -- car=<id>`, `res://tests/smoke/smoke_car.tscn -- car=<id>`, `res://tests/smoke/smoke_crash.tscn -- car=<id>`, `res://tests/smoke/smoke_screens.tscn -- out=<folder>`
- Rebuild a car: `python -I tools/cargen/cargen.py c64_coupe --build`
- Experiment: one car rebuilt with the Bob engine instead of Forma, see [docs/research/bob-trial.md](docs/research/bob-trial.md)
- Plan and decisions: [docs/plans/](docs/plans/); build logs: [docs/devlog/](docs/devlog/)

### About car brands

All names in the game are fictional, and no real badges or logos are used. The car shapes deliberately follow a real sports-car line, as a personal prototype. Car shapes can be protected designs (trade dress), so they need a review before any commercial release.

## Licence

- **Code** (`*.gd`, `*.gdshader`, `*.tscn` logic, tools, scripts): [MIT](LICENSE).
- **Art, 3D models, textures, audio, music and writing:** all rights reserved. See [ASSETS-LICENSE.md](ASSETS-LICENSE.md).
- Third-party code: [THIRD_PARTY.md](THIRD_PARTY.md).
