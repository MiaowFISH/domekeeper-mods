extends Control

const STYLE = preload("res://mods-unpacked/Fish-MineMap/map/map_ui_style.gd")
const MAP_CANVAS_SCRIPT = preload("res://mods-unpacked/Fish-MineMap/map/map_canvas.gd")

var map_canvas
var empty_label: Label
var count_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


func open_map(snapshot: Dictionary) -> void:
	visible = true
	sync(snapshot)


func close_map() -> void:
	visible = false


func is_open() -> bool:
	return visible


func sync(snapshot: Dictionary) -> void:
	if map_canvas == null:
		return
	map_canvas.sync(snapshot)
	var cells: Dictionary = snapshot.get("cells", {})
	count_label.text = "%d EXPLORED CELLS" % cells.size()
	empty_label.visible = cells.is_empty()


func _build() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.005, 0.011, 0.014, 0.86)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var margins: MarginContainer = MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 72)
	margins.add_theme_constant_override("margin_top", 52)
	margins.add_theme_constant_override("margin_right", 72)
	margins.add_theme_constant_override("margin_bottom", 52)
	margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margins)

	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", STYLE.panel_style(STYLE.COLOR_PANEL, STYLE.COLOR_BORDER, 2, 26))
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	margins.add_child(frame)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	frame.add_child(content)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	content.add_child(header)

	var title: Label = STYLE.make_label("MINE MAP", 32, STYLE.COLOR_TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var key_hint: Label = STYLE.make_label("[M] CLOSE", 18, STYLE.COLOR_ACCENT)
	key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(key_hint)

	var subtitle: Label = STYLE.make_label("EXPLORED AREAS ONLY  /  GAME CONTINUES WHILE OPEN", 13, STYLE.COLOR_MUTED)
	content.add_child(subtitle)
	content.add_child(STYLE.make_rule(STYLE.COLOR_BORDER_SOFT))

	var map_frame: PanelContainer = PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_theme_stylebox_override("panel", STYLE.panel_style(STYLE.COLOR_PANEL_INSET, STYLE.COLOR_BORDER_SOFT, 1, 8))
	content.add_child(map_frame)

	var map_host: Control = Control.new()
	map_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.add_child(map_host)

	map_canvas = MAP_CANVAS_SCRIPT.new()
	map_canvas.name = "MapCanvas"
	map_canvas.max_cell_pixels = 22.0
	map_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_host.add_child(map_canvas)

	empty_label = STYLE.make_label("NO EXPLORED MAP DATA", 20, STYLE.COLOR_MUTED)
	empty_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	map_host.add_child(empty_label)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 18)
	content.add_child(footer)

	var accent: ColorRect = ColorRect.new()
	accent.color = STYLE.COLOR_ACCENT
	accent.custom_minimum_size = Vector2(10, 10)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(accent)

	var player_legend: Label = STYLE.make_label("YOU", 13, STYLE.COLOR_TEXT)
	footer.add_child(player_legend)

	var dome_mark: ColorRect = ColorRect.new()
	dome_mark.color = STYLE.COLOR_DOME
	dome_mark.custom_minimum_size = Vector2(9, 9)
	dome_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dome_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(dome_mark)

	var dome_legend: Label = STYLE.make_label("DOME", 13, STYLE.COLOR_TEXT)
	footer.add_child(dome_legend)

	count_label = STYLE.make_label("0 EXPLORED CELLS", 13, STYLE.COLOR_MUTED)
	count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.add_child(count_label)
