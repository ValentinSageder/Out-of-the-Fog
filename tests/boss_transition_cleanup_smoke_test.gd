extends Node

const PATH_SCRIPT := preload("res://scripts/world_transitions.gd")
const BOSS_SCENE := preload("res://scenes/Enemies/slime_slayer_boss.tscn")

func _ready() -> void:
	var transitions := PATH_SCRIPT.new()
	add_child(transitions)
	var freed_target := Node2D.new()
	add_child(freed_target)
	freed_target.free()
	assert(not bool(transitions.call("_is_music_target_alive", freed_target)), "Freed boss references must be ignored")
	var boss := BOSS_SCENE.instantiate()
	add_child(boss)
	await get_tree().process_frame
	var sprite := boss.get_node("AnimatedSprite2D") as AnimatedSprite2D
	assert(sprite.sprite_frames.get_frame_count(&"Idle") == 4, "Slime Boss must use the legacy Electro Slime idle frames")
	assert(sprite.sprite_frames.get_frame_count(&"walk_side") == 4, "Slime Boss must use the legacy Electro Slime side frames")
	print("IOS_BOSS_TRANSITION_CLEANUP_SMOKE_TEST_OK")
	get_tree().quit(0)
