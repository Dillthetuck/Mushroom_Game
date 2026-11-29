extends CharacterBody2D

const CharacterArt = preload("res://scripts/character_art.gd")

@export var speed: float = 96.0
@export var acceleration: float = 1000.0
@export var braking: float = 1600.0
@export var interaction_distance: float = 28.0
@export var anim_fps: float = 7.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel

var _animation_time: float = 0.0
var _animation_state: String = "idle"


func _ready() -> void:
	add_to_group("player")
	_update_animation(Vector2.ZERO, 0.0)
	if prompt_label != null:
		prompt_label.visible = false


func _physics_process(delta: float) -> void:
	if GameState.ui_locked:
		velocity = Vector2.ZERO
		_update_animation(Vector2.ZERO, delta)
		if prompt_label != null:
			prompt_label.visible = false
		return

	_move_character(_get_input_vector(), delta)
	_update_prompt()


func _move_character(direction: Vector2, delta: float) -> void:
	# A short acceleration ramp, with stronger braking on release or reversal.
	var desired := direction.limit_length() * speed
	var slowing := desired.is_zero_approx() or velocity.dot(desired) < 0.0
	velocity = velocity.move_toward(desired, (braking if slowing else acceleration) * delta)
	move_and_slide()
	_update_animation(get_real_velocity(), delta)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.ui_locked:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				var target := _get_nearest_interactable()
				if target != null:
					target.interact()
					get_viewport().set_input_as_handled()
			KEY_I:
				GameState.request_inspect(GameState.selected_slot)
				get_viewport().set_input_as_handled()
			KEY_J:
				GameState.request_journal()
				get_viewport().set_input_as_handled()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				GameState.select_slot(event.keycode - KEY_1)
				get_viewport().set_input_as_handled()


func _get_nearest_interactable() -> Node:
	var best: Node = null
	var best_dist := interaction_distance * interaction_distance
	for node in get_tree().get_nodes_in_group("interactable"):
		if node == self or not node is Node2D or not node.has_method("interact"):
			continue
		var distance := global_position.distance_squared_to(node.global_position)
		if distance <= best_dist and _can_reach(node):
			best = node
			best_dist = distance
	return best


func _can_reach(target: Node2D) -> bool:
	# Terrain blocks interaction; character bodies are on their own layer.
	var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0,-3), target.global_position + Vector2(0,-3), 1)
	ray.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _update_prompt() -> void:
	if prompt_label == null:
		return
	prompt_label.visible = (_get_nearest_interactable() != null)


func _get_input_vector() -> Vector2:
	var x := 0.0
	var y := 0.0
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		x -= 1.0
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		x += 1.0
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		y -= 1.0
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		y += 1.0
	return Vector2(x, y).normalized()


func _update_animation(dir: Vector2, delta: float) -> void:
	var next_state := "walk" if dir.length_squared() > 0.25 else "idle"
	if next_state != _animation_state:
		_animation_time = 0.0
		_animation_state = next_state
	_animation_time += delta
	if absf(dir.x) > 0.01:
		sprite.flip_h = dir.x < 0.0
	CharacterArt.animate(sprite, "player", _animation_state, _animation_time, anim_fps * clampf(dir.length() / speed, 0.35, 1.25) if next_state == "walk" else 4.0)
