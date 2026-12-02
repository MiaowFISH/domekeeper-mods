extends Node

const FERDYSLAB_REIMUSKIN_MOD_MAIN = preload("res://mods-unpacked/ferdyslab-ReimuSkin/mod_main.gd")

var _reimu_frames: Array[SpriteFrames] = []
var _reimu_icons: Array[Texture2D] = []

func _init() -> void:
	var skin_id: String = FERDYSLAB_REIMUSKIN_MOD_MAIN.FERDYSLAB_REIMUSKIN_SKIN_ID
	var tech_id: String = FERDYSLAB_REIMUSKIN_MOD_MAIN.FERDYSLAB_REIMUSKIN_TECH_ID

	var base_frames: SpriteFrames = preload("res://mods-unpacked/ferdyslab-ReimuSkin/skin/spriteframes-reimu-skin.tres")
	for i in range(4):
		var frames: SpriteFrames = base_frames.duplicate() as SpriteFrames
		frames.take_over_path("res://content/keeper/" + tech_id + "/spriteframes-" + skin_id + "-color" + str(i) + ".tres")
		_reimu_frames.append(frames)

	var base_icon: Texture2D = preload("res://mods-unpacked/ferdyslab-ReimuSkin/skin/reimu_skin_icon.png")
	base_icon.take_over_path("res://content/icons/loadout_" + tech_id + "-" + skin_id + ".png")
	_reimu_icons.append(base_icon)
	for i in range(4):
		var icon: Texture2D = base_icon.duplicate() as Texture2D
		icon.take_over_path("res://content/icons/loadout_" + tech_id + "-" + skin_id + "-color" + str(i) + ".png")
		_reimu_icons.append(icon)

	_log_exists(skin_id, tech_id)

func _log_exists(skin_id: String, tech_id: String) -> void:
	var lines: Array = []
	for i in range(4):
		var frames_path: String = "res://content/keeper/" + tech_id + "/spriteframes-" + skin_id + "-color" + str(i) + ".tres"
		var icon_path: String = "res://content/icons/loadout_" + tech_id + "-" + skin_id + "-color" + str(i) + ".png"
		lines.append("frames color%d: %s" % [i, ResourceLoader.exists(frames_path)])
		lines.append("icon   color%d: %s" % [i, ResourceLoader.exists(icon_path)])
	var file: FileAccess = FileAccess.open("user://reimu_port.log", FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")
		file.close()
