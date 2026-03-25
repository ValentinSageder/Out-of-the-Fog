extends Node2D

const DEFAULT_SLIME_SCENE := preload("res://scenes/enemy.tscn")
const DEFAULT_TEST_SPECIAL_SLIME_SCENE := preload("res://scenes/Enemies/slime1_craftpix.tscn")
const SLIME_SCENES: Array[PackedScene] = [
	preload("res://scenes/Enemies/slime1_craftpix.tscn"),
	preload("res://scenes/Enemies/slime2_craftpix.tscn"),
	preload("res://scenes/Enemies/slime3_craftpix.tscn"),
]
const ORC_SCENES: Array[PackedScene] = [
	preload("res://scenes/Enemies/orc1_enemy.tscn"),
	preload("res://scenes/Enemies/orc2_enemy.tscn"),
	preload("res://scenes/Enemies/orc3_enemy.tscn"),
]
const TARO_SCENE := preload("res://scenes/World/Taro.tscn")
const SLIME_SLAYER_BOSS_SCENE := preload("res://scenes/Enemies/slime_slayer_boss.tscn")
const SCENE_FORREST := "res://scenes/World/forrest.tscn"
const SCENE_PATH_1 := "res://scenes/World/path_1.tscn"
const SCENE_DUNGEON_1 := "res://dungeon_1.tscn"
const SCENE_DUNGEON_1_ETAGE_2 := "res://dungeon_1_etage_x.tscn"
const ATMOSPHERE_SHADER_PATH := "res://shaders/atmo_night_fog.gdshader"
const AUTUMN_STYLE_SHADER_PATH := "res://shaders/path1_autumn_style.gdshader"
const PATH_1_MUSIC_PATHS: Array[String] = [
	"res://music/path_1.mp3",
	"res://music/Path_1.mp3"
]
const PATH_1_MUSIC_VOLUME_DB := -12.0
const DUNGEON_1_MUSIC_PATHS: Array[String] = [
	"res://music/Dungeon_entrance.mp3"
]
const DUNGEON_1_MUSIC_VOLUME_DB := -11.5
const DUNGEON_FLOOR_MUSIC_PATHS: Array[String] = [
	"res://music/Dungeon_floor_x.mp3"
]
const DUNGEON_FLOOR_MUSIC_VOLUME_DB := -11.5
const DUNGEON_BOSS_MUSIC_PATHS: Array[String] = [
	"res://music/Dungeon_Boss.mp3"
]
const DUNGEON_BOSS_MUSIC_VOLUME_DB := -7.5
const TARO_BOSS_MUSIC_PATHS: Array[String] = [
	"res://music/Taro_Boss.mp3"
]
const TARO_BOSS_MUSIC_VOLUME_DB := -8.0
const ENCOUNTER_MUSIC_DUCK_DB := 8.0
const ENCOUNTER_MUSIC_NEAR_DISTANCE := 120.0
const ENCOUNTER_MUSIC_FAR_DISTANCE := 560.0
const SPLIT_SLIME_COUNT := 4
const DUNGEON_SLIME_GEL_MIN_DROP := 1
const DUNGEON_SLIME_GEL_MAX_DROP := 3
const DUNGEON_SLIME_CORE_DROP_CHANCE := 0.18
const DUNGEON_SPAWN_AREA_MARGIN := 54.0
const DUNGEON_AUTOCLEAR_ATTACK_INTERVAL := 0.12
const DUNGEON_AUTOCLEAR_WARP_DELAY := 1.45
const TRANSITION_AREA_PATHS := [
	"ground/cliff/ysort/forrest_transition_point",
	"ground/cliff/ysort/Dungeon_1_transition_point",
	"ground/cliff/ysort/path_1_transition_point",
	"ground/cliff/ysort/Dungeon_1_etage_2_transition_point",
	"ground/cliff/ysort/Dungeon_1_etage_x_transition_point",
]

@export var min_level_for_spawners: int = 4
@export var slime_spawn_interval: float = 10.0
@export var taro_spawn_interval: float = 12.0
@export var max_slimes: int = 4
@export var max_taros: int = 2
@export var spawn_min_radius: float = 220.0
@export var spawn_max_radius: float = 620.0
@export_range(0.0, 1.0, 0.01) var special_slime_spawn_chance: float = 0.42
@export_range(0.0, 1.0, 0.01) var taro_level2_spawn_chance: float = 0.10
@export var spawn_test_special_slime_on_start: bool = true
@export var test_special_slime_offset: Vector2 = Vector2(160.0, 0.0)
@export var test_special_slime_scene: PackedScene = DEFAULT_TEST_SPECIAL_SLIME_SCENE
@export var dungeon_floor_level_bonus: int = 2
@export_range(0.0, 1.0, 0.01) var dungeon_floor_stat_bonus: float = 0.22
@export var dungeon_floor_base_max_slimes: int = 4
@export var dungeon_floor_max_slimes_cap: int = 20
@export var dungeon_floor_slime_gain_per_floor: int = 2
@export var dungeon_floor_initial_spawn_min_radius: float = 90.0
@export var dungeon_floor_initial_spawn_max_radius: float = 210.0

var _player: Node2D
var _spawn_root: Node2D
var _slime_timer: Timer
var _taro_timer: Timer
var _spawn_rng := RandomNumberGenerator.new()
var _spawned_slimes: Array[Node2D] = []
var _spawned_taros: Array[Node2D] = []
var _quest_spawn_cooldown: float = 0.0
var _schild_node: Node2D
var _schild_bubble_root: Node2D
var _schild_bubble_panel: PanelContainer
var _schild_bubble_label: Label
var _schild_bubble_tail: Polygon2D
var _atmo_layer: CanvasLayer
var _atmo_rect: ColorRect
var _atmo_material: ShaderMaterial
var _fog_flow_offset: Vector2 = Vector2.ZERO
var _autumn_style_layer: CanvasLayer
var _autumn_style_rect: ColorRect
var _autumn_style_material: ShaderMaterial
var _autumn_fx_anchor: Node2D
var _autumn_particles_far: GPUParticles2D
var _autumn_particles_near: GPUParticles2D
var _rain_particles_far: GPUParticles2D
var _rain_particles_near: GPUParticles2D
var _rain_texture: Texture2D
var _floor_slimes_spawned_total: int = 0
var _floor_slimes_killed: int = 0
var _floor_clear_reward_granted: bool = false
var _slime_slayer_boss: Node2D
var _dungeon_autoclear_attack_cooldown: float = 0.0
var _dungeon_autoclear_warp_at: float = -1.0
@export var schild_hint_distance: float = 130.0

func _ready() -> void:
	_spawn_rng.randomize()
	_play_scene_music()
	global.transition_scene = false
	if _current_scene_path().to_lower().ends_with("dungeon_1.tscn"):
		global.dungeon1_etage_floor = 1
	elif _is_dungeon_etage_scene():
		global.dungeon1_etage_floor = clampi(global.dungeon1_etage_floor, 1, maxi(1, global.dungeon1_highest_etage_floor))
		if not _is_slime_slayer_encounter_active() and not _should_skip_room_entry_text():
			global.queue_tutorial_text("You've reached F%d." % global.dungeon1_etage_floor)
		if not _is_slime_slayer_encounter_active() and global.dungeon1_etage_floor == 50 and not _should_skip_room_entry_text():
			global.queue_tutorial_text("sometimes you must fall, to reach what you want")
	if not global.tutorial_path1_shown:
		global.tutorial_path1_shown = true
		global.queue_tutorial_text("Your adventure starts here.")
	_player = get_node_or_null("ground/cliff/ysort/player")
	if _should_skip_room_entry_text() and _player != null and _player.has_method("skip_all_tutorial_prompts"):
		_player.call_deferred("skip_all_tutorial_prompts")
	_ensure_spawn_root()
	_try_start_slime_slayer_encounter()
	_try_spawn_test_special_slime_on_start()
	_setup_spawner_timers()
	_spawn_initial_floor_slimes()
	_prepare_scene_taro_levels()
	_setup_schild_hint()
	_ensure_transition_signal_connections()
	_sync_transition_collision_masks()
	_setup_atmosphere_overlay()
	_setup_autumn_style_overlay()
	_setup_autumn_leaves()
	_setup_path_rain()
	var viewport := get_viewport()
	if viewport != null:
		var resize_call := Callable(self, "_on_viewport_resized")
		if not viewport.size_changed.is_connected(resize_call):
			viewport.size_changed.connect(resize_call)
	_on_viewport_resized()
	call_deferred("_post_ready_transition_fix")

func _try_spawn_test_special_slime_on_start() -> void:
	if _is_dungeon_scene():
		return
	if not spawn_test_special_slime_on_start:
		return
	if _spawn_root == null or not is_instance_valid(_spawn_root):
		return
	if _player == null or not is_instance_valid(_player):
		return
	var scene_to_spawn := test_special_slime_scene
	if scene_to_spawn == null:
		scene_to_spawn = DEFAULT_TEST_SPECIAL_SLIME_SCENE
	var enemy_instance := scene_to_spawn.instantiate()
	if enemy_instance == null:
		return
	if enemy_instance is Node2D:
		(enemy_instance as Node2D).global_position = _player.global_position + test_special_slime_offset
	_spawn_root.add_child(enemy_instance)
	if enemy_instance is Node2D:
		_register_spawned_slime(enemy_instance as Node2D, false)

func _process(delta: float) -> void:
	if _quest_spawn_cooldown > 0.0:
		_quest_spawn_cooldown = maxf(0.0, _quest_spawn_cooldown - delta)
	else:
		_try_spawn_active_slayer_quest()
	_update_schild_hint()
	_cleanup_slime_slayer_boss_reference()
	_update_encounter_music()
	_fog_flow_offset += Vector2(0.030, -0.012) * delta
	if _atmo_material != null:
		_atmo_material.set_shader_parameter("flow_offset", _fog_flow_offset)
	_update_atmosphere_overlay()
	_update_dungeon_autoclear(delta)

func _prepare_scene_taro_levels() -> void:
	if _is_dungeon_scene():
		return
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
	if _is_dungeon_scene():
		return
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

func _try_start_slime_slayer_encounter() -> void:
	if not _is_dungeon_etage_scene():
		return
	if not global.slime_slayer_pending_spawn and not global.slime_slayer_in_progress:
		return
	if _spawn_root == null or not is_instance_valid(_spawn_root):
		return
	if global.slime_slayer_pending_spawn:
		global.start_slime_slayer_run()
	_cleanup_spawn_arrays()
	for node in _spawned_slimes:
		if node != null and is_instance_valid(node):
			node.queue_free()
	_spawned_slimes.clear()
	_floor_slimes_spawned_total = 0
	_floor_slimes_killed = 0
	_floor_clear_reward_granted = false
	if _slime_slayer_boss != null and is_instance_valid(_slime_slayer_boss):
		return
	var boss_instance := SLIME_SLAYER_BOSS_SCENE.instantiate()
	if boss_instance == null or not (boss_instance is Node2D):
		return
	_slime_slayer_boss = boss_instance as Node2D
	var dungeon_spawn_rect := _get_dungeon_spawn_rect()
	_slime_slayer_boss.global_position = dungeon_spawn_rect.get_center() if dungeon_spawn_rect.size.x > 0.0 and dungeon_spawn_rect.size.y > 0.0 else Vector2(106.0, -30.0)
	_spawn_root.add_child(_slime_slayer_boss)
	if boss_instance.has_method("configure_tier"):
		boss_instance.configure_tier(global.slime_slayer_active_tier)
	if boss_instance.has_signal("encounter_finished"):
		boss_instance.encounter_finished.connect(_on_slime_slayer_encounter_finished)
	global.queue_tutorial_text("Slime Slayer T%d has begun." % maxi(1, global.slime_slayer_active_tier))

func _cleanup_slime_slayer_boss_reference() -> void:
	if _slime_slayer_boss != null and (not is_instance_valid(_slime_slayer_boss) or not _slime_slayer_boss.is_inside_tree()):
		_slime_slayer_boss = null

func _is_slime_slayer_encounter_active() -> bool:
	if not _is_dungeon_etage_scene():
		return false
	return global.slime_slayer_pending_spawn or global.slime_slayer_in_progress or (global.slime_slayer_active_tier > 0)

func _on_slime_slayer_encounter_finished(victory: bool, tier_value: int) -> void:
	if victory:
		global.complete_slime_slayer_run(tier_value)
		global.queue_tutorial_text("Slime Slayer T%d cleared." % tier_value)
	else:
		global.fail_slime_slayer_run()
		global.queue_tutorial_text("Slime Slayer T%d failed." % tier_value)
	_slime_slayer_boss = null
	get_tree().call_deferred("reload_current_scene")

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
	if not _is_slime_slayer_encounter_active():
		_slime_timer.start()

	if _is_dungeon_scene():
		return
	_taro_timer = Timer.new()
	_taro_timer.one_shot = false
	_taro_timer.wait_time = taro_spawn_interval
	add_child(_taro_timer)
	_taro_timer.timeout.connect(_on_taro_spawn_timer_timeout)
	_taro_timer.start()

func _spawn_initial_floor_slimes() -> void:
	if not _is_dungeon_etage_scene():
		return
	if _is_slime_slayer_encounter_active():
		return
	if _spawn_root == null or not is_instance_valid(_spawn_root):
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
		if _player == null:
			return
	_cleanup_spawn_arrays()
	_floor_slimes_spawned_total = 0
	_floor_slimes_killed = 0
	_floor_clear_reward_granted = false
	var target_count := _get_dungeon_floor_slime_cap()
	while _spawned_slimes.size() < target_count:
		var spawn_position := _pick_spawn_position_in_range(
			dungeon_floor_initial_spawn_min_radius,
			dungeon_floor_initial_spawn_max_radius,
			36
		)
		if spawn_position == Vector2.ZERO:
			spawn_position = _pick_spawn_position()
		if spawn_position == Vector2.ZERO:
			break
		var enemy_scene := _pick_random_dungeon_floor_enemy_scene()
		var enemy_instance := enemy_scene.instantiate()
		if enemy_instance == null or not (enemy_instance is Node2D):
			break
		(enemy_instance as Node2D).global_position = spawn_position
		_spawn_root.add_child(enemy_instance)
		_register_spawned_slime(enemy_instance as Node2D, true)

func _on_slime_spawn_timer_timeout() -> void:
	if _is_slime_slayer_encounter_active():
		return
	if _is_dungeon_etage_scene():
		return
	if not _can_spawn_l4():
		return
	_cleanup_spawn_arrays()
	var max_allowed_slimes := max_slimes
	if _is_dungeon_etage_scene():
		max_allowed_slimes = _get_dungeon_floor_slime_cap()
	if _spawned_slimes.size() >= max_allowed_slimes:
		return
	var spawn_position := _pick_spawn_position()
	if spawn_position == Vector2.ZERO:
		return
	var enemy_scene := _pick_random_path_enemy_scene()
	if _is_dungeon_etage_scene():
		enemy_scene = _pick_random_dungeon_floor_enemy_scene()
	var enemy_instance := enemy_scene.instantiate()
	enemy_instance.global_position = spawn_position
	_spawn_root.add_child(enemy_instance)
	if enemy_instance is Node2D:
		_register_spawned_slime(enemy_instance as Node2D, false)

func _register_spawned_slime(slime_node: Node2D, count_for_floor_total: bool) -> void:
	if slime_node == null:
		return
	_apply_dungeon_floor_scaling_to_slime(slime_node)
	if not _spawned_slimes.has(slime_node):
		_spawned_slimes.append(slime_node)
	if slime_node.has_signal("died"):
		var died_call := Callable(self, "_on_spawned_slime_died")
		if not slime_node.died.is_connected(died_call):
			slime_node.died.connect(died_call)
	if count_for_floor_total and _is_dungeon_etage_scene():
		_floor_slimes_spawned_total += 1

func _on_spawned_slime_died(victim: Node, killer: Node) -> void:
	if victim == null or not (victim is Node2D):
		return
	var slime_node := victim as Node2D
	_grant_dungeon_slime_loot(slime_node, killer)
	if not _should_split_slime(slime_node):
		return
	call_deferred("_spawn_split_slimes", slime_node.global_position)

func _grant_dungeon_slime_loot(slime_node: Node2D, killer: Node) -> void:
	if not _is_dungeon_etage_scene():
		return
	if slime_node == null or not _is_slime_instance(slime_node):
		return
	if bool(slime_node.get_meta("split_spawn_child", false)):
		return
	if killer == null or not killer.has_method("add_inventory_loot"):
		return
	var floor_bonus := maxi(0, int(floor(float(global.dungeon1_etage_floor - 1) / 10.0)))
	var gel_amount := _spawn_rng.randi_range(DUNGEON_SLIME_GEL_MIN_DROP, DUNGEON_SLIME_GEL_MAX_DROP + floor_bonus)
	killer.call("add_inventory_loot", "dungeon_slime_gel", gel_amount)
	var slime_level := int(slime_node.get("level"))
	var core_drop_chance := DUNGEON_SLIME_CORE_DROP_CHANCE + (0.02 * floor_bonus)
	if slime_level >= 5 and _spawn_rng.randf() <= minf(0.75, core_drop_chance):
		killer.call("add_inventory_loot", "dungeon_slime_core", 1)

func _should_split_slime(slime_node: Node2D) -> bool:
	if slime_node == null:
		return false
	if not _is_slime_instance(slime_node):
		return false
	if bool(slime_node.get_meta("split_spawn_child", false)):
		return false
	return int(slime_node.get("level")) >= 5

func _spawn_split_slimes(origin: Vector2) -> void:
	if _spawn_root == null or not is_instance_valid(_spawn_root):
		_ensure_spawn_root()
	if _spawn_root == null:
		return
	var split_scene := _get_split_slime_scene()
	if split_scene == null:
		return
	var offsets := [
		Vector2(-20.0, -20.0),
		Vector2(20.0, -20.0),
		Vector2(-20.0, 20.0),
		Vector2(20.0, 20.0),
	]
	for i in range(mini(SPLIT_SLIME_COUNT, offsets.size())):
		var split_instance := split_scene.instantiate()
		if split_instance == null or not (split_instance is Node2D):
			continue
		var split_node := split_instance as Node2D
		split_node.global_position = origin + offsets[i]
		split_node.set_meta("split_spawn_child", true)
		_spawn_root.add_child(split_node)
		_register_spawned_slime(split_node, false)

func _get_split_slime_scene() -> PackedScene:
	if not SLIME_SCENES.is_empty() and SLIME_SCENES[0] != null:
		return SLIME_SCENES[0]
	return DEFAULT_SLIME_SCENE

func _pick_random_path_enemy_scene() -> PackedScene:
	var use_special_slime := _spawn_rng.randf() <= special_slime_spawn_chance
	var pool: Array[PackedScene] = SLIME_SCENES if use_special_slime else ORC_SCENES
	if pool.is_empty():
		pool = SLIME_SCENES
	if pool.is_empty():
		return DEFAULT_SLIME_SCENE
	var idx := _spawn_rng.randi_range(0, pool.size() - 1)
	var scene := pool[idx]
	if scene == null:
		return DEFAULT_SLIME_SCENE
	return scene

func _pick_random_dungeon_floor_enemy_scene() -> PackedScene:
	var pool: Array[PackedScene] = SLIME_SCENES
	if pool.is_empty():
		return DEFAULT_SLIME_SCENE
	var idx := _spawn_rng.randi_range(0, pool.size() - 1)
	var scene := pool[idx]
	if scene == null:
		return DEFAULT_SLIME_SCENE
	return scene

func _on_taro_spawn_timer_timeout() -> void:
	if _is_dungeon_scene():
		return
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
	if _is_dungeon_etage_scene():
		return true
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
		if _player == null:
			return false
	var level_value: Variant = _player.get("level")
	return int(level_value) >= min_level_for_spawners

func _cleanup_spawn_arrays() -> void:
	var previous_slime_count := _spawned_slimes.size()
	var alive_slimes: Array[Node2D] = []
	for e in _spawned_slimes:
		if e != null and is_instance_valid(e) and e.is_inside_tree():
			alive_slimes.append(e)
	_spawned_slimes = alive_slimes
	if _is_dungeon_etage_scene():
		var removed := previous_slime_count - _spawned_slimes.size()
		if removed > 0:
			_floor_slimes_killed += removed
			_check_floor_clear_reward()

	var alive_taros: Array[Node2D] = []
	for e in _spawned_taros:
		if e != null and is_instance_valid(e) and e.is_inside_tree():
			alive_taros.append(e)
	_spawned_taros = alive_taros

func _update_dungeon_autoclear(delta: float) -> void:
	if not _is_dungeon_etage_scene():
		_dungeon_autoclear_attack_cooldown = 0.0
		_dungeon_autoclear_warp_at = -1.0
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
		if _player == null:
			return
	if not _is_dungeon_autoclear_enabled():
		_dungeon_autoclear_attack_cooldown = 0.0
		_dungeon_autoclear_warp_at = -1.0
		return
	_cleanup_spawn_arrays()
	if _player.has_method("_trigger_lock_ability"):
		_player.call("_trigger_lock_ability")
	var targets := _get_dungeon_autoclear_targets()
	if targets.is_empty():
		_check_floor_clear_reward()
		if _dungeon_autoclear_warp_at < 0.0 and not global.transition_scene:
			_dungeon_autoclear_warp_at = (Time.get_ticks_msec() / 1000.0) + DUNGEON_AUTOCLEAR_WARP_DELAY
		elif _dungeon_autoclear_warp_at >= 0.0 and (Time.get_ticks_msec() / 1000.0) >= _dungeon_autoclear_warp_at:
			_try_advance_to_next_floor(true)
		return
	_dungeon_autoclear_warp_at = -1.0
	_dungeon_autoclear_attack_cooldown = maxf(0.0, _dungeon_autoclear_attack_cooldown - delta)
	if _dungeon_autoclear_attack_cooldown > 0.0:
		return
	_dungeon_autoclear_attack_cooldown = DUNGEON_AUTOCLEAR_ATTACK_INTERVAL
	_attack_autoclear_target(_pick_nearest_autoclear_target(targets))

func _is_dungeon_autoclear_enabled() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	if not _player.has_method("is_dungeon_auto_clear_enabled"):
		return false
	if _player.has_method("_has_lock_ability_unlocked") and not bool(_player.call("_has_lock_ability_unlocked")):
		return false
	return bool(_player.call("is_dungeon_auto_clear_enabled"))

func _should_skip_room_entry_text() -> bool:
	return _is_dungeon_etage_scene() and _is_dungeon_autoclear_enabled()

func _get_dungeon_autoclear_targets() -> Array[Node2D]:
	var targets: Array[Node2D] = []
	for slime in _spawned_slimes:
		if slime == null or not is_instance_valid(slime) or not slime.is_inside_tree():
			continue
		if slime.has_method("is_alive") and not slime.is_alive():
			continue
		targets.append(slime)
	if _is_music_target_alive(_slime_slayer_boss):
		targets.append(_slime_slayer_boss)
	if targets.is_empty():
		for node in get_tree().get_nodes_in_group("damageable_enemy"):
			if not (node is Node2D):
				continue
			var target := node as Node2D
			if target == null or not is_instance_valid(target) or not target.is_inside_tree():
				continue
			if target == _player:
				continue
			if target.has_method("get_team") and target.get_team() == &"player":
				continue
			if target.has_method("is_alive") and not target.is_alive():
				continue
			if _slime_slayer_boss != null and target == _slime_slayer_boss:
				targets.append(target)
				continue
			if _is_slime_instance(target):
				targets.append(target)
	return targets

func _pick_nearest_autoclear_target(targets: Array[Node2D]) -> Node2D:
	if _player == null or not is_instance_valid(_player):
		return null
	var best_target: Node2D = null
	var best_distance := INF
	for target in targets:
		if target == null or not is_instance_valid(target):
			continue
		var distance := _player.global_position.distance_to(target.global_position)
		if distance < best_distance:
			best_distance = distance
			best_target = target
	return best_target

func _attack_autoclear_target(target: Node2D) -> void:
	if target == null or not is_instance_valid(target):
		return
	if _player == null or not is_instance_valid(_player):
		return
	if _player.has_method("_play_attack_anim"):
		_player.call("_play_attack_anim")
	var payload: Variant = _player.call("make_damage_payload", target, 0, 0.0, false) if _player.has_method("make_damage_payload") else null
	if payload is Dictionary:
		var payload_dict := (payload as Dictionary).duplicate(false)
		payload_dict["allow_ferocity"] = true
		if _player.has_method("_apply_damage_payload_with_ferocity"):
			_player.call("_apply_damage_payload_with_ferocity", target, payload_dict)
			return
		target.take_damage(payload_dict)

func _try_advance_to_next_floor(from_auto_clear: bool = false) -> bool:
	global.transition_scene = true
	var current_path := _current_scene_path().to_lower()
	if current_path.ends_with("dungeon_1.tscn"):
		if global.is_dungeon1_floor_progress_locked(global.dungeon1_etage_floor):
			global.transition_scene = false
			global.queue_tutorial_text("Defeat the Slime Slayer on this floor first.")
			return false
		global.dungeon1_etage_floor = maxi(1, global.dungeon1_etage_floor)
		global.record_dungeon1_floor_reached(global.dungeon1_etage_floor)
		_change_scene_safe(SCENE_DUNGEON_1_ETAGE_2, true)
		return true
	if current_path.find("dungeon_1_etage_x.tscn") != -1:
		_cleanup_spawn_arrays()
		var required_kills := _get_required_floor_kills()
		if _floor_slimes_killed < required_kills:
			global.transition_scene = false
			if not from_auto_clear:
				var remaining := required_kills - _floor_slimes_killed
				global.queue_tutorial_text("Defeat %d more slimes to unlock the next floor." % remaining)
			return false
		if global.is_dungeon1_floor_progress_locked(global.dungeon1_etage_floor + 1):
			global.transition_scene = false
			global.queue_tutorial_text("Defeat the Slime Slayer on this floor first.")
			return false
		global.dungeon1_etage_floor += 1
		global.record_dungeon1_floor_reached(global.dungeon1_etage_floor)
		_change_scene_safe(SCENE_DUNGEON_1_ETAGE_2, true)
		return true
	_change_scene_safe(SCENE_DUNGEON_1_ETAGE_2, true)
	return true

func _pick_spawn_position() -> Vector2:
	if _player == null or not is_instance_valid(_player):
		return Vector2.ZERO
	var dungeon_rect := _get_dungeon_spawn_rect()
	for _i in range(24):
		var angle := _spawn_rng.randf_range(0.0, TAU)
		var distance := _spawn_rng.randf_range(spawn_min_radius, spawn_max_radius)
		var candidate := _player.global_position + Vector2.RIGHT.rotated(angle) * distance
		if dungeon_rect.size.x > 0.0 and dungeon_rect.size.y > 0.0 and not dungeon_rect.has_point(candidate):
			continue
		if _is_position_free(candidate):
			return candidate
	if dungeon_rect.size.x > 0.0 and dungeon_rect.size.y > 0.0:
		return _pick_random_position_in_rect(dungeon_rect, 36)
	return Vector2.ZERO

func _pick_spawn_position_in_range(min_radius: float, max_radius: float, attempts: int = 24) -> Vector2:
	if _player == null or not is_instance_valid(_player):
		return Vector2.ZERO
	var local_min := maxf(0.0, min_radius)
	var local_max := maxf(local_min, max_radius)
	var dungeon_rect := _get_dungeon_spawn_rect()
	for _i in range(maxi(1, attempts)):
		var angle := _spawn_rng.randf_range(0.0, TAU)
		var distance := _spawn_rng.randf_range(local_min, local_max)
		var candidate := _player.global_position + Vector2.RIGHT.rotated(angle) * distance
		if dungeon_rect.size.x > 0.0 and dungeon_rect.size.y > 0.0 and not dungeon_rect.has_point(candidate):
			continue
		if _is_position_free(candidate):
			return candidate
	if dungeon_rect.size.x > 0.0 and dungeon_rect.size.y > 0.0:
		return _pick_random_position_in_rect(dungeon_rect, 36)
	return Vector2.ZERO

func _pick_random_position_in_rect(area_rect: Rect2, attempts: int = 24) -> Vector2:
	if area_rect.size.x <= 0.0 or area_rect.size.y <= 0.0:
		return Vector2.ZERO
	for _i in range(maxi(1, attempts)):
		var candidate := Vector2(
			_spawn_rng.randf_range(area_rect.position.x, area_rect.end.x),
			_spawn_rng.randf_range(area_rect.position.y, area_rect.end.y)
		)
		if _is_position_free(candidate):
			return candidate
	return area_rect.get_center()

func _get_dungeon_spawn_rect() -> Rect2:
	if not _is_dungeon_etage_scene():
		return Rect2()
	var wall_root := get_node_or_null("ground/cliff/ysort/Dungeon_1_etage_x_wall") as Node2D
	if wall_root == null:
		return Rect2()
	var left_inner := -INF
	var right_inner := INF
	var top_inner := -INF
	var bottom_inner := INF
	for child in wall_root.get_children():
		if child == null or not (child is CollisionShape2D):
			continue
		var shape_node := child as CollisionShape2D
		if shape_node.disabled:
			continue
		var rect_shape := shape_node.shape as RectangleShape2D
		if rect_shape == null:
			continue
		var center := wall_root.to_global(shape_node.position)
		var half_size := rect_shape.size * 0.5
		if rect_shape.size.x >= rect_shape.size.y:
			if center.y < global_position.y:
				top_inner = maxf(top_inner, center.y + half_size.y)
			else:
				bottom_inner = minf(bottom_inner, center.y - half_size.y)
		else:
			if center.x < global_position.x:
				left_inner = maxf(left_inner, center.x + half_size.x)
			else:
				right_inner = minf(right_inner, center.x - half_size.x)
	if not is_finite(left_inner) or not is_finite(right_inner) or not is_finite(top_inner) or not is_finite(bottom_inner):
		return Rect2()
	var position := Vector2(left_inner + DUNGEON_SPAWN_AREA_MARGIN, top_inner + DUNGEON_SPAWN_AREA_MARGIN)
	var size := Vector2(
		(right_inner - left_inner) - (DUNGEON_SPAWN_AREA_MARGIN * 2.0),
		(bottom_inner - top_inner) - (DUNGEON_SPAWN_AREA_MARGIN * 2.0)
	)
	if size.x <= 0.0 or size.y <= 0.0:
		return Rect2()
	return Rect2(position, size)

func _is_position_free(pos: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = pos
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.collision_mask = 1 | 2 | 3
	var result := get_world_2d().direct_space_state.intersect_point(query, 6)
	return result.is_empty()

func _setup_schild_hint() -> void:
	_schild_node = _find_schild_node()
	if _schild_node == null:
		return
	_schild_bubble_root = Node2D.new()
	_schild_bubble_root.name = "SchildBubble"
	_schild_node.add_child(_schild_bubble_root)
	_schild_bubble_root.position = Vector2(0.0, -74.0)
	_schild_bubble_root.visible = false

	_schild_bubble_tail = Polygon2D.new()
	_schild_bubble_tail.polygon = PackedVector2Array([
		Vector2(-8.0, -2.0),
		Vector2(8.0, -2.0),
		Vector2(0.0, 10.0),
	])
	_schild_bubble_tail.color = Color(1.0, 1.0, 1.0, 0.96)
	_schild_bubble_tail.position = Vector2(0.0, -12.0)
	_schild_bubble_root.add_child(_schild_bubble_tail)

	_schild_bubble_panel = PanelContainer.new()
	_schild_bubble_panel.position = Vector2(-140.0, -72.0)
	_schild_bubble_panel.custom_minimum_size = Vector2(280.0, 56.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.96)
	style.border_color = Color(0.80, 0.80, 0.80, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	_schild_bubble_panel.add_theme_stylebox_override("panel", style)
	_schild_bubble_root.add_child(_schild_bubble_panel)

	var margins := MarginContainer.new()
	margins.add_theme_constant_override("margin_left", 12)
	margins.add_theme_constant_override("margin_right", 12)
	margins.add_theme_constant_override("margin_top", 8)
	margins.add_theme_constant_override("margin_bottom", 8)
	_schild_bubble_panel.add_child(margins)

	_schild_bubble_label = Label.new()
	_schild_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_schild_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_schild_bubble_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_schild_bubble_label.add_theme_font_size_override("font_size", 15)
	_schild_bubble_label.add_theme_color_override("font_color", Color(0.14, 0.14, 0.14, 1.0))
	_schild_bubble_label.text = "Reach level 20 in your Skill Tree to improve your dash."
	margins.add_child(_schild_bubble_label)

func _update_schild_hint() -> void:
	if _schild_node == null or not is_instance_valid(_schild_node):
		_schild_node = _find_schild_node()
		if _schild_node == null:
			return
	if _schild_bubble_root == null or not is_instance_valid(_schild_bubble_root):
		_setup_schild_hint()
		if _schild_bubble_root == null:
			return
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
		if _player == null:
			_schild_bubble_root.visible = false
			return
	_schild_bubble_root.visible = _player.global_position.distance_to(_schild_node.global_position) <= schild_hint_distance

func _find_schild_node() -> Node2D:
	var node := find_child("Schild", true, false)
	if node != null and node is Node2D:
		return node as Node2D
	return null

func _on_forrest_transition_point_body_entered(body: Node2D) -> void:
	if not _is_player_body(body):
		return
	global.in_rimuru_trial = false
	global.transition_scene = true
	global.transition_with_loading(SCENE_FORREST)
	global.finish_changescenes()

func _on_forrest_transition_point_body_exited(body: Node2D) -> void:
	if _is_player_body(body):
		global.transition_scene = false

func _on_dungeon_1_transition_point_body_entered(body: Node2D) -> void:
	if not _is_player_body(body):
		return
	global.in_rimuru_trial = false
	global.dungeon1_etage_floor = 1
	global.transition_scene = true
	_change_scene_safe(SCENE_DUNGEON_1)

func _on_dungeon_1_transition_point_body_exited(body: Node2D) -> void:
	if _is_player_body(body):
		global.transition_scene = false

func _on_path_1_transition_point_body_entered(body: Node2D) -> void:
	if not _is_player_body(body):
		return
	global.in_rimuru_trial = false
	if _is_slime_slayer_encounter_active():
		global.fail_slime_slayer_run()
	if _is_dungeon_scene():
		global.dungeon1_etage_floor = 1
	global.transition_scene = true
	_change_scene_safe(SCENE_PATH_1)

func _on_path_1_transition_point_body_exited(body: Node2D) -> void:
	if _is_player_body(body):
		global.transition_scene = false

func _on_dungeon_1_etage_2_transition_point_body_entered(body: Node2D) -> void:
	if not _is_player_body(body):
		return
	_try_advance_to_next_floor(false)

func _current_scene_path() -> String:
	var scene := get_tree().current_scene
	if scene == null:
		return ""
	return String(scene.scene_file_path)

func _is_dungeon_scene() -> bool:
	return _current_scene_path().to_lower().find("dungeon_1") != -1

func _is_dungeon_etage_scene() -> bool:
	return _current_scene_path().to_lower().find("dungeon_1_etage_x.tscn") != -1

func _dungeon_floor_index() -> int:
	var scene_path := _current_scene_path().to_lower()
	if scene_path.ends_with("dungeon_1.tscn"):
		return 1
	if scene_path.find("dungeon_1_etage_x.tscn") != -1:
		return maxi(1, global.dungeon1_etage_floor)
	if scene_path.find("etage") != -1:
		return maxi(1, global.dungeon1_etage_floor)
	return 0

func _get_dungeon_floor_slime_cap() -> int:
	var floor_value := _dungeon_floor_index()
	var cap := dungeon_floor_base_max_slimes + ((floor_value - 1) * dungeon_floor_slime_gain_per_floor)
	return clampi(cap, dungeon_floor_base_max_slimes, dungeon_floor_max_slimes_cap)

func _get_required_floor_kills() -> int:
	if _floor_slimes_spawned_total <= 0:
		return 0
	return int(ceil(float(_floor_slimes_spawned_total) * 0.8))

func _check_floor_clear_reward() -> void:
	if _floor_clear_reward_granted:
		return
	if not _is_dungeon_etage_scene():
		return
	if _is_slime_slayer_encounter_active():
		return
	var required_kills := _get_required_floor_kills()
	if required_kills <= 0 or _floor_slimes_killed < required_kills:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
		if _player == null:
			return
	if not _player.has_method("grant_dungeon_floor_clear_reward"):
		return
	_floor_clear_reward_granted = true
	_player.call("grant_dungeon_floor_clear_reward", global.dungeon1_etage_floor, _is_dungeon_autoclear_enabled())

func _is_slime_instance(node: Node) -> bool:
	if node == null:
		return false
	var node_name := String(node.name).to_lower()
	if node_name.find("slime") != -1:
		return true
	var script_variant: Variant = node.get_script()
	if script_variant is Script:
		var script_path := String((script_variant as Script).resource_path).to_lower()
		return script_path.find("slime") != -1
	return false

func _apply_dungeon_floor_scaling_to_slime(enemy_node: Node) -> void:
	if not _is_dungeon_scene():
		return
	if not _is_slime_instance(enemy_node):
		return
	var floor_idx := _dungeon_floor_index()
	var bonus_steps := maxi(0, floor_idx - 4) # Start scaling at F5.
	if bonus_steps <= 0:
		return
	var level_value: Variant = enemy_node.get("level")
	enemy_node.set("level", int(level_value) + (dungeon_floor_level_bonus * bonus_steps))
	var stat_mult := pow(1.0 + dungeon_floor_stat_bonus, float(bonus_steps))
	var base_hp: Variant = enemy_node.get("base_max_health")
	var base_atk: Variant = enemy_node.get("base_attack")
	var base_def: Variant = enemy_node.get("base_defense")
	var base_xp: Variant = enemy_node.get("xp_reward")
	enemy_node.set("base_max_health", int(round(float(base_hp) * stat_mult)))
	enemy_node.set("base_attack", int(round(float(base_atk) * stat_mult)))
	enemy_node.set("base_defense", int(round(float(base_def) * stat_mult)))
	enemy_node.set("xp_reward", int(round(float(base_xp) * stat_mult)))
	if enemy_node.has_method("_recalculate_stats"):
		enemy_node.call("_recalculate_stats", false)
	if enemy_node.has_method("set"):
		var max_hp: Variant = enemy_node.get("current_max_health")
		enemy_node.set("current_health", int(max_hp))
	if enemy_node.has_method("_update_healthbar"):
		enemy_node.call("_update_healthbar", false)

func _ensure_transition_signal_connections() -> void:
	_connect_area_signal_if_needed(
		"ground/cliff/ysort/forrest_transition_point",
		"body_entered",
		Callable(self, "_on_forrest_transition_point_body_entered")
	)
	_connect_area_signal_if_needed(
		"ground/cliff/ysort/forrest_transition_point",
		"body_exited",
		Callable(self, "_on_forrest_transition_point_body_exited")
	)
	_connect_area_signal_if_needed(
		"ground/cliff/ysort/Dungeon_1_transition_point",
		"body_entered",
		Callable(self, "_on_dungeon_1_transition_point_body_entered")
	)
	_connect_area_signal_if_needed(
		"ground/cliff/ysort/Dungeon_1_transition_point",
		"body_exited",
		Callable(self, "_on_dungeon_1_transition_point_body_exited")
	)
	_connect_area_signal_if_needed(
		"ground/cliff/ysort/path_1_transition_point",
		"body_entered",
		Callable(self, "_on_path_1_transition_point_body_entered")
	)
	_connect_area_signal_if_needed(
		"ground/cliff/ysort/path_1_transition_point",
		"body_exited",
		Callable(self, "_on_path_1_transition_point_body_exited")
	)
	_connect_area_signal_if_needed(
		"ground/cliff/ysort/Dungeon_1_etage_2_transition_point",
		"body_entered",
		Callable(self, "_on_dungeon_1_etage_2_transition_point_body_entered")
	)
	_connect_area_signal_if_needed(
		"ground/cliff/ysort/Dungeon_1_etage_x_transition_point",
		"body_entered",
		Callable(self, "_on_dungeon_1_etage_2_transition_point_body_entered")
	)

func _sync_transition_collision_masks() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
	if _player == null:
		return
	var desired_mask: int = int(_player.collision_layer)
	if desired_mask <= 0:
		desired_mask = 1
	for area_path in TRANSITION_AREA_PATHS:
		var node := get_node_or_null(area_path)
		if node == null or not (node is Area2D):
			continue
		var area := node as Area2D
		area.monitoring = true
		area.monitorable = true
		area.collision_mask = desired_mask

func _connect_area_signal_if_needed(path: String, signal_name: String, callable: Callable) -> void:
	var node := get_node_or_null(path)
	if node == null or not (node is Area2D):
		return
	var area := node as Area2D
	if signal_name == "body_entered":
		if not area.body_entered.is_connected(callable):
			area.body_entered.connect(callable)
		return
	if signal_name == "body_exited":
		if not area.body_exited.is_connected(callable):
			area.body_exited.connect(callable)

func _is_player_body(body: Node) -> bool:
	if body == null:
		return false
	if String(body.name).to_lower() == "player":
		return true
	if body.has_method("get_team"):
		var team_value: Variant = body.call("get_team")
		if String(team_value).to_lower() == "player":
			return true
	if body.is_in_group("player"):
		return true
	return false

func _play_scene_music() -> void:
	if _is_dungeon_etage_scene():
		global.play_background_music_candidates(DUNGEON_FLOOR_MUSIC_PATHS, DUNGEON_FLOOR_MUSIC_VOLUME_DB)
		return
	if _current_scene_path().to_lower().ends_with("dungeon_1.tscn"):
		global.play_background_music_candidates(DUNGEON_1_MUSIC_PATHS, DUNGEON_1_MUSIC_VOLUME_DB)
		return
	global.play_background_music_candidates(PATH_1_MUSIC_PATHS, PATH_1_MUSIC_VOLUME_DB)

func _update_encounter_music() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
	if _player == null:
		global.clear_encounter_music()
		return
	_cleanup_spawn_arrays()
	var encounter_target := _get_primary_music_target()
	if encounter_target == null:
		global.clear_encounter_music()
		return
	var music_mix := _compute_music_proximity_mix(encounter_target)
	if encounter_target == _slime_slayer_boss:
		global.set_encounter_music_candidates(
			DUNGEON_BOSS_MUSIC_PATHS,
			music_mix,
			DUNGEON_BOSS_MUSIC_VOLUME_DB,
			ENCOUNTER_MUSIC_DUCK_DB
		)
		return
	global.set_encounter_music_candidates(
		TARO_BOSS_MUSIC_PATHS,
		music_mix,
		TARO_BOSS_MUSIC_VOLUME_DB,
		ENCOUNTER_MUSIC_DUCK_DB
	)

func _get_primary_music_target() -> Node2D:
	if _is_music_target_alive(_slime_slayer_boss):
		return _slime_slayer_boss
	return _get_active_taro_music_target()

func _get_active_taro_music_target() -> Node2D:
	var best_target: Node2D = null
	var best_distance := INF
	for taro_node in _spawned_taros:
		if not _is_music_target_alive(taro_node):
			continue
		var is_slayer_summon := bool(taro_node.get("is_slayer_summon"))
		var taro_level := int(taro_node.get("taro_level"))
		if not is_slayer_summon or taro_level < 3:
			continue
		var distance := _player.global_position.distance_to(taro_node.global_position)
		if distance < best_distance:
			best_distance = distance
			best_target = taro_node
	return best_target

func _is_music_target_alive(target: Node2D) -> bool:
	if target == null or not is_instance_valid(target) or not target.is_inside_tree():
		return false
	if target.has_method("is_alive"):
		return bool(target.call("is_alive"))
	var alive_value: Variant = target.get("alive")
	if alive_value is bool:
		return alive_value
	return true

func _compute_music_proximity_mix(target: Node2D) -> float:
	if target == null or _player == null:
		return 0.0
	var distance := _player.global_position.distance_to(target.global_position)
	if distance <= ENCOUNTER_MUSIC_NEAR_DISTANCE:
		return 1.0
	if distance >= ENCOUNTER_MUSIC_FAR_DISTANCE:
		return 0.0
	var t := clampf(
		(distance - ENCOUNTER_MUSIC_NEAR_DISTANCE) / (ENCOUNTER_MUSIC_FAR_DISTANCE - ENCOUNTER_MUSIC_NEAR_DISTANCE),
		0.0,
		1.0
	)
	var eased := t * t * (3.0 - (2.0 * t))
	return 1.0 - eased

func _change_scene_safe(target_scene: String, allow_reload_same_scene: bool = false) -> void:
	var scene_path := target_scene
	if scene_path.is_empty():
		return
	if not ResourceLoader.exists(scene_path):
		# Dungeon fallback if old path names drifted.
		if scene_path.find("dungeon_1_etage") != -1 and ResourceLoader.exists("res://dungeon_1_etage_x.tscn"):
			scene_path = "res://dungeon_1_etage_x.tscn"
		else:
			global.transition_scene = false
			global.queue_tutorial_text("Scene fehlt: %s" % scene_path)
			return
	var current_path := _current_scene_path()
	if not allow_reload_same_scene and not current_path.is_empty() and current_path == scene_path:
		global.transition_scene = false
		return
	global.transition_with_loading(scene_path, "Loading", 0.78, 0.62)

func _post_ready_transition_fix() -> void:
	_sync_transition_collision_masks()
	_ensure_transition_signal_connections()

func _setup_atmosphere_overlay() -> void:
	_atmo_layer = CanvasLayer.new()
	_atmo_layer.name = "PathFogLayer"
	_atmo_layer.layer = 0
	add_child(_atmo_layer)

	_atmo_rect = ColorRect.new()
	_atmo_rect.anchor_left = 0.0
	_atmo_rect.anchor_top = 0.0
	_atmo_rect.anchor_right = 1.0
	_atmo_rect.anchor_bottom = 1.0
	_atmo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atmo_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	_atmo_layer.add_child(_atmo_rect)

	var shader := load(ATMOSPHERE_SHADER_PATH) as Shader
	if shader == null:
		return
	_atmo_material = ShaderMaterial.new()
	_atmo_material.shader = shader
	_atmo_material.set_shader_parameter("night_tint", Color(0.30, 0.26, 0.17, 1.0))
	_atmo_material.set_shader_parameter("night_strength", 0.14)
	_atmo_material.set_shader_parameter("saturation", 0.80)
	_atmo_material.set_shader_parameter("fog_density", 0.52)
	_atmo_material.set_shader_parameter("fog_scale", 5.6)
	_atmo_material.set_shader_parameter("fog_speed", 0.035)
	_atmo_material.set_shader_parameter("vignette_strength", 0.11)
	_atmo_material.set_shader_parameter("light_strength", 0.0)
	_atmo_material.set_shader_parameter("flow_offset", _fog_flow_offset)
	_atmo_material.set_shader_parameter("world_offset", Vector2.ZERO)
	_atmo_rect.material = _atmo_material

func _setup_autumn_style_overlay() -> void:
	_autumn_style_layer = CanvasLayer.new()
	_autumn_style_layer.name = "PathAutumnGradeLayer"
	_autumn_style_layer.layer = 1
	add_child(_autumn_style_layer)

	_autumn_style_rect = ColorRect.new()
	_autumn_style_rect.anchor_left = 0.0
	_autumn_style_rect.anchor_top = 0.0
	_autumn_style_rect.anchor_right = 1.0
	_autumn_style_rect.anchor_bottom = 1.0
	_autumn_style_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_autumn_style_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	_autumn_style_layer.add_child(_autumn_style_rect)

	var shader := load(AUTUMN_STYLE_SHADER_PATH) as Shader
	if shader == null:
		return
	_autumn_style_material = ShaderMaterial.new()
	_autumn_style_material.shader = shader
	_autumn_style_rect.material = _autumn_style_material

func _on_viewport_resized() -> void:
	if _atmo_rect == null or not is_instance_valid(_atmo_rect):
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	_atmo_rect.position = Vector2.ZERO
	_atmo_rect.size = vp_size
	if _autumn_style_rect != null and is_instance_valid(_autumn_style_rect):
		_autumn_style_rect.position = Vector2.ZERO
		_autumn_style_rect.size = vp_size
	_update_autumn_leaf_extents(vp_size)
	_update_rain_extents(vp_size)
	_update_weather_fx_anchor()

func _update_atmosphere_overlay() -> void:
	if _atmo_material == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var canvas_origin := vp.get_canvas_transform().origin
	var world_offset := Vector2(
		-canvas_origin.x / vp_size.x,
		-canvas_origin.y / vp_size.y
	)
	_atmo_material.set_shader_parameter("world_offset", world_offset)

func _setup_autumn_leaves() -> void:
	var ysort := get_node_or_null("ground/cliff/ysort") as Node2D
	if ysort == null:
		return
	if _autumn_fx_anchor != null and is_instance_valid(_autumn_fx_anchor):
		_autumn_fx_anchor.queue_free()
	_autumn_fx_anchor = Node2D.new()
	_autumn_fx_anchor.name = "AutumnFX"
	_autumn_fx_anchor.z_index = 14
	ysort.add_child(_autumn_fx_anchor)

	_autumn_particles_far = _build_autumn_particles(
		96,
		10.0,
		Color(0.73, 0.54, 0.25, 0.40),
		Color(0.61, 0.41, 0.20, 0.26),
		22.0,
		38.0,
		Vector2(0.45, 0.85)
	)
	_autumn_fx_anchor.add_child(_autumn_particles_far)

	_autumn_particles_near = _build_autumn_particles(
		54,
		7.2,
		Color(0.88, 0.67, 0.30, 0.66),
		Color(0.68, 0.43, 0.20, 0.38),
		36.0,
		62.0,
		Vector2(0.75, 1.05)
	)
	_autumn_fx_anchor.add_child(_autumn_particles_near)

	var vp := get_viewport()
	if vp != null:
		_update_autumn_leaf_extents(vp.get_visible_rect().size)
	_update_weather_fx_anchor()

func _build_autumn_particles(
	amount_value: int,
	lifetime_value: float,
	start_color: Color,
	end_color: Color,
	speed_min: float,
	speed_max: float,
	scale_range: Vector2
) -> GPUParticles2D:
	var particles := GPUParticles2D.new()
	particles.emitting = true
	particles.amount = amount_value
	particles.one_shot = false
	particles.lifetime = lifetime_value
	particles.explosiveness = 0.0
	particles.randomness = 0.35
	particles.local_coords = false
	particles.position = Vector2.ZERO
	particles.z_index = 14

	var particle_material := ParticleProcessMaterial.new()
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents = Vector3(640.0, 24.0, 1.0)
	particle_material.direction = Vector3(-0.08, 1.0, 0.0)
	particle_material.spread = 26.0
	particle_material.gravity = Vector3(12.0, 62.0, 0.0)
	particle_material.initial_velocity_min = speed_min
	particle_material.initial_velocity_max = speed_max
	particle_material.damping_min = 1.3
	particle_material.damping_max = 2.8
	particle_material.angular_velocity_min = -0.9
	particle_material.angular_velocity_max = 0.9
	particle_material.scale_min = scale_range.x
	particle_material.scale_max = scale_range.y

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	gradient.colors = PackedColorArray([
		start_color,
		Color((start_color.r + end_color.r) * 0.5, (start_color.g + end_color.g) * 0.5, (start_color.b + end_color.b) * 0.5, (start_color.a + end_color.a) * 0.5),
		end_color
	])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	particle_material.color_ramp = ramp

	particles.process_material = particle_material
	return particles

func _update_autumn_leaf_extents(vp_size: Vector2) -> void:
	if _autumn_fx_anchor == null or not is_instance_valid(_autumn_fx_anchor):
		return
	var visible_rect := _get_weather_visible_rect(vp_size)
	var half_width := maxf(360.0, visible_rect.size.x * 0.62)
	var half_height := maxf(48.0, visible_rect.size.y * 0.18)
	if _autumn_particles_far != null and _autumn_particles_far.process_material is ParticleProcessMaterial:
		var far_mat := _autumn_particles_far.process_material as ParticleProcessMaterial
		far_mat.emission_box_extents = Vector3(half_width, half_height, 1.0)
	if _autumn_particles_near != null and _autumn_particles_near.process_material is ParticleProcessMaterial:
		var near_mat := _autumn_particles_near.process_material as ParticleProcessMaterial
		near_mat.emission_box_extents = Vector3(half_width, half_height, 1.0)

func _setup_path_rain() -> void:
	if _autumn_fx_anchor == null or not is_instance_valid(_autumn_fx_anchor):
		return
	_rain_particles_far = GPUParticles2D.new()
	_rain_particles_far.name = "RainFar"
	_autumn_fx_anchor.add_child(_rain_particles_far)

	_rain_particles_near = GPUParticles2D.new()
	_rain_particles_near.name = "RainNear"
	_autumn_fx_anchor.add_child(_rain_particles_near)

	_rain_texture = _build_rain_texture()
	_apply_rain_particles_setup(
		_rain_particles_far,
		220,
		1.9,
		Color(0.70, 0.78, 0.90, 0.16),
		Color(0.64, 0.72, 0.84, 0.0),
		420.0,
		560.0,
		Vector2(0.66, 0.96),
		7.0,
		16
	)
	_apply_rain_particles_setup(
		_rain_particles_near,
		340,
		1.2,
		Color(0.82, 0.88, 0.98, 0.34),
		Color(0.78, 0.84, 0.94, 0.0),
		660.0,
		860.0,
		Vector2(0.92, 1.34),
		4.5,
		18
	)

	var vp := get_viewport()
	if vp != null:
		_update_rain_extents(vp.get_visible_rect().size)
	_update_weather_fx_anchor()

func _build_rain_texture() -> Texture2D:
	var width := 4
	var height := 22
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in range(height):
		var alpha := 0.0
		if y > 1 and y < height - 2:
			alpha = clampf(1.0 - absf(float(y) - float(height) * 0.48) / (float(height) * 0.62), 0.0, 1.0)
		for x in range(width):
			var center_falloff := 1.0 - absf(float(x) - 1.5) / 1.8
			var final_alpha := alpha * clampf(center_falloff, 0.0, 1.0)
			image.set_pixel(x, y, Color(0.92, 0.97, 1.0, final_alpha))
	return ImageTexture.create_from_image(image)

func _apply_rain_particles_setup(
	particles: GPUParticles2D,
	amount_value: int,
	lifetime_value: float,
	start_color: Color,
	end_color: Color,
	speed_min: float,
	speed_max: float,
	scale_range: Vector2,
	spread: float,
	z_value: int
) -> void:
	if particles == null:
		return
	particles.emitting = true
	particles.amount = amount_value
	particles.one_shot = false
	particles.lifetime = lifetime_value
	particles.explosiveness = 0.0
	particles.randomness = 0.24
	particles.local_coords = false
	particles.z_index = z_value
	particles.texture = _rain_texture

	var particle_material := ParticleProcessMaterial.new()
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents = Vector3(1280.0, 430.0, 1.0)
	particle_material.direction = Vector3(-0.18, 1.0, 0.0)
	particle_material.spread = spread
	particle_material.gravity = Vector3(-28.0, 152.0, 0.0)
	particle_material.initial_velocity_min = speed_min
	particle_material.initial_velocity_max = speed_max
	particle_material.damping_min = 0.05
	particle_material.damping_max = 0.24
	particle_material.scale_min = scale_range.x
	particle_material.scale_max = scale_range.y

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.78, 1.0])
	gradient.colors = PackedColorArray([
		Color(start_color.r, start_color.g, start_color.b, 0.0),
		start_color,
		Color(
			(start_color.r + end_color.r) * 0.5,
			(start_color.g + end_color.g) * 0.5,
			(start_color.b + end_color.b) * 0.5,
			start_color.a * 0.85
		),
		end_color
	])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	particle_material.color_ramp = ramp
	particles.process_material = particle_material

func _update_rain_extents(vp_size: Vector2) -> void:
	var visible_rect := _get_weather_visible_rect(vp_size)
	var half_width := maxf(420.0, visible_rect.size.x * 0.62)
	var half_height := maxf(220.0, visible_rect.size.y * 0.62)
	if _rain_particles_far != null and _rain_particles_far.process_material is ParticleProcessMaterial:
		var far_mat := _rain_particles_far.process_material as ParticleProcessMaterial
		far_mat.emission_box_extents = Vector3(half_width, half_height, 1.0)
	if _rain_particles_near != null and _rain_particles_near.process_material is ParticleProcessMaterial:
		var near_mat := _rain_particles_near.process_material as ParticleProcessMaterial
		near_mat.emission_box_extents = Vector3(half_width, half_height, 1.0)

func _update_weather_fx_anchor() -> void:
	if _autumn_fx_anchor == null or not is_instance_valid(_autumn_fx_anchor):
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_rect := vp.get_visible_rect()
	var vp_size := vp_rect.size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var visible_rect := _get_weather_visible_rect(vp_size)
	_autumn_fx_anchor.global_position = Vector2(
		visible_rect.get_center().x,
		visible_rect.position.y - maxf(60.0, visible_rect.size.y * 0.10)
	)

func _get_weather_visible_rect(vp_size: Vector2 = Vector2.ZERO) -> Rect2:
	var vp := get_viewport()
	if vp != null:
		var visible_rect := vp.get_visible_rect()
		if visible_rect.size.x > 1.0 and visible_rect.size.y > 1.0:
			return visible_rect
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return Rect2(Vector2(-640.0, -360.0), Vector2(1280.0, 720.0))
	return Rect2(Vector2(-vp_size.x * 0.5, -vp_size.y * 0.5), vp_size)
