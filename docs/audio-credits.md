# Audio credits

## Music

Original instrumentals generated in Suno (v6 model) on 2026-12-05 for this game, on the owner's Suno Pro account. Each prompt produced two takes.

| Context | Title | Style prompt (short) | Suno song ids |
|---|---|---|---|
| Menu | Garage Lights | laid-back electronic lounge, jazz-funk electric piano, slap bass | `abcf6830-260a-4362-aef7-24a96703f788`, `3081f071-c477-4fbd-b0a6-1c5647bf2a4a` |
| Race | Pass at Dusk | big beat electronic rock, breakbeat drums, overdriven guitar | `5b568045-2351-4167-afcb-76db3d826f85`, `7abafbfb-a920-4fb1-ae8c-9081d4aa8f10` |
| Derby | Twisted Metal Yard | aggressive industrial rock, metallic percussion | `81f9b68e-8a26-4d03-b458-481c7f4317de`, `ddba35cc-3737-488f-81c8-154e72cef011` |

**Status:** all six takes were downloaded on 2026-12-06 with the owner's approval (6 download credits) and are in `game/audio/music/` as `<context>_<title>_<a|b>.mp3`. Each is 2.5–3 minutes long.

**To add more:** save an mp3 into `game/audio/music/` named `<context>_<title>.mp3`. The game plays every file whose name starts with the context (`menu_`, `race_`, `derby_`), looping through them.

## Sound effects

- Engine sound: `game/addons/gevp/sounds/4000.wav` from Godot Easy Vehicle Physics (MIT).
- Crash sounds (tap, hit, heavy crunch, glass, scrape loop): synthesised in code at runtime from seeded noise and sine waves (`game/cars/shared/car_sounds.gd`). No sample files.
