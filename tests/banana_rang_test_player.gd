extends "res://scripts/player.gd"

# Tests may change inventory and equipment in memory, but must never write the
# real user://savegame.json when the player exits the scene.
func _save_persistent_state() -> void:
	pass
