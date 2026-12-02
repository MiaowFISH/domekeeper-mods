extends Control

const STYLE = preload("res://mods-unpacked/Fish-MineMap/map/map_ui_style.gd")

var cell_pixels: float = 4.0
var map_origin: Vector2 = Vector2.ZERO
var bounds_position: Vector2i = Vector2i.ZERO
var players: Array[Vector2i] = []
var domes: Array[Vector2i] = []
var pulse_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func _process(delta: float) -> void:
	pulse_time += delta
	if is_visible_in_tree():
		queue_redraw()


func sync(snapshot: Dictionary) -> void:
	players.clear()
	for raw_player in snapshot.get("players", []):
		players.append(Vector2i(raw_player))
	domes.clear()
	for raw_dome in snapshot.get("domes", []):
		domes.append(Vector2i(raw_dome))
	queue_redraw()


func apply_layout(new_origin: Vector2, new_cell_pixels: float, new_bounds_position: Vector2i) -> void:
	map_origin = new_origin
	cell_pixels = new_cell_pixels
	bounds_position = new_bounds_position
	queue_redraw()


func _draw() -> void:
	for dome_cell: Vector2i in domes:
		_draw_dome(to_map_pixel(dome_cell))
	for player_cell: Vector2i in players:
		_draw_player(to_map_pixel(player_cell))


func _draw_player(center: Vector2) -> void:
	var radius: float = clampf(cell_pixels * 1.15, 2.5, 7.5)
	var pulse: float = 0.5 + 0.5 * sin(pulse_time * 4.4)
	var ring_radius: float = radius + 2.0 + pulse * maxf(1.5, radius * 0.55)
	draw_circle(center, ring_radius, Color(STYLE.COLOR_ACCENT, 0.10 + pulse * 0.12))
	draw_circle(center, radius + 1.8, Color(STYLE.COLOR_OUTLINE, 0.95))
	draw_circle(center, radius, STYLE.COLOR_ACCENT)
	draw_circle(center, maxf(1.0, radius * 0.42), STYLE.COLOR_TEXT)


func _draw_dome(center: Vector2) -> void:
	var radius: float = clampf(cell_pixels * 1.1, 2.5, 7.0)
	var diamond: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius, 0.0),
	])
	var outline: PackedVector2Array = diamond.duplicate()
	outline.append(diamond[0])
	draw_colored_polygon(diamond, STYLE.COLOR_DOME)
	draw_polyline(outline, STYLE.COLOR_OUTLINE, 1.5, true)


func to_map_pixel(cell: Vector2i) -> Vector2:
	return map_origin + (Vector2(cell - bounds_position) + Vector2(0.5, 0.5)) * cell_pixels
