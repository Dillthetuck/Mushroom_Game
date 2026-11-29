# Mushroom Game: Agent Handoff Pack

Point your ChatGPT agent to this `handoff/` folder before asking it to build new features or polish the game.

## Suggested Prompt to Paste Into ChatGPT
> Read all files in `handoff/` (`README.md`, `01_GAME_DESIGN_AND_VISION.md`, `02_ARCHITECTURE_AND_CODE_MAP.md`, and `03_NEXT_STEPS_ROADMAP.md`) along with `project.godot`, `data/mushrooms.json`, and `data/quests.json` so you have full context on our Godot 4 mushroom-foraging game. Summarize where the project stands and let's start on the next step I pick.

## Files in This Folder
1. `handoff/01_GAME_DESIGN_AND_VISION.md`: Core game pitch, user's design preferences, vertical slice rules, the 6-species mushroom/lookalike matrix, and the latest team decisions plus the review draft of 'Every Day in This Game'.
2. `handoff/02_ARCHITECTURE_AND_CODE_MAP.md`: Complete map of every scene, script, data file, asset sheet, and Python generator currently implemented, plus Godot 4 conventions and pitfalls to avoid.
3. `handoff/03_NEXT_STEPS_ROADMAP.md`: Prioritized next-step roadmap from playable prototype to locked-down production and polish.

## Quick Technical Snapshot
* **Engine:** Godot `4.7` (Standard GDScript build, `GL Compatibility` renderer, `project.godot`).
* **Main Scene:** `res://scenes/world/world.tscn`
* **Viewport & Scaling:** `640x360` virtual viewport (`window/stretch/mode="viewport"`, `scale_mode="fractional"`, `window/size/mode=3` fullscreen, `Nearest` texture filter, pixel snapping enabled). The player's `Camera2D` uses `zoom = Vector2(2, 2)` so the 2D pixel world renders at an effective `320x180` view while 3D models, dialogue boxes, and the Field Journal get crisp `640x360` space.
* **Art Pipeline (\$0 budget):**
  * 2D Tilesets: `Gentle Forest 3.0a` (`v01` Rabite Forest active, `v02` and `v03` included for future biomes) + custom palette-matched `assets/tilesets/town_and_props_v01.png` generated via Python.
  * 2D Characters & Mushrooms: Generated via stdlib Python scripts in `tools/`.
  * 3D Mushrooms: Procedural low-poly flat-shaded `SurfaceTool` meshes in `scripts/mushroom_3d_factory.gd` (designed to be swapped cleanly with Blockbench/Blender `.glb` files later).
* **Git Remote:** `https://github.com/Dillthetuck/Mushroom_Game.git` (branch `main`). The gameplay baseline and handoff fixes are saved in local Git history; this does not imply they have been pushed to GitHub.

## Current Playable Controls
* **Move:** `WASD` or Arrow keys
* **Interact (Pluck Mushroom / Talk to Cook, Doctor, or Barnaby the Goat):** `E`
* **Stalk-Cut Mini-Game:** `Space`, `E`, `Enter`, or click `CUT` (`Esc` to leave)
* **3D Rotate & Zoom (Cut / Inspect / Journal):** Click-and-drag mouse (or `WASD`/Arrows) to rotate 360°, Scroll Wheel to zoom, `Reset View` button to reset
* **Satchel Slots:** Keys `1`–`5` or click a slot
* **Inspect Selected Mushroom (3D + Journal):** `I` (or click a satchel slot)
* **Open Field Journal:** `J` (or click `Journal [J]` button)
* **Toggle Fullscreen / Windowed:** `F` or `F11` (in Godot Editor, uncheck `Embed Game on Next Play` in the `Game` tab menu for true fullscreen)
* **Stop Running Game in Godot:** `Cmd+.` or top-right Stop (`■`) button
