extends Node2D
## Roll occupancy separately from weighted species and species-specific group size.
signal initialized
const FRUIT := preload("res://scenes/world/mushroom_spot.tscn")
const CANDIDATES := [Vector2.ZERO,Vector2(-12,10),Vector2(12,10),Vector2(0,-16),Vector2(-16,-8),Vector2(16,-8),Vector2(0,20)]
@export var world_seed: int = 0 # Zero randomizes each new world; nonzero is reproducible.
@export var regrowth_enabled: bool = true
var rng := RandomNumberGenerator.new()
var rules: Dictionary = {}
var ready_to_spawn: bool = false

func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/mushroom_spawns.json"))
	if not parsed is Dictionary:
		push_error("Invalid mushroom spawn configuration")
		return
	rules = parsed
	if world_seed == 0:
		rng.randomize()
	else:
		rng.seed = world_seed
	call_deferred("_initialize_patches")

func _initialize_patches() -> void:
	# Wait for tile and body collision data before choosing safe positions.
	await get_tree().physics_frame
	await get_tree().physics_frame
	for point in get_children():
		_populate(point)
	ready_to_spawn = true
	initialized.emit()

func roll(profile_id: String, capacity: int) -> Dictionary:
	var profile: Dictionary = rules.get("profiles",{}).get(profile_id,{})
	if profile.is_empty() or rng.randf() >= float(profile.get("fruit_chance",0.0)):
		return {}
	var candidates: Array[Dictionary] = []
	var total := 0.0
	for id in profile.get("species",[]):
		var species: Dictionary = GameState.mushrooms_by_id.get(id,{})
		if species.is_empty():
			continue
		var spawning: Dictionary = species.get("spawning",{})
		var weight := float(rules.get("rarity_weights",{}).get(spawning.get("rarity","common"),0.0))
		if weight > 0.0:
			total += weight
			candidates.append({"species":species,"weight":weight})
	if total <= 0.0:
		return {}
	var choice := rng.randf()*total
	var selected: Dictionary = candidates.back().species
	for candidate in candidates:
		choice -= float(candidate.weight)
		if choice < 0.0:
			selected = candidate.species
			break
	var spawning: Dictionary = selected.get("spawning",{})
	var maximum := mini(clampi(capacity,1,3),clampi(int(spawning.get("group_max",1)),1,3))
	var minimum := clampi(int(spawning.get("group_min",1)),1,maximum)
	return {"id":selected.id,"kind":int(selected.sprite_index),"count":rng.randi_range(minimum,maximum)}

func _cooldown(point: Node2D) -> float:
	var range_seconds: Array = rules.profiles.get(point.profile_id,{}).get("retry_seconds",[300,480])
	return rng.randf_range(float(range_seconds[0]),float(range_seconds[1]))

func _populate(point: Node2D) -> void:
	if point.fruit_count() > 0:
		return # Never replace or top up a partially harvested cluster.
	var result := roll(point.profile_id,point.capacity)
	point.retry_remaining = _cooldown(point)
	if result.is_empty():
		point.had_fruit = false
		return
	# Rotate the arrangement, keeping natural spacing without moving the patch.
	var angle := rng.randf()*TAU
	var planted := 0
	for offset in CANDIDATES:
		var at: Vector2 = point.global_position + offset.rotated(angle)
		if not _position_clear(at):
			continue
		var fruit := FRUIT.instantiate()
		fruit.mushroom_kind = result.kind
		fruit.position = point.to_local(at)
		point.add_child(fruit)
		planted += 1
		if planted >= int(result.count):
			break
	point.had_fruit = planted > 0

func _position_clear(at: Vector2) -> bool:
	var shape := CircleShape2D.new()
	shape.radius = 6.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0,at+Vector2(0,-3))
	query.collision_mask = 3
	query.collide_with_areas = false
	if not get_world_2d().direct_space_state.intersect_shape(query,1).is_empty():
		return false
	for point in get_children():
		for fruit in point.get_children():
			if not fruit.is_queued_for_deletion() and fruit.global_position.distance_squared_to(at) < 14.0*14.0:
				return false
	return true

func _player_near(point: Node2D) -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	# Larger than the diagonal of the current camera view, including smoothing.
	return player != null and player.global_position.distance_squared_to(point.global_position) < 240.0*240.0

func _process(delta: float) -> void:
	if not ready_to_spawn or not regrowth_enabled or GameState.ui_locked:
		return
	for point in get_children():
		if point.fruit_count() > 0:
			continue
		if point.had_fruit:
			point.had_fruit = false
			point.retry_remaining = _cooldown(point)
			continue
		point.retry_remaining = maxf(0.0,point.retry_remaining-delta)
		if point.retry_remaining == 0.0 and not _player_near(point):
			_populate(point)
