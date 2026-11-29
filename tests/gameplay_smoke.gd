extends SceneTree

var failures: int = 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var state = root.get_node("GameState")
	var world = load("res://scenes/world/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var hud = world.get_node("HUD")
	for id in ["cook", "doctor", "goat"]:
		state.request_dialogue(id, world)
		check(hud.dialogue_overlay.visible and hud._dlg_kind == id, "Dialogue opens: " + id)
		check(state.ui_locked, "Dialogue locks movement")
		hud._close_dialogue()
		check(not state.ui_locked, "Dialogue releases movement")
	state.add_mushroom("morel")
	state.add_mushroom("false_morel")
	var result = state.record_self_test(1)
	check(result.get("consumed", false) and state.inventory.size() == 1, "Toxic test consumes only selected specimen")
	check(state.inventory[0]["id"] == "morel", "Other specimen preserved")
	check(state.journal["false_morel"]["safety"] == "TOXIC!", "Toxic result recorded")
	hud.inspector_3d.open_inspect(0)
	hud.inspector_3d._on_nibble_btn_pressed()
	check(state.inventory.is_empty(), "Safe test consumes specimen")
	check(state.journal["morel"]["safety"] == "Safe", "Safe result recorded")
	check(hud.inspector_3d._inspect_slot == -1, "Consumed specimen leaves inspection safely")
	hud.inspector_3d.close()
	check(state.record_self_test(0).get("effect") == "none", "Invalid test rejected")
	state.add_mushroom("morel")
	state.add_mushroom("hedgehog", "Bruised")
	var before: Array = state.inventory.duplicate(true)
	# Simulate ten minutes through any registered per-frame decay callback.
	if state.has_method("_process"):
		state.call("_process", 600.0)
	await process_frame
	check(state.inventory == before, "Elapsed time preserves clean and bruised specimens")
	hud.inspector_3d.open_inspect(1)
	check(not "%" in hud.inspector_3d.specimen_label.text, "Inspector has no decay percentage")
	check(hud._slot_buttons[0].get_node_or_null("FreshBar") == null, "Satchel has no decay bar")
	hud.inspector_3d.close()
	check(state.record_self_test(1).get("consumed", false), "Bruised specimen remains testable")
	state.inventory.clear()
	state.add_mushroom("morel")
	check(state.evaluate_npc_delivery("cook", world, 0)["result"] == "success", "Correct delivery succeeds")
	state.add_mushroom("destroying_angel")
	check(state.evaluate_npc_delivery("doctor", world, 0)["result"] == "lethal", "Lethal delivery tracked")
	state.request_dialogue("doctor", world)
	check(not hud._dlg_allow_actions, "Dead NPC cannot accept deliveries")
	hud._close_dialogue()
	state.add_mushroom("funeral_bell")
	check(state.evaluate_goat_feed(world, 0)["result"] == "vomit", "Toxic goat test vomits")
	state.add_mushroom("honey_cap")
	check(state.evaluate_goat_feed(world, 0)["result"] == "happy", "Goat reusable after toxic test")
	print("Gameplay smoke checks: ", "PASS" if failures == 0 else "FAIL")
	world.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
