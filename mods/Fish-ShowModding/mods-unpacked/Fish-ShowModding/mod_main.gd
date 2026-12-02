extends Node

## 在标题场景出现后把游戏自带的 Modding 按钮重新显示出来。
## v5 的 TitleStage 会按 BuildCustomization.disable_modding 决定是否隐藏它。

const LOG_PATH: String = "user://show_modding.log"

var _forced: bool = false


func _ready() -> void:
	_poll()


func _poll() -> void:
	var i: int = 0
	while i < 40:
		i += 1
		await get_tree().create_timer(0.25).timeout
		if _forced:
			return
		var button: Button = get_tree().root.find_child("ModdingButton", true, false) as Button
		if button != null:
			_forced = true
			var was_visible: bool = button.visible
			button.visible = true
			_log("disable_modding=" + str(BuildCustomization.has_feature("disable_modding")) + " disable_mods=" + str(OS.has_feature("disable_mods")) + " was_visible=" + str(was_visible) + " now_visible=" + str(button.visible) + " in_tree=" + str(button.is_visible_in_tree()) + " parent=" + str(button.get_parent().name) + " parent_visible=" + str(button.get_parent().visible) + " parent_in_tree=" + str(button.get_parent().is_visible_in_tree()))
			return
	_log("ModdingButton not found; scene=" + str(get_tree().current_scene))


func _log(message: String) -> void:
	print("[ShowModding] " + message)
	var file: FileAccess = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(message + "\n")
		file.close()
