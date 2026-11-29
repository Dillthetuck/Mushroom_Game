extends StaticBody2D

const CharacterArt = preload("res://scripts/character_art.gd")
@export var npc_id: String = "cook"
@onready var sprite: Sprite2D = $Sprite2D
var _dead: bool = false
var _animation_time: float = 0.0

func _ready() -> void:
	add_to_group("interactable")
	_dead = GameState.dead_npcs.get(npc_id, false)
	_animation_time = 1.0 if _dead else 0.0
	_update_sprite()

func _process(delta: float) -> void:
	_animation_time += delta
	_update_sprite()

func _update_sprite() -> void:
	CharacterArt.animate(sprite,npc_id,"death" if _dead else "idle",_animation_time,6.0 if _dead else 4.0)

func interact() -> void:
	GameState.request_dialogue(npc_id, self)

func die() -> void:
	if _dead:
		return
	_dead = true
	_animation_time = 0.0
	_update_sprite()
