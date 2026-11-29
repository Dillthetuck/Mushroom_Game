# 02. Architecture & Code Map

## Project Directory Layout
* `project.godot`: Godot 4.7 config (`640x360` viewport, `GL Compatibility`, `Nearest` filter, pixel snapping, `GameState` autoload, `run/main_scene="res://scenes/world/world.tscn"`).
* `data/`
  * `mushrooms.json`: Species definitions, harvest difficulty (`knife_speed`, `green_zone_ratio`), `outcome`, `goat_reaction`, `self_test`.
  * `quests.json`: `cook_morel_quest`, `doctor_hedgehog_quest`, and `goat` dialogue lines.
  * `world_tileset.tres`: `TileSet` (`uid://1bsymdtg11ag`) with 6 atlas sources, `Physics Layer 0` collisions, multi-tile stamps, and `y_sort_origin` pivots. *(Note: `data/world.tscn` is an older leftover file; the active main scene is `scenes/world/world.tscn`.)*
* `scripts/`
  * `game_state.gd`: Global Autoload (`GameState`). Loads JSON data, manages 5-slot `inventory`, preserves harvest quality without timed decay, tracks `journal`, `talked_npcs`, `completed_quests`, `dead_npcs`, `ui_locked`, handles `F`/`F11` fullscreen toggle, and evaluates NPC deliveries & goat feeding.
  * `player.gd`: `CharacterBody2D` movement (`WASD`/Arrows), 4-dir animation (`player.png` 4x4), `"interactable"` group + `Area2D` detection within `28px`, `[E]`/`[I]`/`[J]`/`1`–`5` hotkeys.
  * `mushroom_3d_factory.gd`: `class_name Mushroom3DFactory`. Procedurally builds flat-shaded vertex-colored `ArrayMesh` models via `SurfaceTool` for all 6 mushroom species (plus toggleable `SoilBase`).
  * `inspector_3d.gd`: Full-screen 3D stage (`SubViewport` with `own_world_3d = true`, mouse-drag / keyboard 360° orbit, scroll zoom), vertical Stalk-Cut mini-game (`Mode.CUT`), 3D Specimen Inspector (`Mode.INSPECT`), and Right-Side Field Journal (`Mode.JOURNAL`).
  * `hud.gd`: `CanvasLayer` UI hosting the bottom 5-slot Satchel HUD, `[J] Journal` button, status toast label, Stardew-style parchment Dialogue Box (`portraits.png`), and `Inspector3D` instance.
  * `goat.gd`: Barnaby (`StaticBody2D`). Idle chew animation, `interact()` opens goat dialogue, `trigger_vomit()` shakes sprite, switches to green gagging frame (`frame 2`), fires `CPUParticles2D` (`VomitParticles`), and fades `Puddle` in/out.
  * `town_npc.gd`: Shared script for `CookNPC` (`npc_id = "cook"`) and `DoctorNPC` (`npc_id = "doctor"`). Switches to collapsed frame (`frame = 1`) on death.
  * `mushroom_spot.gd`: `@tool` `Area2D` script mapping `mushroom_kind` (`0..5`) to `mushrooms_sheet.png` frames and triggering `GameState.request_cut()`.
* `scenes/`
  * `world/world.tscn`: `34x34` tile (`544x544` px) starter map: walled medieval town plaza (Cook's Guildhall west, Well center, Doctor's Guildhall east, open south gate), Barnaby tethered outside the gate, dirt forest loop (`x=7..26, y=15..28`) surrounding a `14x8` glade with rotting logs, stump, mossy boulder, ferns, and 12 `MushroomSpot` nodes (`2` of each species), framed by oak trees and `WorldBounds`.
  * `world/mushroom_spot.tscn`, `actors/player.tscn`, `actors/goat.tscn`, `ui/hud.tscn`, `ui/inspector_3d.tscn`.
* `assets/`
  * `tilesets/19.07a - Gentle Forest 3.0a ($0 palettes)/`: Native `16x16` sheets (`gentle sheets/`, `gentle animations/`, `tree wall/`). Ignore `48x48 resize/`.
  * `tilesets/town_and_props_v01.png`: Custom `256x256` sheet generated in `v01` palette (cobblestone, city walls, open gate, Cook's & Doctor's Guildhalls, goat hitching post, fences, well, cauldron, herb rack, notice board, transparent-bg rotting logs).
  * `sprites/characters/`: `player.png` (`64x96`), `cook_npc.png` (`32x24`), `doctor_npc.png` (`32x24`), `goat.png` (`72x16`).
  * `sprites/mushrooms/`: `mushrooms_sheet.png` (`96x16`), `mushrooms_detail_sheet.png` (`384x64`).
  * `sprites/ui/portraits.png`: `96x32` (Cook, Doctor, Goat `32x32` portraits).
* `tools/` (Python 3 stdlib scripts, zero external pip packages required):
  * Old art-generation utilities for assets no longer used by the active game were removed.
  * `build_tileset.py`: Regenerates `data/world_tileset.tres` (preserving `uid://1bsymdtg11ag`).
  * `build_starter_world.py`: Regenerates `scenes/world/world.tscn` (packs `TileMapLayer` binary `PackedByteArray` cells). **Warning:** If the user edits `world.tscn` manually inside Godot, do NOT blindly re-run `build_starter_world.py` or it will overwrite manual map edits!

## Key Technical Patterns & Godot 4 Gotchas Solved
1. **Strict GDScript 4 Typing:** Avoid `:=` on values derived from untyped array elements (`for x in [...]`) and avoid passing untyped `[...]` literals to `Array[T]` typed parameters (these caused parse errors in `mushroom_3d_factory.gd` and `hud.gd` before being fixed).
2. **`TileMapLayer` vs `TileMap`:** Godot 4.3+ deprecates `TileMap` in favor of individual `TileMapLayer` nodes (`GroundLayer`, `GroundDetail`, `PropsLayer`, `CanopyLayer`).
3. **Y-Sorting:** `PropsLayer` and `Entities` sit inside `YSortGroup` (`y_sort_enabled = true`). Character art is pivoted from its transparent atlas padding so rounded collision shapes align to the visible feet..
4. **3D Inside 2D:** `Inspector3D` uses a `SubViewport` with `own_world_3d = true` and a code-created `WorldEnvironment` so 3D lighting stays isolated from the 2D overworld.
5. **Godot CLI:** The installed executable is `/Applications/Godot.app/Contents/MacOS/Godot`; use it for headless validation even when `godot` is absent from `PATH`.
