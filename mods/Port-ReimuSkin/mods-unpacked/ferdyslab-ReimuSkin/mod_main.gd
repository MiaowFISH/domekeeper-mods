extends Node

const FERDYSLAB_REIMUSKIN_DIR := "ferdyslab-ReimuSkin"
const FERDYSLAB_REIMUSKIN_LOG_NAME := "ferdyslab-ReimuSkin:Main"
const FERDYSLAB_REIMUSKIN_SKIN_ID := "skin9"
const FERDYSLAB_REIMUSKIN_TECH_ID := "keeper2"

var mod_dir_path := ""
var extensions_dir_path := ""

func _init() -> void:
	mod_dir_path = ModLoaderMod.get_unpacked_dir().path_join(FERDYSLAB_REIMUSKIN_DIR)
	extensions_dir_path = mod_dir_path.path_join("extensions")
	install_script_extensions()


func _ready() -> void:
	install_late_script_extensions()
	ModLoaderLog.info("Ready!", FERDYSLAB_REIMUSKIN_LOG_NAME)
	add_to_group("mod_init")
	_log("ready")

func install_script_extensions() -> void:
	ModLoaderMod.install_script_extension(extensions_dir_path.path_join("content/keeper/keeper2/AmmoPath.gd"))
	ModLoaderMod.install_script_extension(extensions_dir_path.path_join("content/keeper/keeper2/Pinball.gd"))


func install_late_script_extensions() -> void:
	ModLoaderMod.install_script_extension(extensions_dir_path.path_join("content/keeper/keeper2/Keeper2.gd"))


func modInit():
	Data.registerSkin(FERDYSLAB_REIMUSKIN_TECH_ID, FERDYSLAB_REIMUSKIN_SKIN_ID)
	_log("registered=" + str(GameWorld.unlockedSkins.get(FERDYSLAB_REIMUSKIN_TECH_ID, []).has(FERDYSLAB_REIMUSKIN_SKIN_ID)))

func _log(message: String) -> void:
	var file: FileAccess = FileAccess.open("user://reimu_port.log", FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open("user://reimu_port.log", FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_string(message + "\n")
	file.close()


static func is_skin_active(player_id: String) -> bool:
	return get_curr_skin(player_id) == FERDYSLAB_REIMUSKIN_SKIN_ID


static func get_curr_skin(player_id: String) -> String:
	return Data.ofOr(FERDYSLAB_REIMUSKIN_DIR + "." + player_id + ".keeper2.skin", "")


static func set_curr_skin(player_id: String, skin_id: String) -> void:
	Data.apply(FERDYSLAB_REIMUSKIN_DIR + "." + player_id + ".keeper2.skin", skin_id)
