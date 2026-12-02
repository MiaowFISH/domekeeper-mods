extends PanelContainer

signal open_requested

const STYLE = preload("res://mods-unpacked/Fish-MineMap/map/map_ui_style.gd")
const MAP_CANVAS_SCRIPT = preload("res://mods-unpacked/Fish-MineMap/map/map_canvas.gd")

var map_canvas
var empty_label: Label
var count_label: Label


func _ready() -> void:
	custom_minimum_size = Vector2(248, 300)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("panel", STYLE.panel_style(STYLE.COLOR_PANEL, STYLE.COLOR_BORDER, 2, 12))
	gui_input.connect(_on_gui_input)
	_build()


func sync(snapshot: Dictionary) -> void:
	if map_canvas == null:
		return
	map_canvas.sync(snapshot)
	var cells: Dictionary = snapshot.get("cells", {})
	count_label.text = "EXPLORED %d" % cells.size()
	empty_label.visible = cells.is_empty()


func _build() -> void:
	var content: VBoxContainer = VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 6)
	add_child(content)

	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 8)
	content.add_child(header)

	var title: Label = STYLE.make_label("MINE MAP", 16, STYLE.COLOR_TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var key_hint: Label = STYLE.make_label("[M]", 14, STYLE.COLOR_ACCENT)
	key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(key_hint)

	content.add_child(STYLE.make_rule(STYLE.COLOR_BORDER_SOFT))

	var map_frame: PanelContainer = PanelContainer.new()
	map_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_theme_stylebox_override("panel", STYLE.panel_style(STYLE.COLOR_PANEL_INSET, STYLE.COLOR_BORDER_SOFT, 1, 4))
	content.add_child(map_frame)

	var map_host: Control = Control.new()
	map_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.add_child(map_host)

	map_canvas = MAP_CANVAS_SCRIPT.new()
	map_canvas.name = "MapCanvas"
	map_canvas.max_cell_pixels = 9.0
	map_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_host.add_child(map_canvas)

	empty_label = STYLE.make_label("AWAITING MAP", 13, STYLE.COLOR_MUTED)
	empty_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	map_host.add_child(empty_label)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", 8)
	content.add_child(footer)

	count_label = STYLE.make_label("EXPLORED 0", 11, STYLE.COLOR_MUTED)
	count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(count_label)

	var click_hint: Label = STYLE.make_label("CLICK TO OPEN", 10, STYLE.COLOR_MUTED)
	click_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.add_child(click_hint)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			open_requested.emit()
