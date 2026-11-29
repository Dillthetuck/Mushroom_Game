@tool
extends Area2D

@export_range(0, 5) var mushroom_kind: int = 0:
	set(value):
		mushroom_kind = value
		_apply_frame()

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("interactable")
	_apply_frame()


func _apply_frame() -> void:
	if is_node_ready() and sprite != null:
		sprite.frame = clampi(mushroom_kind, 0, 5)


func interact() -> void:
	GameState.request_cut(self, mushroom_kind)


func consume() -> void:
	queue_free()
