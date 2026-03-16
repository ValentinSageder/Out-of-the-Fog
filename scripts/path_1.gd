extends Node2D

const SLIME_SCENE := preload("res://scenes/enemy.tscn")
const TARO_SCENE := preload("res://scenes/World/Taro.tscn")

@export var min_level_for_spawners: int = 4
@export var slime_spawn_interval: float = 4.5
@export var taro_spawn_interval: float = 12.0
@export var max_slimes: int = 8
@export var max_taros: int = 2
@export var spawn_min_radius: float = 220.0
@export var spawn_max_radius: float = 620.0
@export_range(0.0, 1.0, 0.01) var taro_level2_spawn_chance: float = 0.10

var _player: Node2D
var _spawn_root: Node2D
var _slime_timer: Timer
var _taro_timer: Timer
var _spawn_rng := RandomNumberGenerator.new()
var _spawned_slimes: Array[Node2D] = []
var _spawned_taros: Array[Node2D] = []
var _quest_spawn_cooldown: float = 0.0

func _ready() -> void:
	_spawn_rng.randomize()
	if not global.tutorial_path1_shown:
		global.tutorial_path1_shown = true
		global.queue_tutorial_text("Your adventure start's here")
	_player = get_node_or_null("ground/cliff/ysort/player")
	_ensure_spawn_root()
	_setup_spawner_timers()
	_prepare_scene_taro_levels()

func _process(delta: float) -> void:
	if _quest_spawn_cooldown > 0.0:
		_quest_spawn_cooldown = maxf(0.0, _quest_spawn_cooldown - delta)
		return
	_try_spawn_active_slayer_quest()

func _prepare_scene_taro_levels() -> void:
	var ysort_root := get_node_or_null("ground/cliff/ysort")
	if ysort_root == null:
		return
	for child in ysort_root.get_children():
		if child == null or not is_instance_valid(child):
			continue
		if child.name != "Taro":
			continue
		var taro_level := 1
		if _spawn_rng.randf() <= taro_level2_spawn_chance:
			taro_level = 2
		if child.has_method("set_taro_level"):
			child.set_taro_level(taro_level, false)

func _try_spawn_active_slayer_quest() -> void:
	if global.taro_active_quest_level <= 0:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
		if _player == null:
			return
	_cleanup_spawn_arrays()
	var quest_level := global.consume_active_taro_quest()
	if quest_level <= 0:
		return
	var spawn_position := _pick_spawn_position()
	if spawn_position == Vector2.ZERO:
		spawn_position = _player.global_position + Vector2(180.0, 0.0)
	var taro := TARO_SCENE.instantiate()
	taro.global_position = spawn_position
	_spawn_root.add_child(taro)
	_spawned_taros.append(taro)
	if taro.has_method("set_taro_level"):
		taro.set_taro_level(quest_level, true)
	_quest_spawn_cooldown = 1.2

func _ensure_spawn_root() -> void:
	var ysort_root := get_node_or_null("ground/cliff/ysort")
	if ysort_root == null:
		return
	if ysort_root.has_node("runtime_spawns"):
		_spawn_root = ysort_root.get_node("runtime_spawns")
	else:
		_spawn_root = Node2D.new()
		_spawn_root.name = "runtime_spawns"
		ysort_root.add_child(_spawn_root)

func _setup_spawner_timers() -> void:
	_slime_timer = Timer.new()
	_slime_timer.one_shot = false
	_slime_timer.wait_time = slime_spawn_interval
	add_child(_slime_timer)
	_slime_timer.timeout.connect(_on_slime_spawn_timer_timeout)
	_slime_timer.start()

	_taro_timer = Timer.new()
	_taro_timer.one_shot = false
	_taro_timer.wait_time = taro_spawn_interval
	add_child(_taro_timer)
	_taro_timer.timeout.connect(_on_taro_spawn_timer_timeout)
	_taro_timer.start()

func _on_slime_spawn_timer_timeout() -> void:
	if not _can_spawn_l4():
		return
	_cleanup_spawn_arrays()
	if _spawned_slimes.size() >= max_slimes:
		return
	var spawn_position := _pick_spawn_position()
	if spawn_position == Vector2.ZERO:
		return
	var slime := SLIME_SCENE.instantiate()
	slime.global_position = spawn_position
	_spawn_root.add_child(slime)
	_spawned_slimes.append(slime)

func _on_taro_spawn_timer_timeout() -> void:
	if not _can_spawn_l4():
		return
	if global.taro_active_quest_level > 0:
		return
	_cleanup_spawn_arrays()
	if _spawned_taros.size() >= max_taros:
		return
	var spawn_position := _pick_spawn_position()
	if spawn_position == Vector2.ZERO:
		return
	var taro := TARO_SCENE.instantiate()
	taro.global_position = spawn_position
	_spawn_root.add_child(taro)
	var taro_level := 1
	if _spawn_rng.randf() <= taro_level2_spawn_chance:
		taro_level = 2
	if taro.has_method("set_taro_level"):
		taro.set_taro_level(taro_level, false)
	_spawned_taros.append(taro)

func _can_spawn_l4() -> bool:
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
		if _player == null:
			return false
	var level_value: Variant = _player.get("level")
	return int(level_value) >= min_level_for_spawners

func _cleanup_spawn_arrays() -> void:
	var alive_slimes: Array[Node2D] = []
	for e in _spawned_slimes:
		if e != null and is_instance_valid(e) and e.is_inside_tree():
			alive_slimes.append(e)
	_spawned_slimes = alive_slimes

	var alive_taros: Array[Node2D] = []
	for e in _spawned_taros:
		if e != null and is_instance_valid(e) and e.is_inside_tree():
			alive_taros.append(e)
	_spawned_taros = alive_taros

func _pick_spawn_position() -> Vector2:
	if _player == null or not is_instance_valid(_player):
		return Vector2.ZERO
	for _i in range(24):
		var angle := _spawn_rng.randf_range(0.0, TAU)
		var distance := _spawn_rng.randf_range(spawn_min_radius, spawn_max_radius)
		var candidate := _player.global_position + Vector2.RIGHT.rotated(angle) * distance
		if _is_position_free(candidate):
			return candidate
	return Vector2.ZERO

func _is_position_free(pos: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = pos
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.collision_mask = 1 | 2 | 3
	var result := get_world_2d().direct_space_state.intersect_point(query, 6)
	return result.is_empty()

func _on_forrest_transition_point_body_entered(body: Node2D) -> void:
	if body.name == "player":
		global.in_rimuru_trial = false
		global.transition_scene = true
		get_tree().call_deferred("change_scene_to_file", "res://scenes/World/forrest.tscn")
		global.finish_changescenes()

func _on_forrest_transition_point_body_exited(body: Node2D) -> void:
	if body.name == "player":
		global.transition_scene = false
