extends Node

func _ready() -> void:
	assert(global.DEFAULT_PLAYER_DESIGN == global.PLAYER_DESIGN_LORE, "Player redesigned is not the default design")
	assert(global.player_design_mode == global.PLAYER_DESIGN_LORE, "Loaded profile did not use Player redesigned")
	print("player_redesign_default_smoke_test: PASS")
	get_tree().quit()
