# Heritage & Havoc

An original indie racing game built with AI assistance (Claude Code) in **Godot 4.7**: classic sports cars from five eras, scenic European roads in the spirit of late-90s racers, and a crash derby with cars that dent and fall apart.

![Alpine Pass](docs/media/tracks/alpine_pass.png)

## How to play

1. Install Godot 4.7.2 (standard build) to `D:\ai_code\godot\4.7.2`, or set the `GODOT_DIR` environment variable to your Godot folder.
2. Double-click **`play.cmd`**. The first start imports the assets, which takes about a minute.

### Modes

- **Race:** you against five AI drivers over 3 laps. Pick a car, then a road. You start at the back of the grid; the AI's pace follows your car, so even the oldest car can win.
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

## What is in the game

**Cars.** Five cars from one fictional maker, Halden, shaped after one famous German sports-car line through five eras:

| Car | Era | Character | Top speed |
|---|---|---|---|
| Halden 55 Spyder | 1955 | tiny, light mid-engine roadster | 195 km/h |
| Halden 64 Coupe | 1964 | classic rear-engine fastback | 210 km/h |
| Halden 73 Targa | 1973 | mid-engine targa with roll hoop | 215 km/h |
| Halden 85 Transaxle | 1985 | front-engine transaxle coupe with pop-up lamps | 240 km/h |
| Halden 19 Coupe | 2019 | modern wide-hipped rear-engine coupe | 300 km/h |

| ![64 Coupe](docs/media/cars/c64_coupe_ingame.png) | ![85 Transaxle](docs/media/cars/c85_transaxle_ingame.png) | ![19 Coupe](docs/media/cars/c19_coupe_ingame.png) |
|---|---|---|

Every car is generated from code: a Python script writes dense lofted cross-sections for [Forma](https://github.com/wrong-nebula/forma), which builds a 40–60k triangle model with separate body, glass, lights, bumpers and wheels (`tools/cargen/`).

**Roads.** Three circuits and one arena, generated from a single curve each (`game/tracks/`):

| Road | Length | Mood |
|---|---|---|
| Alpine Pass | 1.9 km | blue-pink dusk, rock walls, pines, a hairpin |
| Riviera Coast | 1.8 km | sunset cliff road above the sea |
| Old Town | 1.7 km | night streets, lit shop windows, striped kerbs |
| Crash Arena | 0.5 km | floodlit figure-8 with a level crossing |

| ![Riviera Coast](docs/media/tracks/riviera_coast.png) | ![Old Town](docs/media/tracks/old_town.png) |
|---|---|

**Crashes.** Hits dent the bodywork where they land (a per-car shader with up to 32 dents), dull the paint, knock off bumpers, shatter glass and cut engine power and steering. A car at 100% damage is wrecked.

| Before | After |
|---|---|
| ![before](docs/media/crash/head_on_before.png) | ![after](docs/media/crash/head_on_after.png) |

**Music.** Six original instrumentals were made in Suno for the menu, race and derby. They are not in the repo yet; see [docs/audio-credits.md](docs/audio-credits.md).

## Performance

Built for a modest laptop (i5-8250U, GeForce MX130 2 GB): Mobile renderer, Jolt physics at 120 Hz. A six-car race runs at the 60 FPS vsync cap at 1920×1080 on the "High" preset. Five quality presets are in Settings. Details: [docs/tech/performance-budget.md](docs/tech/performance-budget.md).

## For developers

- Unit tests: `Godot_v4.7.2-stable_win64_console.exe --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit`
- Smoke runs (windowed): `res://race/race.tscn -- autopilot=1 laps=1 track=alpine_pass seconds=200`, `res://tests/smoke/smoke_crash.tscn`, `res://tests/smoke/smoke_screens.tscn -- out=<folder>`
- Rebuild a car: `python -I tools/cargen/cargen.py c64_coupe --build`
- Plan and decisions: [docs/plans/](docs/plans/); overnight build log: [docs/devlog/](docs/devlog/)

### About car brands

All names in the game are fictional, and no real badges or logos are used. The car shapes deliberately follow a real sports-car line, as a personal prototype. Car shapes can be protected designs (trade dress), so they need a review before any commercial release.

## Licence

- **Code** (`*.gd`, `*.gdshader`, `*.tscn` logic, tools, scripts): [MIT](LICENSE).
- **Art, 3D models, textures, audio, music and writing:** all rights reserved. See [ASSETS-LICENSE.md](ASSETS-LICENSE.md).
- Third-party code: [THIRD_PARTY.md](THIRD_PARTY.md).
