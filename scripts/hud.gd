extends CanvasLayer

const CharacterArt = preload("res://scripts/character_art.gd")

const SMALL_TEX := preload("res://assets/sprites/mushrooms/mushrooms_sheet.png")
const PORTRAITS_TEX := preload("res://assets/sprites/ui/portraits.png")

@onready var status_label: Label = $StatusLabel
@onready var satchel_panel: PanelContainer = $SatchelPanel
@onready var slot_container: HBoxContainer = $SatchelPanel/MarginContainer/SlotRow
@onready var journal_button: Button = $JournalButton
@onready var hint_label: Label = $HintLabel
@onready var inspector_3d: Control = $Inspector3D

# Stardew-style Dialogue Box UI
@onready var dialogue_overlay: Control = $DialogueOverlay
@onready var dialogue_panel: PanelContainer = $DialogueOverlay/DialogueBox
@onready var dialogue_text_label: Label = $DialogueOverlay/DialogueBox/Margin/HBox/LeftCol/BodyLabel
@onready var dialogue_continue_label: Label = $DialogueOverlay/DialogueBox/Margin/HBox/LeftCol/FooterRow/ContinueHint
@onready var dialogue_actions_row: HBoxContainer = $DialogueOverlay/DialogueBox/Margin/HBox/LeftCol/FooterRow/ActionsRow
@onready var give_button: Button = $DialogueOverlay/DialogueBox/Margin/HBox/LeftCol/FooterRow/ActionsRow/GiveButton
@onready var secondary_button: Button = $DialogueOverlay/DialogueBox/Margin/HBox/LeftCol/FooterRow/ActionsRow/SecondaryButton
@onready var leave_button: Button = $DialogueOverlay/DialogueBox/Margin/HBox/LeftCol/FooterRow/ActionsRow/LeaveButton
@onready var portrait_rect: TextureRect = $DialogueOverlay/DialogueBox/Margin/HBox/RightCol/PortraitFrame/PortraitRect
@onready var speaker_label: Label = $DialogueOverlay/DialogueBox/Margin/HBox/RightCol/SpeakerLabel

var _status_timer: float = 0.0
var _slot_buttons: Array[Button] = []

# Dialogue state
var _dlg_kind: String = ""
var _dlg_actor: Node = null
var _dlg_lines: Array = []
var _dlg_index: int = 0
var _dlg_full_text: String = ""
var _dlg_visible_chars: float = 0.0
var _dlg_typing: bool = false
var _dlg_allow_actions: bool = false
var _dlg_input_guard: float = 0.0


func _ready() -> void:
	dialogue_overlay.visible = false
	status_label.text = ""
	_apply_stardew_dialogue_theme()
	_build_satchel_slots()
	$PlayerProfile/Portrait.texture = CharacterArt.portrait("player")

	GameState.inventory_changed.connect(_refresh_satchel)
	GameState.selection_changed.connect(_on_selection_changed)
	GameState.cut_requested.connect(_on_cut_requested)
	GameState.inspect_requested.connect(_on_inspect_requested)
	GameState.journal_requested.connect(_on_journal_requested)
	GameState.dialogue_requested.connect(_open_dialogue)
	GameState.status_message.connect(_show_status)

	inspector_3d.status_posted.connect(_show_status)
	inspector_3d.closed.connect(_on_inspector_closed)

	_refresh_satchel()


func _apply_stardew_dialogue_theme() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.95, 0.85, 0.62, 1.0)
	box.border_color = Color(0.32, 0.21, 0.13, 1.0)
	box.set_border_width_all(4)
	box.set_corner_radius_all(3)
	box.shadow_color = Color(0.10, 0.07, 0.08, 0.55)
	box.shadow_size = 3
	dialogue_panel.add_theme_stylebox_override("panel", box)


func _process(delta: float) -> void:
	if _status_timer > 0.0:
		_status_timer -= delta
		if _status_timer <= 0.0:
			status_label.text = ""

	if dialogue_overlay.visible:
		if _dlg_input_guard > 0.0:
			_dlg_input_guard -= delta
		if _dlg_typing:
			_dlg_visible_chars += delta * 55.0
			var count := int(_dlg_visible_chars)
			if count >= _dlg_full_text.length():
				dialogue_text_label.visible_characters = -1
				_dlg_typing = false
				_refresh_dialogue_footer()
			else:
				dialogue_text_label.visible_characters = count



func _unhandled_input(event: InputEvent) -> void:
	if not dialogue_overlay.visible:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_close_dialogue()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_SPACE, KEY_E, KEY_ENTER] and _dlg_input_guard <= 0.0:
			_advance_dialogue()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _dlg_input_guard <= 0.0:
		if _dlg_typing or _dlg_index < _dlg_lines.size() - 1 or not _dlg_allow_actions:
			_advance_dialogue()
			get_viewport().set_input_as_handled()


func _build_satchel_slots() -> void:
	for child in slot_container.get_children():
		child.queue_free()
	_slot_buttons.clear()

	for i in range(GameState.MAX_SLOTS):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(42, 42)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_on_slot_pressed.bind(i))

		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.position = Vector2(5, 4)
		icon.size = Vector2(32, 32)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(icon)

		var q_lbl := Label.new()
		q_lbl.name = "QLabel"
		q_lbl.position = Vector2(3, 1)
		q_lbl.add_theme_font_size_override("font_size", 9)
		q_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(q_lbl)

		var tag_lbl := Label.new()
		tag_lbl.name = "TagLabel"
		tag_lbl.position = Vector2(22, 1)
		tag_lbl.add_theme_font_size_override("font_size", 8)
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(tag_lbl)

		slot_container.add_child(btn)
		_slot_buttons.append(btn)


func _on_slot_pressed(idx: int) -> void:
	if GameState.ui_locked:
		return
	if idx < GameState.inventory.size():
		GameState.select_slot(idx)
		GameState.request_inspect(idx)


func _on_selection_changed(_idx: int) -> void:
	_refresh_satchel()


func _refresh_satchel() -> void:
	for i in range(_slot_buttons.size()):
		var btn := _slot_buttons[i]
		var icon := btn.get_node("Icon") as TextureRect
		var q_lbl := btn.get_node("QLabel") as Label
		var tag_lbl := btn.get_node("TagLabel") as Label

		var is_selected := (i == GameState.selected_slot)
		btn.modulate = Color(1.15, 1.1, 0.85, 1.0) if is_selected else Color(0.85, 0.85, 0.85, 1.0)

		if i < GameState.inventory.size():
			var item: Dictionary = GameState.inventory[i]
			var atlas := AtlasTexture.new()
			atlas.atlas = SMALL_TEX
			atlas.region = Rect2(int(item["sprite_index"]) * 16, 0, 16, 16)
			icon.texture = atlas

			var q: String = item["quality"]
			q_lbl.text = q.substr(0, 1)
			match q:
				"Fresh":
					q_lbl.add_theme_color_override("font_color", Color(0.55, 0.95, 0.45))
				"Bruised":
					q_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.30))
				_:
					q_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))

			var entry := GameState.get_journal_entry(item["id"])
			var safety: String = entry.get("safety", "Untested")
			if safety == "TOXIC!":
				tag_lbl.text = "!"
				tag_lbl.add_theme_color_override("font_color", Color(0.95, 0.30, 0.30))
			elif safety == "Safe":
				tag_lbl.text = "OK"
				tag_lbl.add_theme_color_override("font_color", Color(0.55, 0.95, 0.45))
			else:
				tag_lbl.text = "#%d" % int(entry.get("slot_num", i + 1))
				tag_lbl.add_theme_color_override("font_color", Color(0.86, 0.84, 0.72))

		else:
			icon.texture = null
			q_lbl.text = ""
			tag_lbl.text = ""



func _show_status(text: String) -> void:
	status_label.text = text
	_status_timer = 3.8


func _set_world_hud_visible(show_hud: bool) -> void:
	$PlayerProfile.visible = show_hud
	satchel_panel.visible = show_hud
	journal_button.visible = show_hud
	hint_label.visible = show_hud


func _on_cut_requested(spot: Node, data: Dictionary) -> void:
	_set_world_hud_visible(false)
	inspector_3d.open_cut(spot, data)


func _on_inspect_requested(slot_index: int) -> void:
	_set_world_hud_visible(false)
	inspector_3d.open_inspect(slot_index)


func _on_journal_requested() -> void:
	_set_world_hud_visible(false)
	inspector_3d.open_journal()


func _on_inspector_closed() -> void:
	_set_world_hud_visible(true)


func _on_journal_button_pressed() -> void:
	GameState.request_journal()


# ------------------------------------------------------------------
# Stardew-Style Dialogue Box (NPC Quests & Goat Testing)
# ------------------------------------------------------------------
func _open_dialogue(ctx: Dictionary) -> void:
	GameState.ui_locked = true
	_dlg_kind = ctx.get("kind", "goat")
	_dlg_actor = ctx.get("actor", null)
	_dlg_lines.clear()
	_dlg_index = 0
	_dlg_allow_actions = false
	_dlg_input_guard = 0.15

	_set_world_hud_visible(false)

	if _dlg_kind == "villager":
		speaker_label.text = ctx.get("speaker_name", "Villager")
		portrait_rect.texture = CharacterArt.portrait(ctx.get("appearance_id", "elder"))
		for line in ctx.get("lines", ["Good morning!"]):
			_dlg_lines.append(str(line))
	elif _dlg_kind == "goat":
		var g: Dictionary = GameState.goat_dialogue
		speaker_label.text = g.get("speaker_name", "Barnaby the Goat")
		_set_portrait(int(g.get("portrait_index", 2)))
		for line in g.get("greeting_lines", ["*Baa?*"]):
			_dlg_lines.append(str(line))
		_dlg_allow_actions = true
	else:
		var q: Dictionary = GameState.quests_by_npc.get(_dlg_kind, {})
		var sp_name: String = q.get("speaker_name", "Villager")
		speaker_label.text = sp_name
		portrait_rect.texture = CharacterArt.portrait(_dlg_kind)

		if GameState.dead_npcs.get(_dlg_kind, false):
			_dlg_lines.append("%s lies motionless on the cobblestones. The guild door is silent." % sp_name)
			_dlg_allow_actions = false
		elif GameState.completed_quests.get(_dlg_kind, false):
			for line in q.get("completed_lines", ["Thank you again!"]):
				_dlg_lines.append(str(line))
			_dlg_allow_actions = false
		elif not GameState.talked_npcs.get(_dlg_kind, false):
			GameState.talked_npcs[_dlg_kind] = true
			for line in q.get("intro_lines", ["Bring me a mushroom."]):
				_dlg_lines.append(str(line))
			_dlg_allow_actions = true
		else:
			for line in q.get("reminder_lines", ["Still looking?"]):
				_dlg_lines.append(str(line))
			_dlg_allow_actions = true

	dialogue_overlay.visible = true
	_start_line(0)


func _set_portrait(index: int) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = PORTRAITS_TEX
	atlas.region = Rect2(clampi(index, 0, 2) * 32, 0, 32, 32)
	portrait_rect.texture = atlas


func _start_line(idx: int) -> void:
	_dlg_index = idx
	_dlg_full_text = _dlg_lines[idx] if idx < _dlg_lines.size() else ""
	_dlg_visible_chars = 0.0
	_dlg_typing = true
	dialogue_text_label.text = _dlg_full_text
	dialogue_text_label.visible_characters = 0
	dialogue_actions_row.visible = false
	dialogue_continue_label.visible = false


func _advance_dialogue() -> void:
	if _dlg_typing:
		dialogue_text_label.visible_characters = -1
		_dlg_typing = false
		_refresh_dialogue_footer()
		return

	if _dlg_index < _dlg_lines.size() - 1:
		_start_line(_dlg_index + 1)
	elif not _dlg_allow_actions:
		_close_dialogue()


func _refresh_dialogue_footer() -> void:
	var is_last := (_dlg_index >= _dlg_lines.size() - 1)
	if not is_last:
		dialogue_actions_row.visible = false
		dialogue_continue_label.visible = true
		dialogue_continue_label.text = "[SPACE / E] Next >"
		return

	if _dlg_allow_actions:
		dialogue_continue_label.visible = false
		dialogue_actions_row.visible = true

		var has_item := not GameState.inventory.is_empty()
		give_button.visible = has_item
		if has_item:
			var item := GameState.get_selected_item()
			var slot_num := GameState.selected_slot + 1
			var entry := GameState.get_journal_entry(item["id"])
			var tag: String = entry.get("guess", "Unknown")
			var label_tag: String = tag if tag != "Unknown" else ("#" + str(entry.get("slot_num", slot_num)))
			if _dlg_kind == "goat":
				give_button.text = "Feed %s (%s)" % [label_tag, item["quality"]]
			else:
				give_button.text = "Give %s (%s)" % [label_tag, item["quality"]]

		secondary_button.visible = (_dlg_kind == "goat")
		secondary_button.text = "Pat"
		leave_button.text = "Leave"
	else:
		dialogue_actions_row.visible = false
		dialogue_continue_label.visible = true
		dialogue_continue_label.text = "[SPACE / E] Close"


func _show_outcome_line(text: String, keep_actions: bool = false) -> void:
	_dlg_lines = [text]
	_dlg_allow_actions = keep_actions
	_start_line(0)


func _on_give_button_pressed() -> void:
	if GameState.inventory.is_empty():
		return
	var slot := GameState.selected_slot
	if _dlg_kind == "goat":
		var res := GameState.evaluate_goat_feed(_dlg_actor, slot)
		_show_outcome_line(res.get("text", "*Baa!*"), false)
		if res.get("result", "") == "vomit":
			_show_status("Barnaby projectile vomited! Journal updated with TOXIC warning.")
	else:
		var res := GameState.evaluate_npc_delivery(_dlg_kind, _dlg_actor, slot)
		var outcome: String = res.get("result", "")
		_show_outcome_line(res.get("text", ""), false)
		if outcome == "success":
			_show_status("Quest complete for %s!" % GameState.quests_by_npc[_dlg_kind].get("guild_name", "Guild"))
		elif outcome == "lethal":
			_show_status("%s died from a toxic mushroom!" % GameState.quests_by_npc[_dlg_kind].get("speaker_name", "Villager"))


func _on_secondary_button_pressed() -> void:
	if _dlg_kind == "goat":
		if is_instance_valid(_dlg_actor) and _dlg_actor.has_method("trigger_happy"):
			_dlg_actor.trigger_happy()
		_show_outcome_line(GameState.goat_dialogue.get("pat_text", "*Baa!*"), false)


func _on_leave_button_pressed() -> void:
	_close_dialogue()


func _close_dialogue() -> void:
	dialogue_overlay.visible = false
	_dlg_actor = null
	_set_world_hud_visible(true)
	GameState.ui_locked = false
