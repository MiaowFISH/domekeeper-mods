extends RefCounted

const EMPTY_TILE_ID: int = 20
const MAX_TILE_ID: int = 89


func read(map_root) -> Dictionary:
	var cells: Dictionary = {}
	if not is_instance_valid(map_root):
		return empty_snapshot()

	var tile_data = map_root.getTileData()
	var visible_cells: Dictionary = map_root.visibleTileCoords
	for raw_coord in visible_cells:
		var coord: Vector2i = Vector2i(int(raw_coord.x), int(raw_coord.y))
		if tile_data.get_biomev(coord) < 0:
			continue
		var resource_id: int = int(tile_data.get_resourcev(coord))
		if resource_id < 0 or resource_id > MAX_TILE_ID:
			resource_id = EMPTY_TILE_ID
		cells[coord] = resource_id

	var entries: Array[Vector2i] = []
	for raw_entry in tile_data.get_entry_coords(true):
		entries.append(Vector2i(raw_entry))

	var players: Array[Vector2i] = []
	for keeper in Keepers.local.getAll():
		var keeper_coord: Vector2i = map_root.getTileCoord(keeper.global_position)
		if keeper.isInsideDome:
			players.append(_nearest_entry(entries, keeper_coord.x))
			continue
		if tile_data.get_biomev(keeper_coord) >= 0:
			players.append(keeper_coord)

	var domes: Array[Vector2i] = []
	for dome in Level.getDomes():
		if not is_instance_valid(dome):
			continue
		var dome_coord: Vector2i = map_root.getTileCoord(dome.global_position)
		domes.append(_nearest_entry(entries, dome_coord.x))

	return {
		"cells": cells,
		"players": players,
		"domes": domes,
		"bounds": _measure_bounds(cells, players, domes),
	}


func empty_snapshot() -> Dictionary:
	return {
		"cells": {},
		"players": [],
		"domes": [],
		"bounds": Rect2i(),
	}


func _nearest_entry(entries: Array[Vector2i], target_x: int) -> Vector2i:
	if entries.is_empty():
		return Vector2i(target_x, -2)
	var nearest: Vector2i = entries[0]
	for entry: Vector2i in entries:
		if absi(entry.x - target_x) < absi(nearest.x - target_x):
			nearest = entry
	return nearest


func _measure_bounds(cells: Dictionary, players: Array[Vector2i], domes: Array[Vector2i]) -> Rect2i:
	var has_cell: bool = false
	var minimum: Vector2i = Vector2i.ZERO
	var maximum: Vector2i = Vector2i.ZERO

	for raw_coord in cells:
		var coord: Vector2i = Vector2i(raw_coord)
		if not has_cell:
			minimum = coord
			maximum = coord
			has_cell = true
		else:
			minimum.x = mini(minimum.x, coord.x)
			minimum.y = mini(minimum.y, coord.y)
			maximum.x = maxi(maximum.x, coord.x)
			maximum.y = maxi(maximum.y, coord.y)

	for coord: Vector2i in players:
		if not has_cell:
			minimum = coord
			maximum = coord
			has_cell = true
		else:
			minimum.x = mini(minimum.x, coord.x)
			minimum.y = mini(minimum.y, coord.y)
			maximum.x = maxi(maximum.x, coord.x)
			maximum.y = maxi(maximum.y, coord.y)

	for coord: Vector2i in domes:
		if not has_cell:
			minimum = coord
			maximum = coord
			has_cell = true
		else:
			minimum.x = mini(minimum.x, coord.x)
			minimum.y = mini(minimum.y, coord.y)
			maximum.x = maxi(maximum.x, coord.x)
			maximum.y = maxi(maximum.y, coord.y)

	if not has_cell:
		return Rect2i()
	return Rect2i(minimum, maximum - minimum + Vector2i.ONE)
