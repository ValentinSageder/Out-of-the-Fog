extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")

func _ready() -> void:
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame

	var defeated_boss := Node2D.new()
	add_child(defeated_boss)
	var boss_id := defeated_boss.get_instance_id()
	var now := Time.get_ticks_msec() / 1000.0
	var poison_entries := {
		boss_id: {
			"target": defeated_boss,
			"expires_at": now + 10.0,
			"next_tick_at": now + 10.0,
		},
	}
	player.set("_wither_heal_poisoned_targets", poison_entries)
	player.call("_update_wither_heal_poison", now)
	var active_entry: Dictionary = (player.get("_wither_heal_poisoned_targets") as Dictionary)[boss_id]
	assert(not active_entry.has("target"), "Poison entries must not retain a direct enemy reference")
	defeated_boss.free()
	player.call("_update_wither_heal_poison", now)
	assert((player.get("_wither_heal_poisoned_targets") as Dictionary).is_empty(), "Freed boss must be removed from Wither poison targets")

	print("FREED_POISON_TARGET_SMOKE_TEST_OK")
	get_tree().quit(0)
