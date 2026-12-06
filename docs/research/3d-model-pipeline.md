# Car models and textures: sources and tools (2026-12-05)

## 1. Reference photos

**Arkivism** ([arkivism.com](https://arkivism.com)) has 4.5M public-domain and CC0 images with rights checks. Its JSON search is at `arkivism.com/search?q=…`. Every result for the reference sports-car line (26 of 225) is a **black-and-white** Nationaal Archief negative from 1950–70. Those are good for era mood (Zandvoort races, police cars of the line, rallies) but give no paint colours.

**Wikimedia Commons, filtered to CC0 and public domain only:** 26 colour photos covering the line's 1950s spyder, several generations of its rear-engine coupe, a wide-body turbo, a transaxle coupe and a modern roadster, all at least 1200 px wide.

- Stored outside the repo: a machine-local folder under `E:\gamedev\reference\`, with `sources.json` (source page, licence, author) and `_contact_sheet.jpg`.
- Best inputs (whole car, 3/4 view, nothing blocking it): 04, 08, 09, 10, 12, 14, 20, 24, 26.

> A public-domain photo frees the **photo**, not the car's **design**. Car shapes, names and badges stay protected by trademark, trade dress and design rights. Use the photos as **reference for fictional cars**, and don't publish exact replicas.

## 2. Tools reviewed

| Tool | What it is | Makes 3D? | Runs on this laptop? | Cost | Verdict |
|---|---|---|---|---|---|
| [wrong-nebula/forma](https://github.com/wrong-nebula/forma) | Pure-Rust headless modelling engine for AI agents. A script language (`loft`, `subsurf`, booleans, bevel), CLI and MCP server. GLB/OBJ/STL export with PBR materials, CPU-only renderer. | **Yes, from code, not from photos.** The agent writes the shape and checks the render. | **Yes.** 1.7 MB, CPU-only, ~0.3 s per model. | Free. GPL-3.0 for the tool; our models aren't covered by it. | **Use it.** 9.3k stars but created 2026-12-02 (v0.4.5), so pin the version and expect changes. |
| [Ziva](https://ziva.sh) | AI agent inside the Godot editor (4.2+). | Yes: image or prompt to textured GLB, and simple Blender-made low-poly models. **Pro/Ultra only.** | Cloud generation. | Free $3 trial; Pro $50/month. | Maybe later, for showroom hero models. Image-to-3D gives one fused mesh: no separate wheels, doors or bumpers for physics and damage. |
| [Orca](https://www.aiorca.dev) | Open-source (MIT) coding agent inside Godot, supports 4.7.2. | **No.** Code and scenes only, plus an engine-sound tool ("Engine Lab"). | Yes (bring your own key or local LLM). | Plugin free. | Not for models. It does what Claude Code already does here. |

Not possible locally: open-source image-to-3D models (TRELLIS, Hunyuan3D-2, etc.) need roughly 8–24 GB of VRAM. The MX130 has 2 GB.

## 3. Forma trial

`E:\gamedev\tools\forma-trial\coupe60s.forma` is a generic 1960s rear-engine fastback built from 9 lofted cross-sections, subdivided, with wheel arches cut out. Result: 8 separate parts (body, glass, headlights, bumpers, 4 wheels), ~9k triangles, watertight, built in 0.3 s on the CPU.

- Good: correct real-world scale (4.1 × 1.6 × 1.1 m), separate parts ready for detachable damage, PBR paint and chrome, GLB that Godot imports directly.
- Needs work: windscreen and glass glitches, no panel lines or textures yet, a smooth "toy" look. Each car will take several passes of rendering and comparing with the reference photo.

## 4. Recommended pipeline

1. Pick 1–2 reference photos per fictional car (side and 3/4).
2. Claude writes the Forma script for the body, glass, lights, bumpers, doors, hood and wheels as **separate parts**. Render, compare with the photo, fix, repeat.
3. Export GLB, then import into Godot. Collision hulls come from the simple loft, not the subdivided mesh.
4. Textures: livery decals and numbers as PNGs made in code (no logos); dirt and damage as a shader mask.
5. Later, if needed: one cloud image-to-3D model per car for showroom close-ups only.
