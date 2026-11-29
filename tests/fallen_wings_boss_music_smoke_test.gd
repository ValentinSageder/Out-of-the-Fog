extends Node

const WORLD_TRANSITIONS := preload("res://scripts/world_transitions.gd")
const BOSS_THEME := preload("res://music/fallen_wings_boss_theme.wav")
const BOSS_THEME_PATH := "res://music/fallen_wings_boss_theme.wav"


func _ready() -> void:
	assert(BOSS_THEME is AudioStreamWAV, "Fallen Wings boss theme did not import as WAV audio")
	assert(BOSS_THEME.get_length() >= 95.9, "Fallen Wings boss theme render is unexpectedly short")
	assert(WORLD_TRANSITIONS.DUNGEON_BOSS_MUSIC_PATHS == [BOSS_THEME_PATH], "Dungeon bosses do not use Fallen Wings")
	assert(WORLD_TRANSITIONS.TARO_BOSS_MUSIC_PATHS == [BOSS_THEME_PATH], "Taro bosses do not use Fallen Wings")
	assert(WORLD_TRANSITIONS.SLIME_SLAYER_BOSS_MUSIC_PATHS == [BOSS_THEME_PATH], "Slime Slayer does not use Fallen Wings")
	print("FALLEN_WINGS_BOSS_MUSIC_SMOKE_TEST_OK")
	get_tree().quit(0)
