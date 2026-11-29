extends SceneTree
var failures: int = 0
var messages: Array[String] = []
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world = load("res://scenes/world/world.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	await physics_frame
	var player = world.player
	player.set_physics_process(false)
	var state = root.get_node("GameState")
	state.status_message.connect(func(message: String): messages.append(message))
	check(world.get_node("GroundLayer").get_used_rect().size == Vector2i(80,100), "Expanded map dimensions")
	check(world.get_node("YSortGroup/Entities/Mushrooms").get_child_count() == 30, "Thirty persistent mushroom patches across groves and trails")
	var tiles: TileSet = world.get_node("GroundLayer").tile_set
	for i in range(tiles.get_source_count()):
		var atlas: TileSetAtlasSource = tiles.get_source(tiles.get_source_id(i))
		check("pixel_crawler" in atlas.texture.resource_path, "Every map atlas uses the supplied Pixel Crawler pack")
	for i in range(1,7):
		check(world.get_node("YSortGroup/Entities/Building"+str(i)).get_child_count() == 6, "Modular house pieces and collision loaded")
	# Sweep the actual player collider along the entire main trail.
	var trail := [Vector2(648,344),Vector2(648,568),Vector2(552,680),Vector2(552,808),Vector2(712,952),Vector2(712,1112),Vector2(616,1240),Vector2(616,1424)]
	for i in range(trail.size()-1):
		player.position = trail[i]
		check(not player.test_move(player.global_transform,trail[i+1]-trail[i]), "Main trail segment " + str(i) + " stays passable")
	var branches := [
		[Vector2(34,42),Vector2(24,42),Vector2(19,49),Vector2(19,58),Vector2(28,64),Vector2(44,64)],
		[Vector2(19,49),Vector2(12,49),Vector2(12,45)],
		[Vector2(34,50),Vector2(48,47),Vector2(57,41),Vector2(69,43)],
		[Vector2(44,59),Vector2(55,59),Vector2(61,66),Vector2(57,73),Vector2(44,73)],
		[Vector2(61,66),Vector2(67,60),Vector2(67,56)],
		[Vector2(28,64),Vector2(20,73),Vector2(18,74)]
	]
	for branch in branches:
		for i in range(branch.size()-1):
			player.position = branch[i]*16+Vector2(8,8)
			check(not player.test_move(player.global_transform,(branch[i+1]-branch[i])*16), "Side path accessible: " + str(branch[i]))
	player.position = Vector2(616,1424)
	check(player.test_move(player.global_transform,Vector2(0,64)), "River crossing is blocked")
	player.position = Vector2(1130,700)
	check(player.test_move(player.global_transform,Vector2(64,0)), "Deep east boundary is blocked")
	world._process(0.0)
	world._process(0.0)
	check(messages.size() == 1 and "too dark" in messages[0], "Darkness warning fires once on entry")
	player.position = Vector2(1040,700)
	world._process(0.0)
	player.position = Vector2(1100,700)
	world._process(0.0)
	check(messages.size() == 2, "Darkness warning resets after leaving")
	player.position = Vector2(616,1400)
	world._process(0.0)
	check("ferry" in messages.back(), "Landing explains closed river route")
	player.collision_layer = 0
	await physics_frame
	for i in range(1,4):
		var npc = world.get_node("YSortGroup/Entities/Resident"+str(i))
		for j in range(npc.route.size()):
			npc.position = npc.route[j]
			check(not npc.test_move(npc.global_transform,npc.route[(j+1)%npc.route.size()]-npc.route[j]), "Villager " + str(i) + " route " + str(j))
	print("World expansion smoke checks: ","PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)
