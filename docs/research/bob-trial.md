# Bob trial: one car, rebuilt with another engine

Date: 2026-12-20. Status: experiment on the branch `feat/bob-car-pipeline`. The game still uses the models built with Forma.

The cars in this game are generated from scripts for [Forma](https://github.com/wrong-nebula/forma) (now called Sculta). [Bob](https://github.com/bndrwe/bob) is a new 1 MB modelling and rendering engine for AI agents that reads nearly the same language. The question: can Bob build a car the game accepts, without changing the game?

**Answer for one car, the Halden 64 Coupe: yes, with an adapter in front and an assembler behind.** The other ten cars have not been built with Bob.

![The 64 Coupe rendered with Bob](../media/bob/c64_bob_render.png)

## Results

Bob 0.1.5 against the model in the game, built with Forma 0.4.5.

| Check | Result |
|---|---|
| Outer size of every part | same within 0.001 mm |
| Body surface | mean difference 0.03 mm, 99% under 0.5 mm, worst 3.4 mm at the wheel arches |
| Triangles | 45,664 → 47,332 (+3.7%) |
| File size | 764 KB → 798 KB |
| Parts, wheel pivots, materials | same |
| glTF validator | 0 errors, 0 warnings |
| Unit tests with the Bob model | 243 of 243 pass |
| Smoke runs | driving, head-on crash, wall scrape and rollover pass |
| Bob's own build time | about 0.3 s on an i5-8250U laptop |

There is no speed comparison with Forma here: Bob ran in Docker and on adapted scripts, so it would not be a fair race.

![Both models in the game](../media/bob/c64_forma_vs_bob.png)

## What had to be bridged

Two differences stop the script with an error. The rest are silent: the car builds and looks or behaves wrong.

| Difference in Bob 0.1.5 | Effect | Fix |
|---|---|---|
| No `inst()` | error | wheel written once, four nodes added afterwards |
| No `group()` | error | tree rebuilt from a manifest |
| One material per part; `add()` keeps the first one | chrome, lamps and indicators become one colour | split by material, joined again afterwards |
| No positions on GLB nodes | wheels have no pivot at the hub | pivots written by the assembler |
| Parts without `smooth()` are flat; Forma smooths them | faceted lamps, rims and trim | `smooth(angle=35)` gives Forma's vertex counts |
| Colours are linear; Forma's are sRGB | washed-out paint | converted |
| Material names are presets: `"glass"` turns see-through | see-through windows | neutral names for Bob, real names restored |
| Three separate vertices per triangle in the GLB | file four times larger | welded |

## How it works

`specs/<id>.py` → `cargen.py` → `tools/forma/<id>.forma` → `bob_adapter.py` → Bob → `assemble.mjs` → `car.glb`

- `tools/cargen/bob_adapter.py` rewrites the Forma script and writes the manifest. Its tests convert all 11 car scripts.
- `tools/cargen/assemble.mjs` rebuilds parts, materials and pivots with [glTF-Transform](https://github.com/donmccurdy/glTF-Transform) and checks the file with the Khronos glTF validator.
- `tools/cargen/compare_glb.py` compares two car models.

## Try it

You need Docker, Node 24 and Python 3. Put `bob-linux-x86_64` from the [Bob 0.1.5 release](https://github.com/bndrwe/bob/releases/tag/v0.1.5) in a folder and set `BOB_DIR` to it. Bob runs in a container without network access.

```
npm install --prefix tools/cargen
python -m unittest discover -s tools/cargen -p "test_*.py"
python -I tools/cargen/cargen.py c64_coupe --build --engine bob --out c64_bob.glb
python -I tools/cargen/compare_glb.py game/cars/c64_coupe/car.glb c64_bob.glb
```

Without `--out` the command replaces the model in the game.

## Licence

The tools are MIT like the rest of the code. The car models and designs stay under [ASSETS-LICENSE.md](../../ASSETS-LICENSE.md).
