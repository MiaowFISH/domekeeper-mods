extends "res://content/keeper/keeper2/AmmoPath.gd"

const FERDYSLAB_REIMUSKIN_MOD_MAIN = preload("res://mods-unpacked/ferdyslab-ReimuSkin/mod_main.gd")
const AMMO_FRAMES: SpriteFrames = preload("res://mods-unpacked/ferdyslab-ReimuSkin/skin/spriteframes-pinball-ammo-skin.tres")

func start(_keeper: Keeper2, _playerId: String) -> void:
	super(_keeper, _playerId)
	_apply_skin()

func onRemainingSpheresChanged(newValue: int) -> void:
	super(newValue)
	_apply_skin()

func _apply_skin() -> void:
	if not _is_reimu_skin():
		return
	for child in $AmmoPath.get_children():
		var sprite: AnimatedSprite2D = child.find_child("AnimatedSprite2D") as AnimatedSprite2D
		if sprite != null:
			sprite.sprite_frames = AMMO_FRAMES
			sprite.play()

func _is_reimu_skin() -> bool:
	if keeper != null and keeper.skinId == FERDYSLAB_REIMUSKIN_MOD_MAIN.FERDYSLAB_REIMUSKIN_SKIN_ID:
		return true
	return FERDYSLAB_REIMUSKIN_MOD_MAIN.is_skin_active(playerId)
