extends SceneTree
const CharacterArt = preload("res://scripts/character_art.gd")
var failures: int = 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world = load("res://scenes/world/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var hud = world.get_node("HUD")
	var player = world.player
	var state = root.get_node("GameState")
	player.set_physics_process(false)
	check(hud.get_node("PlayerProfile/Portrait").texture == CharacterArt.portrait("player"), "Player HUD uses matching portrait")
	player._update_animation(Vector2.LEFT,0.0)
	check(player.sprite.flip_h and player.sprite.hframes == 6 and player.sprite.vframes == 1, "Player walks left with six-frame supplied sheet")
	player._update_animation(Vector2.UP,0.2)
	check(player.sprite.flip_h, "Vertical movement preserves facing")
	player._update_animation(Vector2.RIGHT,0.0)
	check(not player.sprite.flip_h, "Player faces right")
	player._update_animation(Vector2.ZERO,0.0)
	check(player.sprite.hframes == 4 and player.sprite.frame == 0, "Stopping resets to four-frame idle")
	check(player.sprite.offset == Vector2(12,-24), "Supplied sprite feet align with collider")
	for id in ["cook","doctor"]:
		var actor = world.get_node("YSortGroup/Entities/" + ("CookNPC" if id == "cook" else "DoctorNPC"))
		actor.interact()
		check(hud.portrait_rect.texture == CharacterArt.portrait(id), "Quest NPC portrait matches: " + id)
		check(hud._dlg_allow_actions and state.ui_locked, "Quest interactions still available")
		hud._close_dialogue()
		actor.die()
		check(actor.sprite.frame == 0 and "death" in actor.sprite.texture.resource_path, "Death starts on first supplied frame")
		actor._process(2.0)
		check(actor.sprite.frame == 3, "Death animation holds final frame")
		actor._process(2.0)
		check(actor.sprite.frame == 3, "Death animation does not loop")
	for i in range(1,4):
		var actor = world.get_node("YSortGroup/Entities/Resident"+str(i))
		actor.interact()
		check(hud.dialogue_overlay.visible and state.ui_locked, "Resident dialogue opens and locks movement")
		check(hud.portrait_rect.texture == CharacterArt.portrait(actor.appearance_id), "Resident portrait matches sprite")
		check(hud.speaker_label.text == CharacterArt.profile(actor.appearance_id).name, "Resident name matches")
		check(not hud._dlg_allow_actions, "Ambient dialogue cannot receive quest items")
		hud._close_dialogue()
		check(not state.ui_locked and hud.get_node("PlayerProfile").visible, "Closing restores movement and player profile")
	# Verify every pairing resolves to valid 48px animation frames and a supplied portrait.
	var probe := Sprite2D.new()
	for id in CharacterArt.PROFILES:
		check(CharacterArt.portrait(id) != null, "Portrait exists for " + id)
		for anim in ["idle","walk","death"]:
			CharacterArt.animate(probe,id,anim,10.0)
			check(probe.texture.get_height() == 48 and probe.frame < probe.hframes, "Valid animation atlas: " + id + "/" + anim)
	probe.free()
	print("Character art smoke checks: ","PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)
