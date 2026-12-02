extends "res://content/map/Map.gd"

## Ore Vision :: Map extension
##
## Vanilla Dome Keeper only reveals a tile once it borders a tile you already
## dug out, so ore types and hidden chambers stay unknown until you tunnel next
## to them.
##
## We hook the moment the map has finished its normal initial reveal
## (revealInitialState -> floodRevealTiles), then push the target cells through
## the exact same code path the game uses for newly mined neighbours:
##
##     tileCoordsToReveal.append_array(...)  ->  floodRevealTiles()
##
## floodRevealTiles() calls revealTile() for every resource cell, and
## revealTile() is what spawns the ore / chamber sprite and clears the darkness
## mask. Only target cells are queued, so cave interiors, monsters and the rest
## of the map stay hidden.
##
## Special resources (gadget, relic, relic switch, power core) are stored as
## multi-cell clusters: a gadget chamber covers 2x2, a relic ring 12 cells, a
## power core 5 cells. revealTile() must be called once per cluster, so every
## 4-connected cluster is collapsed to its top-left cell. Revealing every cell
## would spawn duplicate chamber scenes.
##
## Note: locals keep explicit types on purpose - the base script is a compiled
## binary script and `:=` inference against it can trip Godot's
## "Compiler bug: unresolved assign".

const ORE_IDS: Array = [0, 1, 2]         # iron / water / cobalt
const SPECIAL_IDS: Array = [3, 4, 6, 7]  # gadget / relic / relic switch / power core
const CHUNK_SIZE: int = 64               # target cells revealed per frame
const NEIGHBOR_OFFSETS: Array = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]
const LOG_FILE: String = "user://ore_vision.log"

var _ore_vision_started: bool = false


func revealInitialState(startVector := Vector2(0, -1)) -> void:
	super.revealInitialState(startVector)
	if _ore_vision_started:
		return
	_ore_vision_started = true
	_reveal_targets()


func _reveal_targets() -> void:
	var data = getTileData()
	if data == null:
		_log("no MapData available, reveal skipped")
		return

	var coords: Array = []
	for ore_id in ORE_IDS:
		var cells: Array = data.get_resource_cells_by_id(ore_id)
		coords.append_array(cells)
		_log("ore %d: %d cells" % [ore_id, cells.size()])

	for special_id in SPECIAL_IDS:
		var cells: Array = data.get_resource_cells_by_id(special_id)
		var anchors: Array = _cluster_anchors(cells)
		coords.append_array(anchors)
		_log("special %d: %d cells, %d chambers" % [special_id, cells.size(), anchors.size()])

	if coords.is_empty():
		_log("no target cells found, nothing to reveal")
		return

	_log("revealing %d target cells" % coords.size())
	var index: int = 0
	var total: int = coords.size()
	while index < total:
		tileCoordsToReveal.append_array(coords.slice(index, index + CHUNK_SIZE))
		floodRevealTiles()
		index += CHUNK_SIZE
		await get_tree().process_frame
	_log("done, %d target cells revealed" % total)


## One top-left cell per 4-connected resource cluster. Special chambers are
## multi-cell objects; revealTile() must be called once, not once per cell.
func _cluster_anchors(cells: Array) -> Array:
	var pending: Dictionary = {}
	for cell in cells:
		pending[Vector2i(cell)] = true

	var anchors: Array = []
	for key in pending.keys():
		var start: Vector2i = Vector2i(key)
		if not pending.has(start):
			continue
		var stack: Array = [start]
		pending.erase(start)
		var anchor: Vector2i = start
		while not stack.is_empty():
			var cell: Vector2i = Vector2i(stack.pop_back())
			if cell.y < anchor.y or (cell.y == anchor.y and cell.x < anchor.x):
				anchor = cell
			for offset: Vector2i in NEIGHBOR_OFFSETS:
				var next: Vector2i = cell + offset
				if pending.has(next):
					pending.erase(next)
					stack.append(next)
		anchors.append(anchor)
	return anchors


func _log(message: String) -> void:
	print("[OreVision] " + message)
	var file: FileAccess = FileAccess.open(LOG_FILE, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(LOG_FILE, FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_string("%s  %s\n" % [Time.get_datetime_string_from_system(false, true), message])
	file.close()
