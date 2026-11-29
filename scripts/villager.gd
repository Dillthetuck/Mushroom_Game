extends CharacterBody2D
## Supplied villagers share their appearance mapping with dialogue portraits.
const CharacterArt = preload("res://scripts/character_art.gd")
var route: PackedVector2Array
var appearance_id: String = "elder"
@export var speed: float = 24.0
var destination: int = 1
var route_step: int = 1
var blocked_time: float = 0.0
var pause: float = 0.0
var elapsed: float = 0.0
var animation_state: String = "idle"
var sprite: Sprite2D

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	safe_margin = 0.02
	wall_min_slide_angle = 0.0
	collision_layer = 2
	collision_mask = 3
	add_to_group("interactable")
	sprite = Sprite2D.new()
	add_child(sprite)
	CharacterArt.animate(sprite,appearance_id,"idle",0.0)
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 4.0
	collider.name = "FeetHitbox"
	collider.position = Vector2(0,-3)
	collider.shape = shape
	add_child(collider)

func interact() -> void:
	GameState.request_dialogue(appearance_id,self)

func get_dialogue_context() -> Dictionary:
	var profile := CharacterArt.profile(appearance_id)
	return {"kind": "villager", "actor": self, "appearance_id": appearance_id, "speaker_name": profile.name, "lines": profile.lines}

func _physics_process(delta: float) -> void:
	var desired := Vector2.ZERO
	var trying_to_walk := false
	if not GameState.ui_locked and route.size() > 1:
		pause = maxf(0.0, pause - delta)
		if pause == 0.0:
			var offset := route[destination] - position
			if offset.length() <= 1.5:
				destination = (destination + route_step + route.size()) % route.size()
				pause = 1.5
			elif not _should_yield(offset):
				desired = offset.normalized() * minf(speed, offset.length() / maxf(delta,0.001))
				trying_to_walk = true
	if GameState.ui_locked or not trying_to_walk:
		velocity = Vector2.ZERO
	else:
		velocity = velocity.move_toward(desired, 160.0*delta)
	move_and_slide()
	var actual := get_real_velocity()
	if trying_to_walk and actual.length() < 2.0:
		blocked_time += delta
		if blocked_time > 1.0:
			# Return to the previous waypoint instead of pushing forever.
			destination = (destination - route_step + route.size()) % route.size()
			route_step *= -1
			pause = 0.5
			blocked_time = 0.0
	else:
		blocked_time = 0.0
	if absf(actual.x) > 0.5:
		sprite.flip_h = actual.x < 0.0
	var next_state := "walk" if actual.length_squared() > 0.25 else "idle"
	if animation_state != next_state:
		elapsed = 0.0
		animation_state = next_state
	elapsed += delta
	CharacterArt.animate(sprite,appearance_id,animation_state,elapsed,6.0 * clampf(actual.length()/speed,0.35,1.0) if next_state == "walk" else 4.0)

func _should_yield(direction: Vector2) -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return false
	var toward := player.global_position-global_position
	return toward.length_squared() < 22.0*22.0 and toward.dot(direction) > 0.0
