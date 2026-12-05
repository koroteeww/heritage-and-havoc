# Heritage & Havoc

An original indie racing game, built with AI assistance (Claude Code), in **Godot 4**.

> Working title. Early pre-production: there is no playable build yet.

## The idea

- **Heritage career:** an era-progression career that starts with classic 1950s–60s sports cars and moves decade by decade to modern electric performance cars. You buy, tune, race and restore cars, and older cars lose value as they wear.
- **Havoc modes:** destruction racing with deformable cars, plus crash challenges that score how far, how high and how hard you crash.
- **New-wave EVs:** modern electric performance sedans and hypercars sit beside the classics.
- **Mood:** late-90s simulation-arcade racing. Scenic, sunlit European roads, calm menus and a gallery of your cars.

### About car brands

All cars, brands and tracks in this game are **fictional**. Real car makes, model names, logos and body designs are trademarks and protected designs that need a licence from their owners, so they are not used here. The cars are original designs inspired by different eras of car design.

## Tech choices

| Area | Choice | Why |
|---|---|---|
| Engine | Godot 4 (latest stable) | Light enough for the dev laptop (i5-8250U, GeForce MX130 2 GB). Scenes and scripts are plain text, so an AI agent can read and edit them directly. MIT licence with no royalties. |
| Physics | Jolt (built into Godot 4.4+) | Faster, more stable rigid-body physics for vehicles and crashes. |
| Renderer | Mobile or Compatibility, to be tested | Targets low-end GPUs first. |
| Language | GDScript first | Fast iteration without long C# rebuilds. |

Why not Unity: [Unity-MCP](https://github.com/IvanMurzak/Unity-MCP) is a very capable AI bridge, and Unity's vehicle ecosystem is more mature. But the Unity Editor, its import cache and C# domain reloads are heavy on this laptop, which has a 2 GB GPU, little free SSD space and an HDD for everything else.

## Licence

- **Code** (`*.gd`, `*.gdshader`, `*.tscn` logic, tools, scripts): [MIT](LICENSE).
- **Art, 3D models, textures, audio, music and writing:** all rights reserved. See [ASSETS-LICENSE.md](ASSETS-LICENSE.md).
