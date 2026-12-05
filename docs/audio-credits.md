# Audio credits

## Music

Original instrumentals generated in Suno (v6 model) on 2026-12-05 for this game, on the owner's Suno Pro account. Each prompt produced two takes.

| Context | Title | Style prompt (short) | Suno song ids |
|---|---|---|---|
| Menu | Garage Lights | laid-back electronic lounge, jazz-funk electric piano, slap bass | `abcf6830-260a-4362-aef7-24a96703f788`, `3081f071-c477-4fbd-b0a6-1c5647bf2a4a` |
| Race | Pass at Dusk | big beat electronic rock, breakbeat drums, overdriven guitar | `5b568045-2351-4167-afcb-76db3d826f85`, `7abafbfb-a920-4fb1-ae8c-9081d4aa8f10` |
| Derby | Twisted Metal Yard | aggressive industrial rock, metallic percussion | `81f9b68e-8a26-4d03-b458-481c7f4317de`, `ddba35cc-3737-488f-81c8-154e72cef011` |

**Status:** the songs are in the Suno library but not yet in the game. Downloading uses one Suno download credit per song, so it waits for the owner's approval.

**To add them:** save each mp3 into `game/audio/music/` named `<context>_<title>.mp3`, for example `race_pass_at_dusk_a.mp3`. The game plays every file whose name starts with the context (`menu_`, `race_`, `derby_`), looping through them.

## Sound effects

- Engine sound: `game/addons/gevp/sounds/4000.wav` from Godot Easy Vehicle Physics (MIT).
