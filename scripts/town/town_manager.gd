extends Node

## Autoload "towns" — persistent town state and the town-control state machine.
## State lives in global.town_states (one Dictionary per town id) so it rides
## the existing savegame.json flow. All mutations go through this API.

# Explicit preload instead of relying on the global class cache (which only
# refreshes on editor scans) so headless runs always resolve it.
const TownRegistry := preload("res://scripts/town/town_registry.gd")

signal stance_changed(town_id: String, new_stance: String)
signal reputation_changed(town_id: String, value: int)
signal building_state_changed(town_id: String, index: int)
signal raid_started(town_id: String)
signal raid_ended(town_id: String, town_survived: bool)
signal taxes_available(town_id: String, amount: int)

const STANCE_HOSTILE := "hostile"
const STANCE_NEUTRAL := "neutral"
const STANCE_FRIENDLY := "friendly"
const STANCE_RULED := "ruled"
const STANCE_OCCUPIED := "occupied"
const STANCE_RAZED := "razed"

const KNIGHT_NONE := "none"
const KNIGHT_RULING := "ruling"
const KNIGHT_DEFEATED := "defeated"
const KNIGHT_SUBORDINATE := "subordinate"

const REP_NEUTRAL_THRESHOLD := 30
const REP_FRIENDLY_THRESHOLD := 60
const REP_VILLAGE_RULE_THRESHOLD := 90
const REP_OATH_THRESHOLD := 75
const CONQUEST_REP_PENALTY := 30
const OATH_REP_BONUS := 10
const RAID_SAVED_REP_BONUS := 15
const LIBERATE_REP_BONUS := 15

const TRADE_REP_PER_EXCHANGE := 2
const TRADE_REP_BIG_BONUS := 3        # extra when a single exchange >= 150 coins
const TRADE_SOCIAL_XP := 15

const GAME_DAY_SECONDS := 20.0 * 60.0  # matches global world day cycle
const TAX_PER_DAY_VILLAGE := 40
const TAX_PER_DAY_CITY := 120
const TAX_RATE_MULTIPLIERS := {"low": 0.5, "normal": 1.0, "high": 1.6}
const HIGH_TAX_REP_DRAIN_PER_DAY := 2
const LOW_TAX_REP_GAIN_PER_DAY := 1
const TREASURY_CAP_DAYS := 8.0

const REBUILD_COST_VILLAGE := 80
const REBUILD_COST_CITY := 150
const RAZED_DAMAGE_THRESHOLD := 0.85
const BUILDING_RUINED_THRESHOLD := 0.999

const EDICT_COSTS := {"watchtower": 400, "militia": 600, "festival": 250}
const FESTIVAL_REP_BONUS := 10

const RAID_MIN_INTERVAL_SECONDS := 3600  # per-town real-time cooldown

var _accrue_timer := 0.0


func _process(delta: float) -> void:
	_accrue_timer += delta
	if _accrue_timer >= 10.0:
		_accrue_timer = 0.0
		accrue_taxes()


# ---------------------------------------------------------------------------
# State access
# ---------------------------------------------------------------------------

func get_state(town_id: String) -> Dictionary:
	var states: Dictionary = global.town_states
	if not states.has(town_id):
		states[town_id] = _default_state(town_id)
	var state: Dictionary = states[town_id]
	# Backfill keys for saves from older versions.
	var defaults := _default_state(town_id)
	for key in defaults.keys():
		if not state.has(key):
			state[key] = defaults[key]
	return state


func _default_state(town_id: String) -> Dictionary:
	var def := TownRegistry.get_town(town_id)
	var knight_status := KNIGHT_NONE
	if TownRegistry.has_knight(town_id):
		knight_status = KNIGHT_RULING
	return {
		"stance": String(def.get("initial_stance", STANCE_NEUTRAL)),
		"reputation": 0,
		"knight_status": knight_status,
		"building_damage": {},
		"tax_rate": "normal",
		"treasury": 0,
		"last_tax_stamp": _play_time_now(),
		"last_raid_unix": 0,
		"pre_occupation_stance": "",
		"pre_razed_stance": "",
		"quests": {},
		"edicts": {},
		"velmare_popularity": 0,
		"visited": false,
	}


func _play_time_now() -> float:
	return float(global.total_play_time_seconds)


func get_stance(town_id: String) -> String:
	return String(get_state(town_id).get("stance", STANCE_NEUTRAL))


func get_reputation(town_id: String) -> int:
	return int(get_state(town_id).get("reputation", 0))


func is_player_ruler(town_id: String) -> bool:
	return get_stance(town_id) == STANCE_RULED


func mark_visited(town_id: String) -> void:
	var state := get_state(town_id)
	if not bool(state.get("visited", false)):
		state["visited"] = true
		global.save_to_disk()


func get_display_stance_text(town_id: String) -> String:
	match get_stance(town_id):
		STANCE_HOSTILE:
			return "Hostile"
		STANCE_NEUTRAL:
			return "Neutral"
		STANCE_FRIENDLY:
			return "Friendly"
		STANCE_RULED:
			return "Under your rule"
		STANCE_OCCUPIED:
			return "Occupied by barbarians!"
		STANCE_RAZED:
			return "Razed"
	return "Unknown"


# ---------------------------------------------------------------------------
# Reputation & stance ladder
# ---------------------------------------------------------------------------

func add_reputation(town_id: String, amount: int) -> void:
	var state := get_state(town_id)
	var before := int(state.get("reputation", 0))
	var after := clampi(before + amount, 0, 100)
	if after == before:
		return
	state["reputation"] = after
	reputation_changed.emit(town_id, after)
	_apply_stance_promotions(town_id)
	global.save_to_disk()


func _apply_stance_promotions(town_id: String) -> void:
	var state := get_state(town_id)
	var stance := String(state.get("stance", STANCE_NEUTRAL))
	var rep := int(state.get("reputation", 0))
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	if stance == STANCE_HOSTILE and rep >= REP_NEUTRAL_THRESHOLD:
		_set_stance(town_id, STANCE_NEUTRAL)
		global.queue_tutorial_text("%s no longer treats you as an enemy." % town_name)
	elif stance == STANCE_NEUTRAL and rep >= REP_FRIENDLY_THRESHOLD:
		_set_stance(town_id, STANCE_FRIENDLY)
		global.queue_tutorial_text("%s now counts you a friend." % town_name)
	elif stance == STANCE_FRIENDLY and rep < 20:
		_set_stance(town_id, STANCE_NEUTRAL)


func _set_stance(town_id: String, new_stance: String) -> void:
	var state := get_state(town_id)
	if String(state.get("stance", "")) == new_stance:
		return
	state["stance"] = new_stance
	stance_changed.emit(town_id, new_stance)


func record_trade(town_id: String, coins_value: int) -> void:
	var rep := TRADE_REP_PER_EXCHANGE
	if coins_value >= 150:
		rep += TRADE_REP_BIG_BONUS
	add_reputation(town_id, rep)
	global.add_social_xp(TRADE_SOCIAL_XP, false)


func can_offer_village_rule(town_id: String) -> bool:
	return not TownRegistry.has_knight(town_id) \
		and get_stance(town_id) == STANCE_FRIENDLY \
		and get_reputation(town_id) >= REP_VILLAGE_RULE_THRESHOLD


func can_offer_knight_oath(town_id: String) -> bool:
	var state := get_state(town_id)
	return TownRegistry.has_knight(town_id) \
		and String(state.get("knight_status", "")) == KNIGHT_RULING \
		and get_reputation(town_id) >= REP_OATH_THRESHOLD


func set_ruler_player(town_id: String, via_conquest: bool) -> void:
	var state := get_state(town_id)
	if via_conquest:
		state["reputation"] = maxi(0, int(state.get("reputation", 0)) - CONQUEST_REP_PENALTY)
		if TownRegistry.has_knight(town_id):
			state["knight_status"] = KNIGHT_DEFEATED
	else:
		state["reputation"] = clampi(int(state.get("reputation", 0)) + OATH_REP_BONUS, 0, 100)
		if TownRegistry.has_knight(town_id):
			state["knight_status"] = KNIGHT_SUBORDINATE
	state["last_tax_stamp"] = _play_time_now()
	_set_stance(town_id, STANCE_RULED)
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	global.queue_tutorial_text("You now rule %s! Visit the town board to govern it." % town_name)
	global.save_to_disk()


func set_knight_status(town_id: String, status: String) -> void:
	get_state(town_id)["knight_status"] = status
	global.save_to_disk()


func get_knight_status(town_id: String) -> String:
	return String(get_state(town_id).get("knight_status", KNIGHT_NONE))


# ---------------------------------------------------------------------------
# Taxes & edicts
# ---------------------------------------------------------------------------

func get_tax_per_day(town_id: String) -> int:
	var base := TAX_PER_DAY_CITY if TownRegistry.is_city(town_id) else TAX_PER_DAY_VILLAGE
	var rate := String(get_state(town_id).get("tax_rate", "normal"))
	var mult := float(TAX_RATE_MULTIPLIERS.get(rate, 1.0))
	var prosperity := 1.0 - get_average_damage(town_id)
	return int(round(base * mult * prosperity))


func accrue_taxes() -> void:
	for town_id in TownRegistry.town_ids():
		var state := get_state(town_id)
		if String(state.get("stance", "")) != STANCE_RULED:
			state["last_tax_stamp"] = _play_time_now()
			continue
		var stamp := float(state.get("last_tax_stamp", _play_time_now()))
		var elapsed := _play_time_now() - stamp
		if elapsed < GAME_DAY_SECONDS:
			continue
		var days := int(elapsed / GAME_DAY_SECONDS)
		state["last_tax_stamp"] = stamp + days * GAME_DAY_SECONDS
		var per_day := get_tax_per_day(town_id)
		var cap := int(round(per_day * TREASURY_CAP_DAYS))
		var before := int(state.get("treasury", 0))
		state["treasury"] = mini(cap, before + per_day * days)
		var rate := String(state.get("tax_rate", "normal"))
		if rate == "high":
			add_reputation(town_id, -HIGH_TAX_REP_DRAIN_PER_DAY * days)
		elif rate == "low":
			add_reputation(town_id, LOW_TAX_REP_GAIN_PER_DAY * days)
		if int(state.get("treasury", 0)) > before:
			taxes_available.emit(town_id, int(state.get("treasury", 0)))


func collect_taxes(town_id: String) -> int:
	var state := get_state(town_id)
	var amount := int(state.get("treasury", 0))
	if amount <= 0:
		return 0
	state["treasury"] = 0
	var player := _find_player()
	if player != null and player.has_method("add_coins"):
		player.add_coins(amount)
	else:
		global.coins += amount
	global.save_to_disk()
	return amount


func set_tax_rate(town_id: String, rate: String) -> void:
	if not TAX_RATE_MULTIPLIERS.has(rate):
		return
	get_state(town_id)["tax_rate"] = rate
	global.save_to_disk()


func has_edict(town_id: String, edict: String) -> bool:
	return bool((get_state(town_id).get("edicts", {}) as Dictionary).get(edict, false))


func purchase_edict(town_id: String, edict: String) -> bool:
	if not EDICT_COSTS.has(edict) or has_edict(town_id, edict):
		return false
	var cost := int(EDICT_COSTS[edict])
	var player := _find_player()
	if player == null or not player.has_method("spend_coins"):
		return false
	if not player.spend_coins(cost):
		return false
	var state := get_state(town_id)
	var edicts: Dictionary = state.get("edicts", {})
	edicts[edict] = true
	state["edicts"] = edicts
	if edict == "festival":
		add_reputation(town_id, FESTIVAL_REP_BONUS)
		edicts["festival"] = false  # festivals are repeatable
	global.save_to_disk()
	return true


# ---------------------------------------------------------------------------
# Damage, raids, rebuilding
# ---------------------------------------------------------------------------

func get_building_damage(town_id: String, index: int) -> float:
	var damage: Dictionary = get_state(town_id).get("building_damage", {})
	return clampf(float(damage.get(str(index), 0.0)), 0.0, 1.0)


func is_building_ruined(town_id: String, index: int) -> bool:
	return get_building_damage(town_id, index) >= BUILDING_RUINED_THRESHOLD


func damage_building(town_id: String, index: int, amount: float) -> void:
	var state := get_state(town_id)
	var damage: Dictionary = state.get("building_damage", {})
	var before := clampf(float(damage.get(str(index), 0.0)), 0.0, 1.0)
	var after := clampf(before + amount, 0.0, 1.0)
	if is_equal_approx(before, after):
		return
	damage[str(index)] = after
	state["building_damage"] = damage
	building_state_changed.emit(town_id, index)
	if get_average_damage(town_id) >= RAZED_DAMAGE_THRESHOLD:
		_mark_razed(town_id)


func get_average_damage(town_id: String) -> float:
	var count := TownRegistry.building_entries(town_id).size()
	if count == 0:
		return 0.0
	var damage: Dictionary = get_state(town_id).get("building_damage", {})
	var total := 0.0
	for value in damage.values():
		total += clampf(float(value), 0.0, 1.0)
	return total / float(count)


func _mark_razed(town_id: String) -> void:
	var state := get_state(town_id)
	var stance := String(state.get("stance", STANCE_NEUTRAL))
	if stance == STANCE_RAZED:
		return
	if stance != STANCE_OCCUPIED:
		state["pre_razed_stance"] = stance
	elif String(state.get("pre_razed_stance", "")).is_empty():
		state["pre_razed_stance"] = String(state.get("pre_occupation_stance", STANCE_NEUTRAL))
	_set_stance(town_id, STANCE_RAZED)
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	global.queue_tutorial_text("%s has been burned to the ground..." % town_name)
	global.save_to_disk()


func is_razed(town_id: String) -> bool:
	return get_stance(town_id) == STANCE_RAZED


func get_rebuild_cost(town_id: String) -> int:
	return REBUILD_COST_CITY if TownRegistry.is_city(town_id) else REBUILD_COST_VILLAGE


func rebuild_building(town_id: String, index: int) -> bool:
	if get_building_damage(town_id, index) <= 0.0:
		return false
	var player := _find_player()
	if player == null or not player.has_method("spend_coins"):
		return false
	if not player.spend_coins(get_rebuild_cost(town_id)):
		return false
	var state := get_state(town_id)
	var damage: Dictionary = state.get("building_damage", {})
	damage[str(index)] = 0.0
	state["building_damage"] = damage
	building_state_changed.emit(town_id, index)
	if get_stance(town_id) == STANCE_RAZED and get_average_damage(town_id) < 0.5:
		var restored := String(state.get("pre_razed_stance", STANCE_NEUTRAL))
		state["pre_razed_stance"] = ""
		_set_stance(town_id, restored if not restored.is_empty() else STANCE_NEUTRAL)
		add_reputation(town_id, 10)
		var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
		global.queue_tutorial_text("%s rises from the ashes!" % town_name)
	global.save_to_disk()
	return true


func can_start_raid(town_id: String) -> bool:
	var state := get_state(town_id)
	if not bool(state.get("visited", false)):
		return false
	var stance := String(state.get("stance", STANCE_NEUTRAL))
	if stance == STANCE_OCCUPIED or stance == STANCE_RAZED:
		return false
	var now := int(Time.get_unix_time_from_system())
	return now - int(state.get("last_raid_unix", 0)) >= RAID_MIN_INTERVAL_SECONDS


func notify_raid_started(town_id: String) -> void:
	var state := get_state(town_id)
	state["last_raid_unix"] = int(Time.get_unix_time_from_system())
	raid_started.emit(town_id)
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	global.queue_tutorial_text("Barbarians are attacking %s!" % town_name)
	global.save_to_disk()


func notify_raid_ended(town_id: String, town_survived: bool, player_helped: bool) -> void:
	raid_ended.emit(town_id, town_survived)
	if town_survived and player_helped:
		add_reputation(town_id, RAID_SAVED_REP_BONUS)
		var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
		global.queue_tutorial_text("%s thanks you for driving off the raiders! (+%d reputation)" % [town_name, RAID_SAVED_REP_BONUS])
	global.save_to_disk()


func begin_occupation(town_id: String) -> void:
	var state := get_state(town_id)
	var stance := String(state.get("stance", STANCE_NEUTRAL))
	if stance == STANCE_OCCUPIED:
		return
	state["pre_occupation_stance"] = stance
	state["treasury"] = 0
	_set_stance(town_id, STANCE_OCCUPIED)
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	global.queue_tutorial_text("Barbarians have seized %s! Drive them out to free it." % town_name)
	global.save_to_disk()


func liberate(town_id: String) -> void:
	var state := get_state(town_id)
	if String(state.get("stance", "")) != STANCE_OCCUPIED:
		return
	var restored := String(state.get("pre_occupation_stance", STANCE_NEUTRAL))
	state["pre_occupation_stance"] = ""
	_set_stance(town_id, restored if not restored.is_empty() else STANCE_NEUTRAL)
	add_reputation(town_id, LIBERATE_REP_BONUS)
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	global.queue_tutorial_text("You liberated %s! (+%d reputation)" % [town_name, LIBERATE_REP_BONUS])
	global.save_to_disk()


# ---------------------------------------------------------------------------
# Quests
# ---------------------------------------------------------------------------

func get_quest_state(town_id: String, quest_id: String) -> Dictionary:
	var state := get_state(town_id)
	var quests: Dictionary = state.get("quests", {})
	if not quests.has(quest_id):
		quests[quest_id] = {"accepted": false, "completed": false, "start_value": 0}
		state["quests"] = quests
	return quests[quest_id]


func accept_quest(town_id: String, quest_id: String, start_value: int = 0) -> void:
	var quest_state := get_quest_state(town_id, quest_id)
	quest_state["accepted"] = true
	quest_state["start_value"] = start_value
	global.save_to_disk()


func complete_quest(town_id: String, quest_id: String) -> void:
	var quest_state := get_quest_state(town_id, quest_id)
	if bool(quest_state.get("completed", false)):
		return
	quest_state["completed"] = true
	var quest := TownRegistry.get_quest(quest_id)
	add_reputation(town_id, int(quest.get("rep", 10)))
	var player := _find_player()
	if player != null:
		if player.has_method("add_coins"):
			player.add_coins(int(quest.get("coins", 0)))
		if player.has_method("add_xp"):
			player.add_xp(int(quest.get("xp", 0)))
	global.save_to_disk()


# ---------------------------------------------------------------------------
# Velmare popularity
# ---------------------------------------------------------------------------

func get_velmare_popularity() -> int:
	return int(get_state("velmare").get("velmare_popularity", 0))


func add_velmare_popularity(amount: int) -> void:
	var state := get_state("velmare")
	state["velmare_popularity"] = clampi(int(state.get("velmare_popularity", 0)) + amount, 0, 100)
	global.save_to_disk()


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _find_player() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("player")
