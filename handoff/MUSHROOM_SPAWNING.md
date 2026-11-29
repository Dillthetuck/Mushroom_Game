# Mushroom patches

The world contains 30 permanent spawn markers: 24 in four groves and six beside forest trails. Each marker rolls independently when the world starts. No species is fixed to a location. The existing mushroom scene now represents one harvestable specimen, not a permanent spawn point.

## Current tuning

| Patch profile | Chance to fruit per attempt | Time before another attempt |
| --- | --- | --- |
| Woodland | 65% | 3–5 minutes |
| Glade | 60% | 3–5 minutes |
| Secluded | 25% | 5–8 minutes |
| Occasional | 12% | 7–11 minutes |

These are retry intervals, not guaranteed respawn times. Empty patches may fail several rolls. Timers pause during dialogue, inspection and other locked UI. Regrowth waits while the player is within 240 world pixels, keeping new fruit off screen with the current camera settings.

Fruit remains until harvested or destroyed. Partial groups never refill or change species. Once the last specimen is gone, a fresh cooldown begins. Restarting the game creates a new population; the project does not currently persist world fruit or timers between runs.

## Species and group size

| Species | Game rarity | Group size before patch/space limits |
| --- | --- | --- |
| True Morel | Uncommon | 1–2 |
| False Morel | Uncommon | 1 |
| Hedgehog | Common | 1–3 |
| Destroying Angel | Rare | 1 |
| Honey Cluster | Common | 2–3 |
| Funeral Bell | Uncommon | 1–3 |

Rarity is gameplay balancing metadata, not a claim about biological abundance or safety. Relative species weights are common 1.0, uncommon 0.5, rare 0.15. Selection normalizes these weights across the species allowed by a patch's profile. Occupancy is rolled first and separately.

Each fruiting group contains one species. Patch capacity can reduce any group to a single specimen. World collision and spacing checks can further reduce the group size or leave it empty. Each specimen is separately inspectable and harvestable.

## Editing

- `data/mushroom_spawns.json`: rarity weights, profile species pools, occupancy probabilities and cooldown ranges.
- `data/mushrooms.json`: each species' `spawning.rarity`, `group_min`, and `group_max`.
- `tools/build_starter_world.py`: durable map marker positions, profiles and capacity. Run it after changing the layout; direct scene edits are overwritten by regeneration.
- `scripts/mushroom_spawner.gd`: occupancy, weighted selection, safe placement and lifecycle.
- `scripts/mushroom_spawn_point.gd`: permanent patch properties/state.

The Mushrooms node's `world_seed` defaults to zero (random new population). Set a nonzero seed for reproducible rolls. Initial placement waits for physics registration. Set `regrowth_enabled` to false for a population that only rolls at world creation.

Run `godot --headless --path . --script tests/mushroom_spawning_smoke.gd` for deterministic occupancy, rarity, capacity, collision, harvesting and regrowth checks.
