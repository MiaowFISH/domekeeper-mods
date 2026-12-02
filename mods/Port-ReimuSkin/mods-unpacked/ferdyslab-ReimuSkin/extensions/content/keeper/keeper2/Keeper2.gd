extends "res://content/keeper/keeper2/Keeper2.gd"

const FERDYSLAB_REIMUSKIN_MOD_MAIN = preload("res://mods-unpacked/ferdyslab-ReimuSkin/mod_main.gd")

var _ferdyslab_reimuskin_reload_sphere_default_skin: SpriteFrames

func setSkin(skinId: String, colorId: String = self.colorId) -> void:
	super(skinId, colorId)

	var reload_sphere: AnimatedSprite2D = get_node_or_null("AmmoPath/ReloadSphere") as AnimatedSprite2D
	if reload_sphere == null:
		return

	if skinId == FERDYSLAB_REIMUSKIN_MOD_MAIN.FERDYSLAB_REIMUSKIN_SKIN_ID:
		if _ferdyslab_reimuskin_reload_sphere_default_skin == null:
			_ferdyslab_reimuskin_reload_sphere_default_skin = reload_sphere.sprite_frames
		reload_sphere.sprite_frames = preload("res://mods-unpacked/ferdyslab-ReimuSkin/skin/spriteframes-pinball-reload-sphere-skin.tres")
	elif _ferdyslab_reimuskin_reload_sphere_default_skin != null:
		reload_sphere.sprite_frames = _ferdyslab_reimuskin_reload_sphere_default_skin

	if not playerId.is_empty():
		FERDYSLAB_REIMUSKIN_MOD_MAIN.set_curr_skin(playerId, skinId)
