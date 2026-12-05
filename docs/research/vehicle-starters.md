# Godot vehicle and racing starters: survey (2026-12-05)

Engine target: Godot 4.7.2, Jolt physics, GDScript. Star counts and dates come from the GitHub API on 2026-12-05. "Last commit" is the date of the latest real commit, not the repo's `pushed_at`.

| Repo | Stars | Last commit | Licence | Godot | What it is | Fit |
|---|---|---|---|---|---|---|
| [DAShoe1/Godot-Easy-Vehicle-Physics](https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics) | 413 | 2025-08-17 | MIT | 4.2+ (project 4.3) | Raycast rigid-body car in one script (`vehicle.gd`). Has assists (TC, ABS, stability, countersteer), auto and manual gearbox, diffs, and suspension calculated from weight. Presets: arcade, simcade, drift, monster truck. Works with Godot Physics and Jolt. | **Best core for driving.** Its "simcade" handling matches the late-90s feel, and it's small enough to own and change. |
| [Dente222/MAdvanced-Vehicle-Controller](https://github.com/Dente222/MAdvanced-Vehicle-Controller) | 101 | 2026-07-06 | MIT | 4.5 | VehicleBody3D-based. AI racers via NavigationAgent3D, traffic manager, minimap, lights, sounds, showroom, colour changes. | **Reference for AI opponents, showroom and race UI**, not for physics. |
| [KenneyNL/Starter-Kit-Racing](https://github.com/KenneyNL/Starter-Kit-Racing) | 468 | 2026-08-21 | MIT code, CC0 assets | 4.6, Jolt | Arcade template: ball-style car, GridMap track tiles, smoke effects, sounds. | Too arcade for the career mode. Its **CC0 models and sounds are useful placeholders**, and the GridMap tracks are good for quick crash arenas. |
| [kakoiihito/Shift](https://github.com/kakoiihito/Shift) | 34 | 2026-12-05 (active) | MIT | **4.7**, Jolt, Compatibility | Serious simulator: brush tyre model, torque curves, clutch, LSD types, physics rate up to 1000 Hz. | Young project, sim-heavy. Built for our exact Godot version. **Watch it**, and borrow its engine and gearbox code if needed. |
| [Dechode/Godot-Advanced-Vehicle](https://github.com/Dechode/Godot-Advanced-Vehicle) | 201 | 2023-11-27 | MIT | 4.1 | Pacejka and brush tyres, tyre wear, fuel use, diffs, clutch. Needs 120–240 Hz physics. | Abandoned and too heavy at 240 Hz for this CPU. Use it as a reference for tyre and wear maths only. |
| [jreo03/g-rcp2 (VitaVehicle)](https://github.com/jreo03/g-rcp2) | 273 | 2022-11-24 | MIT | Godot 4 beta era | Realistic raycast simulator. | Stale, odd unit scale, "not novice-friendly". Skip. |
| [godotengine/godot-demo-projects](https://github.com/godotengine/godot-demo-projects) `3d/truck_town` | 9.9k (whole repo) | active | MIT | current | Official VehicleBody3D demo. | Baseline only. |
| [Go3DGoGodot/Godot_Car_Damage_System](https://github.com/Go3DGoGodot/Godot_Car_Damage_System) | 21 | 2021-08-04 | MIT | Godot 3 | Detachable doors and parts as rigid bodies. | Idea only. It's Godot 3 code. |

## Gaps: nothing mature exists for these

- **Crash damage and deformation (the destruction-racing core).** There's no maintained Godot 4 library. We build our own:
  1. vertex deformation of the body mesh at impact points (dent radius and depth from impulse), on a low-poly mesh;
  2. detachable parts (doors, bumpers, hood, wheels) that become RigidBody3D at a damage threshold;
  3. a damage model that reduces engine power, steering and suspension.
- **Driver ejection and crash-challenge scoring.** Custom: a ragdoll (Skeleton3D physical bones) plus distance, height and bounce scoring.
- **Career mode, era progression, garage and economy.** Custom game code. No starter covers it.

## Recommendation

1. Start the project in this repo. Vendor `vehicle.gd` from **Godot-Easy-Vehicle-Physics** (MIT, keep its notice in `THIRD_PARTY.md`) as the car core.
2. Use **Kenney Starter-Kit-Racing** CC0 cars and track tiles as placeholder art for the first test track.
3. Read **MAdvanced-Vehicle-Controller** when building AI opponents and the showroom.
4. Write deformation and detachable parts ourselves, starting with a prototype crash arena.
5. Keep physics at 60–120 Hz with Jolt, because the i5-8250U CPU is the limit, not RAM.
