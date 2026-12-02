extends "res://content/keeper/keeper2/Pinball.gd"

const FERDYSLAB_REIMUSKIN_MOD_MAIN = preload("res://mods-unpacked/ferdyslab-ReimuSkin/mod_main.gd")

func _ready() -> void:
	if _is_reimu_skin():
		var sprite: AnimatedSprite2D = get_node_or_null("Sprite2D") as AnimatedSprite2D
		if sprite != null:
			sprite.sprite_frames = preload("res://mods-unpacked/ferdyslab-ReimuSkin/skin/spriteframes-pinball-skin.tres")
		var trail: GPUParticles2D = get_node_or_null("Trail") as GPUParticles2D
		if trail != null:
			trail.texture = preload("res://mods-unpacked/ferdyslab-ReimuSkin/skin/reimu_ball_trail_skin.png")
	super()

func _is_reimu_skin() -> bool:
	if keeper != null and keeper.skinId == FERDYSLAB_REIMUSKIN_MOD_MAIN.FERDYSLAB_REIMUSKIN_SKIN_ID:
		return true
	return FERDYSLAB_REIMUSKIN_MOD_MAIN.is_skin_active(playerId)
