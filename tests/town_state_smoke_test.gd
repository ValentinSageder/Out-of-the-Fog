extends Node

const TownRegistry := preload("res://scripts/town/town_registry.gd")

## Smoke test: TownRegistry integrity + towns autoload state machine.
## Run: /Applications/Godot.app/Contents/MacOS/Godot --headless --path . res://tests/town_state_smoke_test.tscn


func _ready() -> void:
	await get_tree().process_frame
	# Preserve any real save data: tests mutate global.town_states and the
	# manager persists eagerly, so snapshot and restore around the run.
	var town_states_snapshot: Dictionary = global.town_states.duplicate(true)
	_test_registry_integrity()
	_test_stance_ladder()
	_test_conquest_and_oath()
	_test_taxes()
	_test_damage_raze_rebuild()
	_test_occupation()
	_test_quests()
	_test_save_round_trip()
	global.town_states = town_states_snapshot
	global.save_to_disk()
	print("TOWN_STATE_SMOKE_TEST_OK")
	get_tree().quit(0)


func _reset(town_id: String) -> void:
	global.town_states.erase(town_id)


## Minimal duck-typed player stand-in (coins wallet + group "player").
class StubPlayer:
	extends Node
	var coins := 0

	func add_coins(amount: int) -> void:
		coins += amount

	func spend_coins(amount: int) -> bool:
		if coins < amount:
			return false
		coins -= amount
		return true

	func get_coins() -> int:
		return coins


func _spawn_stub_player(starting_coins: int) -> StubPlayer:
	var stub := StubPlayer.new()
	stub.name = "StubPlayer"
	stub.coins = starting_coins
	stub.add_to_group("player")
	add_child(stub)
	return stub


func _free_stub_player(stub: StubPlayer) -> void:
	stub.remove_from_group("player")
	remove_child(stub)
	stub.free()


func _test_registry_integrity() -> void:
	assert(TownRegistry.town_ids().size() >= 6, "expected at least 6 towns")
	var anchors := {}
	for town_id in TownRegistry.town_ids():
		var def: Dictionary = TownRegistry.get_town(town_id)
		assert(not String(def.get("name", "")).is_empty(), "town needs name: %s" % town_id)
		var anchor: Vector2 = def.get("anchor", Vector2.ZERO)
		var key := "%s|%s" % [str(def.get("region_scene", "")), str(anchor)]
		assert(not anchors.has(key), "duplicate anchor for %s" % town_id)
		anchors[key] = true
		if String(def.get("size", "")) == TownRegistry.SIZE_CITY:
			assert(TownRegistry.has_knight(town_id), "city %s needs a knight" % town_id)
		for entry_variant in (def.get("layout", []) as Array):
			var entry := entry_variant as Dictionary
			if entry.has("building"):
				assert(TownRegistry.BUILDING_DEFS.has(String(entry["building"])),
					"unknown building %s in %s" % [entry["building"], town_id])
			elif entry.has("prop"):
				assert(TownRegistry.PROP_DEFS.has(String(entry["prop"])),
					"unknown prop %s in %s" % [entry["prop"], town_id])
			elif entry.has("decor"):
				assert(TownRegistry.DECOR_DEFS.has(String(entry["decor"])),
					"unknown decor %s in %s" % [entry["decor"], town_id])
		for npc_variant in (def.get("npcs", []) as Array):
			var npc := npc_variant as Dictionary
			assert(TownRegistry.CHAR_SHEETS.has(String(npc.get("kind", ""))),
				"unknown npc kind in %s" % town_id)
			var quest_id := String(npc.get("quest_id", ""))
			if not quest_id.is_empty():
				assert(TownRegistry.QUESTS.has(quest_id), "unknown quest %s" % quest_id)
	for quest_id in TownRegistry.QUESTS.keys():
		var quest: Dictionary = TownRegistry.QUESTS[quest_id]
		assert(TownRegistry.TOWNS.has(String(quest.get("town", ""))),
			"quest %s references unknown town" % quest_id)
	# Every town type has trade stock.
	for town_type in [TownRegistry.TYPE_FARMING, TownRegistry.TYPE_MINING, TownRegistry.TYPE_FISHING]:
		assert(not TownRegistry.trade_stock_for_type(town_type).is_empty(),
			"missing trade stock for %s" % town_type)
	# All three capitals are registered so town state tracks them too.
	for capital_id in ["velmare", "khaz_mordain", "hohenfels"]:
		assert(TownRegistry.TOWNS.has(capital_id), "missing capital %s" % capital_id)


func _test_stance_ladder() -> void:
	_reset("graufels")
	assert(towns.get_stance("graufels") == towns.STANCE_HOSTILE)
	towns.add_reputation("graufels", 29)
	assert(towns.get_stance("graufels") == towns.STANCE_HOSTILE)
	towns.add_reputation("graufels", 1)
	assert(towns.get_stance("graufels") == towns.STANCE_NEUTRAL)
	towns.add_reputation("graufels", 30)
	assert(towns.get_stance("graufels") == towns.STANCE_FRIENDLY)
	towns.add_reputation("graufels", -45)
	assert(towns.get_stance("graufels") == towns.STANCE_NEUTRAL, "friendly drops below 20 -> neutral")
	_reset("graufels")


func _test_conquest_and_oath() -> void:
	# Village rule via reputation
	_reset("halmstead")
	towns.add_reputation("halmstead", 89)
	assert(not towns.can_offer_village_rule("halmstead"))
	towns.add_reputation("halmstead", 1)
	assert(towns.can_offer_village_rule("halmstead"))
	towns.set_ruler_player("halmstead", false)
	assert(towns.is_player_ruler("halmstead"))
	# City conquest
	_reset("muehlbach")
	towns.add_reputation("muehlbach", 50)
	assert(towns.get_knight_status("muehlbach") == towns.KNIGHT_RULING)
	assert(not towns.can_offer_knight_oath("muehlbach"))
	towns.set_ruler_player("muehlbach", true)
	assert(towns.is_player_ruler("muehlbach"))
	assert(towns.get_knight_status("muehlbach") == towns.KNIGHT_DEFEATED)
	assert(towns.get_reputation("muehlbach") == 20, "conquest costs 30 rep")
	# City oath
	_reset("eisenhort")
	towns.add_reputation("eisenhort", 75)
	assert(towns.can_offer_knight_oath("eisenhort"))
	towns.set_ruler_player("eisenhort", false)
	assert(towns.get_knight_status("eisenhort") == towns.KNIGHT_SUBORDINATE)
	_reset("halmstead")
	_reset("muehlbach")
	_reset("eisenhort")


func _test_taxes() -> void:
	_reset("muehlbach")
	towns.set_ruler_player("muehlbach", true)
	var state: Dictionary = towns.get_state("muehlbach")
	assert(towns.get_tax_per_day("muehlbach") == towns.TAX_PER_DAY_CITY)
	towns.set_tax_rate("muehlbach", "high")
	assert(towns.get_tax_per_day("muehlbach") == int(round(towns.TAX_PER_DAY_CITY * 1.6)))
	# Simulate two elapsed game days.
	state["last_tax_stamp"] = float(global.total_play_time_seconds) - towns.GAME_DAY_SECONDS * 2.0
	towns.set_tax_rate("muehlbach", "normal")
	towns.accrue_taxes()
	assert(int(state.get("treasury", 0)) == towns.TAX_PER_DAY_CITY * 2,
		"expected 2 days of city taxes, got %d" % int(state.get("treasury", 0)))
	# Collecting pays the player node when one exists.
	var stub := _spawn_stub_player(0)
	var collected: int = towns.collect_taxes("muehlbach")
	assert(collected == towns.TAX_PER_DAY_CITY * 2)
	assert(stub.coins == collected, "collect_taxes must pay the player")
	assert(int(state.get("treasury", 0)) == 0)
	_free_stub_player(stub)
	# Damage scales tax income down: 50% average damage -> 50% tax per day.
	var building_count: int = TownRegistry.building_entries("muehlbach").size()
	for index in range(building_count):
		towns.damage_building("muehlbach", index, 0.5)
	var damaged_tax: int = towns.get_tax_per_day("muehlbach")
	assert(damaged_tax == int(round(towns.TAX_PER_DAY_CITY * 0.5)),
		"expected damage-halved city tax, got %d" % damaged_tax)
	# Non-ruled towns accrue nothing.
	_reset("halmstead")
	var halm_state: Dictionary = towns.get_state("halmstead")
	halm_state["last_tax_stamp"] = float(global.total_play_time_seconds) - towns.GAME_DAY_SECONDS * 3.0
	towns.accrue_taxes()
	assert(int(halm_state.get("treasury", 0)) == 0)
	_reset("muehlbach")
	_reset("halmstead")


func _test_damage_raze_rebuild() -> void:
	_reset("halmstead")
	var building_count: int = TownRegistry.building_entries("halmstead").size()
	assert(building_count >= 5)
	towns.damage_building("halmstead", 0, 0.5)
	assert(is_equal_approx(towns.get_building_damage("halmstead", 0), 0.5))
	assert(not towns.is_razed("halmstead"))
	for index in range(building_count):
		towns.damage_building("halmstead", index, 1.0)
	assert(towns.is_razed("halmstead"), "all buildings burnt -> razed")
	# Rebuild without a player node fails gracefully (no coins source).
	assert(not towns.rebuild_building("halmstead", 0))
	# With a funded player, rebuilding lifts the town out of the razed state.
	var stub := _spawn_stub_player(building_count * towns.REBUILD_COST_VILLAGE + 10)
	var coins_before := stub.coins
	for index in range(building_count):
		if not towns.is_razed("halmstead"):
			break
		assert(towns.rebuild_building("halmstead", index), "funded rebuild must succeed")
		assert(is_zero_approx(towns.get_building_damage("halmstead", index)))
	assert(not towns.is_razed("halmstead"), "rebuilding must restore the town")
	assert(towns.get_stance("halmstead") != towns.STANCE_RAZED)
	assert(stub.coins < coins_before, "rebuilding must cost coins")
	_free_stub_player(stub)
	_reset("halmstead")


func _test_occupation() -> void:
	_reset("nebelhafen")
	towns.add_reputation("nebelhafen", 65)
	assert(towns.get_stance("nebelhafen") == towns.STANCE_FRIENDLY)
	towns.begin_occupation("nebelhafen")
	assert(towns.get_stance("nebelhafen") == towns.STANCE_OCCUPIED)
	towns.liberate("nebelhafen")
	assert(towns.get_stance("nebelhafen") == towns.STANCE_FRIENDLY, "liberation restores prior stance")
	assert(towns.get_reputation("nebelhafen") == 65 + towns.LIBERATE_REP_BONUS)
	# Liberation must not back-pay taxes for the occupation period.
	_reset("nebelhafen")
	towns.set_ruler_player("nebelhafen", true)
	towns.begin_occupation("nebelhafen")
	var state: Dictionary = towns.get_state("nebelhafen")
	state["last_tax_stamp"] = float(global.total_play_time_seconds) - towns.GAME_DAY_SECONDS * 4.0
	towns.liberate("nebelhafen")
	assert(towns.get_stance("nebelhafen") == towns.STANCE_RULED)
	towns.accrue_taxes()
	assert(int(state.get("treasury", 0)) == 0,
		"liberation must restart tax clocks, got treasury %d" % int(state.get("treasury", 0)))
	_reset("nebelhafen")


func _test_quests() -> void:
	_reset("halmstead")
	var quest_ids: Array = TownRegistry.quests_for_town("halmstead")
	assert(quest_ids.size() == 2)
	towns.accept_quest("halmstead", "halmstead_wheat", 3)
	var quest_state: Dictionary = towns.get_quest_state("halmstead", "halmstead_wheat")
	assert(bool(quest_state.get("accepted", false)))
	assert(int(quest_state.get("start_value", 0)) == 3)
	var rep_before: int = towns.get_reputation("halmstead")
	towns.complete_quest("halmstead", "halmstead_wheat")
	assert(bool(towns.get_quest_state("halmstead", "halmstead_wheat").get("completed", false)))
	assert(towns.get_reputation("halmstead") == rep_before + 12)
	towns.complete_quest("halmstead", "halmstead_wheat")
	assert(towns.get_reputation("halmstead") == rep_before + 12, "no double rewards")
	_reset("halmstead")


func _test_save_round_trip() -> void:
	_reset("seewacht")
	towns.add_reputation("seewacht", 35)
	towns.damage_building("seewacht", 2, 0.4)
	var serialized: Dictionary = global._serialize_state()
	assert((serialized.get("town_states", {}) as Dictionary).has("seewacht"))
	var json_text := JSON.stringify(serialized)
	var json := JSON.new()
	assert(json.parse(json_text) == OK, "town state must be JSON-serializable")
	var parsed: Dictionary = json.data
	var town_state: Dictionary = (parsed.get("town_states", {}) as Dictionary).get("seewacht", {})
	assert(int(town_state.get("reputation", 0)) == 35)
	var damage: Dictionary = town_state.get("building_damage", {})
	assert(is_equal_approx(float(damage.get("2", 0.0)), 0.4))
	_reset("seewacht")
