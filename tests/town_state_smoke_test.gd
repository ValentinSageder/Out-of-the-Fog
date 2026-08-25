extends Node

const TownRegistry := preload("res://scripts/town/town_registry.gd")
const TownBuilderLib := preload("res://scripts/town/town_builder.gd")

## Smoke test: TownRegistry integrity + towns autoload state machine.
## Run: /Applications/Godot.app/Contents/MacOS/Godot --headless --path . res://tests/town_state_smoke_test.tscn


func _ready() -> void:
	await get_tree().process_frame
	# Preserve any real save data: tests mutate global.town_states and the
	# manager persists eagerly, so snapshot and restore around the run.
	var town_states_snapshot: Dictionary = global.town_states.duplicate(true)
	_test_registry_integrity()
	_test_layout_coverage()
	_test_town_scripts_load()
	_test_stance_ladder()
	_test_conquest_and_oath()
	_test_village_rule_offer()
	_test_peace_offering()
	_test_trade_loop_stock()
	_test_taxes()
	_test_damage_raze_rebuild()
	_test_rebuild_restores_prior_stance()
	_test_occupation()
	_test_occupier_garrison()
	_test_quests()
	await _test_no_empty_town_id_state()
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


## Regression guard for the town-density requirement: a village must place at
## least MIN_DISTINCT_VILLAGE different structures and a city at least
## MIN_DISTINCT_CITY, and every id a layout references must exist in its DEFS
## table (buildings are checked through buildings_for(), so wall_run expansions
## are covered too). Capitals build their scenery in their own region scripts,
## so their empty layouts are exempt.
const MIN_DISTINCT_VILLAGE := 10
const MIN_DISTINCT_CITY := 20


func _test_layout_coverage() -> void:
	for town_id in TownRegistry.town_ids():
		var def: Dictionary = TownRegistry.get_town(town_id)
		var town_size := String(def.get("size", TownRegistry.SIZE_VILLAGE))
		var distinct := {}
		for entry_variant in TownRegistry.buildings_for(town_id):
			var building_id := String((entry_variant as Dictionary).get("building", ""))
			assert(TownRegistry.BUILDING_DEFS.has(building_id),
				"unknown building %s in %s" % [building_id, town_id])
			distinct[building_id] = true
		for entry_variant in (def.get("layout", []) as Array):
			var entry := entry_variant as Dictionary
			if entry.has("prop"):
				assert(TownRegistry.PROP_DEFS.has(String(entry["prop"])),
					"unknown prop %s in %s" % [entry["prop"], town_id])
			elif entry.has("decor"):
				assert(TownRegistry.DECOR_DEFS.has(String(entry["decor"])),
					"unknown decor %s in %s" % [entry["decor"], town_id])
		for npc_variant in (def.get("npcs", []) as Array):
			assert(TownRegistry.CHAR_SHEETS.has(String((npc_variant as Dictionary).get("kind", ""))),
				"unknown npc kind in %s" % town_id)
		if town_size == TownRegistry.SIZE_CAPITAL:
			continue
		var required: int = MIN_DISTINCT_CITY if town_size == TownRegistry.SIZE_CITY \
			else MIN_DISTINCT_VILLAGE
		assert(distinct.size() >= required,
			"%s (%s) places %d distinct structures, needs %d"
				% [town_id, town_size, distinct.size(), required])
	# Every catalogued sprite must actually be on disk — a typo in a texture
	# path only shows up as a magenta placeholder at runtime otherwise.
	for building_id in TownRegistry.BUILDING_DEFS.keys():
		for burnt in [false, true]:
			var path := TownRegistry.building_texture_path(String(building_id), burnt)
			assert(ResourceLoader.exists(path), "missing building art %s" % path)
	for prop_id in TownRegistry.PROP_DEFS.keys():
		assert(ResourceLoader.exists(TownRegistry.prop_texture_path(String(prop_id))),
			"missing prop art for %s" % prop_id)
	for decor_id in TownRegistry.DECOR_DEFS.keys():
		assert(ResourceLoader.exists(TownRegistry.decor_texture_path(String(decor_id))),
			"missing decor art for %s" % decor_id)
	for kind in TownRegistry.CHAR_SHEETS.keys():
		assert(ResourceLoader.exists(TownRegistry.char_sheet_path(String(kind))),
			"missing character sheet for %s" % kind)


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
	# City oath: DESIGN 3.4 stages it as a challenge quest THEN the honor duel.
	_reset("eisenhort")
	global.town_states.erase("_counters")
	towns.add_reputation("eisenhort", 74)
	assert(not towns.can_offer_knight_challenge("eisenhort"), "challenge needs 75 rep")
	towns.add_reputation("eisenhort", 1)
	assert(towns.can_offer_knight_challenge("eisenhort"))
	assert(not towns.can_offer_knight_oath("eisenhort"), "the duel waits for the challenge")
	towns.accept_knight_challenge("eisenhort")
	assert(towns.is_knight_challenge_accepted("eisenhort"))
	assert(not towns.can_offer_knight_challenge("eisenhort"), "the challenge is assigned once")
	assert(not towns.try_complete_knight_challenge("eisenhort"), "no raiders slain yet")
	for _kill in range(towns.KNIGHT_CHALLENGE_TARGET):
		towns.register_barbarian_kill()
	assert(towns.get_knight_challenge_progress("eisenhort") == towns.KNIGHT_CHALLENGE_TARGET)
	assert(towns.try_complete_knight_challenge("eisenhort"), "kill target met")
	assert(not towns.try_complete_knight_challenge("eisenhort"), "no double completion")
	assert(towns.can_offer_knight_oath("eisenhort"), "challenge done -> honor duel unlocked")
	towns.set_ruler_player("eisenhort", false)
	assert(towns.get_knight_status("eisenhort") == towns.KNIGHT_SUBORDINATE)
	global.town_states.erase("_counters")
	_reset("halmstead")
	_reset("muehlbach")
	_reset("eisenhort")


## DESIGN 3.3: knightless villages offer rulership at rep 90 (the town board
## renders the standing offer; the toast fires once when it opens).
func _test_village_rule_offer() -> void:
	_reset("halmstead")
	towns.add_reputation("halmstead", 89)
	assert(not towns.can_offer_village_rule("halmstead"), "89 rep is not enough")
	assert(not bool(towns.get_state("halmstead").get("village_rule_offered", false)))
	towns.add_reputation("halmstead", 1)
	assert(towns.can_offer_village_rule("halmstead"))
	assert(bool(towns.get_state("halmstead").get("village_rule_offered", false)),
		"crossing 90 must flag the one-time elders' offer")
	towns.set_ruler_player("halmstead", false)
	assert(towns.is_player_ruler("halmstead"))
	assert(not towns.can_offer_village_rule("halmstead"), "an accepted offer is gone")
	# Knighted cities are won from the knight, never offered by elders.
	_reset("muehlbach")
	towns.add_reputation("muehlbach", 95)
	assert(not towns.can_offer_village_rule("muehlbach"))
	_reset("halmstead")
	_reset("muehlbach")


## Hostile towns refuse trade and dialogue, so the coin peace offering is the
## only repeatable way back to neutral.
func _test_peace_offering() -> void:
	_reset("graufels")
	assert(towns.get_stance("graufels") == towns.STANCE_HOSTILE)
	assert(not towns.try_peace_offering("graufels"), "no wallet -> no offering")
	assert(towns.get_reputation("graufels") == 0)
	var stub := _spawn_stub_player(towns.PEACE_OFFERING_COST)
	assert(towns.try_peace_offering("graufels"))
	assert(stub.coins == 0, "the offering must cost coins")
	assert(towns.get_reputation("graufels") == towns.PEACE_OFFERING_REP)
	assert(not towns.try_peace_offering("graufels"), "a broke player cannot buy peace")
	stub.coins = towns.PEACE_OFFERING_COST * 4
	for _offering in range(4):
		towns.try_peace_offering("graufels")
	assert(towns.get_stance("graufels") == towns.STANCE_NEUTRAL,
		"repeated offerings must escape hostility")
	_free_stub_player(stub)
	_reset("graufels")


## DESIGN 5 trade loop: foreign specialty goods sell dear, home goods stay cheap.
func _test_trade_loop_stock() -> void:
	var script: GDScript = load("res://scripts/town/villager_npc.gd")
	assert(script != null and script.can_instantiate())
	var villager: Node = script.new()
	villager.town_id = "graufels"  # mining village
	var by_id := {}
	for row_variant in (villager.call("_build_trade_stock") as Array):
		var row := row_variant as Dictionary
		by_id[String(row.get("id", ""))] = row
	assert(by_id.has("wheat"), "mining towns must buy foreign wheat")
	var wheat: Dictionary = by_id["wheat"]
	assert(int(wheat.get("sell", 0)) == 6, "wheat sells at 3x base in the mines")
	assert(not wheat.has("buy"), "foreign specialty rows are sell-only")
	assert(by_id.has("turkey_drumstick"), "mining towns must buy foreign fish goods")
	assert(int((by_id["turkey_drumstick"] as Dictionary).get("sell", 0)) == 14)
	var gel: Dictionary = by_id["dungeon_slime_gel"]
	assert(gel.has("buy"), "the home specialty stays buyable")
	assert(int(gel.get("sell", 0)) == 4, "the home specialty sells at base price")
	villager.free()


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


## DESIGN 4: "rebuilt towns return to prior stance" — not a blanket neutral.
func _test_rebuild_restores_prior_stance() -> void:
	for case_variant in [
		{"town": "nebelhafen", "rep": 65, "ruled": false, "expected": towns.STANCE_FRIENDLY},
		{"town": "halmstead", "rep": 0, "ruled": true, "expected": towns.STANCE_RULED},
	]:
		var case := case_variant as Dictionary
		var town_id := String(case.get("town", ""))
		_reset(town_id)
		if bool(case.get("ruled", false)):
			towns.set_ruler_player(town_id, false)
		else:
			towns.add_reputation(town_id, int(case.get("rep", 0)))
		assert(towns.get_stance(town_id) == String(case.get("expected", "")))
		var count: int = TownRegistry.building_entries(town_id).size()
		for index in range(count):
			towns.damage_building(town_id, index, 1.0)
		assert(towns.is_razed(town_id))
		var stub := _spawn_stub_player(count * towns.REBUILD_COST_CITY + 100)
		for index in range(count):
			if not towns.is_razed(town_id):
				break
			assert(towns.rebuild_building(town_id, index))
		assert(not towns.is_razed(town_id))
		assert(towns.get_stance(town_id) == String(case.get("expected", "")),
			"rebuilt %s must return to %s, got %s" % [town_id, case.get("expected", ""), towns.get_stance(town_id)])
		_free_stub_player(stub)
		_reset(town_id)
	# A town rebuilt out of an occupation-then-razing falls back to the stance it
	# held before the barbarians ever arrived.
	_reset("seewacht")
	towns.add_reputation("seewacht", 65)
	towns.begin_occupation("seewacht", 2)
	var seewacht_count: int = TownRegistry.building_entries("seewacht").size()
	for index in range(seewacht_count):
		towns.damage_building("seewacht", index, 1.0)
	assert(towns.is_razed("seewacht"))
	var seewacht_stub := _spawn_stub_player(seewacht_count * towns.REBUILD_COST_CITY + 100)
	for index in range(seewacht_count):
		if not towns.is_razed("seewacht"):
			break
		assert(towns.rebuild_building("seewacht", index))
	assert(towns.get_stance("seewacht") == towns.STANCE_FRIENDLY,
		"a razed occupation rebuilds to the pre-occupation stance")
	_free_stub_player(seewacht_stub)
	_reset("seewacht")


## Occupations must survive a scene change: the garrison size lives in the town
## state, so raid_director can respawn killable occupiers on re-entry.
func _test_occupier_garrison() -> void:
	_reset("graufels")
	towns.add_reputation("graufels", 35)
	assert(towns.get_stance("graufels") == towns.STANCE_NEUTRAL)
	towns.begin_occupation("graufels", 3)
	assert(towns.get_stance("graufels") == towns.STANCE_OCCUPIED)
	assert(towns.get_occupiers_remaining("graufels") == 3)
	towns.register_occupier_death("graufels")
	assert(towns.get_occupiers_remaining("graufels") == 2)
	assert(towns.get_stance("graufels") == towns.STANCE_OCCUPIED, "a partial kill holds the town")
	towns.register_occupier_death("graufels")
	towns.register_occupier_death("graufels")
	assert(towns.get_stance("graufels") == towns.STANCE_NEUTRAL, "the last occupier down liberates")
	assert(towns.get_occupiers_remaining("graufels") == 0)
	towns.register_occupier_death("graufels")
	assert(towns.get_stance("graufels") == towns.STANCE_NEUTRAL, "stray deaths after liberation are inert")
	# The count is persisted, not just held in live nodes.
	_reset("graufels")
	towns.begin_occupation("graufels", 4)
	var serialized: Dictionary = global._serialize_state()
	var saved: Dictionary = (serialized.get("town_states", {}) as Dictionary).get("graufels", {})
	assert(int(saved.get("occupiers_remaining", 0)) == 4, "garrison size must survive the save")
	_reset("graufels")


## Every town script must still compile with the autoloads present (--check-only
## cannot see `towns`/`global`, so this is where compile regressions surface).
func _test_town_scripts_load() -> void:
	for path in [
		"res://scripts/town/town_manager.gd",
		"res://scripts/town/town_registry.gd",
		"res://scripts/town/town_builder.gd",
		"res://scripts/town/town_building.gd",
		"res://scripts/town/town_board_zone.gd",
		"res://scripts/town/town_ui.gd",
		"res://scripts/town/town_knight.gd",
		"res://scripts/town/villager_npc.gd",
		"res://scripts/town/traveling_merchant.gd",
		"res://scripts/town/raid_director.gd",
		"res://scripts/town/barbarian.gd",
		"res://scripts/town/barbarian_chief.gd",
	]:
		var script: Variant = load(String(path))
		assert(script is GDScript and (script as GDScript).can_instantiate(),
			"failed to compile %s" % path)
	# APIs the raid director depends on (militia defenders, debug raid trigger).
	assert(_script_has_method(load("res://scripts/town/town_knight.gd"), "setup_militia"))
	assert(_script_has_method(load("res://scripts/town/raid_director.gd"), "trigger_raid_now"))


static func _script_has_method(script: GDScript, method_name: String) -> bool:
	for entry in script.get_script_method_list():
		if String((entry as Dictionary).get("name", "")) == method_name:
			return true
	return false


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


## Town actors are add_child()ed BEFORE configure() runs, so their _ready (and
## first frames) see an empty town_id. No such call may mint a state entry
## keyed "" — that junk entry used to be written straight into savegame.json.
func _test_no_empty_town_id_state() -> void:
	global.town_states.erase("")
	# Direct probes with an empty id must all be inert.
	towns.get_state("")
	towns.get_stance("")
	towns.get_reputation("")
	towns.mark_visited("")
	towns.add_reputation("", 10)
	towns.get_building_damage("", 0)
	towns.get_knight_status("")
	towns.has_edict("", "militia")
	towns.get_occupiers_remaining("")
	assert(not global.town_states.has(""),
		"an empty town id must never create persisted state")
	# And the same through a real built town (actors configured after add_child).
	var host := Node2D.new()
	add_child(host)
	var built: Node2D = TownBuilderLib.build("halmstead", host)
	assert(built != null, "TownBuilder must build halmstead")
	await get_tree().process_frame
	assert(not global.town_states.has(""),
		"building a town must not create an empty-id state entry")
	var serialized: Dictionary = global._serialize_state()
	assert(not (serialized.get("town_states", {}) as Dictionary).has(""),
		"an empty-id entry must never reach the save file")
	host.queue_free()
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
