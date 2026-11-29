@tool
extends StaticBody2D
## Assemble the supplied wall, roof, and door pieces without creating new art.
@export var teal_roof: bool = false
const BASE := "res://assets/tilesets/pixel_crawler/Structures/Buildings/"

func _ready() -> void:
	_piece("Walls.png", Rect2(288,192,96,48), Vector2(0,-16), Vector2(2.0/3.0,2.0/3.0))
	_piece("Roofs.png", Rect2(128 if teal_roof else 0,0,128,96), Vector2(0,-42), Vector2(0.5,0.5))
	_piece("Props.png", Rect2(104,32,16,32), Vector2(0,-12), Vector2(0.75,0.75))
	_piece("Props.png", Rect2(32,80,16,16), Vector2(-21,-17), Vector2.ONE)
	_piece("Props.png", Rect2(32,80,16,16), Vector2(21,-17), Vector2.ONE)
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(56,25)
	collider.shape = shape
	collider.position = Vector2(0,-10.5)
	add_child(collider)

func _piece(sheet: String, region: Rect2, at: Vector2, sizing: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load(BASE+sheet)
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.position = at
	sprite.scale = sizing
	add_child(sprite)
