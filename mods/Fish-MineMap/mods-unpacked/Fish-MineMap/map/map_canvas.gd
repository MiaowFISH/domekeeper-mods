extends Control

const STYLE = preload("res://mods-unpacked/Fish-MineMap/map/map_ui_style.gd")
const MARKERS_SCRIPT = preload("res://mods-unpacked/Fish-MineMap/map/map_markers.gd")
const MINIMAP_TILESET: TileSet = preload("res://content/gadgets/remotecontrol/minimap_tileset.tres")
const TILE_PIXELS: float = 4.0
const TILE_LAYER: int = 0
const TILE_SOURCE: int = 0
const EDGE_PADDING: float = 6.0

var max_cell_pixels: float = 10.0

var tiles: TileMap
var markers
var snapshot: Dictionary = {}
var bounds: Rect2i = Rect2i()
var rendered_cells: Dictionary = {}
var cell_pixels: float = 1.0
var map_origin: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	tiles = TileMap.new()
	tiles.name = "ExploredTiles"
	tiles.tile_set = MINIMAP_TILESET
	tiles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(tiles)

	markers = MARKERS_SCRIPT.new()
	markers.name = "Markers"
	markers.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(markers)

	resized.connect(_apply_layout)
	queue_redraw()


func sync(new_snapshot: Dictionary) -> void:
	snapshot = new_snapshot
	var raw_bounds: Rect2i = snapshot.get("bounds", Rect2i())
	var new_bounds: Rect2i = _padded_bounds(raw_bounds)
	var bounds_changed: bool = new_bounds != bounds
	bounds = new_bounds

	if bounds_changed:
		tiles.clear()
		rendered_cells.clear()

	var cells: Dictionary = snapshot.get("cells", {})
	_update_tiles(cells)
	_apply_layout()
	markers.sync(snapshot)
	queue_redraw()


func has_map_data() -> bool:
	var cells: Dictionary = snapshot.get("cells", {})
	return not cells.is_empty()


func get_cell_pixels() -> float:
	return cell_pixels


func get_rendered_cell_count() -> int:
	return rendered_cells.size()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), STYLE.COLOR_PANEL_INSET)


func _update_tiles(cells: Dictionary) -> void:
	tiles.visible = not cells.is_empty()
	for raw_coord in cells:
		var coord: Vector2i = Vector2i(raw_coord)
		var resource_id: int = int(cells[raw_coord])
		if int(rendered_cells.get(coord, -9999)) == resource_id:
			continue
		tiles.set_cell(TILE_LAYER, coord, TILE_SOURCE, Vector2i(resource_id % 10, int(resource_id / 10.0)))
		rendered_cells[coord] = resource_id

	if rendered_cells.size() == cells.size():
		return
	for raw_coord in rendered_cells.keys():
		if cells.has(raw_coord):
			continue
		tiles.erase_cell(TILE_LAYER, Vector2i(raw_coord))
		rendered_cells.erase(raw_coord)


func _apply_layout() -> void:
	if bounds.size.x <= 0 or bounds.size.y <= 0 or size.x <= 0.0 or size.y <= 0.0:
		tiles.visible = false
		markers.visible = false
		queue_redraw()
		return

	tiles.visible = not rendered_cells.is_empty()
	markers.visible = true

	var available: Vector2 = Vector2(maxf(1.0, size.x - EDGE_PADDING * 2.0), maxf(1.0, size.y - EDGE_PADDING * 2.0))
	var fit_pixels: float = minf(available.x / float(bounds.size.x), available.y / float(bounds.size.y))
	cell_pixels = minf(fit_pixels, max_cell_pixels)
	cell_pixels = maxf(cell_pixels, 0.25)

	var drawn_size: Vector2 = Vector2(bounds.size) * cell_pixels
	map_origin = (size - drawn_size) * 0.5
	tiles.scale = Vector2.ONE * (cell_pixels / TILE_PIXELS)
	tiles.position = map_origin - Vector2(bounds.position) * cell_pixels
	markers.apply_layout(map_origin, cell_pixels, bounds.position)


func _padded_bounds(raw_bounds: Rect2i) -> Rect2i:
	if raw_bounds.size.x <= 0 or raw_bounds.size.y <= 0:
		return Rect2i()
	return Rect2i(raw_bounds.position - Vector2i.ONE, raw_bounds.size + Vector2i(2, 2))
