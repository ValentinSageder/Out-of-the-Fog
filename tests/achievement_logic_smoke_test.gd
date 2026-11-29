extends SceneTree

const SAFE_GLOBAL := preload("res://tests/achievement_test_global.gd")
const CATALOG := preload("res://scripts/achievement_catalog.gd")
const MUSHROOMS := preload("res://scripts/mushroom_catalog.gd")
const UI := preload("res://scripts/achievement_ui.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var manager := SAFE_GLOBAL.new()
	assert(CATALOG.ENTRIES.size() == 6)
	manager.record_mushroom_acquired("mushroom_brandling_seared", 2)
	assert(manager.get_mushroom_achievement_progress() == 0)
	for species in MUSHROOMS.SPECIES:
		manager.record_mushroom_acquired(String(species.get("id", "")), 2)
	assert(manager.get_mushroom_achievement_progress() == 18)
	assert(manager.is_achievement_unlocked("surgical_precision"))
	manager.record_mushroom_acquired("mushroom_muenzling", 12)
	assert(manager.get_mushroom_achievement_progress() == 18)
	manager.complete_slime_slayer_run(1)
	assert(manager.is_achievement_unlocked("dungeon_master"))
	manager.record_taro_defeat(5)
	assert(manager.is_achievement_unlocked("taro_conqueror"))
	manager.unlock_achievement("banana_fate")
	assert(manager.is_achievement_unlocked("banana_fate"))
	var state: Dictionary = manager._serialize_state()
	assert((state.get("unlocked_achievements", {}) as Dictionary).has("dungeon_master"))
	assert((state.get("achievement_mushroom_counts", {}) as Dictionary).size() == 9)
	var legacy_manager := SAFE_GLOBAL.new()
	legacy_manager.player_state = {"inventory_items": [{"id": "mushroom_blitzling", "count": 5}, {"id": "mushroom_schleim_bomb", "count": 9}]}
	legacy_manager._seed_mushroom_achievement_from_legacy_inventory()
	assert(legacy_manager.get_mushroom_achievement_progress() == 2)

	var ui := UI.new()
	root.add_child(ui)
	assert(ui._game != null)
	ui.show_panel()
	assert(ui._backdrop.visible)
	ui.hide_panel()
	ui._on_achievement_unlocked("dungeon_master")
	assert(ui._toast.visible)
	assert(ui._toast_icon.texture == CATALOG.GAME_LOGO)
	ui.free()
	manager.free()
	legacy_manager.free()
	print("ACHIEVEMENT_SMOKE_OK")
	quit(0)
