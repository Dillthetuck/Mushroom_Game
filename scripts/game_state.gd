extends Node

signal inventory_changed
signal selection_changed(slot_index: int)
signal cut_requested(spot: Node, mushroom_data: Dictionary)
signal inspect_requested(slot_index: int)
signal journal_requested
signal journal_updated(mushroom_id: String)
signal dialogue_requested(context: Dictionary)
signal status_message(text: String)

const MAX_SLOTS := 5
const MUSHROOM_IDS_BY_INDEX := [
	"morel",
	"false_morel",
	"hedgehog",
	"destroying_angel",
	"honey_cap",
	"funeral_bell",
]

var mushrooms_by_id: Dictionary = {}
var quests_by_npc: Dictionary = {}
var goat_dialogue: Dictionary = {}
var inventory: Array[Dictionary] = []
var selected_slot: int = 0
var ui_locked: bool = false

var talked_npcs: Dictionary = {}
var completed_quests: Dictionary = {}
var dead_npcs: Dictionary = {}
var journal: Dictionary = {}


func _ready() -> void:
	_load_mushrooms()
	_load_quests()
	_init_journal()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_F, KEY_F11]:
			var win := get_window()
			if win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
				win.mode = Window.MODE_WINDOWED
			else:
				win.mode = Window.MODE_FULLSCREEN
			get_viewport().set_input_as_handled()


func _load_mushrooms() -> void:
	var file := FileAccess.open("res://data/mushrooms.json", FileAccess.READ)
	if file == null:
		push_error("Failed to open res://data/mushrooms.json")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON in res://data/mushrooms.json")
		return
	for entry in parsed.get("mushrooms", []):
		mushrooms_by_id[entry["id"]] = entry


func _load_quests() -> void:
	var file := FileAccess.open("res://data/quests.json", FileAccess.READ)
	if file == null:
		push_error("Failed to open res://data/quests.json")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON in res://data/quests.json")
		return
	for q in parsed.get("quests", []):
		quests_by_npc[q["npc_id"]] = q
	goat_dialogue = parsed.get("goat", {})


func _init_journal() -> void:
	for idx in range(MUSHROOM_IDS_BY_INDEX.size()):
		var mid: String = MUSHROOM_IDS_BY_INDEX[idx]
		journal[mid] = {
			"seen": false,
			"slot_num": idx + 1,
			"cap": "?",
			"attachment": "?",
			"underside": "?",
			"ring": "?",
			"base": "?",
			"guess": "Unknown",
			"safety": "Untested",
			"note": "",
		}


func mark_seen(mushroom_id: String) -> void:
	if journal.has(mushroom_id):
		journal[mushroom_id]["seen"] = true
		journal_updated.emit(mushroom_id)


func set_journal_field(mushroom_id: String, key: String, value: String) -> void:
	if not journal.has(mushroom_id):
		return
	journal[mushroom_id]["seen"] = true
	journal[mushroom_id][key] = value
	journal_updated.emit(mushroom_id)
	inventory_changed.emit()


func get_journal_entry(mushroom_id: String) -> Dictionary:
	return journal.get(mushroom_id, {})


func get_mushroom(mushroom_id: String) -> Dictionary:
	return mushrooms_by_id.get(mushroom_id, {})


func get_mushroom_by_kind(kind: int) -> Dictionary:
	if kind < 0 or kind >= MUSHROOM_IDS_BY_INDEX.size():
		return {}
	return get_mushroom(MUSHROOM_IDS_BY_INDEX[kind])


func is_inventory_full() -> bool:
	return inventory.size() >= MAX_SLOTS


func get_selected_item() -> Dictionary:
	if selected_slot >= 0 and selected_slot < inventory.size():
		return inventory[selected_slot]
	if not inventory.is_empty():
		selected_slot = 0
		return inventory[0]
	return {}


func add_mushroom(mushroom_id: String, quality: String = "Fresh") -> bool:
	if is_inventory_full():
		status_message.emit("Satchel full! Drop a mushroom first.")
		return false
	var data := get_mushroom(mushroom_id)
	if data.is_empty():
		return false

	inventory.append({
		"id": mushroom_id,
		"sprite_index": int(data.get("sprite_index", 0)),
		"quality": quality,
	})
	selected_slot = inventory.size() - 1
	mark_seen(mushroom_id)
	inventory_changed.emit()
	selection_changed.emit(selected_slot)
	return true


func remove_mushroom(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= inventory.size():
		return
	inventory.remove_at(slot_index)
	if selected_slot >= inventory.size():
		selected_slot = maxi(0, inventory.size() - 1)
	inventory_changed.emit()
	selection_changed.emit(selected_slot)


func select_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return
	selected_slot = slot_index
	selection_changed.emit(selected_slot)


func request_cut(spot: Node, mushroom_kind: int) -> void:
	if ui_locked:
		return
	if is_inventory_full():
		status_message.emit("Satchel full! Inspect and drop a mushroom first.")
		return
	var data := get_mushroom_by_kind(mushroom_kind)
	if data.is_empty():
		return
	mark_seen(data["id"])
	cut_requested.emit(spot, data)


func request_inspect(slot_index: int) -> void:
	if ui_locked:
		return
	if slot_index < 0 or slot_index >= inventory.size():
		return
	var mid: String = inventory[slot_index]["id"]
	mark_seen(mid)
	inspect_requested.emit(slot_index)


func request_journal() -> void:
	if ui_locked:
		return
	journal_requested.emit()


func request_dialogue(npc_id: String, actor: Node) -> void:
	if ui_locked or not is_instance_valid(actor):
		return
	if npc_id != "goat" and not quests_by_npc.has(npc_id):
		if actor.has_method("get_dialogue_context"):
			dialogue_requested.emit(actor.get_dialogue_context())
		return
	dialogue_requested.emit({"kind": npc_id, "actor": actor})


func record_self_test(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= inventory.size():
		return {"effect": "none", "note": "No specimen selected."}
	var item: Dictionary = inventory[slot_index]
	var mushroom_id: String = item["id"]
	var data := get_mushroom(mushroom_id)
	var self_test: Dictionary = data.get("self_test", {})
	var note: String = self_test.get("note", "Earthy taste.")
	var effect: String = self_test.get("effect", "safe")
	var safety := "TOXIC!" if effect == "sick" else "Safe"
	# Sampling uses up this specimen; it can no longer be delivered or tested again.
	remove_mushroom(slot_index)
	set_journal_field(mushroom_id, "safety", safety)
	set_journal_field(mushroom_id, "note", note)
	return {"effect": effect, "note": note, "consumed": true}


func evaluate_npc_delivery(npc_id: String, actor: Node, slot_index: int) -> Dictionary:
	var q: Dictionary = quests_by_npc.get(npc_id, {})
	if slot_index < 0 or slot_index >= inventory.size():
		return {"result": "none", "text": "You don't have a mushroom selected."}

	var item: Dictionary = inventory[slot_index]
	var mush_id: String = item["id"]
	var data := get_mushroom(mush_id)
	var outcome: String = data.get("outcome", "edible")

	remove_mushroom(slot_index)

	if outcome == "lethal":
		dead_npcs[npc_id] = true
		set_journal_field(mush_id, "safety", "TOXIC!")
		if is_instance_valid(actor) and actor.has_method("die"):
			actor.die()
		return {"result": "lethal", "text": q.get("lethal_text", "Oh no... *collapses*")}

	set_journal_field(mush_id, "safety", "Safe")
	if mush_id == q.get("target_mushroom_id", ""):
		completed_quests[npc_id] = true
		set_journal_field(mush_id, "guess", data.get("name", "Verified"))
		return {"result": "success", "text": q.get("success_text", "Thank you!")}

	return {"result": "wrong", "text": q.get("wrong_safe_text", "Not what I needed.")}


func evaluate_goat_feed(actor: Node, slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= inventory.size():
		return {"result": "none", "text": "*Baa?* (No mushroom selected.)"}

	var item: Dictionary = inventory[slot_index]
	var mush_id: String = item["id"]
	var data := get_mushroom(mush_id)
	var outcome: String = data.get("outcome", "edible")
	remove_mushroom(slot_index)

	if outcome == "lethal" or outcome == "toxic":
		set_journal_field(mush_id, "safety", "TOXIC!")
		set_journal_field(mush_id, "note", "Barnaby projectile vomited!")
		if is_instance_valid(actor) and actor.has_method("trigger_vomit"):
			actor.trigger_vomit()
		return {
			"result": "vomit",
			"text": "*GACK!! BLAAARGH!!* Barnaby violently hurls green slime across the dirt, shudders, and glares at you."
		}

	set_journal_field(mush_id, "safety", "Safe")
	set_journal_field(mush_id, "note", "Barnaby ate it happily.")
	if is_instance_valid(actor) and actor.has_method("trigger_happy"):
		actor.trigger_happy()
	return {
		"result": "happy",
		"text": "*Munch munch!* Baa! Barnaby swallows it down and wags his tail. Seems safe!"
	}
