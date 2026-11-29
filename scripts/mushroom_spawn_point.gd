extends Node2D
## Permanent patch; fruit children are independently harvestable specimens.
@export_enum("woodland", "glade", "secluded", "occasional") var profile_id: String = "glade"
@export_range(1,3) var capacity: int = 3
var retry_remaining: float = 0.0
var had_fruit: bool = false

func fruit_count() -> int:
	var count := 0
	for fruit in get_children():
		if not fruit.is_queued_for_deletion():
			count += 1
	return count
