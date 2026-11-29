extends SceneTree
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world = load("res://scenes/world/world.tscn").instantiate()
	var spawner = world.get_node("YSortGroup/Entities/Mushrooms")
	spawner.world_seed = 784
	root.add_child(world)
	if not spawner.ready_to_spawn:
		await spawner.initialized
	spawner.set_process(false)
	var state = root.get_node("GameState")
	var occupied := 0
	var mushrooms := 0
	var positions: Array[Vector2] = []
	for point in spawner.get_children():
		var count: int = point.fruit_count()
		occupied += int(count > 0)
		mushrooms += count
		check(count <= point.capacity and count <= 3,"Patch respects capacity")
		var species := -1
		for fruit in point.get_children():
			if species == -1: species = fruit.mushroom_kind
			check(fruit.mushroom_kind == species,"A fruiting group contains one species")
			var data: Dictionary = state.get_mushroom_by_kind(species)
			check(count <= data.spawning.group_max,"Species-specific group cap")
			for at in positions:
				check(at.distance_to(fruit.global_position) >= 13.99,"Fruit never overlaps adjacent patches")
			positions.append(fruit.global_position)
			var query := PhysicsShapeQueryParameters2D.new()
			var circle := CircleShape2D.new()
			circle.radius = 6.0
			query.shape = circle
			query.transform = Transform2D(0,fruit.global_position+Vector2(0,-3))
			query.collision_mask = 3
			check(world.get_world_2d().direct_space_state.intersect_shape(query).is_empty(),"Fruit avoids solid world and character hitboxes")
	check(occupied > 0 and occupied < 30,"Initial population contains both empty and occupied patches")
	print("Seed 784: ",occupied,"/30 patches occupied; ",mushrooms," harvestable mushrooms.")
	# Repeatable seeds, variable species, calibrated occupancy and rarity weights.
	spawner.rng.seed = 42
	var sequence: Array = []
	for i in range(100): sequence.append(spawner.roll("glade",3))
	spawner.rng.seed = 42
	for entry in sequence: check(entry == spawner.roll("glade",3),"Fixed seed reproduces rolls")
	for profile_id in spawner.rules.profiles:
		var count := 0
		var species_seen := {}
		for i in range(10000):
			var result: Dictionary = spawner.roll(profile_id,3)
			if not result.is_empty():
				count += 1
				species_seen[result.id] = true
		var expected: float = spawner.rules.profiles[profile_id].fruit_chance
		check(absf(count/10000.0-expected) < 0.025,"Occupancy probability matches "+profile_id)
		check(species_seen.size() > 1,"Same patch can roll different species")
	spawner.rules.profiles["test"] = {"fruit_chance":1.0,"retry_seconds":[10,10],"species":["hedgehog","destroying_angel"]}
	var common := 0
	var rare := 0
	for i in range(10000):
		var result: Dictionary = spawner.roll("test",1)
		check(result.count == 1,"Single-only patches never form groups")
		if result.id == "hedgehog": common += 1
		else: rare += 1
	check(common > rare*5 and common < rare*8,"Rare species is appropriately less frequent")
	# A forced cluster verifies independent harvesting and regrowth lifecycle.
	spawner.rules.profiles.test.species = ["honey_cap"]
	var point = load("res://scripts/mushroom_spawn_point.gd").new()
	point.profile_id = "test"
	point.position = Vector2(80,100)
	spawner.add_child(point)
	state.mushrooms_by_id.honey_cap.spawning.group_min = 3
	spawner._populate(point)
	check(point.fruit_count() == 3,"Grouping species produces three separate specimens")
	var survivor = point.get_child(1)
	point.get_child(0).consume()
	await process_frame
	check(point.fruit_count() == 2,"Harvesting removes only the chosen specimen")
	spawner._populate(point)
	spawner._process(1000)
	check(point.fruit_count() == 2 and is_instance_valid(survivor),"Partial cluster cannot be refilled or rerolled")
	for fruit in point.get_children(): fruit.consume()
	await process_frame
	spawner._process(1)
	check(point.fruit_count() == 0 and point.retry_remaining == 10,"Full harvest starts cooldown instead of immediate regrowth")
	state.ui_locked = true
	spawner._process(100)
	check(point.retry_remaining == 10,"Menus pause regrowth timers")
	state.ui_locked = false
	world.player.position = point.global_position
	world.player.set_physics_process(false)
	spawner._process(20)
	check(point.fruit_count() == 0,"Due patch stays empty while player is nearby")
	world.player.position = Vector2(648,344)
	await physics_frame
	spawner._process(1)
	check(point.fruit_count() == 3,"Empty patch can fruit again after player leaves")
	print("Mushroom spawning smoke checks: ","PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)
