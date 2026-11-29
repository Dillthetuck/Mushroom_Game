extends StaticBody2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var vomit_particles: CPUParticles2D = $VomitParticles
@onready var puddle: ColorRect = $Puddle

var _timer: float = 0.0
var _vomit_timer: float = 0.0
var _puddle_timer: float = 0.0
var _happy_timer: float = 0.0
var _base_sprite_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("interactable")
	_base_sprite_pos = sprite.position
	if puddle != null:
		puddle.visible = false
	if vomit_particles != null:
		vomit_particles.emitting = false


func _process(delta: float) -> void:
	_timer += delta

	if _puddle_timer > 0.0:
		_puddle_timer -= delta
		if _puddle_timer <= 0.0 and puddle != null:
			puddle.visible = false
		elif puddle != null:
			puddle.modulate.a = clampf(_puddle_timer / 2.0, 0.0, 1.0)

	if _vomit_timer > 0.0:
		_vomit_timer -= delta
		sprite.frame = 2
		sprite.position = _base_sprite_pos + Vector2(sin(_timer * 42.0) * 1.2, 0.0)
		if _vomit_timer <= 0.0:
			sprite.position = _base_sprite_pos
			if vomit_particles != null:
				vomit_particles.emitting = false
		return

	if _happy_timer > 0.0:
		_happy_timer -= delta
		sprite.frame = 1
		sprite.position = _base_sprite_pos + Vector2(0.0, -absf(sin(_timer * 14.0)) * 2.5)
		if _happy_timer <= 0.0:
			sprite.position = _base_sprite_pos
		return

	sprite.frame = 1 if fmod(_timer, 1.4) > 0.9 else 0


func interact() -> void:
	GameState.request_dialogue("goat", self)


func trigger_vomit() -> void:
	_happy_timer = 0.0
	_vomit_timer = 1.8
	_puddle_timer = 7.0
	if vomit_particles != null:
		vomit_particles.emitting = true
	if puddle != null:
		puddle.visible = true
		puddle.modulate.a = 1.0


func trigger_happy() -> void:
	_vomit_timer = 0.0
	_happy_timer = 1.0
