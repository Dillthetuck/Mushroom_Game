# 01. Game Design & Vision

## High-Level Concept
A cozy-meets-tense 2D pixel-art RPG (in the style of *Stardew Valley*) combined with tactile deductive specimen inspection (in the style of *Strange Horticulture*).
* **Setting:** A walled medieval town at the center of the map, surrounded by distinct forest biomes discovered over time. Biome 1 is a sunlit forest/grassland clearing.
* **Core Fantasy:** Villagers give vague, non-expert mushroom requests. Mushrooms are **not** labeled by name when picked up. The player must forage by habitat, harvest carefully, inspect 3D physical traits, log observations in a Field Journal, and risk testing specimens before handing them over.

## Confirmed Design Decisions (From Conversation)
These rules reflect explicit preferences locked in by the creator:

1. **Vertical Slice Guilds:** Start with the **Cook's Guild** (`Chef Bram`) and the **Doctor's Guild** (`Apothecary Mirel`).
   * *Future villagers planned:* Witch (magic mushrooms), Psychedelic Guy (psychedelic mushrooms), Monster Hunter (fighting/combat mushrooms), Hippie, plus parasitic and glowing fungi.
2. **Small Ground Sprite vs. Large Detailed 3D Inspection:**
   * On the forest floor, mushrooms appear as tiny `16x16` sprites where lookalikes appear nearly identical.
   * Plucking or inspecting opens a **full-screen 3D low-poly view** on the left (rotatable 360° so you can tilt it up to check the underside, gills/spines, stem ring, and root base) paired with a **Field Journal on the right** tracking each mushroom's attributes.
   * Currently using code-generated low-poly 3D meshes (`Option C`), intended to be upgraded/polished (or replaced with Blockbench/Blender `.glb` models) later.
3. **Harvesting Mini-Game (Stalk Cut):**
   * Triggers on every mushroom (difficulty varies per species; future mushroom classes may get unique mini-games).
   * For the slice: a **knife oscillating up and down** next to the 3D mushroom stalk. Hit a key inside the green zone at the stalk to detach the mushroom cleanly (`Fresh`).
   * First miss lowers quality (`Bruised`); **2 failed attempts destroy the mushroom** (unforageable).
   * *Future addition:* Cutting the mushroom *open* (cross-section inspection, e.g., hollow vs. chambered interior) and late-game smell, spore print, or glow tests. Not implemented yet by request (first cut is only at the stalk).
4. **Stable Harvest Quality; No Farming:**
   * Timed quality degradation and mushroom cultivation are removed from the design. Held mushrooms do not wither or spoil. `Fresh` / `Bruised` reflects harvesting performance only and remains unchanged over time.
   * Progression centers on wild foraging, identification, NPC storylines, and mushroom knowledge. No cultivation beds, crop upkeep, or preservation upgrades are planned.
5. **Testing Routes (Barnaby the Goat & Self-Testing):**
   * **Barnaby the Goat** is tied to a hitching post just outside the south city gate.
   * **Important rule:** The goat must **never die**. Feeding Barnaby a safe mushroom makes him chew happily; feeding him a bad/toxic mushroom makes him **projectile vomit** green slime onto the dirt and recover so he remains usable.
   * Self-testing (`Nibble` in the Inspector) uses up the selected specimen and records a taste clue and safety in the Journal. The button states this cost. There is no separate player-health penalty.
   * *Future testing ideas liked by creator:* feeding prisoners or other animals.
6. **NPC Consequences & Dialogue Scope:**
   * Delivering a **lethal lookalike** to a guildmaster **actually kills that NPC** (they collapse onto the cobblestones and that guild goes silent).
   * Keep heavy world-ripple consequences and deep branching dialogues minimal for now; dialogue polish comes later.
7. **Other Future Mechanics Approved ("Yes" / "Maybe"):**
   * Weather/time-of-day shifts (rain blooms, dusk bioluminescence).
   * Biome gates tied to mushroom knowledge (e.g., puffball mask for spore bog, lantern fungi for dark caves).
   * Micro-habitats and substrates as real clues.
   * *Maybes for later:* Truffle pig/hound companion, weekly market stall with fines for mislabeling, shady rival forager.

---

## Vertical Slice Mushroom Matrix (6 Species)
Defined in `data/mushrooms.json` and `data/quests.json`:

| Index | ID | Name | Role / Quest | World Hint (`16x16`) | Key 3D Diagnostic Traits | Outcome |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `0` | `morel` | True Morel | **Cook's Quest Target** | Warm brown cap, cream stem | Honeycomb-pitted conical cap **fused cleanly to stem** | `edible` |
| `1` | `false_morel` | False Morel | Cook's Lookalike | Same warm brown palette | Brain-lobed cap hanging **detached like a skirt** with visible shadow gap underneath | `lethal` |
| `2` | `hedgehog` | Hedgehog Mushroom | **Doctor's Quest Target** | Tan/pale cap, white stem | Warm **tan cap with darker dots**, clean white stem (no ring/cup), **underside spines/teeth** | `medicinal` |
| `3` | `destroying_angel` | Destroying Angel | Doctor's Lookalike | Pale/white stalked cap | Smooth snow-white cap, radial white gills, **hanging skirt ring**, **swollen volva cup at root** | `lethal` |
| `4` | `honey_cap` | Honey Cluster | Bonus Safe Species | Twin amber caps | Dual amber caps on curved stems, pale ring, cream gills | `edible` |
| `5` | `funeral_bell` | Funeral Bell | Bonus Lookalike | Amber-brown single cap | Slender brown stem, **dark rusty spore ring**, rusty-brown gills | `lethal` |

## Daily Loop Direction — Team Feedback, November 26, 2026

This section records the latest accepted direction. The assembled daily-loop description below is a review draft, not yet an approved final premise or a statement of implemented features. It supersedes older broad design assumptions where they conflict; existing prototype behavior is documented separately.

### Recorded preferences
1. **Discovery branches:** Approved, explicitly tied to correct identification in the Field Journal. Collecting repeated specimens alone should not be treated as the approved unlock rule. Exact validation and unlock thresholds are undecided.
2. **Multiple properties and uses:** Approved. Every mushroom should have a worthwhile use; a poisonous culinary lookalike may be valuable to another guild or for a field ability. Uses can be discovered over time.
3. **Journal clues:** Approved. The branching journal should retain hints and clues dropped in NPC conversations and point toward related discoveries without revealing every answer.
4. **Intersecting guild stories:** Approved. A mushroom can matter to several guilds, connecting their storylines. Permanent allegiance lockouts are not established.
5. **Morning briefing:** Optional/uncommitted ("Not married to this"). Excluded from the required daily loop; waking does not require a briefing screen or task checklist.
6. **Changing familiar locations:** Approved as a way to reduce repetition. Weather, environmental events, and access changes are possible mechanisms; exact schedules remain undecided.
7. **Mushrooms as expedition tools:** Approved for supporting exploration. Specific abilities, costs, and activation rules remain to be designed.
8. **Money purchases:** Access, investigation equipment, and personal expression are retained as possible spending directions to revisit during map design. Specific purchases are not locked.
9. **Continuing value of early mushrooms:** Approved through standalone meals and important recipes. Meal effects and recipe requirements remain undecided.
10. **Day-end payoff:** Approved in the spirit of Stardew Valley: conclude a day with a sense of progress and a reason to return. Particular scenes and summary screens are not mandatory daily events.

### Every Day in This Game — Draft for Review

**Wake up with possibilities.** Begin at home and choose what matters today: pursue a guild storyline, follow a journal clue, search for a mushroom variation, or explore. Visit NPCs for requests and conversation when useful, or head straight into the field. There is no required morning briefing.

**Explore a world worth revisiting.** Follow habitats and clues through the surrounding landscape. Familiar places can offer different opportunities as conditions, events, and access change. Known mushrooms and mushroom-based field abilities help prepare for and explore new places.

**Harvest, inspect, and identify.** Gather specimens carefully and compare their physical traits with observations and NPC clues recorded in the Field Journal. Correct identification advances understanding of a mushroom family and contributes to opening related discovery branches. The exact confirmation method and unlock requirements still need design. The tree represents discoveries, not player cultivation or mushrooms evolving in the inventory.

**Decide what each discovery is for.** Mushrooms can have multiple properties and uses. A specimen unsuitable for a meal may be valuable to another guild or useful during exploration. Choose what to sell, deliver, use, or retain for meals and recipes. Familiar mushrooms remain worthwhile as knowledge and recipes expand.

**Return to town and turn discoveries into progress.** Sell mushrooms for money, complete requests, and develop relationships and intersecting guild stories. NPC conversations provide clues that become accessible in the journal. Money can support future exploration and investigation; exact purchases will be chosen alongside map design.

**End the day with progress and curiosity.** Return home, review discoveries, and prepare for another outing. Deliveries and discoveries can produce story developments, new uses, or leads toward another family branch. Sleep begins another day with a reason to explore again; not every day needs a scripted event.

**Core loop:** Wake and choose a direction → explore → harvest and identify → choose uses → sell or deliver → advance stories and knowledge → rest and pursue the next lead.

### Boundaries and open decisions
- No mushroom cultivation, farming chores, timed quality decay, or preservation progression. Harvest damage remains separate from time.
- This is a flexible daily rhythm, not a requirement to perform every activity every day.
- Journal guesses must be distinguished from confirmed identification; how confirmation works is still open.
- Day length, sleep rules, deadlines, unlock thresholds, replenishment rules, meal effects, and purchases are not finalized.
- Existing prototype delivery logic treats lethal mushrooms as universally fatal to guildmasters. Future guild-specific uses require contextual acceptance rules; intentional delivery of a requested toxic ingredient must not automatically count as a poisoning mistake.
- The earlier NPC-death mechanic remains in the prototype. Its effect on continuing guild storylines is unresolved; no successor, resurrection, or removal of death has been approved.
- Selling, daily progression, branching discovery unlocks, meals, field abilities, and expanded guild stories are design targets, not claims about currently implemented systems.
