extends Node

## Warband spawner/brain (CONTRACTS section 5). Lives under a region root.
## Rolls every 60-100 s for a raid; skips while a raid is active, during the
## region's first 180 s grace, and for towns on cooldown / occupied / razed.
## Candidates are weighted by treasury with a stance bonus (ruled x3,
## friendly x2). A launched warband (3-6 barbarians + 1 chief) spawns in the
## nearest edge rect, marches to the town anchor, and torches buildings.
## Outcomes: warband wiped -> raid ended (rep bonus if the player helped);
## warband alive 90 s after arrival with avg damage >= 0.5 -> occupation
## (the warband garrisons; killing the occupiers later liberates the town).

const TownRegistry := preload("res://scripts/town/town_registry.gd")

const BARBARIAN_SCENE_PATH := "res://scenes/Town/barbarian.tscn"
const CHIEF_SCENE_PATH := "res://scenes/Town/barbarian_chief.tscn"

const ROLL_MIN_SECONDS := 60.0
const ROLL_MAX_SECONDS := 100.0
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
var _player_helped := false
var _arrived_at := -1.0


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
	var warband: Array = []
	var count := _rng.randi_range(WARBAND_MIN, WARBAND_MAX)
	for _index in range(count):
		var raider := _spawn_raider(BARBARIAN_SCENE_PATH, spawn_origin, town_id, anchor, building_entries)
		if raider != null:
			warband.append(raider)
	var chief := _spawn_raider(CHIEF_SCENE_PATH, spawn_origin, town_id, anchor, building_entries)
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
	var town_name := String(def.get("name", town_id))
	global.queue_tutorial_text("War horns echo — %s is under attack!" % town_name)
	if towns.has_method("notify_raid_started"):
		towns.notify_raid_started(town_id)
	else:
		towns.raid_started.emit(town_id)
	return true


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


func _spawn_raider(scene_path: String, spawn_origin: Vector2, town_id: String,
		anchor: Vector2, building_entries: Array) -> Node2D:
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
	if raider.has_method("set_march_target"):
		raider.call("set_march_target", anchor + Vector2(
			_rng.randf_range(-40.0, 40.0),
			_rng.randf_range(-40.0, 40.0)
		))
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
	towns.begin_occupation(_raid_town_id)
	# The warband garrisons the town: stop torching, hold the center.
	for raider_variant in _warband:
		var raider := raider_variant as Node
		if raider == null or not is_instance_valid(raider):
			continue
		if raider.has_method("configure_raid"):
			raider.call("configure_raid", _raid_town_id, [])
		if raider.has_method("set_march_target"):
			raider.call("set_march_target", _raid_anchor + Vector2(
				_rng.randf_range(-70.0, 70.0),
				_rng.randf_range(-70.0, 70.0)
			))


func _clear_raid() -> void:
	_raid_active = false
	_occupying = false
	_raid_town_id = ""
	_warband = []
	_player_helped = false
	_arrived_at = -1.0


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
