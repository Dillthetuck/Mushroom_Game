extends Node2D
## Small in-world landmarks, pending a dedicated boat/interior art pack.
var kind: String = "cave"
var clock: float = 0.0

func _process(delta: float) -> void:
	clock += delta
	if kind == "boat":
		queue_redraw()

func _draw() -> void:
	if kind == "cave":
		draw_colored_polygon(PackedVector2Array([Vector2(-32,8),Vector2(-29,-20),Vector2(-17,-37),Vector2(12,-40),Vector2(30,-22),Vector2(34,8)]), Color("555c50"))
		draw_colored_polygon(PackedVector2Array([Vector2(-21,8),Vector2(-20,-13),Vector2(-11,-26),Vector2(9,-28),Vector2(21,-12),Vector2(22,8)]), Color("131d20"))
		for p in [Vector2(-25,-10),Vector2(-20,-26),Vector2(-5,-33),Vector2(16,-29),Vector2(26,-10)]:
			draw_rect(Rect2(p,Vector2(8,5)),Color("7c8063"))
		draw_line(Vector2(-24,9),Vector2(25,9),Color("a09b74"),3)
	else:
		# Pier, mooring post, rope, and a gently bobbing wooden skiff.
		for y in range(-34,8,6):
			draw_rect(Rect2(-19,y,38,5),Color("80603b"))
		draw_rect(Rect2(17,-21,5,25),Color("483a2a"))
		var bob := sin(clock*1.8)*1.0
		var hull := PackedVector2Array([Vector2(28,-7+bob),Vector2(43,-13+bob),Vector2(59,-7+bob),Vector2(56,22+bob),Vector2(43,34+bob),Vector2(30,22+bob)])
		draw_colored_polygon(hull,Color("45392c"))
		draw_polyline(hull,Color("aa8250"),3)
		for y in range(-1,24,8):
			draw_line(Vector2(33,y+bob),Vector2(54,y+bob),Color("9c7646"),3)
		draw_line(Vector2(20,-17),Vector2(33,2+bob),Color("d3bb85"),1)
