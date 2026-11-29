extends Node2D

const Villager = preload("res://scripts/villager.gd")
const Landmark = preload("res://scripts/forest_landmark.gd")
var player: CharacterBody2D
var dark_notice: bool = false
var visited: Dictionary = {}
var landmarks: Array[Dictionary] = [
	{"at": Vector2(200, 696), "text": "A hidden cave beneath the western cliffs. The entrance has collapsed."},
	{"at": Vector2(1080, 872), "text": "Roots conceal a narrow cave. Fallen stone blocks the way for now."},
	{"at": Vector2(248, 1224), "text": "A forgotten hollow in the cliff. Its passage is sealed for now."},
	{"at": Vector2(616, 1426), "text": "The ferry is tied up. The river is too deep to cross; this route is closed for now."}
]

func _ready() -> void:
	player = $YSortGroup/Entities/Player
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_right = 1280
	camera.limit_bottom = 1600
	# Continuous physical boundaries, including shallow shore tiles.
	_barrier(Vector2(640, 1516), Vector2(1280, 152))
	_barrier(Vector2(70, 960), Vector2(100, 960))
	_barrier(Vector2(1190, 960), Vector2(100, 960))
	for i in range(landmarks.size()):
		var landmark := Landmark.new()
		landmark.position = landmarks[i].at
		landmark.kind = "boat" if i == 3 else "cave"
		$YSortGroup/Entities.add_child(landmark)
		if i < 3:
			_barrier(landmark.position + Vector2(0,-14), Vector2(55,35))
	# Shade increases toward the closed eastern forest without covering the HUD.
	for i in range(12):
		var shade := Polygon2D.new()
		var x := 990.0 + i*14.0
		shade.polygon = PackedVector2Array([Vector2(x,500),Vector2(1280,500),Vector2(1280,1440),Vector2(x,1440)])
		shade.color = Color(0.015,0.025,0.06,0.075)
		shade.z_index = 4
		add_child(shade)
	var paths := [
		PackedVector2Array([Vector2(576,176),Vector2(720,176),Vector2(720,200),Vector2(576,200)]),
		PackedVector2Array([Vector2(600,280),Vector2(720,280),Vector2(720,344),Vector2(600,344)]),
		PackedVector2Array([Vector2(440,326),Vector2(520,326),Vector2(520,368),Vector2(440,368)]),
	]
	for i in range(paths.size()):
		var npc := Villager.new()
		npc.name = "Resident" + str(i+1)
		npc.route = paths[i]
		npc.position = paths[i][0]
		npc.appearance_id = ["elder","boy","girl"][i]
		npc.pause = i*0.7
		$YSortGroup/Entities.add_child(npc)
	# Reuse the new pack's bench sprite beside the central square.
	for pos in [Vector2(603,239),Vector2(697,239)]:
		var bench := Sprite2D.new()
		bench.texture = preload("res://assets/tilesets/pixel_crawler/Structures/Buildings/Props.png")
		bench.region_enabled = true
		bench.region_rect = Rect2(80,160,64,16)
		bench.position = pos
		$YSortGroup/Entities.add_child(bench)
		_barrier(pos+Vector2(0,4),Vector2(52,8))

func _barrier(at: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = at
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	add_child(body)

func _process(_delta: float) -> void:
	if GameState.ui_locked:
		return
	var in_dark := player.position.x > 1088 and player.position.y > 500
	if in_dark and not dark_notice:
		GameState.status_message.emit("It's too dark to go any farther. Turn around — you'll need a lantern to explore here.")
	dark_notice = in_dark
	for i in range(landmarks.size()):
		if player.position.distance_to(landmarks[i].at) < 58.0:
			if not visited.get(i,false):
				GameState.status_message.emit(landmarks[i].text)
				visited[i] = true
		elif player.position.distance_to(landmarks[i].at) > 100.0:
			visited[i] = false
