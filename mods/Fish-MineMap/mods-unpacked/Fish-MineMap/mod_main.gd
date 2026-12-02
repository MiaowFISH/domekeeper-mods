extends Node

const MOD_ID: String = "Fish-MineMap"
const LOG_NAME: String = "Fish-MineMap"
const OVERLAY_SCRIPT_PATH: String = "res://mods-unpacked/Fish-MineMap/map/map_overlay.gd"

var overlay: CanvasLayer


func _init() -> void:
	ModLoaderLog.info("init", LOG_NAME)


func _ready() -> void:
	ModLoaderLog.info("ready", LOG_NAME)
	add_to_group("mod_init")
	StageManager.connect("level_ready", _on_level_ready)
	StageManager.connect("stage_started", _on_stage_started)
	if StageManager.isInLevel():
		_attach_overlay()


func modInit() -> void:
	pass


func _on_level_ready() -> void:
	_attach_overlay()


func _on_stage_started() -> void:
	if StageManager.isInLevel():
		_attach_overlay()
	else:
		overlay = null


func _attach_overlay() -> void:
	var level_stage: Node = Level.stage
	if not is_instance_valid(level_stage):
		return
	if is_instance_valid(overlay):
		if overlay.get_parent() == level_stage:
			return
		overlay.queue_free()
	var overlay_script: Script = load(OVERLAY_SCRIPT_PATH) as Script
	overlay = overlay_script.new() as CanvasLayer
	overlay.name = "FishMineMapOverlay"
	level_stage.add_child(overlay)
	ModLoaderLog.info("overlay attached", LOG_NAME)
