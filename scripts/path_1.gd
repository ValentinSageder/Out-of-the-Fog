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
var _floor_slimes_spawned_total: int = 0
var _floor_slimes_killed: int = 0
var _slime_slayer_boss: Node2D

@export var schild_hint_distance: float = 130.0

func _ready() -> void:
	_spawn_rng.randomize()
	global.play_background_music_candidates(PATH_1_MUSIC_PATHS, PATH_1_MUSIC_VOLUME_DB)
	global.transition_scene = false
	if _current_scene_path().to_lower().ends_with("dungeon_1.tscn"):
		global.dungeon1_etage_floor = 1
	elif _is_dungeon_etage_scene():
		global.dungeon1_etage_floor = clampi(global.dungeon1_etage_floor, 1, maxi(1, global.dungeon1_highest_etage_floor))
		if not _is_slime_slayer_encounter_active():
			global.queue_tutorial_text("You have reached Floor %d." % global.dungeon1_etage_floor)
		if not _is_slime_slayer_encounter_active() and global.dungeon1_etage_floor == 50:
			global.queue_tutorial_text("sometimes you must fall, to reach what you want")
	if not global.tutorial_path1_shown:
		global.tutorial_path1_shown = true
		global.queue_tutorial_text("Your adventure starts here.")
	_player = get_node_or_null("ground/cliff/ysort/player")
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
	_apply_dungeon_floor_scaling_to_slime(enemy_instance)
	if enemy_instance is Node2D:
		_spawned_slimes.append(enemy_instance as Node2D)

func _process(delta: float) -> void:
	if _quest_spawn_cooldown > 0.0:
		_quest_spawn_cooldown = maxf(0.0, _quest_spawn_cooldown - delta)
	else:
		_try_spawn_active_slayer_quest()
	_update_schild_hint()
	_cleanup_slime_slayer_boss_reference()
	_fog_flow_offset += Vector2(0.030, -0.012) * delta
	if _atmo_material != null:
		_atmo_material.set_shader_parameter("flow_offset", _fog_flow_offset)
	_update_atmosphere_overlay()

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
	if _slime_slayer_boss != null and is_instance_valid(_slime_slayer_boss):
		return
	var boss_instance := SLIME_SLAYER_BOSS_SCENE.instantiate()
	if boss_instance == null or not (boss_instance is Node2D):
		return
	_slime_slayer_boss = boss_instance as Node2D
	_slime_slayer_boss.global_position = Vector2(106.0, -30.0)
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
		_apply_dungeon_floor_scaling_to_slime(enemy_instance)
		_spawned_slimes.append(enemy_instance as Node2D)
		_floor_slimes_spawned_total += 1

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
	_apply_dungeon_floor_scaling_to_slime(enemy_instance)
	_spawned_slimes.append(enemy_instance)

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

func _pick_spawn_position_in_range(min_radius: float, max_radius: float, attempts: int = 24) -> Vector2:
	if _player == null or not is_instance_valid(_player):
		return Vector2.ZERO
	var local_min := maxf(0.0, min_radius)
	var local_max := maxf(local_min, max_radius)
	for _i in range(maxi(1, attempts)):
		var angle := _spawn_rng.randf_range(0.0, TAU)
		var distance := _spawn_rng.randf_range(local_min, local_max)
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
	if _is_slime_slayer_encounter_active():
		global.transition_scene = false
		global.queue_tutorial_text("Defeat the Slime Slayer first.")
		return
	global.transition_scene = true
	var current_path := _current_scene_path().to_lower()
	if current_path.ends_with("dungeon_1.tscn"):
		global.dungeon1_etage_floor = maxi(1, global.dungeon1_etage_floor)
		global.record_dungeon1_floor_reached(global.dungeon1_etage_floor)
		_change_scene_safe(SCENE_DUNGEON_1_ETAGE_2)
		return
	if current_path.find("dungeon_1_etage_x.tscn") != -1:
		_cleanup_spawn_arrays()
		var required_kills := _get_required_floor_kills()
		if _floor_slimes_killed < required_kills:
			global.transition_scene = false
			var remaining := required_kills - _floor_slimes_killed
			global.queue_tutorial_text("Defeat %d more slimes to unlock the next floor." % remaining)
			return
		global.dungeon1_etage_floor += 1
		global.record_dungeon1_floor_reached(global.dungeon1_etage_floor)
		_change_scene_safe(SCENE_DUNGEON_1_ETAGE_2)
		return
	_change_scene_safe(SCENE_DUNGEON_1_ETAGE_2)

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

func _change_scene_safe(target_scene: String) -> void:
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
	if not current_path.is_empty() and current_path == scene_path:
		global.transition_scene = false
		return
	get_tree().call_deferred("change_scene_to_file", scene_path)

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
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
	if _player == null:
		return
	_autumn_fx_anchor = Node2D.new()
	_autumn_fx_anchor.name = "AutumnFX"
	_player.add_child(_autumn_fx_anchor)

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
	_autumn_fx_anchor.position = Vector2(0.0, -vp_size.y * 0.55)
	var half_width := maxf(360.0, vp_size.x * 0.65)
	var half_height := maxf(14.0, vp_size.y * 0.03)
	if _autumn_particles_far != null and _autumn_particles_far.process_material is ParticleProcessMaterial:
		var far_mat := _autumn_particles_far.process_material as ParticleProcessMaterial
		far_mat.emission_box_extents = Vector3(half_width, half_height, 1.0)
	if _autumn_particles_near != null and _autumn_particles_near.process_material is ParticleProcessMaterial:
		var near_mat := _autumn_particles_near.process_material as ParticleProcessMaterial
		near_mat.emission_box_extents = Vector3(half_width, half_height, 1.0)
