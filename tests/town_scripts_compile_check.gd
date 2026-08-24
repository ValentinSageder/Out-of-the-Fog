extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var paths := [
		"res://scripts/town/town_registry.gd",
		"res://scripts/town/town_sprites.gd",
		"res://scripts/town/town_manager.gd",
		"res://scripts/town/town_builder.gd",
		"res://scripts/town/town_building.gd",
		"res://scripts/town/town_ui.gd",
		"res://scripts/town/villager_npc.gd",
	]
	var failed := false
	for p in paths:
		var s = load(p)
		if s == null or not (s is GDScript) or not s.can_instantiate():
			printerr("COMPILE_FAIL: " + p)
			failed = true
		else:
			print("ok: " + p)
	if failed:
		quit(1)
	else:
		print("TOWN_SCRIPTS_COMPILE_OK")
		quit(0)
