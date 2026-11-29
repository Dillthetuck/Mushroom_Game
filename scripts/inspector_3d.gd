extends Control

signal closed
signal status_posted(text: String)

enum Mode { NONE, CUT, INSPECT, JOURNAL }

const ATTR_OPTIONS := {
	"cap": ["?", "Honeycomb", "Brain-Lobes", "Dotted Tan", "Smooth"],
	"attachment": ["?", "Attached", "Detached Skirt"],
	"underside": ["?", "None", "Spines/Teeth", "White Gills", "Rusty Gills"],
	"ring": ["?", "None", "White Skirt", "Dark Ring"],
	"base": ["?", "Tapered", "Cup / Volva", "Cluster"],
	"guess": ["Unknown", "True Morel", "False Morel", "Hedgehog", "Destroying Angel", "Honey Cluster", "Funeral Bell"],
}

@onready var stage_panel: PanelContainer = $Margin/MainRow/StagePanel
@onready var sub_viewport: SubViewport = $Margin/MainRow/StagePanel/ViewportContainer/SubViewport
@onready var camera_3d: Camera3D = $Margin/MainRow/StagePanel/ViewportContainer/SubViewport/Camera3D
@onready var model_pivot: Node3D = $Margin/MainRow/StagePanel/ViewportContainer/SubViewport/ModelPivot
@onready var stage_hint: Label = $Margin/MainRow/StagePanel/StageOverlay/TopHint

# Cut mini-game controls inside 3D stage
@onready var cut_panel: PanelContainer = $Margin/MainRow/StagePanel/StageOverlay/CutBox
@onready var cut_bar: ColorRect = $Margin/MainRow/StagePanel/StageOverlay/CutBox/VBox/BarRow/CutBar
@onready var green_zone: ColorRect = $Margin/MainRow/StagePanel/StageOverlay/CutBox/VBox/BarRow/CutBar/GreenZone
@onready var knife_marker: ColorRect = $Margin/MainRow/StagePanel/StageOverlay/CutBox/VBox/BarRow/CutBar/KnifeMarker
@onready var strikes_label: Label = $Margin/MainRow/StagePanel/StageOverlay/CutBox/VBox/StrikesLabel
@onready var cut_result_label: Label = $Margin/MainRow/StagePanel/StageOverlay/CutBox/VBox/ResultLabel

# Right-side Field Journal
@onready var journal_panel: PanelContainer = $Margin/MainRow/JournalPanel
@onready var page_nav_row: HBoxContainer = $Margin/MainRow/JournalPanel/Margin/VBox/HeaderRow/PageNav
@onready var page_label: Label = $Margin/MainRow/JournalPanel/Margin/VBox/HeaderRow/PageNav/PageLabel
@onready var specimen_label: Label = $Margin/MainRow/JournalPanel/Margin/VBox/BannerRow/SpecimenLabel
@onready var safety_label: Label = $Margin/MainRow/JournalPanel/Margin/VBox/BannerRow/SafetyLabel
@onready var unseen_label: Label = $Margin/MainRow/JournalPanel/Margin/VBox/UnseenLabel
@onready var attrs_grid: GridContainer = $Margin/MainRow/JournalPanel/Margin/VBox/AttrsGrid
@onready var cap_btn: Button = $Margin/MainRow/JournalPanel/Margin/VBox/AttrsGrid/CapBtn
@onready var attach_btn: Button = $Margin/MainRow/JournalPanel/Margin/VBox/AttrsGrid/AttachBtn
@onready var underside_btn: Button = $Margin/MainRow/JournalPanel/Margin/VBox/AttrsGrid/UndersideBtn
@onready var ring_btn: Button = $Margin/MainRow/JournalPanel/Margin/VBox/AttrsGrid/RingBtn
@onready var base_btn: Button = $Margin/MainRow/JournalPanel/Margin/VBox/AttrsGrid/BaseBtn
@onready var guess_btn: Button = $Margin/MainRow/JournalPanel/Margin/VBox/AttrsGrid/GuessBtn
@onready var note_label: Label = $Margin/MainRow/JournalPanel/Margin/VBox/NoteLabel
@onready var nibble_btn: Button = $Margin/MainRow/JournalPanel/Margin/VBox/FooterRow/NibbleBtn
@onready var drop_btn: Button = $Margin/MainRow/JournalPanel/Margin/VBox/FooterRow/DropBtn

var _mode: Mode = Mode.NONE
var _current_mushroom_id: String = "morel"
var _inspect_slot: int = -1
var _journal_page: int = 0
var _dragging: bool = false

# Cut mini-game state
var _active_spot: Node = null
var _active_data: Dictionary = {}
var _cutting_active: bool = false
var _cut_guard: float = 0.0
var _attempts_used: int = 0
var _knife_t: float = 0.0
var _knife_dir: float = 1.0
var _knife_speed: float = 1.0
var _green_min: float = 0.55
var _green_max: float = 0.85


func _ready() -> void:
	visible = false
	_setup_3d_environment()
	_apply_journal_theme()
	stage_panel.gui_input.connect(_on_stage_gui_input)


func _setup_3d_environment() -> void:
	sub_viewport.own_world_3d = true
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.12, 0.13, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.80, 0.82, 1.0)
	env.ambient_light_energy = 0.65
	world_env.environment = env
	sub_viewport.add_child(world_env)


func _apply_journal_theme() -> void:
	var jbox := StyleBoxFlat.new()
	jbox.bg_color = Color(0.95, 0.85, 0.62, 1.0)
	jbox.border_color = Color(0.32, 0.21, 0.13, 1.0)
	jbox.set_border_width_all(3)
	jbox.set_corner_radius_all(3)
	journal_panel.add_theme_stylebox_override("panel", jbox)

	var sbox := StyleBoxFlat.new()
	sbox.bg_color = Color(0.10, 0.12, 0.13, 1.0)
	sbox.border_color = Color(0.32, 0.21, 0.13, 1.0)
	sbox.set_border_width_all(3)
	sbox.set_corner_radius_all(3)
	stage_panel.add_theme_stylebox_override("panel", sbox)


func _process(delta: float) -> void:
	if not visible:
		return

	# Allow smooth keyboard rotation of the 3D mushroom
	var rot_x := 0.0
	var rot_y := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		rot_y -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		rot_y += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"):
		rot_x -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"):
		rot_x += 1.0

	if rot_x != 0.0 or rot_y != 0.0:
		model_pivot.rotation.y += rot_y * 2.2 * delta
		model_pivot.rotation.x = clampf(model_pivot.rotation.x + rot_x * 2.0 * delta, -1.35, 1.35)

	if _mode == Mode.CUT and _cutting_active:
		if _cut_guard > 0.0:
			_cut_guard -= delta
		_knife_t += _knife_dir * _knife_speed * delta
		if _knife_t >= 1.0:
			_knife_t = 1.0
			_knife_dir = -1.0
		elif _knife_t <= 0.0:
			_knife_t = 0.0
			_knife_dir = 1.0
		_update_knife_visual()



func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			close()
			get_viewport().set_input_as_handled()
		elif _mode == Mode.CUT and event.keycode in [KEY_SPACE, KEY_E, KEY_ENTER] and _cutting_active and _cut_guard <= 0.0:
			_attempt_cut()
			get_viewport().set_input_as_handled()
		elif _mode == Mode.INSPECT and event.keycode in [KEY_I, KEY_E]:
			close()
			get_viewport().set_input_as_handled()
		elif _mode == Mode.JOURNAL and event.keycode in [KEY_J, KEY_E]:
			close()
			get_viewport().set_input_as_handled()


func _on_stage_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_3d.position.z = clampf(camera_3d.position.z - 0.18, 1.4, 3.2)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_3d.position.z = clampf(camera_3d.position.z + 0.18, 1.4, 3.2)
	elif event is InputEventMouseMotion and _dragging:
		model_pivot.rotation.y += event.relative.x * 0.012
		model_pivot.rotation.x = clampf(model_pivot.rotation.x + event.relative.y * 0.012, -1.35, 1.35)


func open_cut(spot: Node, data: Dictionary) -> void:
	_mode = Mode.CUT
	GameState.ui_locked = true
	_active_spot = spot
	_active_data = data
	_current_mushroom_id = data.get("id", "morel")
	_attempts_used = 0
	_cutting_active = true
	_cut_guard = 0.18
	_knife_t = 0.05
	_knife_dir = 1.0

	var harvest: Dictionary = data.get("harvest", {})
	_knife_speed = float(harvest.get("knife_speed", 1.0)) * 1.15
	var zone_ratio := clampf(float(harvest.get("green_zone_ratio", 0.28)), 0.14, 0.45)
	var center := 0.68
	_green_min = clampf(center - zone_ratio * 0.5, 0.10, 0.90 - zone_ratio)
	_green_max = _green_min + zone_ratio

	_spawn_3d_mushroom(_current_mushroom_id, true)
	_reset_view()

	cut_panel.visible = true
	page_nav_row.visible = false
	nibble_btn.visible = false
	drop_btn.visible = false
	cut_result_label.text = ""
	strikes_label.text = "Strikes left: 2"
	stage_hint.text = "STALK CUT: Hit [SPACE] or [E] inside green  |  Drag to inspect 3D"

	visible = true
	call_deferred("_layout_green_zone")
	_refresh_journal_panel()


func open_inspect(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= GameState.inventory.size():
		return
	_mode = Mode.INSPECT
	GameState.ui_locked = true
	_inspect_slot = slot_index
	_current_mushroom_id = GameState.inventory[slot_index]["id"]

	_spawn_3d_mushroom(_current_mushroom_id, false)
	_reset_view()

	cut_panel.visible = false
	page_nav_row.visible = false
	nibble_btn.visible = true
	nibble_btn.text = "Nibble (uses up)"
	nibble_btn.tooltip_text = "Uses up this specimen to record its safety. You cannot deliver it afterward."
	drop_btn.visible = true
	stage_hint.text = "DRAG / WASD TO ROTATE 360° (TILT UP TO CHECK UNDER CAP)  |  SCROLL ZOOM"

	visible = true
	_refresh_journal_panel()
	_refresh_inspect_quality()


func open_journal(start_page: int = -1) -> void:
	_mode = Mode.JOURNAL
	GameState.ui_locked = true
	_inspect_slot = -1
	if start_page >= 0:
		_journal_page = start_page
	else:
		# Default to currently selected satchel mushroom if holding one
		var item := GameState.get_selected_item()
		if not item.is_empty():
			var idx := GameState.MUSHROOM_IDS_BY_INDEX.find(item["id"])
			if idx >= 0:
				_journal_page = idx

	cut_panel.visible = false
	page_nav_row.visible = true
	nibble_btn.visible = false
	drop_btn.visible = false
	stage_hint.text = "FIELD JOURNAL: Drag to inspect seen 3D specimens  |  Log traits on right"

	visible = true
	_load_journal_page(_journal_page)


func _load_journal_page(page_idx: int) -> void:
	var total := GameState.MUSHROOM_IDS_BY_INDEX.size()
	_journal_page = posmod(page_idx, total)
	_current_mushroom_id = GameState.MUSHROOM_IDS_BY_INDEX[_journal_page]
	page_label.text = "%d / %d" % [_journal_page + 1, total]

	var entry := GameState.get_journal_entry(_current_mushroom_id)
	if entry.get("seen", false):
		_spawn_3d_mushroom(_current_mushroom_id, false)
		_reset_view()
	else:
		_clear_3d_mushroom()
	_refresh_journal_panel()


func _clear_3d_mushroom() -> void:
	for child in model_pivot.get_children():
		child.queue_free()


func _spawn_3d_mushroom(mushroom_id: String, show_soil: bool) -> void:
	_clear_3d_mushroom()
	var node := Mushroom3DFactory.build_mushroom_node(mushroom_id, show_soil)
	model_pivot.add_child(node)


func _reset_view() -> void:
	model_pivot.rotation = Vector3(0.24, 0.35, 0.0)
	camera_3d.position = Vector3(0.0, 0.05, 2.35)


func _layout_green_zone() -> void:
	var h := cut_bar.size.y
	if h <= 0.0:
		h = 156.0
	green_zone.position.y = _green_min * h
	green_zone.size.y = (_green_max - _green_min) * h
	_update_knife_visual()


func _update_knife_visual() -> void:
	var h := cut_bar.size.y
	if h <= 0.0:
		h = 156.0
	knife_marker.position.y = clampf(_knife_t * h - knife_marker.size.y * 0.5, 0.0, h - knife_marker.size.y)


func _attempt_cut() -> void:
	if not _cutting_active:
		return

	if _knife_t >= _green_min and _knife_t <= _green_max:
		_cutting_active = false
		var quality := "Fresh" if _attempts_used == 0 else "Bruised"
		cut_result_label.add_theme_color_override("font_color", Color(0.45, 0.95, 0.45))
		cut_result_label.text = "Clean cut!" if quality == "Fresh" else "Bruised cut!"

		GameState.add_mushroom(_current_mushroom_id, quality)
		if is_instance_valid(_active_spot):
			_active_spot.consume()
		status_posted.emit("Harvested specimen (%s). Spin 3D model to inspect traits!" % quality)

		await get_tree().create_timer(0.45).timeout
		if visible and _mode == Mode.CUT:
			# Smoothly transition into 3D Inspection of the mushroom you just cut!
			open_inspect(GameState.selected_slot)
	else:
		_attempts_used += 1
		if _attempts_used == 1:
			strikes_label.text = "Strikes left: 1"
			cut_result_label.add_theme_color_override("font_color", Color(0.95, 0.65, 0.25))
			cut_result_label.text = "Missed!"
		else:
			_cutting_active = false
			strikes_label.text = "Strikes left: 0"
			cut_result_label.add_theme_color_override("font_color", Color(0.95, 0.30, 0.30))
			cut_result_label.text = "Crushed!"
			if is_instance_valid(_active_spot):
				_active_spot.consume()
			status_posted.emit("You ruined the mushroom with 2 missed cuts.")
			await get_tree().create_timer(0.60).timeout
			if visible and _mode == Mode.CUT:
				close()


func _refresh_inspect_quality() -> void:
	if _inspect_slot < 0 or _inspect_slot >= GameState.inventory.size():
		return
	var item: Dictionary = GameState.inventory[_inspect_slot]
	var num := int(GameState.get_journal_entry(_current_mushroom_id).get("slot_num", 1))
	specimen_label.text = "SPECIMEN #%d  |  %s" % [num, item["quality"]]


func _refresh_journal_panel() -> void:
	var entry := GameState.get_journal_entry(_current_mushroom_id)
	var seen: bool = entry.get("seen", false)
	var num: int = int(entry.get("slot_num", 1))

	if _mode == Mode.CUT:
		specimen_label.text = "SPECIMEN #%d  |  Harvesting" % num
	elif _mode == Mode.JOURNAL:
		specimen_label.text = "ENTRY #%d  |  %s" % [num, entry.get("guess", "Unknown")]

	var safety: String = entry.get("safety", "Untested")
	safety_label.text = safety
	match safety:
		"Safe":
			safety_label.add_theme_color_override("font_color", Color(0.16, 0.50, 0.16))
		"TOXIC!":
			safety_label.add_theme_color_override("font_color", Color(0.75, 0.12, 0.12))
		_:
			safety_label.add_theme_color_override("font_color", Color(0.35, 0.28, 0.20))

	var show_fields := seen or _mode != Mode.JOURNAL
	unseen_label.visible = not show_fields
	attrs_grid.visible = show_fields
	note_label.visible = show_fields

	cap_btn.text = entry.get("cap", "?")
	attach_btn.text = entry.get("attachment", "?")
	underside_btn.text = entry.get("underside", "?")
	ring_btn.text = entry.get("ring", "?")
	base_btn.text = entry.get("base", "?")
	guess_btn.text = entry.get("guess", "Unknown")

	var n: String = entry.get("note", "")
	if _mode == Mode.CUT:
		note_label.text = n if n != "" else "Check stalk & cap before cutting."
	else:
		note_label.text = ("Note: " + n) if n != "" else "Click attributes above to log what you observe on the 3D model."


func _cycle_attr(key: String) -> void:
	var opts: Array = ATTR_OPTIONS.get(key, ["?"])
	var entry := GameState.get_journal_entry(_current_mushroom_id)
	var cur: String = entry.get(key, opts[0])
	var idx := opts.find(cur)
	var next_val: String = opts[(idx + 1) % opts.size()]
	GameState.set_journal_field(_current_mushroom_id, key, next_val)
	_refresh_journal_panel()


func close() -> void:
	_cutting_active = false
	_dragging = false
	_active_spot = null
	_inspect_slot = -1
	_mode = Mode.NONE
	visible = false
	GameState.ui_locked = false
	closed.emit()


func _on_cut_btn_pressed() -> void:
	if _mode == Mode.CUT and _cutting_active and _cut_guard <= 0.0:
		_attempt_cut()


func _on_cancel_cut_pressed() -> void:
	close()


func _on_reset_view_pressed() -> void:
	_reset_view()


func _on_prev_page_pressed() -> void:
	if _mode == Mode.JOURNAL:
		_load_journal_page(_journal_page - 1)


func _on_next_page_pressed() -> void:
	if _mode == Mode.JOURNAL:
		_load_journal_page(_journal_page + 1)


func _on_cap_btn_pressed() -> void:
	_cycle_attr("cap")


func _on_attach_btn_pressed() -> void:
	_cycle_attr("attachment")


func _on_underside_btn_pressed() -> void:
	_cycle_attr("underside")


func _on_ring_btn_pressed() -> void:
	_cycle_attr("ring")


func _on_base_btn_pressed() -> void:
	_cycle_attr("base")


func _on_guess_btn_pressed() -> void:
	_cycle_attr("guess")


func _on_nibble_btn_pressed() -> void:
	if _inspect_slot < 0 or _inspect_slot >= GameState.inventory.size():
		return
	var res := GameState.record_self_test(_inspect_slot)
	if res.get("consumed", false):
		var page := GameState.MUSHROOM_IDS_BY_INDEX.find(_current_mushroom_id)
		open_journal(page)
	else:
		_refresh_journal_panel()
	status_posted.emit(res.get("note", "Tasted specimen."))


func _on_drop_btn_pressed() -> void:
	var idx := _inspect_slot
	close()
	GameState.remove_mushroom(idx)
	status_posted.emit("Discarded specimen.")


func _on_close_btn_pressed() -> void:
	close()
