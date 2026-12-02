extends CanvasLayer

const READER_SCRIPT = preload("res://mods-unpacked/Fish-MineMap/map/map_data_reader.gd")
const MINI_MAP_SCRIPT = preload("res://mods-unpacked/Fish-MineMap/map/mini_map.gd")
const FULL_MAP_SCRIPT = preload("res://mods-unpacked/Fish-MineMap/map/full_map.gd")
const REFRESH_INTERVAL: float = 0.2
const MINI_MAP_WIDTH: float = 248.0
const MINI_MAP_HEIGHT: float = 300.0
const MINI_MAP_MARGIN: float = 22.0
const MINI_MAP_TOP: float = 60.0

var reader
var mini_map
var full_map
var snapshot: Dictionary = {}
var refresh_remaining: float = 0.0


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	reader = READER_SCRIPT.new()
	_build_ui()
	_refresh()
	set_process(true)


func _process(delta: float) -> void:
	if GameWorld.paused:
		if full_map.visible:
			close_full_map()
		mini_map.hide()
		return
	if not full_map.visible:
		mini_map.show()

	refresh_remaining -= delta
	if refresh_remaining > 0.0:
		return
	refresh_remaining = REFRESH_INTERVAL
	_refresh()


func _input(event: InputEvent) -> void:
	if GameWorld.paused:
		return
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	var is_m_key: bool = key_event.keycode == KEY_M or key_event.physical_keycode == KEY_M
	var is_escape_key: bool = key_event.keycode == KEY_ESCAPE or key_event.physical_keycode == KEY_ESCAPE

	if is_m_key:
		if full_map.visible:
			close_full_map()
			get_viewport().set_input_as_handled()
		elif _can_open_map():
			open_full_map()
			get_viewport().set_input_as_handled()
	elif is_escape_key and full_map.visible:
		close_full_map()
		get_viewport().set_input_as_handled()


func open_full_map() -> void:
	if not _can_open_map():
		return
	_refresh()
	mini_map.hide()
	full_map.open_map(snapshot)


func close_full_map() -> void:
	full_map.close_map()
	mini_map.show()


func get_debug_state() -> Dictionary:
	var cells: Dictionary = snapshot.get("cells", {})
	var players: Array = snapshot.get("players", [])
	var domes: Array = snapshot.get("domes", [])
	var full_canvas = full_map.map_canvas
	return {
		"cells": cells.size(),
		"players": players.size(),
		"domes": domes.size(),
		"bounds": snapshot.get("bounds", Rect2i()),
		"mini_visible": mini_map.visible,
		"full_visible": full_map.visible,
		"mini_cell_pixels": mini_map.map_canvas.get_cell_pixels(),
		"full_cell_pixels": full_canvas.get_cell_pixels(),
		"mini_rendered_cells": mini_map.map_canvas.get_rendered_cell_count(),
		"full_rendered_cells": full_canvas.get_rendered_cell_count(),
		"mini_size": mini_map.size,
		"mini_canvas_size": mini_map.map_canvas.size,
		"full_canvas_size": full_canvas.size,
	}


func _can_open_map() -> bool:
	if GameWorld.paused or not StageManager.isInLevel():
		return false
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return false
	return is_instance_valid(Level.map)


func _refresh() -> void:
	if not is_instance_valid(Level.map):
		return
	snapshot = reader.read(Level.map)
	mini_map.sync(snapshot)
	if full_map.visible:
		full_map.sync(snapshot)


func _build_ui() -> void:
	var root: Control = Control.new()
	root.name = "ScreenRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	mini_map = MINI_MAP_SCRIPT.new()
	mini_map.name = "MiniMap"
	mini_map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mini_map.offset_left = -MINI_MAP_MARGIN - MINI_MAP_WIDTH
	mini_map.offset_top = MINI_MAP_TOP
	mini_map.offset_right = -MINI_MAP_MARGIN
	mini_map.offset_bottom = MINI_MAP_TOP + MINI_MAP_HEIGHT
	mini_map.open_requested.connect(open_full_map)
	root.add_child(mini_map)

	full_map = FULL_MAP_SCRIPT.new()
	full_map.name = "FullMap"
	full_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full_map.visible = false
	root.add_child(full_map)
