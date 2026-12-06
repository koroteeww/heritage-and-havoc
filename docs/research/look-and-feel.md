# Look and feel targets (from a reference gameplay video)

Source: a ~24.5 min (1475 s) 720p60 gameplay capture of an early-2000s sports-car racing game, called "the reference video" below. 59 frames were sampled (one every 25 s, so the cap of 60 frames covers the whole video), plus a 4 s-interval dense sample and a scene-change pass over 230–590 s (a coastal race). Content seen: intro cinematic, garage/car-select menu, loading screens, races in four environments (sunset coast with cliffs, tunnels and a village; alpine pass at dusk; autumn forest; farmland at sunset), replays and results tables. No night races, no rain and no big crashes were in the samples.

These are targets for mood and quality, not things to copy. We do not copy track layouts, liveries, logos, UI layouts, music or any asset. Numbers are estimates from 960 px frames; treat them as starting values to tune in-engine.

## Camera

- Default view: chase camera behind and above the car. The car takes about **20–25 % of screen width** and its bottom edge sits at about **90–93 % of screen height** (car nearly touching the bottom of the frame).
- Horizon at about **45–50 % of screen height** on flat road, so the road fills the lower half.
- Estimated camera rig: **height ~1.6–1.9 m** above the road, **distance ~5–6 m** behind the car's centre, looking slightly down (**pitch ~5–8°**) at a point ~10–15 m ahead of the car.
- FOV estimate: **vertical ~55–60°** (about 85–90° horizontal at 16:9). Wide enough that roadside walls 3 m away fill the screen edges.
- Camera lag: in corners the car swings **10–20° of yaw** off the camera axis and slides up to ~15 % of screen width sideways before the camera catches up (soft spring, roughly 0.3–0.5 s to settle). The camera does not roll with the car.
- Speed effects: no visible FOV zoom or screen shake in the samples; speed reads mostly from the scenery (see "Sense of speed"). Roadside textures look slightly streaked at high speed.
- Replays use low trackside and tight chase angles (camera ~0.5–1 m high, close to the car), which make the cars look bigger and faster.

## Roads

- Public two-lane roads, **2 lanes, ~7–8 m total**, with no kerbs or run-off areas.
- Markings: **dashed white centre line** (dash ~3 m, gap ~6–9 m) and **solid white edge lines** about 0.5 m in from the asphalt edge. Some sections have double or solid centre lines at blind corners.
- Verges: **1–4 m of gravel, dirt or grass** between asphalt and roadside wall/barrier. Fallen leaves cover the road edges in the forest.
- Barriers by environment: steel **guardrail** on the sea/drop side of coastal and alpine roads; **low stone parapets** on cliff hairpins; **wooden post-and-rail fences** and **dry-stone walls** in farmland and alpine meadows; **white stone bollards** every ~10–15 m on mountain bends.
- Signs: triangular **curve-warning signs** before most bends, chevron markers on hairpins.
- Surface: asphalt texture with visible high-frequency grain and darker patches; no visible normal-mapped bumps. The texture tiles every few metres but grain hides the repetition.
- Tunnels: arched stone or rock tunnels, **~100–300 m long**, with small yellow lamps every ~15–20 m on the ceiling; the tunnel exit reads as a bright arch.

## Roadside density

- Forest and alpine: near-continuous treeline **5–15 m from the road edge**; ~20–40 trees per 100 m of road per side when counted as visible cards/meshes, plus scattered bushes in front. Trees read as a wall, not as single objects.
- Coast: one side is a **rock wall 2–5 m from the road**, the other side is open (barrier, then sea). Cliff overhangs and arches cross over the road every few hundred metres.
- Villages: rows of **2–3 storey houses right at the road edge (0–3 m)**, 30–80 m long per village, about one village per lap.
- Farmland: open fields, **one barn or farm building every ~200–400 m**, 10–40 m from the road; stone walls and fences run continuously along the road; hay bales and silos as landmarks.
- Small props (signs, posts, bollards, fence posts) appear **every ~10–30 m**; these do the most for speed reading.
- Opponent and traffic cars are frequent: 1–3 other cars are usually in view.

## Terrain and skyline

- Each environment has one clear skyline feature: **snow-capped mountain range** filling ~30–40 % of screen width (alpine), **sea horizon with a distant lighthouse, rock islands and a ship** (coast), **rolling hills** (farmland), **tall canopy closing over the road** (forest).
- Terrain close to the road is steep: cliffs and banks rising **10–30 m** directly at the roadside, so the view is framed on one or both sides most of the time.
- Distance fog/haze is always on and **tinted to the sky colour**; it starts around **150–250 m** and fully hides geometry by ~600–1000 m. Mountains and hills behind the fog are flat silhouettes or billboards.
- Sky is a simple **vertical gradient** (no visible moving clouds in race views), with a sun disc and glow on sunset tracks.

## Lighting and colour grading

- Time of day: almost every race is at **golden hour or dusk**. Sun elevation about **0–10°**, often visible on screen near the horizon, giving long shadows.
- Per-environment colour cast is strong and consistent across the whole level:
  - coast: **pink/magenta sky**, warm orange-lit rock, purple-grey shadows;
  - alpine: **lavender-blue dusk**, cool blue asphalt, pale snow;
  - farmland: **orange/amber haze**, brown grass;
  - forest: warm brown and orange autumn leaves under a pale sky.
- Saturation: **moderate** in the scene (around 50–70 % of a fully saturated look), with the player car and sky the most saturated things on screen.
- Contrast: **low to moderate**; shadows are lifted (rarely pure black outside tunnels), highlights rarely clip except the sun.
- Bloom: a small soft glow around the sun and headlights; a faint lens-flare ghost when looking into the sun. No heavy bloom on surfaces.
- Shadows: one soft **blob/drop shadow under each car**, darker than the scene; scenery shadows are mostly baked into textures.
- Headlights and tail lights are bright sprites; brake lights glow red when braking.

## Crash look

- In the samples, contacts are car-to-car rubs and side-swipes at speed; cars push each other and spin slightly but **no debris, sparks or smoke were visible in gameplay frames**. (Sparks appear only in the intro cinematic.)
- Visible body deformation was **not observed**; damage is shown mainly as **HUD condition bars** (several systems such as steering and body).
- Camera keeps following the car through contacts; no slow motion or special crash camera was seen.
- For our game this means the reference sets a low bar for crash visuals; our "havoc" angle should exceed it with cheap tricks (see below) rather than match it.

## HUD and menus (general description only; we design our own layout)

- In race the HUD is **small and kept to the corners**, leaving ~90 % of the screen clear:
  - one corner: small car-condition bars;
  - another corner: race clock, lap times and a position list;
  - a bottom corner: **two small analog dials** (speed and engine revs), each about 6–7 % of screen width, plus gear;
  - another bottom corner: a tiny progress/position indicator.
- Text is tiny and low-contrast; the dials are the only element you read at a glance.
- Menus: a **3D garage scene with the selected car lit in the centre**, option controls around it, and back/forward controls at the bottom edge. Car change is instant with the car rendered at full quality.
- Loading screens use a large car render with a progress bar.
- Results: a centred table popup over a frozen race view; replays have a playback toolbar at the bottom.

## Sense of speed tricks

1. **Low, close chase camera** with the car near the bottom edge, so the road moves fast in the lower half of the screen.
2. **Dense near objects**: centre-line dashes, fence posts, bollards and signs every 10–30 m pass the camera several times per second.
3. **Narrow roads framed by walls**: cliffs, tree walls and houses 0–5 m from the road give strong side-motion flow.
4. **Tunnels**: lamps flash past and the bright exit arch pulls the eye forward.
5. **Winding layout**: short straights and constant bends mean the camera swing keeps the view moving.
6. **Nearby opponents**: 1–3 cars in view give a relative-speed reference.
7. Grainy asphalt texture that visibly streams under the car.

## Five things that make it feel good and are realistic for a low-end Godot Mobile renderer game

1. **One strong colour grade per track**: low sun, a two-colour sky gradient and fog tinted to match (WorldEnvironment fog + simple sky shader + a colour-correction LUT or adjustment). Costs almost nothing and gives the whole "golden hour" mood.
2. **Fixed, tuned chase camera** (height ~1.7 m, distance ~5.5 m, vertical FOV ~58°, soft yaw lag, optional +5–8° FOV at top speed). Pure script work.
3. **Cheap roadside rhythm**: instanced posts, bollards, signs and fence segments every 10–30 m via MultiMeshInstance3D, plus a few card trees in a continuous treeline. Low draw calls, big speed payoff.
4. **Blob shadows and baked lighting**: a decal or quad shadow under each car and lighting baked into vertex colours or textures instead of real-time shadows from scenery.
5. **Light-sprite polish**: additive sprites for headlights, brake lights, sun glow and tunnel lamps, plus a simple spark/smoke particle burst on hard contacts to go beyond the reference's crash look.

## Three things to avoid because they are expensive

1. **Real-time shadows from many trees and buildings** (dynamic directional shadow maps over long draw distances). Use baked/blob shadows.
2. **Full-screen post effects stacked together** (per-pixel motion blur, screen-space reflections, SSAO, heavy multi-pass bloom). On mobile hardware each one costs a lot of fill rate; prefer a LUT and light sprites.
3. **Dense 3D foliage with alpha-tested overdraw** (many overlapping leaf cards close to the camera) and high-poly car deformation. Use few large tree cards with fog hiding the distance, and swap to a pre-made damaged mesh or decals instead of real-time mesh deformation.

## Representative frames (local only, not committed)

Scratch folder: `C:/Users/1B68~1/AppData/Local/Temp/claude/s/277898114291/scratchpad/ce-plan-research/it2/frames/` (may be cleared by the OS; the images are not part of the repo).

- `f_008.jpg`: garage/car-select menu (3D car centre, controls around it)
- `f_012.jpg`: coastal road at sunset, guardrail, cliff, low sun, chase camera and corner HUD
- `f_013.jpg`: stone tunnel with ceiling lamps
- `f_020.jpg`: replay view of two cars in contact on a coastal bend
- `f_032.jpg`: alpine pass at dusk, snow mountains, bollards and fence
- `f_046.jpg`: farmland at sunset, barn, stone wall and orange haze
