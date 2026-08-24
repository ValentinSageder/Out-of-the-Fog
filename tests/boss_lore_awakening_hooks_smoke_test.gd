extends Node

const RIMURU_SCRIPT := preload("res://scripts/rimuru.gd")
const SLIME_SLAYER_SCRIPT := preload("res://scripts/slime_slayer_boss.gd")
const RIFT_VAMPIRE_SCRIPT := preload("res://scripts/vampire_rift_boss.gd")

func _ready() -> void:
	var rimuru := RIMURU_SCRIPT.new()
	var slime_slayer := SLIME_SLAYER_SCRIPT.new()
	var rift_vampire := RIFT_VAMPIRE_SCRIPT.new()
	assert(rimuru.has_method("_awaken_lore_player"), "Rimuru does not expose the Lore awakening phase hook")
	assert(slime_slayer.has_method("_awaken_lore_player"), "Slime Slayer does not expose the Lore awakening phase hook")
	assert(rift_vampire.has_method("_update_phase"), "Rift Vampire phase flow is unavailable")
	rimuru.free()
	slime_slayer.free()
	rift_vampire.free()
	print("boss_lore_awakening_hooks_smoke_test: PASS")
	get_tree().quit()
