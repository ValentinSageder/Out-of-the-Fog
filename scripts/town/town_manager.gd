extends Node

## Autoload "towns" — persistent town state and the town-control state machine.
## State lives in global.town_states (one Dictionary per town id) so it rides
## the existing savegame.json flow. All mutations go through this API and are
## persisted via a debounced save (see _sync_to_global).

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
const LIBERATE_REP_BONUS := 20

# Hostile towns refuse dialogue and trade; a coin peace offering is the one
# interaction they accept (repeatable) so hostility is always escapable.
const PEACE_OFFERING_COST := 25
const PEACE_OFFERING_REP := 8

# DESIGN section 3.4: the knight's oath is a challenge quest THEN an honor duel.
# The challenge is stored in the town quests dict and tracked with the same
# barbarian kill counter the "kill_barbarians" villager quests use.
const KNIGHT_CHALLENGE_QUEST := "knight_challenge"
const KNIGHT_CHALLENGE_TARGET := 5
const KNIGHT_CHALLENGE_REP := 8

const TRADE_REP_PER_EXCHANGE := 2
const TRADE_REP_COIN_STEP := 25       # +1 rep per full 25 coins of trade value
const TRADE_SOCIAL_XP := 2

const GAME_DAY_SECONDS := 20.0 * 60.0  # matches global world day cycle (20 real minutes)
const TAX_ACCRUE_INTERVAL_SECONDS := 30.0
const TAX_PER_DAY_VILLAGE := 40
const TAX_PER_DAY_CITY := 120
const TAX_PER_DAY_CAPITAL := 200
const TAX_RATE_MULTIPLIERS := {"low": 0.5, "normal": 1.0, "high": 1.6}
const HIGH_TAX_REP_DRAIN_PER_DAY := 1
const LOW_TAX_REP_GAIN_PER_DAY := 1
const TREASURY_CAP_DAYS := 8.0
const TAXES_NOTIFY_THRESHOLD := 50

# Capitals are not in TownRegistry.TOWNS (their scenes are bespoke) but get
# full state dicts through get_state auto-init.
const CAPITAL_IDS: Array[String] = ["velmare", "khaz_mordain", "hohenfels"]

const REBUILD_COST_VILLAGE := 80
const REBUILD_COST_CITY := 150
# A town counts as razed when at least this fraction of its buildings sit at
# damage >= RAZED_BUILDING_DAMAGE_THRESHOLD.
const RAZED_TOWN_FRACTION := 0.6
const RAZED_BUILDING_DAMAGE_THRESHOLD := 0.95
const BUILDING_RUINED_THRESHOLD := 0.999

const EDICT_COSTS := {"watchtower": 400, "militia": 600, "festival": 250}
const FESTIVAL_REP_BONUS := 10

const RAID_MIN_INTERVAL_SECONDS := 3600  # per-town real-time cooldown

const SAVE_DEBOUNCE_SECONDS := 2.0

var _tax_timer: Timer
var _save_timer: Timer
# World-clock day tracking: the global clock only exposes an hour-of-day
# (get_world_clock_hour, 0..24 over the 20-minute cycle), so elapsed days are
# tracked by counting midnight wrap-arounds and adding the fractional hour.
var _world_day_counter: int = 0
var _last_observed_clock_hour: float = -1.0
# Throwaway state handed to callers that ask about an empty town id (see
# get_state); it is deliberately outside global.town_states so it never saves.
var _unowned_state: Dictionary = {}


func _ready() -> void:
	# global (autoloaded before towns) has already restored town_states from
	# disk; get_state merges registry defaults over every loaded entry, so
	# touching each registry town here completes the restore/merge up front.
	_observe_world_clock()
	# Migration: drop the junk ""-keyed entry older builds wrote when town
	# actors touched this autoload before configure() gave them their id.
	global.town_states.erase("")
	for town_id in TownRegistry.town_ids():
		get_state(String(town_id))
	_tax_timer = Timer.new()
	_tax_timer.wait_time = TAX_ACCRUE_INTERVAL_SECONDS
	_tax_timer.one_shot = false
	_tax_timer.autostart = true
	_tax_timer.timeout.connect(accrue_taxes)
	add_child(_tax_timer)
	_save_timer = Timer.new()
	_save_timer.wait_time = SAVE_DEBOUNCE_SECONDS
	_save_timer.one_shot = true
	_save_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_save_timer.timeout.connect(_flush_save)
	add_child(_save_timer)


# Lifetime barbarian kill counter for "kill_barbarians" town quests
# (persisted inside global.town_states under a reserved pseudo-town key).
func get_barbarian_kill_count() -> int:
	return int(get_state("_counters").get("barbarian_kills", 0))


func register_barbarian_kill() -> void:
	var counters := get_state("_counters")
	counters["barbarian_kills"] = int(counters.get("barbarian_kills", 0)) + 1
	_sync_to_global()


# ---------------------------------------------------------------------------
# State access
# ---------------------------------------------------------------------------

## Town actors are add_child()ed before configure() runs, so their _ready and
## first frames call in here with town_id still "". Such calls get a shared
## scratch dict that is NEVER stored in global.town_states — otherwise every
## region boot wrote a junk ""-keyed entry straight into savegame.json.
func get_state(town_id: String) -> Dictionary:
	if town_id.is_empty():
		if _unowned_state.is_empty():
			_unowned_state = _default_state("")
		return _unowned_state
	var states: Dictionary = global.town_states
	if not states.has(town_id):
		states[town_id] = _default_state(town_id)
	var state: Dictionary = states[town_id]
	# Backfill keys for saves from older versions (merge over registry defaults).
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
		"last_tax_day": _current_world_days(),
		"last_tax_stamp": _play_time_now(),
		"last_raid_unix": 0,
		"pre_occupation_stance": "",
		"pre_razed_stance": "",
		"occupiers_remaining": 0,
		"village_rule_offered": false,
		"quests": {},
		"edicts": {},
		"velmare_popularity": 0,
		"visited": false,
	}


func _play_time_now() -> float:
	return float(global.total_play_time_seconds)


## Total elapsed world-clock time in fractional days since the manager started
## (persisted stamps older than the current value simply accrue; stamps ahead of
## it — e.g. after loading a save from a longer session — are clamped forward).
func _current_world_days() -> float:
	_observe_world_clock()
	return float(_world_day_counter) + maxf(_last_observed_clock_hour, 0.0) / 24.0


func _observe_world_clock() -> void:
	var hour := clampf(float(global.get_world_clock_hour()), 0.0, 24.0)
	if _last_observed_clock_hour < 0.0:
		_last_observed_clock_hour = hour
		return
	if hour < _last_observed_clock_hour - 0.001:
		_world_day_counter += 1  # clock wrapped past midnight
	_last_observed_clock_hour = hour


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
		_sync_to_global()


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
	_apply_stance_ladder(town_id, before, after)
	_announce_village_rule_offer(town_id)
	_sync_to_global()


## DESIGN section 3.3: knightless villages' elders offer rulership at rep >= 90.
## Toasted once, the first time the town becomes eligible; the standing offer
## itself lives on the town board (town_ui.open_town_board).
func _announce_village_rule_offer(town_id: String) -> void:
	var state := get_state(town_id)
	if bool(state.get("village_rule_offered", false)) or not can_offer_village_rule(town_id):
		return
	state["village_rule_offered"] = true
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	global.queue_tutorial_text("The elders of %s offer you rulership — speak at the town board." % town_name)


## Promote when rep reaches a threshold; demote (one rung per change) only when
## the change drops rep from at-or-above a threshold to below it — a town is
## never auto-demoted unless its reputation actually falls under the rung it
## earned.
func _apply_stance_ladder(town_id: String, before: int, after: int) -> void:
	var state := get_state(town_id)
	var stance := String(state.get("stance", STANCE_NEUTRAL))
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	if after > before:
		if stance == STANCE_HOSTILE and after >= REP_NEUTRAL_THRESHOLD:
			_set_stance(town_id, STANCE_NEUTRAL)
			global.queue_tutorial_text("%s no longer treats you as an enemy." % town_name)
			stance = STANCE_NEUTRAL
		if stance == STANCE_NEUTRAL and after >= REP_FRIENDLY_THRESHOLD:
			_set_stance(town_id, STANCE_FRIENDLY)
			global.queue_tutorial_text("%s now counts you a friend." % town_name)
	else:
		if stance == STANCE_FRIENDLY and before >= REP_FRIENDLY_THRESHOLD and after < REP_FRIENDLY_THRESHOLD:
			_set_stance(town_id, STANCE_NEUTRAL)
		elif stance == STANCE_NEUTRAL and before >= REP_NEUTRAL_THRESHOLD and after < REP_NEUTRAL_THRESHOLD:
			_set_stance(town_id, STANCE_HOSTILE)
			global.queue_tutorial_text("%s has turned against you." % town_name)


func _set_stance(town_id: String, new_stance: String) -> void:
	var state := get_state(town_id)
	if String(state.get("stance", "")) == new_stance:
		return
	state["stance"] = new_stance
	stance_changed.emit(town_id, new_stance)


func record_trade(town_id: String, coins_value: int) -> void:
	var rep := TRADE_REP_PER_EXCHANGE + int(maxi(0, coins_value) / float(TRADE_REP_COIN_STEP))
	add_reputation(town_id, rep)
	# Skip the eager save inside add_social_xp; the debounced save covers it.
	global.add_social_xp(TRADE_SOCIAL_XP, false)
	_sync_to_global()


func can_offer_village_rule(town_id: String) -> bool:
	return not TownRegistry.has_knight(town_id) \
		and get_stance(town_id) == STANCE_FRIENDLY \
		and get_reputation(town_id) >= REP_VILLAGE_RULE_THRESHOLD


## The town's coin peace offering: the ONE interaction a hostile town accepts.
## Repeatable, so hostility always has a way out even with trade/quests closed.
func try_peace_offering(town_id: String) -> bool:
	var player := _find_player()
	if player == null or not player.has_method("spend_coins"):
		return false
	if not player.spend_coins(PEACE_OFFERING_COST):
		return false
	add_reputation(town_id, PEACE_OFFERING_REP)
	return true


# ---------------------------------------------------------------------------
# Knight oath: challenge quest (stage 1) then the honor duel (stage 2)
# ---------------------------------------------------------------------------

## True while the knight is ready to ASSIGN the challenge (rep earned, quest
## not yet taken).
func can_offer_knight_challenge(town_id: String) -> bool:
	return _knight_stage_eligible(town_id) and not is_knight_challenge_accepted(town_id)


func is_knight_challenge_accepted(town_id: String) -> bool:
	return bool(get_quest_state(town_id, KNIGHT_CHALLENGE_QUEST).get("accepted", false))


func is_knight_challenge_complete(town_id: String) -> bool:
	return bool(get_quest_state(town_id, KNIGHT_CHALLENGE_QUEST).get("completed", false))


func accept_knight_challenge(town_id: String) -> void:
	if not can_offer_knight_challenge(town_id):
		return
	accept_quest(town_id, KNIGHT_CHALLENGE_QUEST, get_barbarian_kill_count())


## Barbarians slain since the challenge was accepted, capped at the target.
func get_knight_challenge_progress(town_id: String) -> int:
	var quest_state := get_quest_state(town_id, KNIGHT_CHALLENGE_QUEST)
	if not bool(quest_state.get("accepted", false)):
		return 0
	var start_value := int(quest_state.get("start_value", 0))
	return clampi(get_barbarian_kill_count() - start_value, 0, KNIGHT_CHALLENGE_TARGET)


## Marks the challenge done once the kill target is met; returns true on the
## transition so callers can play the "challenge met" beat exactly once.
func try_complete_knight_challenge(town_id: String) -> bool:
	if is_knight_challenge_complete(town_id) or not is_knight_challenge_accepted(town_id):
		return false
	if get_knight_challenge_progress(town_id) < KNIGHT_CHALLENGE_TARGET:
		return false
	get_quest_state(town_id, KNIGHT_CHALLENGE_QUEST)["completed"] = true
	add_reputation(town_id, KNIGHT_CHALLENGE_REP)
	_sync_to_global()
	return true


func _knight_stage_eligible(town_id: String) -> bool:
	return TownRegistry.has_knight(town_id) \
		and String(get_state(town_id).get("knight_status", "")) == KNIGHT_RULING \
		and get_reputation(town_id) >= REP_OATH_THRESHOLD


## The honor duel unlocks only after the challenge quest is finished.
func can_offer_knight_oath(town_id: String) -> bool:
	return _knight_stage_eligible(town_id) and is_knight_challenge_complete(town_id)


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
	reputation_changed.emit(town_id, int(state.get("reputation", 0)))
	_stamp_tax_time(state, _current_world_days(), _play_time_now())
	_set_stance(town_id, STANCE_RULED)
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	global.queue_tutorial_text("You now rule %s! Visit the town board to govern it." % town_name)
	_sync_to_global()


func set_knight_status(town_id: String, status: String) -> void:
	get_state(town_id)["knight_status"] = status
	_sync_to_global()


func get_knight_status(town_id: String) -> String:
	return String(get_state(town_id).get("knight_status", KNIGHT_NONE))


# ---------------------------------------------------------------------------
# Taxes & edicts
# ---------------------------------------------------------------------------

func get_tax_per_day(town_id: String) -> int:
	var base := TAX_PER_DAY_VILLAGE
	if CAPITAL_IDS.has(town_id):
		base = TAX_PER_DAY_CAPITAL
	elif TownRegistry.is_city(town_id):
		base = TAX_PER_DAY_CITY
	var rate := String(get_state(town_id).get("tax_rate", "normal"))
	var mult := float(TAX_RATE_MULTIPLIERS.get(rate, 1.0))
	var prosperity := 1.0 - get_average_damage(town_id)
	return int(round(base * mult * prosperity))


## Called on the 30 s timer (and directly by tests). One game day = one full
## world-clock cycle (20 real minutes). Elapsed days are the larger of two
## trackers that both stamp together on every accrual, so nothing double-counts:
## the wrap-counting world-clock day counter (primary; also runs while no player
## exists) and total play time / GAME_DAY_SECONDS (covers pinned-clock modes and
## lets tests backdate last_tax_stamp). Whole days accrue; the fractional
## remainder carries over in the stamps.
func accrue_taxes() -> void:
	var now_days := _current_world_days()
	var play_now := _play_time_now()
	var changed := false
	for town_id in _all_town_ids():
		var state := get_state(town_id)
		if String(state.get("stance", "")) != STANCE_RULED:
			continue
		var day_stamp := float(state.get("last_tax_day", now_days))
		var play_stamp := float(state.get("last_tax_stamp", play_now))
		# Stale stamps ahead of the current trackers (save from a longer
		# session, clock reset) restart from now instead of blocking forever.
		var clock_elapsed := maxf(0.0, now_days - day_stamp)
		var play_elapsed := maxf(0.0, (play_now - play_stamp) / GAME_DAY_SECONDS)
		var elapsed := maxf(clock_elapsed, play_elapsed)
		if elapsed < 1.0:
			if day_stamp > now_days or play_stamp > play_now:
				# Clamp each tracker independently: only reset the stale one so
				# valid fractional progress on the other tracker survives.
				_stamp_tax_time(state, minf(day_stamp, now_days), minf(play_stamp, play_now))
				changed = true
			continue
		var days := int(elapsed)
		var remainder := elapsed - float(days)
		_stamp_tax_time(state, now_days - remainder, play_now - remainder * GAME_DAY_SECONDS)
		var per_day := get_tax_per_day(town_id)
		var cap := int(round(per_day * TREASURY_CAP_DAYS))
		var before := int(state.get("treasury", 0))
		var after := mini(cap, before + per_day * days)
		state["treasury"] = after
		var rate := String(state.get("tax_rate", "normal"))
		if rate == "high":
			add_reputation(town_id, -HIGH_TAX_REP_DRAIN_PER_DAY * days)
		elif rate == "low":
			add_reputation(town_id, LOW_TAX_REP_GAIN_PER_DAY * days)
		if before < TAXES_NOTIFY_THRESHOLD and after >= TAXES_NOTIFY_THRESHOLD:
			taxes_available.emit(town_id, after)
		changed = true
	if changed:
		_sync_to_global()


func _stamp_tax_time(state: Dictionary, day_stamp: float, play_stamp: float) -> void:
	state["last_tax_day"] = day_stamp
	state["last_tax_stamp"] = play_stamp


func _all_town_ids() -> Array:
	var ids: Array = TownRegistry.town_ids().duplicate()
	for key in global.town_states.keys():
		var key_str := String(key)
		if key_str.is_empty() or key_str.begins_with("_") or ids.has(key_str):
			continue
		ids.append(key_str)
	return ids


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
	_sync_to_global()
	return amount


func set_tax_rate(town_id: String, rate: String) -> void:
	if not TAX_RATE_MULTIPLIERS.has(rate):
		return
	get_state(town_id)["tax_rate"] = rate
	_sync_to_global()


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
	_sync_to_global()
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
	if _razed_condition_met(town_id):
		_mark_razed(town_id)
	_sync_to_global()


func get_average_damage(town_id: String) -> float:
	var count := TownRegistry.building_entries(town_id).size()
	if count == 0:
		return 0.0
	var damage: Dictionary = get_state(town_id).get("building_damage", {})
	var total := 0.0
	for value in damage.values():
		total += clampf(float(value), 0.0, 1.0)
	return total / float(count)


## Razed when >= 60% of the town's buildings sit at damage >= 0.95.
func _razed_condition_met(town_id: String) -> bool:
	var total := TownRegistry.building_entries(town_id).size()
	if total == 0:
		return false
	var damage: Dictionary = get_state(town_id).get("building_damage", {})
	var ruined := 0
	for value in damage.values():
		if float(value) >= RAZED_BUILDING_DAMAGE_THRESHOLD:
			ruined += 1
	return float(ruined) >= float(total) * RAZED_TOWN_FRACTION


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
	_sync_to_global()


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
	if get_stance(town_id) == STANCE_RAZED and not _razed_condition_met(town_id):
		# DESIGN section 4: rebuilt towns return to the stance they held before
		# they burned (a ruled town stays yours, a friendly town stays friendly).
		var restored := String(state.get("pre_razed_stance", ""))
		if restored.is_empty() or restored == STANCE_RAZED:
			restored = STANCE_NEUTRAL
		state["pre_razed_stance"] = ""
		if restored == STANCE_RULED:
			# The treasury clocks stopped while the town was ash; do not back-pay.
			_stamp_tax_time(state, _current_world_days(), _play_time_now())
		_set_stance(town_id, restored)
		var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
		global.queue_tutorial_text("%s rises from the ashes!" % town_name)
	_sync_to_global()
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


## `announce` is false while a warband is still marching unseen: without a
## watchtower the town only learns of the raid when the raiders arrive, and the
## director calls announce_raid() then.
func notify_raid_started(town_id: String, announce: bool = true) -> void:
	var state := get_state(town_id)
	state["last_raid_unix"] = int(Time.get_unix_time_from_system())
	raid_started.emit(town_id)
	if announce:
		announce_raid(town_id)
	_sync_to_global()


func announce_raid(town_id: String) -> void:
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	global.queue_tutorial_text("Barbarians are attacking %s!" % town_name)


func notify_raid_ended(town_id: String, town_survived: bool, player_helped: bool) -> void:
	raid_ended.emit(town_id, town_survived)
	if town_survived and player_helped:
		add_reputation(town_id, RAID_SAVED_REP_BONUS)
		var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
		global.queue_tutorial_text("%s thanks you for driving off the raiders! (+%d reputation)" % [town_name, RAID_SAVED_REP_BONUS])
	_sync_to_global()


## `occupier_count` persists how many raiders garrison the town so the garrison
## survives scene changes: the live warband nodes are freed on scene exit, and
## the raid director respawns this many barbarians the next time the region
## loads (see raid_director._restore_garrisons).
func begin_occupation(town_id: String, occupier_count: int = 0) -> void:
	var state := get_state(town_id)
	var stance := String(state.get("stance", STANCE_NEUTRAL))
	if stance == STANCE_OCCUPIED:
		return
	state["pre_occupation_stance"] = stance
	state["treasury"] = 0
	state["occupiers_remaining"] = maxi(0, occupier_count)
	_set_stance(town_id, STANCE_OCCUPIED)
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	global.queue_tutorial_text("Barbarians have seized %s! Drive them out to free it." % town_name)
	_sync_to_global()


func get_occupiers_remaining(town_id: String) -> int:
	return maxi(0, int(get_state(town_id).get("occupiers_remaining", 0)))


func set_occupiers_remaining(town_id: String, count: int) -> void:
	get_state(town_id)["occupiers_remaining"] = maxi(0, count)
	_sync_to_global()


## Called by the raid director whenever a garrisoning raider dies. The last one
## down frees the town.
func register_occupier_death(town_id: String) -> void:
	if get_stance(town_id) != STANCE_OCCUPIED:
		return
	var state := get_state(town_id)
	var remaining := maxi(0, get_occupiers_remaining(town_id) - 1)
	state["occupiers_remaining"] = remaining
	if remaining <= 0:
		liberate(town_id)
		return
	_sync_to_global()


func liberate(town_id: String) -> void:
	var state := get_state(town_id)
	if String(state.get("stance", "")) != STANCE_OCCUPIED:
		return
	var restored := String(state.get("pre_occupation_stance", STANCE_NEUTRAL))
	state["pre_occupation_stance"] = ""
	state["occupiers_remaining"] = 0
	# Restart the tax clocks so a liberated RULED town does not back-pay taxes
	# for the occupation period (the barbarians looted the treasury).
	_stamp_tax_time(state, _current_world_days(), _play_time_now())
	_set_stance(town_id, restored if not restored.is_empty() else STANCE_NEUTRAL)
	add_reputation(town_id, LIBERATE_REP_BONUS)
	raid_ended.emit(town_id, true)
	var town_name := String(TownRegistry.get_town(town_id).get("name", town_id))
	global.queue_tutorial_text("You liberated %s! (+%d reputation)" % [town_name, LIBERATE_REP_BONUS])
	_sync_to_global()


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
	_sync_to_global()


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
	_sync_to_global()


# ---------------------------------------------------------------------------
# Popularity (Velmare "Glass Ballot" campaign)
# ---------------------------------------------------------------------------

func get_popularity(town_id: String) -> int:
	return int(get_state(town_id).get("velmare_popularity", 0))


func add_popularity(town_id: String, amount: int) -> void:
	var state := get_state(town_id)
	var before := int(state.get("velmare_popularity", 0))
	var after := clampi(before + amount, 0, 100)
	if after == before:
		return
	state["velmare_popularity"] = after
	reputation_changed.emit(town_id, after)
	_sync_to_global()


func get_velmare_popularity() -> int:
	return get_popularity("velmare")


func add_velmare_popularity(amount: int) -> void:
	add_popularity("velmare", amount)


# ---------------------------------------------------------------------------
# Persistence & helpers
# ---------------------------------------------------------------------------

## Town state dicts live directly inside global.town_states (the persistence
## home the save system serializes), so the state is always in sync by
## construction; this schedules the debounced disk write.
func _sync_to_global() -> void:
	if _save_timer == null or not is_inside_tree():
		global.save_to_disk()
		return
	_save_timer.start()  # restart the debounce window


func _flush_save() -> void:
	global.save_to_disk()


func _find_player() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("player")
