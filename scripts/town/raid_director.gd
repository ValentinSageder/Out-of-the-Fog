extends Node

## Warband spawner/brain (CONTRACTS section 5). Lives under a region root.
## Rolls every 8-14 real minutes for a raid (DESIGN section 4: ~one warband per
## 1-2 in-game days, and a game day is 20 real minutes); skips while a raid is
## active, during the region's first 180 s grace, and for towns on cooldown /
## occupied / razed. Candidates are weighted by treasury with a stance bonus
## (ruled x3, friendly x2). A launched warband (3-6 barbarians + 1 chief) spawns
## in the nearest edge rect, marches to the town anchor, and torches buildings.
## Outcomes: warband wiped -> raid ended (rep bonus if the player helped);
## warband alive 90 s after arrival with avg damage >= 0.5 -> occupation
## (the warband garrisons; killing the occupiers later liberates the town).
##
## Town edicts (bought at the town board) change the raid:
##   watchtower — the warning toast fires when the warband SPAWNS instead of
##                when it arrives, and its march is held for 20 s of lead time.
##   militia    — two levy defenders muster at the anchor and fight the raiders.
##
## Occupations persist: the garrison size is stored in the town state, so a town
## seized while the player was elsewhere still has raiders to kill on re-entry.

const TownRegistry := preload("res://scripts/town/town_registry.gd")

const BARBARIAN_SCENE_PATH := "res://scenes/Town/barbarian.tscn"
const CHIEF_SCENE_PATH := "res://scenes/Town/barbarian_chief.tscn"
const KNIGHT_SCENE_PATH := "res://scenes/Town/town_knight.tscn"
const KNIGHT_SCRIPT_PATH := "res://scripts/town/town_knight.gd"

const ROLL_MIN_SECONDS := 8.0 * 60.0
const ROLL_MAX_SECONDS := 14.0 * 60.0
const REGION_GRACE_SECONDS := 180.0
const RAID_COOLDOWN_SECONDS := 3600
const TICK_INTERVAL := 1.0
const PLAYER_HELP_RADIUS := 900.0
const ARRIVAL_RADIUS := 240.0
const OCCUPATION_DELAY_SECONDS := 90.0
const OCCUPATION_DAMAGE_THRESHOLD := 0.5
const WARBAND_MIN := 3
const WARBAND_MAX := 6
const SPAWN_JITTER := 26.0

const WATCHTOWER_MARCH_DELAY := 20.0
const MILITIA_COUNT := 2
const MILITIA_SPAWN_SPREAD := 70.0
# Occupied towns saved before occupiers_remaining existed (or with a corrupted
# count) still need a killable garrison, or they can never be liberated.
const GARRISON_FALLBACK_COUNT := 3

var _town_ids: Array = []
var _edge_rects: Array = []
var _rng := RandomNumberGenerator.new()
var _roll_timer: Timer
var _tick_timer: Timer
var _ready_at := 0.0

var _raid_active := false
var _occupying := false
var _raid_town_id := ""
var _raid_anchor := Vector2.ZERO
var _warband: Array = []
var _militia: Array = []
var _player_helped := false
var _arrived_at := -1.0
var _raid_announced := false
var _march_release_at := -1.0
var _raid_building_entries: Array = []
var _garrisons_restored := false


func _ready() -> void:
	_rng.randomize()
	_ready_at = _now()
	_roll_timer = Timer.new()
	_roll_timer.one_shot = true
	_roll_timer.timeout.connect(_on_roll_timeout)
	add_child(_roll_timer)
	_schedule_next_roll()
	_tick_timer = Timer.new()
	_tick_timer.one_shot = false
	_tick_timer.wait_time = TICK_INTERVAL
	_tick_timer.autostart = true
	_tick_timer.timeout.connect(_on_monitor_tick)
	add_child(_tick_timer)


func configure(town_ids: Array, edge_rects: Array) -> void:
	_town_ids = town_ids.duplicate()
	_edge_rects = edge_rects.duplicate()
	# Deferred so the region has finished building its towns (and their anchors)
	# before garrison raiders are dropped in.
	call_deferred("_restore_garrisons")


func is_raid_active() -> bool:
	return _raid_active


func get_raid_town_id() -> String:
	return _raid_town_id


## Debug/test hook: immediately launches a raid on the given town.
func trigger_raid_now(town_id: String) -> bool:
	if _raid_active:
		return false
	return _launch_raid(town_id)


# ---------------------------------------------------------------------------
# Raid rolling
# ---------------------------------------------------------------------------

func _schedule_next_roll() -> void:
	if _roll_timer != null:
		_roll_timer.start(_rng.randf_range(ROLL_MIN_SECONDS, ROLL_MAX_SECONDS))


func _on_roll_timeout() -> void:
	_schedule_next_roll()
	if _raid_active:
		return
	if _now() - _ready_at < REGION_GRACE_SECONDS:
		return
	var candidates: Array = []
	var weights: Array = []
	var total_weight := 0.0
	for town_id_variant in _town_ids:
		var town_id := String(town_id_variant)
		if not _can_raid(town_id):
			continue
		var weight := _raid_weight(town_id)
		candidates.append(town_id)
		weights.append(weight)
		total_weight += weight
	if candidates.is_empty() or total_weight <= 0.0:
		return
	var pick := _rng.randf_range(0.0, total_weight)
	for index in range(candidates.size()):
		pick -= float(weights[index])
		if pick <= 0.0:
			_launch_raid(String(candidates[index]))
			return
	_launch_raid(String(candidates[candidates.size() - 1]))


func _can_raid(town_id: String) -> bool:
	if towns.has_method("can_start_raid"):
		return towns.can_start_raid(town_id)
	var state: Dictionary = towns.get_state(town_id)
	var stance := String(state.get("stance", "neutral"))
	if stance == "occupied" or stance == "razed":
		return false
	var now := int(Time.get_unix_time_from_system())
	return now - int(state.get("last_raid_unix", 0)) >= RAID_COOLDOWN_SECONDS


func _raid_weight(town_id: String) -> float:
	var state: Dictionary = towns.get_state(town_id)
	var weight := 10.0 + float(maxi(0, int(state.get("treasury", 0))))
	match String(state.get("stance", "neutral")):
		"ruled":
			weight *= 3.0
		"friendly":
			weight *= 2.0
	return weight


# ---------------------------------------------------------------------------
# Launch
# ---------------------------------------------------------------------------

func _launch_raid(town_id: String) -> bool:
	var def := TownRegistry.get_town(town_id)
	if def.is_empty():
		push_warning("raid_director: unknown town id %s" % town_id)
		return false
	var anchor: Vector2 = def.get("anchor", Vector2.ZERO)
	var building_entries := _building_entries_for(town_id, anchor)
	var spawn_origin := _pick_spawn_origin(anchor)
	# With a watchtower the town spots the warband massing at the border: the
	# raiders hold at the spawn point for WATCHTOWER_MARCH_DELAY seconds and the
	# warning fires now instead of on arrival.
	var forewarned := _has_edict(town_id, "watchtower")
	var march_entries: Array = [] if forewarned else building_entries
	var warband: Array = []
	var count := _rng.randi_range(WARBAND_MIN, WARBAND_MAX)
	for _index in range(count):
		var raider := _spawn_raider(BARBARIAN_SCENE_PATH, spawn_origin, town_id, anchor, march_entries, not forewarned)
		if raider != null:
			warband.append(raider)
	var chief := _spawn_raider(CHIEF_SCENE_PATH, spawn_origin, town_id, anchor, march_entries, not forewarned)
	if chief != null:
		warband.append(chief)
	if warband.is_empty():
		push_warning("raid_director: no barbarian scenes available — raid aborted")
		return false
	_warband = warband
	_raid_active = true
	_occupying = false
	_raid_town_id = town_id
	_raid_anchor = anchor
	_player_helped = false
	_arrived_at = -1.0
	_raid_building_entries = building_entries
	_raid_announced = forewarned
	_march_release_at = (_now() + WATCHTOWER_MARCH_DELAY) if forewarned else -1.0
	if forewarned:
		var town_name := String(def.get("name", town_id))
		global.queue_tutorial_text("Your watchtower spots a warband massing — they march on %s!" % town_name)
		_muster_militia(town_id, anchor)
	if towns.has_method("notify_raid_started"):
		towns.notify_raid_started(town_id, forewarned)
	else:
		towns.raid_started.emit(town_id)
	return true


func _has_edict(town_id: String, edict: String) -> bool:
	return towns.has_method("has_edict") and bool(towns.has_edict(town_id, edict))


## The "hire militia" edict: two levies muster at the anchor for the raid and
## stand down (despawn) once it is over.
func _muster_militia(town_id: String, anchor: Vector2) -> void:
	if not _has_edict(town_id, "militia"):
		return
	for index in range(MILITIA_COUNT):
		var defender := _instantiate_militia()
		if defender == null:
			return
		_spawn_parent().add_child(defender)
		if defender is Node2D:
			(defender as Node2D).global_position = anchor + Vector2(
				_rng.randf_range(-MILITIA_SPAWN_SPREAD, MILITIA_SPAWN_SPREAD),
				_rng.randf_range(-MILITIA_SPAWN_SPREAD, MILITIA_SPAWN_SPREAD)
			)
		if defender.has_method("setup_militia"):
			defender.call("setup_militia", town_id, "Militia of %s" % String(
				TownRegistry.get_town(town_id).get("name", town_id)))
		_militia.append(defender)
	if not _militia.is_empty():
		global.queue_tutorial_text("The militia muster to meet the raiders!")


func _instantiate_militia() -> Node:
	if ResourceLoader.exists(KNIGHT_SCENE_PATH):
		var packed := load(KNIGHT_SCENE_PATH) as PackedScene
		if packed != null:
			var instance := packed.instantiate()
			if instance != null:
				return instance
	if ResourceLoader.exists(KNIGHT_SCRIPT_PATH):
		var script := load(KNIGHT_SCRIPT_PATH) as GDScript
		if script != null:
			return script.new() as Node
	push_warning("raid_director: town_knight scene/script missing — no militia")
	return null


func _dismiss_militia() -> void:
	for defender_variant in _militia:
		var defender := defender_variant as Node
		if defender != null and is_instance_valid(defender):
			defender.queue_free()
	_militia = []


## Releases a watchtower-delayed warband: hand out the building list and march
## orders so the raiders finally move on the town.
func _release_march() -> void:
	_march_release_at = -1.0
	for raider_variant in _warband:
		var raider := raider_variant as Node
		if raider == null or not is_instance_valid(raider):
			continue
		if raider.has_method("configure_raid"):
			raider.call("configure_raid", _raid_town_id, _raid_building_entries)
		if raider.has_method("set_march_target"):
			raider.call("set_march_target", _raid_anchor + Vector2(
				_rng.randf_range(-40.0, 40.0),
				_rng.randf_range(-40.0, 40.0)
			))


func _building_entries_for(town_id: String, anchor: Vector2) -> Array:
	var out: Array = []
	var entries := TownRegistry.building_entries(town_id)
	for index in range(entries.size()):
		var entry: Dictionary = entries[index]
		out.append({
			"index": index,
			"position": anchor + (entry.get("offset", Vector2.ZERO) as Vector2),
		})
	return out


func _pick_spawn_origin(anchor: Vector2) -> Vector2:
	var best_rect := Rect2()
	var has_rect := false
	var best_distance := INF
	for rect_variant in _edge_rects:
		if not (rect_variant is Rect2):
			continue
		var rect: Rect2 = rect_variant
		var distance := rect.get_center().distance_to(anchor)
		if distance < best_distance:
			best_distance = distance
			best_rect = rect
			has_rect = true
	if has_rect:
		return Vector2(
			_rng.randf_range(best_rect.position.x, best_rect.end.x),
			_rng.randf_range(best_rect.position.y, best_rect.end.y)
		)
	return anchor + Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU)) * 700.0


## `march` false leaves the raider idling at the spawn point (watchtower lead
## time); _release_march hands out the real orders later.
func _spawn_raider(scene_path: String, spawn_origin: Vector2, town_id: String,
		anchor: Vector2, building_entries: Array, march: bool = true) -> Node2D:
	if not ResourceLoader.exists(scene_path):
		push_warning("raid_director: missing scene %s" % scene_path)
		return null
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_warning("raid_director: failed to load %s" % scene_path)
		return null
	var raider := packed.instantiate() as Node2D
	if raider == null:
		return null
	_spawn_parent().add_child(raider)
	raider.global_position = spawn_origin + Vector2(
		_rng.randf_range(-SPAWN_JITTER, SPAWN_JITTER),
		_rng.randf_range(-SPAWN_JITTER, SPAWN_JITTER)
	)
	if raider.has_method("configure_raid"):
		raider.call("configure_raid", town_id, building_entries)
	if march and raider.has_method("set_march_target"):
		raider.call("set_march_target", anchor + Vector2(
			_rng.randf_range(-40.0, 40.0),
			_rng.randf_range(-40.0, 40.0)
		))
	elif not march and raider.has_method("set_march_target"):
		# Hold position at the border until the march is released.
		raider.call("set_march_target", raider.global_position)
	return raider


func _spawn_parent() -> Node:
	var parent := get_parent()
	if parent is Node2D:
		return parent
	return self


# ---------------------------------------------------------------------------
# Monitoring
# ---------------------------------------------------------------------------

func _on_monitor_tick() -> void:
	if not _raid_active:
		return
	_prune_warband()
	_update_player_helped()
	if _warband.is_empty():
		_resolve_warband_wiped()
		return
	if _occupying:
		return
	if _march_release_at > 0.0 and _now() >= _march_release_at:
		_release_march()
	if towns.is_razed(_raid_town_id):
		# Nothing left to defend; the raid is over, survivors roam free.
		if towns.has_method("notify_raid_ended"):
			towns.notify_raid_ended(_raid_town_id, false, _player_helped)
		else:
			towns.raid_ended.emit(_raid_town_id, false)
		_clear_raid()
		return
	if _arrived_at < 0.0 and _any_raider_within(ARRIVAL_RADIUS):
		_arrived_at = _now()
		if not _raid_announced:
			# No watchtower: the town only learns of the raid as it lands, and
			# the levy turns out at the same moment.
			_raid_announced = true
			var town_name := String(TownRegistry.get_town(_raid_town_id).get("name", _raid_town_id))
			global.queue_tutorial_text("War horns echo — %s is under attack!" % town_name)
			if towns.has_method("announce_raid"):
				towns.announce_raid(_raid_town_id)
			_muster_militia(_raid_town_id, _raid_anchor)
	if _arrived_at >= 0.0 and _now() - _arrived_at >= OCCUPATION_DELAY_SECONDS \
			and towns.get_average_damage(_raid_town_id) >= OCCUPATION_DAMAGE_THRESHOLD:
		_begin_occupation()


func _prune_warband() -> void:
	for index in range(_warband.size() - 1, -1, -1):
		var raider: Node = _warband[index]
		if raider == null or not is_instance_valid(raider):
			_warband.remove_at(index)
			continue
		if raider.has_method("is_alive") and not bool(raider.call("is_alive")):
			_warband.remove_at(index)


func _update_player_helped() -> void:
	if _player_helped:
		return
	var tree := get_tree()
	if tree == null:
		return
	var player := tree.get_first_node_in_group("player") as Node2D
	if player == null or not is_instance_valid(player):
		return
	if player.global_position.distance_to(_raid_anchor) <= PLAYER_HELP_RADIUS:
		_player_helped = true


func _any_raider_within(radius: float) -> bool:
	var radius_sq := radius * radius
	for raider_variant in _warband:
		var raider := raider_variant as Node2D
		if raider == null or not is_instance_valid(raider):
			continue
		if raider.global_position.distance_squared_to(_raid_anchor) <= radius_sq:
			return true
	return false


func _resolve_warband_wiped() -> void:
	if _occupying:
		# Occupiers are dead: the town is liberated (towns handles rep + toast
		# + raid_ended emission).
		towns.liberate(_raid_town_id)
	else:
		var town_survived := not towns.is_razed(_raid_town_id)
		if towns.has_method("notify_raid_ended"):
			towns.notify_raid_ended(_raid_town_id, town_survived, _player_helped)
		else:
			towns.raid_ended.emit(_raid_town_id, town_survived)
	_clear_raid()


func _begin_occupation() -> void:
	_occupying = true
	_march_release_at = -1.0
	# The garrison size is persisted so the occupation survives scene changes:
	# these nodes die with the region, the count does not.
	towns.begin_occupation(_raid_town_id, _warband.size())
	# The warband garrisons the town: stop torching, hold the center.
	for raider_variant in _warband:
		var raider := raider_variant as Node
		if raider == null or not is_instance_valid(raider):
			continue
		_watch_occupier(raider, _raid_town_id)
		if raider.has_method("configure_raid"):
			raider.call("configure_raid", _raid_town_id, [])
		if raider.has_method("set_march_target"):
			raider.call("set_march_target", _raid_anchor + Vector2(
				_rng.randf_range(-70.0, 70.0),
				_rng.randf_range(-70.0, 70.0)
			))
	_dismiss_militia()


# ---------------------------------------------------------------------------
# Persistent garrisons for occupied towns
# ---------------------------------------------------------------------------

## Re-spawns the stored garrison of every occupied town when the region loads,
## so a town seized while the player was away can still be liberated.
func _restore_garrisons() -> void:
	if _garrisons_restored:
		return
	_garrisons_restored = true
	for town_id_variant in _town_ids:
		var town_id := String(town_id_variant)
		if towns.get_stance(town_id) != "occupied":
			continue
		var remaining := GARRISON_FALLBACK_COUNT
		if towns.has_method("get_occupiers_remaining"):
			remaining = int(towns.get_occupiers_remaining(town_id))
		if remaining <= 0:
			remaining = GARRISON_FALLBACK_COUNT
			if towns.has_method("set_occupiers_remaining"):
				towns.set_occupiers_remaining(town_id, remaining)
		_spawn_garrison(town_id, remaining)


func _spawn_garrison(town_id: String, count: int) -> void:
	var anchor: Vector2 = TownRegistry.get_town(town_id).get("anchor", Vector2.ZERO)
	var spawned := 0
	for index in range(count):
		# The last raider of a garrison is the chief holding the town square.
		var scene_path := CHIEF_SCENE_PATH if index == count - 1 and count > 1 else BARBARIAN_SCENE_PATH
		var raider := _spawn_raider(scene_path, anchor, town_id, anchor, [], true)
		if raider == null:
			continue
		spawned += 1
		_watch_occupier(raider, town_id)
	if spawned < count and towns.has_method("set_occupiers_remaining"):
		# Never leave the state claiming more occupiers than actually exist.
		towns.set_occupiers_remaining(town_id, spawned)


## Each garrison death decrements the persisted count; the town frees itself
## (towns.liberate) when the last one falls.
func _watch_occupier(raider: Node, town_id: String) -> void:
	if raider == null or not is_instance_valid(raider) or not raider.has_signal("died"):
		return
	# The callable is bound, so is_connected cannot recognise it — flag instead.
	if raider.has_meta("occupier_watched"):
		return
	raider.set_meta("occupier_watched", true)
	raider.connect("died", _on_occupier_died.bind(town_id))


func _on_occupier_died(_victim: Node, _killer: Node, town_id: String) -> void:
	if towns.has_method("register_occupier_death"):
		towns.register_occupier_death(town_id)


func _clear_raid() -> void:
	_raid_active = false
	_occupying = false
	_raid_town_id = ""
	_warband = []
	_player_helped = false
	_arrived_at = -1.0
	_raid_announced = false
	_march_release_at = -1.0
	_raid_building_entries = []
	_dismiss_militia()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
