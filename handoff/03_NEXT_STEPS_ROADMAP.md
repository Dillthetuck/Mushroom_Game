# 03. Next Steps Roadmap

The vertical slice is playable end-to-end (walk, forage, 3D stalk cut, 3D 360° inspect, attribute journal, nibble self-test, Barnaby projectile-vomit test, Cook/Doctor quest turn-in, and NPC death). Follow this order to lock down the game and scale it cleanly without wasting art time.

## Latest planning context
The team's accepted preferences and the pending-review daily-loop premise are recorded in `01_GAME_DESIGN_AND_VISION.md` under **Daily Loop Direction**. The feature sequence below is an earlier implementation proposal, not approval to build every item. Reconcile it with the reviewed premise before choosing the next feature; NPC-death/run-ending rules remain open.

## Immediate Next Steps (Recommended Order)

### Step A: Polish the Vertical Slice Loop & UX (High Impact, Small Scope)
1. **Active Quest Tracker in the Journal / HUD:**
   * Add a small "Guild Orders" panel or tab in `inspector_3d.tscn` / `hud.tscn` showing active requests from Chef Bram and Apothecary Mirel so the player can reference clues while foraging.
2. **Audio Feedback (SFX & Ambience):**
   * Add `AudioStreamPlayer` nodes for footsteps (cobble vs. grass), knife *snip* (clean cut), dull *thud* (missed cut), journal page flip, dialogue blip, Barnaby's bleat + vomit splat, and light forest ambience.
3. **Stardew-Style UI Styling Everywhere:**
   * Apply warm parchment-and-wood `StyleBoxFlat` (or nine-patch pixel borders) to `SatchelPanel`, `JournalButton`, `CutBox`, and Journal attribute buttons instead of Godot's default dark-grey theme.
4. **World Atmosphere (`CanopyLayer` & Animations):**
   * Paint walk-under tree tops onto `CanopyLayer` (already wired at `z_index = 2`), add a small brook/pond using `gentle animations/gentle water sparkles A v01.png`, and add floating `!` / `?` quest indicators above CookNPC and DoctorNPC.

### Step B: Lock Down Core Systems Before Content Scaling
5. **Day Cycle & Substrate-Based Mushroom Spawner:**
   * Replace hardcoded `MushroomSpot1..12` positions with spawn markers/zones tied to substrate types (rotting logs, mossy boulders, stumps, sunlit grass) that regrow each new day (add a simple Sleep/End-Day bed or guild bell).
6. **Economy, Upgrades & Run Endings:**
   * Reward gold for completed guild quests, add a simple guild shop/bench (e.g., Larger Satchel, Magnifying Lens, or Biome Gate gear), and add a clean Title Screen, Pause Menu (`ESC`), and End-of-Run / Game Over summary when a guildmaster dies.
7. **Save / Load:**
   * Serialize `GameState` (`inventory`, `journal`, `completed_quests`, `dead_npcs`, gold, day) to `user://save.json`.

### Step C: Expand Content & Advanced Mycology Mechanics
8. **Cross-Section Slicing & Advanced Tests:**
   * Add a second knife action (slice open in 3D) to reveal interior traits like True Morel's hollow core vs. False Morel's cottony chambers.
   * Add late-game testing tools: **Spore Print Card**, **Smell / Bruising Drops**, and **Glow Test** for dark biomes.
9. **New Biomes & Villagers:**
   * Expand outward from the central town using `Gentle Forest` `v02` ("jungle of illusion" swamp/highland) and `v03` ("moonlight forest" twilight/magic grove).
   * Add the Witch, Psychedelic Guy, Monster Hunter, and Hippie with biome-specific mushrooms (glowing, parasitic, psychoactive, combat fungi).
10. **Upgrade 3D Models & 2D Sprites:**
    * Once mechanics are frozen, refine or replace procedural `Mushroom3DFactory` meshes with sculpted `.glb` models from Blockbench or Blender (stored in `assets/models/mushrooms/`), and polish 2D character walk cycles in LibreSprite.

## Handoff repair checkpoint
- Restored the missing NPC dialogue request method, with UI-lock and actor checks.
- Nibbling now uses up the selected specimen, retains its journal result, and opens that journal page afterward. No separate health system was added.
- Guild introductions/reminders use everyday appearance and habitat clues; species identification remains the player's task. Toxic goat data now describes vomiting and recovery.
- `tests/gameplay_smoke.gd` passes in installed Godot 4.7.2 using `--headless --path . --script tests/gameplay_smoke.gd`. Checks cover all three dialogue routes, testing costs/results, invalid samples, delivery outcomes, and goat reuse. These are automated scene/state checks, not visual or hands-on playtesting.
- The headless environment reported macOS certificate and restricted log/editor-settings write warnings; no gameplay-script errors were reported during these checks.

## Revised scope: exploration and identification
Timed quality decay and mushroom cultivation have been removed. Harvest quality remains fixed after cutting. Do not add farming, preservation equipment, or freshness upgrades. Wild mushroom replenishment remains a possible exploration system, not player-managed cultivation.
