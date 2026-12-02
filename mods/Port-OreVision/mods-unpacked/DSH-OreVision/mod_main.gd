extends Node

## Entry point of the Ore Vision mod.
##
## The real work happens in extensions/Map.gd. We only register it here:
## ModLoaderMod.install_script_extension() queues the path, and the mod loader
## applies every queued extension at the end of its own _init() - i.e. before
## any level or Map node exists - by calling take_over_path() so that
## "res://content/map/Map.gd" resolves to our script instead of the vanilla one.

const MOD_DIR := "DSH-OreVision"

func _init() -> void:
	ModLoaderMod.install_script_extension(
		"res://mods-unpacked/%s/extensions/Map.gd" % MOD_DIR
	)
	print("[OreVision] extension registered")
