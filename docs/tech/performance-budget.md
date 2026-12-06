# Performance and triangle budget

Measured 2026-12-05 on the dev laptop: i5-8250U, GeForce MX130 2 GB, 40 GB RAM, 1920×1080 screen at 150% Windows scaling. Godot 4.7.2, Jolt.

## Benchmark

Scene: 180k-triangle ground plane, 200 roadside boxes, procedural sky, one sun with 4-split shadows, glow, filmic tonemap, MSAA 2×. Cars: Forma test coupe, ~9k triangles ("s2") or ~31k triangles ("s3"). No textures, particles, physics or deformation. Average FPS over 6 s.

**Triangles barely matter. Resolution and renderer do.**

At 1280×720 (3D scale 1.0):

| Renderer | 8 cars × 9k (266k scene) | 8 × 31k (432k) | 24 × 31k (930k) |
|---|---|---|---|
| Forward+ | 91.5 | 90.2 | 87.3 |
| Mobile | 164.9 | 162.3 | 152.8 |
| Compatibility | 135.3 | 132.2 | 122.1 |

Higher 3D resolution, 8 cars × 31k:

| Renderer | 1600×900 (scale 1.25) | 1920×1080 (scale 1.5) |
|---|---|---|
| Forward+ | 71.5 | 57.6 (72.9 without shadows) |
| Mobile | 140.5 | **121.3** |
| Compatibility | 109.1 | 96.9 |

Conclusions:
- Going from 266k to 930k scene triangles costs only ~5–7% FPS. The MX130 is limited by pixels and shading, not by geometry.
- **Use the Mobile renderer**: about 2× Forward+ at the same quality settings.
- The real game will cost more than this test (textures, smoke particles, 8 physics cars, CPU deformation, audio), so the budget below keeps 2× headroom.
- The CPU (4 cores at 1.6 GHz) is the real limit for **crash deformation**. Keep each deformable body around 15k vertices or fewer.

### Physics check (2026-12-05, Godot project)

Six GEVP demo cars under full throttle on flat ground, Jolt at 120 ticks per second, contact monitoring on, Mobile renderer at real 1920×1080, 30 s:

| Measure | Result |
|---|---|
| Physics time per frame (all six cars, 2 ticks) | 2.42 ms |
| Average FPS | 57.9 (vsync-limited) |

The CPU has plenty of room at 120 Hz, so the project keeps 120 physics ticks per second.

### Full game check (2026-12-06)

Six Halden cars (43–52k triangles each) with AI, crash damage shaders and the HUD, preset 4 (High), Mobile renderer, real 1920×1080, 60 s from the start:

| Venue | Average FPS, vsync off | With vsync |
|---|---|---|
| Alpine Pass | 137 | 58 |
| Old Town | 205 | 58 |
| Crash Arena (derby) | 265 | 58 |

The game holds the 60 FPS target with more than 2× headroom on the heaviest venue.

## Triangle budget (LOD0, authored in Forma)

| Part | Triangles |
|---|---|
| Body shell (deformable) | 25–35k (≤ ~15k vertices) |
| Glass, lights, bumpers, trim, mirrors | 5–8k |
| Wheels (4 × tyre + rim + brake disc) | 4 × 2–3k |
| Interior (seats, dash, wheel; visible through glass) | 5–8k |
| Detachable panels (doors, hood, bumpers) | inside the body budget |
| **Whole car, LOD0** | **40–60k** |

Godot generates mesh LODs automatically on import, so cars further away drop to a few thousand triangles.

For comparison (approximate): late-90s racers used ~1–2k triangles per car, mid-2000s destruction racers ~10–20k, current AAA hero cars 100k+. Our first test car (9k) is at mid-2000s level.

## Quality presets (target: 60 FPS at 1080p on this laptop)

| Preset | Renderer | 3D scale at 1080p | Car LOD bias | Shadows | Other |
|---|---|---|---|---|---|
| 1 Very low | Compatibility | 0.67 (720p) | low (~10k close) | off | no glow, no MSAA |
| 2 Low | Mobile | 0.67 | low | 2 splits, 45 m | FXAA |
| 3 Medium | Mobile | 0.83 (900p) | medium | 2 splits, 80 m | glow, FXAA |
| **4 High** | **Mobile** | **1.0 (1080p)** | **full (40–60k close)** | **4 splits, 130 m** | **glow, MSAA 2×** |
| 5 Ultra | Forward+ | 1.0 | full | 4 splits, 200 m, soft | SSAO, SSR, MSAA 4×; for stronger PCs |

"4 out of 5" (High) is the preset measured above at about 120 FPS, so it has the 2× headroom.

Iteration 2 changed the shadow distances to Low 45 m, Medium 80 m, High 130 m and Ultra 200 m, and added one update-once reflection probe on High and Ultra only. Measured with the full iteration-2 scenery, effects and cars (vsync off, 1080p, High): 115–141 FPS average and 95–120 FPS 1%-low in races, about 165–180 FPS in the derby.

## How to repeat

The benchmark project is kept at `E:\gamedev\tools\car_bench` (not in the repo): `main.gd` builds the scene and takes user arguments (`glb=`, `count=`, `scale=`, `shadows=`). Run it with:
`Godot_v4.7.2-stable_win64_console.exe --path <bench> --fullscreen --rendering-method mobile -- glb=res://bench_s3.glb count=8 scale=1.5`
Move it into the repo under `tools/bench/` once the game project exists.
