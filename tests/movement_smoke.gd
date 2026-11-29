extends SceneTree
class InteractionTarget extends Node2D:
	func interact() -> void:
		pass
var failures := 0
var arena: Node2D
var player: CharacterBody2D
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run")
func wall(at: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = at
	var shape := RectangleShape2D.new()
	shape.size = size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	arena.add_child(body)
	return body
func step(direction: Vector2, frames: int) -> void:
	for i in range(frames):
		await physics_frame
		player._move_character(direction,1.0/60.0)
func reset(at: Vector2) -> void:
	player.position = at
	player.velocity = Vector2.ZERO
func run() -> void:
	arena = Node2D.new()
	root.add_child(arena)
	player = load("res://scenes/actors/player.tscn").instantiate()
	arena.add_child(player)
	player.set_physics_process(false)
	player.get_node("Camera2D").enabled = false
	reset(Vector2(100,100))
	await step(Vector2.RIGHT,1)
	check(player.velocity.x > 0 and player.velocity.x < player.speed, "Movement accelerates instead of snapping to full speed")
	reset(Vector2(100,100))
	await step(Vector2.RIGHT,60)
	var straight_distance := player.position.distance_to(Vector2(100,100))
	check(absf(player.velocity.length()-player.speed) < 0.01, "Reaches configured speed")
	var stopping_at := player.position
	await step(Vector2.ZERO,12)
	check(player.velocity.is_zero_approx() and player.position.distance_to(stopping_at) < 4.0, "Stops promptly without long sliding")
	reset(Vector2(100,100))
	await step(Vector2(1,1),60)
	check(absf(player.position.distance_to(Vector2(100,100))-straight_distance) < 0.2, "Diagonal movement is no faster than cardinal movement")
	wall(Vector2(200,200),Vector2(20,400))
	reset(Vector2(160,100))
	await step(Vector2(1,1),50)
	check(player.position.x <= 186.1 and player.position.y > 140, "Rounded foot collider slides along walls without passing through")
	await step(Vector2.RIGHT,15)
	check(player._animation_state == "idle", "Walking into a wall does not play walking-in-place")
	wall(Vector2(295,200),Vector2(10,400))
	wall(Vector2(317,200),Vector2(10,400))
	reset(Vector2(306,100))
	await step(Vector2.DOWN,45)
	check(player.position.y > 160, "Foot hitbox fits a twelve-pixel passage")
	var state = root.get_node("GameState")
	state.ui_locked = true
	var locked_at := player.position
	player._physics_process(1.0/60.0)
	check(player.position == locked_at and player.velocity.is_zero_approx(), "Dialogue lock immediately stops movement")
	state.ui_locked = false
	var target := InteractionTarget.new()
	target.position = Vector2(206,100)
	arena.add_child(target)
	target.add_to_group("interactable")
	reset(Vector2(180,100))
	await physics_frame
	check(player._get_nearest_interactable() == null, "Cannot interact through a solid wall")
	target.position = Vector2(180,122)
	check(player._get_nearest_interactable() == target, "Nearby visible target remains interactable")
	var npc = load("res://scripts/villager.gd").new()
	npc.route = PackedVector2Array([Vector2(400,100),Vector2(460,100)])
	npc.position = npc.route[0]
	arena.add_child(npc)
	reset(Vector2(414,100))
	for i in range(15):
		await physics_frame
	check(npc.position.distance_to(Vector2(400,100)) < 0.1, "Villager yields when player stands ahead")
	reset(Vector2(400,150))
	for i in range(30):
		await physics_frame
	check(npc.position.x > 405, "Villager resumes when the player moves away")
	wall(Vector2(435,100),Vector2(10,40))
	for i in range(180):
		await physics_frame
	check(npc.route_step == -1, "Blocked villager reverses instead of pushing into the wall indefinitely")
	player._update_animation(Vector2.LEFT,0.0)
	check(player.sprite.offset == Vector2(-12,-24), "Left-facing sprite pivot accounts for atlas padding")
	player._update_animation(Vector2.RIGHT,0.0)
	check(player.sprite.offset == Vector2(12,-24), "Right-facing sprite pivot stays over feet")
	print("Movement smoke checks: ","PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)
