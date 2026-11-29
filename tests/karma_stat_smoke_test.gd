extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const TEST_PLAYER_SCRIPT := preload("res://tests/banana_rang_test_player.gd")

func _ready() -> void:
	var player := PLAYER_SCENE.instantiate()
	player.set_script(TEST_PLAYER_SCRIPT)
	add_child(player)
	await get_tree().process_frame
	player.inventory_items.clear()
	player.equipped_items.clear()
	player.set("_monster_ring_was_active", false)
	player.set("_monster_ring_state_initialized", true)

	player.set("karma", 0)
	player.call("register_good_deed", 250)
	assert(int(player.call("get_karma")) == 0, "Good deeds pushed Karma below zero")
	player.call("register_bad_deed", 250)
	assert(int(player.call("get_karma")) == 250, "Bad deeds did not increase Karma")

	player.set("karma", 0)
	player.equipped_items["devastation_bracelet"] = "bracelet_of_devastation"
	player.call("_set_bracelet_power_active", true, false)
	assert(int(player.call("get_karma")) == 5, "Fog activation did not add 5 Karma")
	player.call("_update_karma_costs", 2.2)
	assert(int(player.call("get_karma")) == 7, "Active Fog did not add 1 Karma per second; got %d" % int(player.call("get_karma")))
	player.call("_set_bracelet_power_active", false, false)

	var ring_template: Dictionary = player.call("_get_inventory_item_template", "ancient_monster_ring")
	player.inventory_items.append(ring_template.merged({"count": 1}, true))
	player.equipped_items["ancient_monster_ring_slot"] = "ancient_monster_ring"
	player.call("_update_karma_costs", 0.0)
	assert(int(player.call("get_karma")) == 12, "Monster Ring activation did not add 5 Karma")
	player.call("_update_karma_costs", 3.1)
	assert(int(player.call("get_karma")) == 15, "Active Monster Ring did not add 1 Karma per second; got %d" % int(player.call("get_karma")))

	player.set("karma", 0)
	assert(is_equal_approx(float(player.call("_get_karma_attack_multiplier")), 1.0), "Zero Karma changed attack")
	assert(is_equal_approx(float(player.call("_get_karma_mana_multiplier")), 2.0), "Zero Karma did not maximize mana")
	player.set("karma", 1000)
	assert(is_equal_approx(float(player.call("_get_karma_attack_multiplier")), 2.0), "Karma 1000 did not reach peak strength")
	assert(is_equal_approx(float(player.call("_get_karma_mana_multiplier")), 1.0), "High Karma still granted bonus mana")
	player.set("karma", 1500)
	assert(float(player.call("_get_karma_attack_multiplier")) < 2.0, "Karma above 1000 did not weaken the player")
	assert(bool(player.call("reset_karma_at_church")), "Church did not cleanse Karma")
	assert(int(player.call("get_karma")) == 0, "Church did not reset Karma to zero")
	player.call("add_inventory_loot", "wither_shield_rune", 1, false)
	assert(int(player.call("get_karma")) == 100, "A newly obtained Unholy item did not add 100 Karma")
	player.call("add_inventory_loot", "wither_shield_rune", 1, false)
	assert(int(player.call("get_karma")) == 100, "Duplicate Unholy loot granted Karma more than once")

	var player_source := FileAccess.get_file_as_string("res://scripts/player.gd")
	assert(player_source.contains("\"karma\": karma"), "Karma is missing from persistent player state")
	assert(player_source.contains("state.get(\"karma\", KARMA_DEFAULT)"), "Karma is not restored from persistent player state")
	print("KARMA_STAT_SMOKE_TEST_OK")
	get_tree().quit()
