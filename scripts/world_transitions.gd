extends Node2D

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")

const DEFAULT_SLIME_SCENE := preload("res://scenes/enemy.tscn")
const DEFAULT_TEST_SPECIAL_SLIME_SCENE := preload("res://scenes/Enemies/slime1_craftpix.tscn")
const RICH_SLIME_SCENE := preload("res://scenes/Enemies/rich_slime.tscn")
const ELECTRO_SLIME_SCENE := preload("res://scenes/Enemies/electro_slime.tscn")
const MUSHROOM_FIELD_SCRIPT := preload("res://scripts/mushroom_field.gd")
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
const DUNGEON_EMBER_WARDEN_SCENE := preload("res://scenes/Enemies/dungeon_ember_warden.tscn")
const UNHOLY_RELIC_SCENE := preload("res://scenes/Enemies/unholy_relic.tscn")
const WILDLIFE_SCENE := preload("res://scenes/Wildlife/wildlife_animal.tscn")
const DEER_RESPAWN_INTERVAL := 18.0
const TARGET_DEER_COUNT := 4
const SCENE_WORLD := "res://scenes/World/World.tscn"
const SCENE_DUNGEON_1 := "res://scenes/dungeon_1.tscn"
const SCENE_DUNGEON_1_ETAGE_2 := "res://scenes/dungeon_1_etage_x.tscn"
const SCENE_FARMLANDS := "res://scenes/World/farmlands.tscn"
const FORREST_ATMO_SHADER_PATH := "res://shaders/forrest_atmosphere.gdshader"
const FORREST_NIGHT_ATMO_SHADER_PATH := "res://shaders/forrest_night_atmosphere.gdshader"
const WORLD_DAY_CYCLE_SHADER := preload("res://shaders/world_day_cycle_overlay.gdshader")
const AUTUMN_STYLE_SHADER_PATH := "res://shaders/path1_autumn_style.gdshader"
const FOLIAGE_WIND_SHADER := preload("res://shaders/foliage_wind.gdshader")
const PATH_1_MUSIC_PATHS: Array[String] = [
	"res://music/song_against_the_fog.wav",
	"res://music/fern_von_hoffnung_weite.wav",
	"res://music/fern_von_hoffnung_erinnerung.wav",
	"res://music/hoffnung_und_freiheit_entfaltung.wav",
]
const PATH_1_MUSIC_VOLUME_DB := -12.0
const DUNGEON_1_MUSIC_PATHS: Array[String] = [
	"res://music/song_against_the_fog.wav",
	"res://music/fern_von_hoffnung_weite.wav",
	"res://music/fern_von_hoffnung_erinnerung.wav",
]
const DUNGEON_1_MUSIC_VOLUME_DB := -11.5
const DUNGEON_FLOOR_MUSIC_PATHS: Array[String] = [
	"res://music/fern_von_hoffnung_weite.wav",
	"res://music/fern_von_hoffnung_erinnerung.wav",
]
const DUNGEON_FLOOR_MUSIC_VOLUME_DB := -11.5
const DUNGEON_BOSS_MUSIC_PATHS: Array[String] = [
	"res://music/fallen_wings_boss_theme.wav",
]
const DUNGEON_BOSS_MUSIC_VOLUME_DB := -7.5
const TARO_BOSS_MUSIC_PATHS: Array[String] = [
	"res://music/fallen_wings_boss_theme.wav",
]
const TARO_BOSS_MUSIC_VOLUME_DB := -8.0
const SLIME_SLAYER_BOSS_MUSIC_PATHS: Array[String] = [
	"res://music/fallen_wings_boss_theme.wav",
]
const SLIME_SLAYER_BOSS_MUSIC_VOLUME_DB := -7.0
const ENEMY_PROXIMITY_MUSIC_PATHS: Array[String] = [
	"res://music/blade_wind_enemy_proximity.wav",
]
const ENEMY_PROXIMITY_MUSIC_VOLUME_DB := -13.5
const ENEMY_PROXIMITY_MUSIC_DUCK_DB := 4.5
const ENCOUNTER_MUSIC_DUCK_DB := 8.0
const ENCOUNTER_MUSIC_NEAR_DISTANCE := 120.0
const ENCOUNTER_MUSIC_FAR_DISTANCE := 560.0
const SPLIT_SLIME_COUNT := 4
const DUNGEON_SLIME_GEL_MIN_DROP := 1
const DUNGEON_SLIME_GEL_MAX_DROP := 3
const DUNGEON_SLIME_CORE_DROP_CHANCE := 0.18
const DUNGEON_SPAWN_AREA_MARGIN := 54.0
const UNHOLY_RELIC_FIRST_FLOOR := 21
const UNHOLY_RELIC_DOUBLE_FIRST_FLOOR := 30
const UNHOLY_RELIC_DOUBLE_CHANCE := 0.25
const DUNGEON_AUTOCLEAR_ATTACK_INTERVAL := 0.12
const DUNGEON_AUTOCLEAR_WARP_DELAY := 1.45
const DUNGEON_MAINTENANCE_INTERVAL := 0.20
const DUNGEON_ATMOSPHERE_INTERVAL := 0.08
const PATH1_MAX_COMBAT_INT := 9000000000000000000
const NIGHT_REVEAL_POINT_LIMIT := 24
const CLIFF_MASK_PADDING_CELLS := 2
const TRANSITION_AREA_PATHS := [
	"ground/cliff/ysort/forrest_transition_point",
	"ground/cliff/ysort/Dungeon_1_transition_point",
	"ground/cliff/ysort/path_1_transition_point",
	"ground/cliff/ysort/Dungeon_1_etage_2_transition_point",
	"ground/cliff/ysort/Dungeon_1_etage_x_transition_point",
	"ground/cliff/ysort/farmlands_transition_point",
]

@export var min_level_for_spawners: int = 4
@export var slime_spawn_interval: float = 10.0
@export var taro_spawn_interval: float = 12.0
@export var max_slimes: int = 4
@export var max_taros: int = 2
@export_range(0.0, 1.0, 0.01) var night_extreme_spawn_threshold: float = 0.55
@export var night_extreme_max_slimes: int = 28
@export var night_extreme_spawn_burst: int = 6
@export_range(0.05, 1.0, 0.01) var night_extreme_spawn_interval_multiplier: float = 0.28
@export var spawn_min_radius: float = 220.0
@export var spawn_max_radius: float = 620.0
@export_range(0.0, 1.0, 0.01) var special_slime_spawn_chance: float = 0.42
@export_range(0.0, 0.10, 0.005) var rich_slime_spawn_chance: float = 0.025
@export_range(0.0, 1.0, 0.01) var taro_level2_spawn_chance: float = 0.10
@export var spawn_test_special_slime_on_start: bool = true
@export var test_special_slime_offset: Vector2 = Vector2(160.0, 0.0)
@export var test_special_slime_scene: PackedScene = DEFAULT_TEST_SPECIAL_SLIME_SCENE
@export var dungeon_floor_level_bonus: int = 1
@export var dungeon_floor_level_interval: int = 10
@export_range(0.0, 0.1, 0.001) var dungeon_floor_stat_bonus_per_floor: float = 0.006
@export_range(0.0, 0.1, 0.001) var dungeon_floor_xp_bonus_per_floor: float = 0.005
@export var dungeon_floor_base_max_slimes: int = 3
@export var dungeon_floor_max_slimes_cap: int = 120
@export var dungeon_floor_slime_gain_per_floor: int = 1
@export var dungeon_floor_initial_spawn_min_radius: float = 90.0
@export var dungeon_floor_initial_spawn_max_radius: float = 210.0

var _player: Node2D
var _spawn_root: Node2D
var _slime_timer: Timer
var _taro_timer: Timer
var _spawn_rng := RandomNumberGenerator.new()
var _spawned_slimes: Array[Node2D] = []
var _spawned_taros: Array[Node2D] = []
var _spawned_wildlife: Array[Node2D] = []
var _deer_respawn_cooldown: float = DEER_RESPAWN_INTERVAL
var _quest_spawn_cooldown: float = 0.0
var _schild_node: Node2D
var _schild_bubble_root: Node2D
var _schild_bubble_panel: PanelContainer
var _schild_bubble_label: Label
var _schild_bubble_tail: Polygon2D
var _schild_lookup_completed: bool = false
var _atmo_layer: CanvasLayer
var _atmo_rect: ColorRect
var _atmo_material: ShaderMaterial
var _atmo_day_shader: Shader
var _atmo_night_shader: Shader
var _atmo_using_night_shader: bool = false
var _world_shader_layer: CanvasLayer
var _world_shader_rect: ColorRect
var _world_shader_material: ShaderMaterial
var _foliage_wind_material: ShaderMaterial
var _night_reveal_points := PackedVector3Array()
var _ground_tilemap: TileMapLayer
var _cliff_tilemap: TileMapLayer
var _cliff_mask_texture: Texture2D
var _cliff_mask_origin: Vector2 = Vector2.ZERO
var _cliff_mask_world_size: Vector2 = Vector2.ONE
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
var _weather_cloud: float = 0.0
var _weather_mist: float = 0.0
var _weather_rain: float = 0.0
var _weather_wind: float = 0.18
var _weather_heat: float = 0.0
var _weather_storm: float = 0.0
var _floor_slimes_spawned_total: int = 0
var _floor_slimes_killed: int = 0
var _floor_clear_reward_granted: bool = false
var _floor_enemy_spawn_quota: int = 0
var _slime_slayer_boss: Node2D
var _dungeon_ember_warden: Node2D
var _dungeon_autoclear_attack_cooldown: float = 0.0
var _dungeon_autoclear_warp_at: float = -1.0
var _dungeon_maintenance_cooldown: float = 0.0
var _dungeon_atmosphere_cooldown: float = 0.0
@export var schild_hint_distance: float = 130.0

func _ready() -> void:
	_spawn_rng.randomize()
	_play_scene_music()
	global.transition_scene = false
	if _current_scene_path().to_lower().ends_with("dungeon_1.tscn"):
		# The entrance is only a lobby. Do not wipe a saved run here: returning
		# from the title screen must continue at the last reached dungeon floor.
		global.dungeon1_etage_floor = maxi(1, global.dungeon1_etage_floor)
	elif _is_dungeon_etage_scene():
		global.dungeon1_etage_floor = clampi(global.dungeon1_etage_floor, 1, maxi(global.FREE_DUNGEON_WARP_STARTING_MAX_FLOOR, global.dungeon1_highest_etage_floor))
		if not _is_slime_slayer_encounter_active() and not _should_skip_room_entry_text():
			global.queue_tutorial_text("You've reached F%d." % global.dungeon1_etage_floor)
		if not _is_slime_slayer_encounter_active() and global.dungeon1_etage_floor == 50 and not _should_skip_room_entry_text():
			global.queue_tutorial_text("sometimes you must fall, to reach what you want")
	# The screenshot walkthrough is queued by Player and replaces the old
	# "Your adventure starts here" message.
	if not global.tutorial_path1_shown:
		global.tutorial_path1_shown = true
	_player = get_node_or_null("ground/cliff/ysort/player")
	# The entrance is a safe lobby: equipment can be managed there.  The
	# accessory-free dungeon run starts only once the player enters a floor.
	if _is_dungeon_etage_scene() and _player != null and _player.has_method("begin_dungeon_accessory_run"):
		_player.call("begin_dungeon_accessory_run")
	elif _current_scene_path().to_lower().ends_with("dungeon_1.tscn") and _player != null:
		if _player.has_method("restore_safe_dungeon_entrance_loadout"):
			_player.call("restore_safe_dungeon_entrance_loadout")
		elif _player.has_method("end_dungeon_accessory_run"):
			_player.call("end_dungeon_accessory_run")
	_setup_terrain_visibility_data()
	if _should_skip_room_entry_text() and _player != null and _player.has_method("skip_all_tutorial_prompts"):
		_player.call_deferred("skip_all_tutorial_prompts")
	_ensure_spawn_root()
	if not _is_dungeon_scene():
		_spawn_mushrooms()
	if _is_dungeon_etage_scene() and global.is_floor60_rebirth_slayer_needed(_dungeon_floor_index()):
		global.arm_floor60_rebirth_slayer()
	call_deferred("_spawn_initial_wildlife")
	_try_start_slime_slayer_encounter()
	_try_spawn_test_special_slime_on_start()
	_setup_spawner_timers()
	call_deferred("_spawn_initial_floor_slimes")
	_prepare_scene_taro_levels()
	_setup_schild_hint()
	_ensure_transition_signal_connections()
	_sync_transition_collision_masks()
	call_deferred("_apply_farmlands_return_marker")
	_setup_atmosphere_overlay()
	_setup_dungeon_world_shader()
	_setup_autumn_style_overlay()
	_setup_foliage_wind()
	_setup_autumn_leaves()
	_setup_path_rain()
	_update_valley_weather(0.0, true)
	var viewport := get_viewport()
	if viewport != null:
		var resize_call := Callable(self, "_on_viewport_resized")
		if not viewport.size_changed.is_connected(resize_call):
			viewport.size_changed.connect(resize_call)
	_on_viewport_resized()
	_apply_day_night_atmosphere()
	_update_dungeon_world_shader()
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
	var enemy_node := enemy_instance as Node2D
	if enemy_node == null:
		return
	enemy_node.global_position = _player.global_position + test_special_slime_offset
	_spawn_root.add_child(enemy_node)
	_register_spawned_slime(enemy_node, false)

func _process(delta: float) -> void:
	var is_dungeon := _is_dungeon_scene()
	if not is_dungeon:
		_update_wildlife_respawns(delta)
	if _quest_spawn_cooldown > 0.0:
		_quest_spawn_cooldown = maxf(0.0, _quest_spawn_cooldown - delta)
	else:
		_try_spawn_active_slayer_quest()
	if not is_dungeon:
		_update_schild_hint()
	_cleanup_slime_slayer_boss_reference()
	_cleanup_dungeon_ember_warden_reference()
	if is_dungeon:
		_dungeon_maintenance_cooldown = maxf(0.0, _dungeon_maintenance_cooldown - delta)
		_dungeon_atmosphere_cooldown = maxf(0.0, _dungeon_atmosphere_cooldown - delta)
		if _dungeon_maintenance_cooldown <= 0.0:
			_dungeon_maintenance_cooldown = DUNGEON_MAINTENANCE_INTERVAL
			_cleanup_spawn_arrays()
			_update_encounter_music()
		if _dungeon_atmosphere_cooldown <= 0.0:
			_dungeon_atmosphere_cooldown = DUNGEON_ATMOSPHERE_INTERVAL
			_fog_flow_offset += Vector2(0.030, -0.012) * DUNGEON_ATMOSPHERE_INTERVAL
			if _atmo_material != null:
				_atmo_material.set_shader_parameter("flow_offset", _fog_flow_offset)
			_update_atmosphere_overlay()
			_apply_day_night_atmosphere()
			_update_dungeon_world_shader()
	else:
		_update_encounter_music()
		_update_valley_weather(delta)
		_fog_flow_offset += Vector2(0.030, -0.012) * delta
		if _atmo_material != null:
			_atmo_material.set_shader_parameter("flow_offset", _fog_flow_offset)
		_update_path1_night_spawn_state()
		_update_atmosphere_overlay()
		_apply_day_night_atmosphere()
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
	_floor_enemy_spawn_quota = 0
	_floor_enemy_spawn_quota = 0
	if _slime_slayer_boss != null and is_instance_valid(_slime_slayer_boss):
		return
	var boss_instance := SLIME_SLAYER_BOSS_SCENE.instantiate()
	var boss_node := boss_instance as Node2D
	if boss_node == null:
		return
	_slime_slayer_boss = boss_node
	var dungeon_spawn_rect := _get_dungeon_spawn_rect()
	_slime_slayer_boss.global_position = dungeon_spawn_rect.get_center() if dungeon_spawn_rect.size.x > 0.0 and dungeon_spawn_rect.size.y > 0.0 else Vector2(106.0, -30.0)
	if boss_instance.has_method("configure_tier"):
		boss_instance.configure_tier(global.slime_slayer_active_tier)
	if global.floor60_slayer_active and boss_instance.has_method("configure_floor60_rebirth"):
		boss_instance.configure_floor60_rebirth()
	_spawn_root.add_child(_slime_slayer_boss)
	_queue_boss_phases_tutorial()
	if boss_instance.has_signal("encounter_finished"):
		boss_instance.encounter_finished.connect(_on_slime_slayer_encounter_finished)
	if global.floor60_slayer_active:
		global.queue_tutorial_text("F60 REBIRTH SLAYER has begun. Survive the final trials.")
	else:
		global.queue_tutorial_text("Slime Slayer T%d has begun." % maxi(1, global.slime_slayer_active_tier))

func _cleanup_slime_slayer_boss_reference() -> void:
	if _slime_slayer_boss != null and (not is_instance_valid(_slime_slayer_boss) or not _slime_slayer_boss.is_inside_tree()):
		_slime_slayer_boss = null

func _queue_boss_phases_tutorial() -> void:
	if global.tutorial_boss_phases_shown:
		return
	global.tutorial_boss_phases_shown = true
	global.tutorial_boss_phases_pending = true
	global.save_to_disk()

func _cleanup_dungeon_ember_warden_reference() -> void:
	if _dungeon_ember_warden != null and (not is_instance_valid(_dungeon_ember_warden) or not _dungeon_ember_warden.is_inside_tree()):
		_dungeon_ember_warden = null

func _is_slime_slayer_encounter_active() -> bool:
	if not _is_dungeon_etage_scene():
		return false
	return global.slime_slayer_pending_spawn or global.slime_slayer_in_progress or (global.slime_slayer_active_tier > 0)

func _on_slime_slayer_encounter_finished(victory: bool, tier_value: int) -> void:
	var was_rebirth_slayer := global.floor60_slayer_active
	if victory:
		global.complete_slime_slayer_run(tier_value)
		if was_rebirth_slayer:
			if _player != null and _player.has_method("grant_floor60_rebirth_slayer_reward"):
				_player.call("grant_floor60_rebirth_slayer_reward")
			global.queue_tutorial_text("F60 cleared. Rebirth is now available in System.")
		else:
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

func _spawn_mushrooms() -> void:
	if _spawn_root == null or _ground_tilemap == null:
		return
	var field := MUSHROOM_FIELD_SCRIPT.new()
	field.configure(_ground_tilemap, _cliff_tilemap, _player)
	_spawn_root.add_child(field)

func _setup_spawner_timers() -> void:
	_slime_timer = Timer.new()
	_slime_timer.one_shot = false
	_slime_timer.wait_time = slime_spawn_interval
	add_child(_slime_timer)
	_slime_timer.timeout.connect(_on_slime_spawn_timer_timeout)
	_update_path1_night_spawn_state()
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

func _spawn_initial_wildlife() -> void:
	if _is_dungeon_scene():
		return
	if _spawn_root == null or not is_instance_valid(_spawn_root):
		_ensure_spawn_root()
	if _spawn_root == null or not is_instance_valid(_spawn_root):
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
		if _player == null:
			return
	_cleanup_wildlife_array()
	if not _spawned_wildlife.is_empty():
		return
	_spawn_wildlife_kind(&"fox", 2)
	_spawn_wildlife_kind(&"deer", 4)
	_spawn_wildlife_kind(&"turkey", 1)

func _spawn_wildlife_kind(kind_value: StringName, count: int) -> void:
	if WILDLIFE_SCENE == null or _spawn_root == null:
		return
	for _i in range(maxi(0, count)):
		var spawn_position := _pick_wildlife_spawn_position_for_kind(kind_value)
		if spawn_position == Vector2.ZERO:
			spawn_position = _pick_spawn_position()
		if spawn_position == Vector2.ZERO:
			continue
		var animal_instance := WILDLIFE_SCENE.instantiate()
		var animal_node := animal_instance as Node2D
		if animal_node == null:
			continue
		animal_node.global_position = spawn_position
		_spawn_root.add_child(animal_node)
		if animal_node.has_method("configure_animal"):
			animal_node.call("configure_animal", kind_value, _player)
		_spawned_wildlife.append(animal_node)

func _pick_wildlife_spawn_position_for_kind(kind_value: StringName) -> Vector2:
	var min_radius := 170.0
	var max_radius := 520.0
	var attempts := 28
	if kind_value == &"fox":
		min_radius = 120.0
		max_radius = 320.0
		attempts = 52
	elif kind_value == &"deer":
		min_radius = 220.0
		max_radius = 430.0
		attempts = 40
	elif kind_value == &"turkey":
		min_radius = 200.0
		max_radius = 350.0
		attempts = 34
	return _pick_spawn_position_in_range(min_radius, max_radius, attempts)

func _count_wildlife_kind(kind_value: StringName) -> int:
	_cleanup_wildlife_array()
	var count := 0
	for wildlife in _spawned_wildlife:
		if wildlife == null or not is_instance_valid(wildlife):
			continue
		if StringName(wildlife.get("animal_kind")) != kind_value:
			continue
		if wildlife.has_method("is_tamed") and bool(wildlife.call("is_tamed")):
			continue
		count += 1
	return count

func _update_wildlife_respawns(delta: float) -> void:
	_deer_respawn_cooldown = maxf(0.0, _deer_respawn_cooldown - delta)
	if _deer_respawn_cooldown > 0.0:
		return
	_deer_respawn_cooldown = DEER_RESPAWN_INTERVAL
	if _is_dungeon_scene():
		return
	if _spawn_root == null or not is_instance_valid(_spawn_root):
		_ensure_spawn_root()
	if _spawn_root == null or not is_instance_valid(_spawn_root):
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
	if _player == null or not is_instance_valid(_player):
		return
	if _count_wildlife_kind(&"deer") >= TARGET_DEER_COUNT:
		return
	_spawn_wildlife_kind(&"deer", 1)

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
	_floor_enemy_spawn_quota = 0
	if _dungeon_floor_index() == global.DUNGEON_REBIRTH_FLOOR and global.dungeon_rebirth_ready:
		# The Rebirth Slayer is the complete F60 encounter; do not replace him with Taro Prime afterwards.
		return
	if _is_dungeon_milestone_boss_floor(_dungeon_floor_index()):
		_spawn_dungeon_ember_warden()
		_spawn_dungeon_unholy_relics()
		return
	if _is_dungeon_taro_floor(_dungeon_floor_index()):
		_spawn_dungeon_floor_taros()
		_spawn_dungeon_unholy_relics()
		return
	_floor_enemy_spawn_quota = _get_dungeon_floor_slime_cap()
	_spawn_dungeon_unholy_relics()
	_spawn_pending_dungeon_floor_enemies()

func _get_dungeon_unholy_relic_count_for_floor(floor_value: int, double_roll: float = -1.0) -> int:
	if floor_value < UNHOLY_RELIC_FIRST_FLOOR:
		return 0
	if floor_value < UNHOLY_RELIC_DOUBLE_FIRST_FLOOR:
		return 1
	var roll := double_roll if double_roll >= 0.0 else _spawn_rng.randf()
	return 2 if roll < UNHOLY_RELIC_DOUBLE_CHANCE else 1

func _spawn_dungeon_unholy_relics() -> void:
	# Count them like other floor enemies, including on Taro and milestone boss floors.
	var count := _get_dungeon_unholy_relic_count_for_floor(_dungeon_floor_index())
	for index in range(count):
		var relic := UNHOLY_RELIC_SCENE.instantiate() as Node2D
		if relic == null:
			return
		var spawn_position := _pick_spawn_position_in_range(
			dungeon_floor_initial_spawn_min_radius,
			dungeon_floor_initial_spawn_max_radius,
			36
		)
		if spawn_position == Vector2.ZERO:
			spawn_position = _pick_spawn_position()
		if spawn_position == Vector2.ZERO:
			spawn_position = _player.global_position + Vector2.RIGHT.rotated(TAU * float(index) / float(count)) * 150.0
		relic.global_position = spawn_position
		_spawn_root.add_child(relic)
		_register_spawned_slime(relic, true)

func _spawn_pending_dungeon_floor_enemies() -> void:
	if not _is_dungeon_etage_scene() or _is_slime_slayer_encounter_active() or _floor_clear_reward_granted:
		return
	if _floor_enemy_spawn_quota <= 0 or _spawn_root == null or not is_instance_valid(_spawn_root):
		return
	var remaining_to_spawn := _floor_enemy_spawn_quota - _floor_slimes_spawned_total
	var open_slots := _get_dungeon_active_enemy_cap() - _spawned_slimes.size()
	var spawn_count := mini(remaining_to_spawn, maxi(0, open_slots))
	for _i in range(spawn_count):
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
		var enemy_node := enemy_instance as Node2D
		if enemy_node == null:
			break
		enemy_node.global_position = spawn_position
		_spawn_root.add_child(enemy_node)
		_register_spawned_slime(enemy_node, true)

func _get_dungeon_active_enemy_cap() -> int:
	if _player != null and is_instance_valid(_player) and _player.has_method("get_dungeon_enemy_capacity"):
		return maxi(3, int(_player.call("get_dungeon_enemy_capacity")))
	return 3

func _spawn_dungeon_floor_taros() -> void:
	var floor_value := _dungeon_floor_index()
	if not _is_dungeon_taro_floor(floor_value):
		return
	var taro_level := _get_dungeon_taro_level(floor_value)
	var taro_count := _get_dungeon_taro_count(floor_value)
	var encounter_index := _get_dungeon_taro_encounter_index(floor_value)
	for index in range(taro_count):
		var taro_instance := TARO_SCENE.instantiate()
		var taro_node := taro_instance as Node2D
		if taro_node == null:
			continue
		if taro_instance.has_method("set_taro_level"):
			taro_instance.call("set_taro_level", taro_level, false)
		if taro_instance.has_method("configure_dungeon_challenge"):
			taro_instance.call("configure_dungeon_challenge", floor_value, encounter_index)
		var spawn_position := _pick_spawn_position_in_range(
			dungeon_floor_initial_spawn_min_radius,
			dungeon_floor_initial_spawn_max_radius,
			36
		)
		if spawn_position == Vector2.ZERO:
			spawn_position = _player.global_position + Vector2.RIGHT.rotated(TAU * float(index) / float(maxi(1, taro_count))) * 150.0
		taro_node.global_position = spawn_position
		_spawn_root.add_child(taro_node)
		_spawned_taros.append(taro_node)
		_register_spawned_slime(taro_node, true)
	var ally_text := "."
	if taro_count == 2:
		ally_text = " with 1 ally."
	elif taro_count > 2:
		ally_text = " with %d allies." % (taro_count - 1)
	global.queue_tutorial_text("SOLO TARO TRIAL — Taro L%d guards F%d%s" % [
		taro_level,
		floor_value,
		ally_text,
	])

func _is_dungeon_taro_floor(floor_value: int) -> bool:
	return floor_value >= 5 and floor_value % 5 == 0 and not _is_dungeon_milestone_boss_floor(floor_value)

func _get_dungeon_taro_encounter_index(floor_value: int) -> int:
	if not _is_dungeon_taro_floor(floor_value):
		return 0
	return maxi(1, int(floor(float(floor_value - 5) / 10.0)) + 1)

func _get_dungeon_taro_level(floor_value: int) -> int:
	return clampi(_get_dungeon_taro_encounter_index(floor_value), 1, 5)

func _get_dungeon_taro_count(floor_value: int) -> int:
	var encounter_index := _get_dungeon_taro_encounter_index(floor_value)
	if encounter_index <= 0:
		return 0
	return maxi(1, encounter_index - 4)

func _spawn_dungeon_ember_warden() -> void:
	if _spawn_root == null or not is_instance_valid(_spawn_root):
		return
	if _dungeon_ember_warden != null and is_instance_valid(_dungeon_ember_warden):
		return
	var boss_instance := DUNGEON_EMBER_WARDEN_SCENE.instantiate()
	var boss_node := boss_instance as Node2D
	if boss_node == null:
		return
	var floor_value := _dungeon_floor_index()
	if boss_instance.has_method("configure_floor"):
		boss_instance.call("configure_floor", floor_value)
	_dungeon_ember_warden = boss_node
	var dungeon_rect := _get_dungeon_spawn_rect()
	if dungeon_rect.size.x > 0.0 and dungeon_rect.size.y > 0.0:
		_dungeon_ember_warden.global_position = dungeon_rect.get_center()
	elif _player != null and is_instance_valid(_player):
		_dungeon_ember_warden.global_position = _player.global_position + Vector2(140.0, 0.0)
	else:
		_dungeon_ember_warden.global_position = Vector2(106.0, -30.0)
	_spawn_root.add_child(_dungeon_ember_warden)
	_register_spawned_slime(_dungeon_ember_warden, true)
	_queue_boss_phases_tutorial()
	global.queue_tutorial_text("Taro Prime guards F%d. Read his attack patterns." % floor_value)

func _on_slime_spawn_timer_timeout() -> void:
	if _is_slime_slayer_encounter_active():
		return
	if _is_dungeon_etage_scene():
		return
	if not _can_spawn_l4():
		return
	_cleanup_spawn_arrays()
	_update_path1_night_spawn_state()
	for _i in range(_get_path1_spawn_burst_count()):
		if _spawned_slimes.size() >= _get_current_slime_cap():
			return
		var spawn_position := _pick_spawn_position()
		if spawn_position == Vector2.ZERO:
			continue
		var enemy_scene := _pick_random_path_enemy_scene()
		if _is_dungeon_etage_scene():
			enemy_scene = _pick_random_dungeon_floor_enemy_scene()
		var enemy_instance := enemy_scene.instantiate()
		var enemy_node := enemy_instance as Node2D
		if enemy_node == null:
			continue
		enemy_node.global_position = spawn_position
		_spawn_root.add_child(enemy_node)
		_register_spawned_slime(enemy_node, false)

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
		slime_node.set_meta("dungeon_floor_counted_enemy", true)
	if _is_dungeon_etage_scene() and _dungeon_floor_index() == 4 and bool(slime_node.get_meta("electro_slime", false)) and not global.tutorial_electro_slime_shown:
		global.tutorial_electro_slime_shown = true
		global.tutorial_electro_slime_pending = true
		global.save_to_disk()

func _on_spawned_slime_died(victim: Node2D, killer: Node) -> void:
	if victim == null or not is_instance_valid(victim):
		return
	_grant_prime_taro_reward(victim, killer)
	if _is_dungeon_etage_scene() and bool(victim.get_meta("dungeon_floor_counted_enemy", false)) and not bool(victim.get_meta("dungeon_floor_kill_registered", false)):
		victim.set_meta("dungeon_floor_kill_registered", true)
		_floor_slimes_killed += 1
		_check_floor_clear_reward()
	_grant_dungeon_slime_loot(victim, killer)
	if not _should_split_slime(victim):
		return
	call_deferred("_spawn_split_slimes", victim.global_position)

func _grant_prime_taro_reward(victim: Node2D, killer: Node) -> void:
	if victim != _dungeon_ember_warden:
		return
	var reward_target := _player
	if (reward_target == null or not is_instance_valid(reward_target)) and killer != null and is_instance_valid(killer):
		reward_target = killer
	if reward_target == null or not is_instance_valid(reward_target) or not reward_target.has_method("grant_prime_taro_phoenix_whip"):
		return
	var phoenix_whip_granted := bool(reward_target.call("grant_prime_taro_phoenix_whip"))
	if phoenix_whip_granted:
		global.queue_tutorial_text("Taro Prime besiegt — Phönixpeitsche erhalten! Jeder Angriff feuert 5 Schuppen mit einer einmaligen 45°-Zielkorrektur.")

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
	if bool(slime_node.get_meta("rich_slime", false)):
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
	var available_slots := maxi(0, _get_dungeon_active_enemy_cap() - _spawned_slimes.size())
	for i in range(mini(mini(SPLIT_SLIME_COUNT, offsets.size()), available_slots)):
		var split_instance := split_scene.instantiate()
		var split_node := split_instance as Node2D
		if split_node == null:
			continue
		split_node.global_position = origin + offsets[i]
		split_node.set_meta("split_spawn_child", true)
		_spawn_root.add_child(split_node)
		_register_spawned_slime(split_node, false)

func _get_split_slime_scene() -> PackedScene:
	if not SLIME_SCENES.is_empty() and SLIME_SCENES[0] != null:
		return SLIME_SCENES[0]
	return DEFAULT_SLIME_SCENE

func _pick_random_path_enemy_scene() -> PackedScene:
	if _spawn_rng.randf() <= rich_slime_spawn_chance:
		return RICH_SLIME_SCENE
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
	return _pick_dungeon_floor_enemy_scene_for_floor(_dungeon_floor_index())


func _pick_dungeon_floor_enemy_scene_for_floor(floor_value: int) -> PackedScene:
	# Floors 1–3 deliberately remain normal slimes only. This gives the player
	# time to learn movement and attacks before the first directional mechanic.
	if floor_value <= 3:
		return DEFAULT_SLIME_SCENE
	# F4 always begins with exactly one Electro Slime; the rest of the wave is
	# normal so the green-shell lesson is readable rather than overwhelming.
	if floor_value == 4:
		return ELECTRO_SLIME_SCENE if _floor_slimes_spawned_total == 0 else DEFAULT_SLIME_SCENE
	# From F5 onward Electro Slimes enter normal waves gradually.
	var electro_chance := clampf(0.20 + (float(maxi(0, floor_value - 5)) * 0.05), 0.20, 0.55)
	if _spawn_rng.randf() <= electro_chance:
		return ELECTRO_SLIME_SCENE
	if floor_value >= 8 and _spawn_rng.randf() <= rich_slime_spawn_chance:
		return RICH_SLIME_SCENE
	return DEFAULT_SLIME_SCENE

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

func _get_current_slime_cap() -> int:
	if _is_dungeon_etage_scene():
		return _get_dungeon_floor_slime_cap()
	if _is_extreme_night_in_path1():
		return maxi(max_slimes, night_extreme_max_slimes)
	return max_slimes

func _get_path1_spawn_burst_count() -> int:
	if _is_extreme_night_in_path1():
		return maxi(1, night_extreme_spawn_burst)
	return 1

func _get_path1_night_factor() -> float:
	if _is_dungeon_scene():
		return 0.0
	return clampf(global.get_active_night_factor(), 0.0, 1.0)

func _is_extreme_night_in_path1() -> bool:
	return _get_path1_night_factor() >= night_extreme_spawn_threshold

func _update_path1_night_spawn_state() -> void:
	if _slime_timer == null or not is_instance_valid(_slime_timer):
		return
	var target_wait_time := slime_spawn_interval
	if _is_extreme_night_in_path1():
		target_wait_time = maxf(0.35, slime_spawn_interval * night_extreme_spawn_interval_multiplier)
	if not is_equal_approx(_slime_timer.wait_time, target_wait_time):
		_slime_timer.wait_time = target_wait_time

func _cleanup_spawn_arrays() -> void:
	var previous_slime_count := _spawned_slimes.size()
	var alive_slimes: Array[Node2D] = []
	for e in _spawned_slimes:
		if e != null and is_instance_valid(e) and e.is_inside_tree():
			alive_slimes.append(e)
	_spawned_slimes = alive_slimes
	if _is_dungeon_etage_scene():
		if previous_slime_count > _spawned_slimes.size():
			_spawn_pending_dungeon_floor_enemies()

	var alive_taros: Array[Node2D] = []
	for e in _spawned_taros:
		if e != null and is_instance_valid(e) and e.is_inside_tree():
			alive_taros.append(e)
	_spawned_taros = alive_taros

	_cleanup_wildlife_array()

func _cleanup_wildlife_array() -> void:
	var alive_wildlife: Array[Node2D] = []
	for e in _spawned_wildlife:
		if e != null and is_instance_valid(e) and e.is_inside_tree():
			alive_wildlife.append(e)
	_spawned_wildlife = alive_wildlife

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
			if node == null or not is_instance_valid(node):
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
	# Do not mutate floor progress or equipment state while another scene fade is
	# still running.  This prevents a portal touch from being consumed silently.
	if global.is_transition_in_progress():
		global.transition_scene = false
		return false
	global.transition_scene = true
	var current_path := _current_scene_path().to_lower()
	if current_path.ends_with("dungeon_1.tscn"):
		if global.is_dungeon1_floor_progress_locked(global.dungeon1_etage_floor):
			global.transition_scene = false
			global.queue_tutorial_text("Defeat the Slime Slayer on this floor first.")
			return false
		global.dungeon1_etage_floor = maxi(1, global.dungeon1_etage_floor)
		global.record_dungeon1_floor_reached(global.dungeon1_etage_floor)
		_prepare_player_for_scene_transition()
		return _enter_first_dungeon_floor()
	if current_path.find("dungeon_1_etage_x.tscn") != -1:
		_cleanup_spawn_arrays()
		var required_kills := _get_required_floor_kills()
		if _floor_slimes_killed < required_kills:
			global.transition_scene = false
			if not from_auto_clear:
				var remaining := required_kills - _floor_slimes_killed
				global.queue_tutorial_text("Defeat %d more enemies to unlock the next floor." % remaining)
			return false
		if global.is_dungeon1_floor_progress_locked(global.dungeon1_etage_floor + 1):
			global.transition_scene = false
			global.queue_tutorial_text("Defeat the Slime Slayer on this floor first.")
			return false
		global.dungeon1_etage_floor += 1
		global.record_dungeon1_floor_reached(global.dungeon1_etage_floor)
		_prepare_player_for_scene_transition()
		_change_scene_safe(SCENE_DUNGEON_1_ETAGE_2, true)
		return true
	_prepare_player_for_scene_transition()
	_change_scene_safe(SCENE_DUNGEON_1_ETAGE_2, true)
	return true

func _prepare_player_for_scene_transition() -> void:
	if _player != null and is_instance_valid(_player) and _player.has_method("prepare_for_scene_transition"):
		_player.call("prepare_for_scene_transition")

func _enter_first_dungeon_floor() -> bool:
	# This portal is entered from an Area2D callback. On iOS, waiting for the
	# loading overlay there can leave the player in the entrance while the run
	# state has already been saved. Queue a direct scene swap for the next frame
	# instead; the floor's _ready then starts the accessory run only after it is
	# actually present.
	if not ResourceLoader.exists(SCENE_DUNGEON_1_ETAGE_2):
		global.transition_scene = false
		global.queue_tutorial_text("Scene fehlt: %s" % SCENE_DUNGEON_1_ETAGE_2)
		return false
	get_tree().call_deferred("change_scene_to_file", SCENE_DUNGEON_1_ETAGE_2)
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
	if _player != null and is_instance_valid(_player) and pos.distance_to(_player.global_position) < 120.0:
		return false
	for wildlife in _spawned_wildlife:
		if wildlife == null or not is_instance_valid(wildlife):
			continue
		if pos.distance_to(wildlife.global_position) < 96.0:
			return false
	var query := PhysicsPointQueryParameters2D.new()
	query.position = pos
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.collision_mask = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
	var result := get_world_2d().direct_space_state.intersect_point(query, 6)
	return result.is_empty()

func _setup_schild_hint() -> void:
	_schild_lookup_completed = true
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
		if _schild_lookup_completed:
			return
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
	return find_child("Schild", true, false) as Node2D

func _on_forrest_transition_point_body_entered(body: Node2D) -> void:
	if not _is_player_body(body):
		return
	global.in_rimuru_trial = false
	global.transition_scene = true
	global.transition_with_loading(SCENE_WORLD)
	global.finish_changescenes()

func _on_forrest_transition_point_body_exited(body: Node2D) -> void:
	if _is_player_body(body):
		global.transition_scene = false

func _on_farmlands_transition_point_body_entered(body: Node2D) -> void:
	if not _is_player_body(body):
		return
	global.in_rimuru_trial = false
	global.transition_scene = true
	global.queue_scene_spawn_marker(SCENE_FARMLANDS, "FromValleySpawn")
	global.transition_with_loading(SCENE_FARMLANDS)

func _on_farmlands_transition_point_body_exited(body: Node2D) -> void:
	if _is_player_body(body):
		global.transition_scene = false

func _apply_farmlands_return_marker() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
	if _player == null:
		return
	var marker_name := global.consume_scene_spawn_marker(_current_scene_path())
	if marker_name.is_empty():
		return
	var marker := find_child(marker_name, true, false) as Node2D
	if marker != null:
		_player.global_position = marker.global_position
		_player.set("velocity", Vector2.ZERO)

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
	if _current_scene_path().to_lower().ends_with("dungeon_1.tscn"):
		global.queue_scene_spawn_marker(SCENE_WORLD, "HouseReturnSpawn")
		global.transition_scene = true
		_change_scene_safe(SCENE_WORLD)
		return
	global.in_rimuru_trial = false
	if _is_slime_slayer_encounter_active():
		global.fail_slime_slayer_run()
	if _is_dungeon_scene():
		global.dungeon1_etage_floor = 1
	global.transition_scene = true
	_change_scene_safe(SCENE_WORLD)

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

func _setup_foliage_wind() -> void:
	if _is_dungeon_scene():
		return
	var foliage_layer := get_node_or_null("ground/cliff/ysort") as TileMapLayer
	if foliage_layer == null:
		return
	# This layer inherits a parent material in the scene file; opt out so its
	# foliage-only wind shader can render.
	foliage_layer.use_parent_material = false
	_foliage_wind_material = ShaderMaterial.new()
	_foliage_wind_material.shader = FOLIAGE_WIND_SHADER
	_foliage_wind_material.set_shader_parameter("wind_strength", _weather_wind)
	foliage_layer.material = _foliage_wind_material

func _is_dungeon_etage_scene() -> bool:
	return _current_scene_path().to_lower().find("dungeon_1_etage_x.tscn") != -1

func _is_dungeon_milestone_boss_floor(floor_value: int) -> bool:
	return floor_value > 0 and floor_value % 10 == 0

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
	return _get_dungeon_floor_enemy_quota_for_floor(_dungeon_floor_index())

func _get_dungeon_floor_enemy_quota_for_floor(floor_value: int) -> int:
	var cap := dungeon_floor_base_max_slimes + ((floor_value - 1) * dungeon_floor_slime_gain_per_floor)
	cap = clampi(cap, dungeon_floor_base_max_slimes, dungeon_floor_max_slimes_cap)
	if floor_value == UNHOLY_RELIC_FIRST_FLOOR:
		return 1 # F21 is the Ancient Relic's exclusive introduction encounter.
	if floor_value > UNHOLY_RELIC_FIRST_FLOOR:
		return mini(cap, mini(14, 4 + int(floor(float(floor_value - 22) / 2.0))))
	return cap

func _get_required_floor_kills() -> int:
	if _floor_slimes_spawned_total <= 0:
		return 0
	if _is_dungeon_taro_floor(_dungeon_floor_index()) or _is_dungeon_milestone_boss_floor(_dungeon_floor_index()):
		return _floor_slimes_spawned_total
	return _floor_enemy_spawn_quota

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
	enemy_node.set("level", int(level_value) + _get_dungeon_enemy_level_bonus(floor_idx))
	var stat_mult := _get_dungeon_enemy_stat_multiplier(floor_idx)
	var xp_mult := _get_dungeon_enemy_xp_multiplier(floor_idx)
	var base_hp: Variant = enemy_node.get("base_max_health")
	var base_atk: Variant = enemy_node.get("base_attack")
	var base_def: Variant = enemy_node.get("base_defense")
	var base_xp: Variant = enemy_node.get("xp_reward")
	enemy_node.set("base_max_health", _safe_combat_int(float(base_hp) * stat_mult, 1))
	enemy_node.set("base_attack", _safe_combat_int(float(base_atk) * stat_mult, 1))
	enemy_node.set("base_defense", _safe_combat_int(float(base_def) * stat_mult, 0))
	enemy_node.set("xp_reward", _safe_combat_int(float(base_xp) * xp_mult, 1))
	if enemy_node.has_method("_recalculate_stats"):
		enemy_node.call("_recalculate_stats", false)
	if enemy_node.has_method("set"):
		var max_hp: Variant = enemy_node.get("current_max_health")
		enemy_node.set("current_health", _safe_variant_combat_int(max_hp, 1))
	if enemy_node.has_method("_update_healthbar"):
		enemy_node.call("_update_healthbar", false)

func _get_dungeon_enemy_level_bonus(floor_idx: int) -> int:
	var bonus_floors := maxi(0, floor_idx - 4)
	if bonus_floors <= 0:
		return 0
	var interval := maxi(1, dungeon_floor_level_interval)
	var level_steps := bonus_floors / interval
	return dungeon_floor_level_bonus * level_steps

func _get_dungeon_enemy_stat_multiplier(floor_idx: int) -> float:
	var bonus_floors := maxi(0, floor_idx - 4)
	return 1.0 + (float(bonus_floors) * dungeon_floor_stat_bonus_per_floor)

func _get_dungeon_enemy_xp_multiplier(floor_idx: int) -> float:
	var bonus_floors := maxi(0, floor_idx - 4)
	return 1.0 + (float(bonus_floors) * dungeon_floor_xp_bonus_per_floor)

func _safe_combat_int(value: float, minimum: int = 1) -> int:
	if not is_finite(value):
		return PATH1_MAX_COMBAT_INT
	if value >= float(PATH1_MAX_COMBAT_INT):
		return PATH1_MAX_COMBAT_INT
	if value <= float(minimum):
		return minimum
	return int(round(value))

func _safe_variant_combat_int(value: Variant, minimum: int = 1) -> int:
	if value is int:
		return maxi(minimum, value as int)
	if value is float:
		return _safe_combat_int(value as float, minimum)
	if value is String:
		var text := String(value)
		if text.is_valid_float():
			return _safe_combat_int(text.to_float(), minimum)
		if text.is_valid_int():
			return maxi(minimum, text.to_int())
	return minimum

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
	_connect_area_signal_if_needed(
		"ground/cliff/ysort/farmlands_transition_point",
		"body_entered",
		Callable(self, "_on_farmlands_transition_point_body_entered")
	)
	_connect_area_signal_if_needed(
		"ground/cliff/ysort/farmlands_transition_point",
		"body_exited",
		Callable(self, "_on_farmlands_transition_point_body_exited")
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
		var area := get_node_or_null(area_path) as Area2D
		if area == null:
			continue
		area.monitoring = true
		area.monitorable = true
		area.collision_mask = desired_mask

func _connect_area_signal_if_needed(path: String, signal_name: String, callable: Callable) -> void:
	var area := get_node_or_null(path) as Area2D
	if area == null:
		return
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
		var regular_enemy := _get_nearest_regular_music_enemy()
		if regular_enemy == null:
			global.clear_encounter_music()
			return
		global.set_encounter_music_candidates(
			ENEMY_PROXIMITY_MUSIC_PATHS,
			_compute_music_proximity_mix(regular_enemy),
			ENEMY_PROXIMITY_MUSIC_VOLUME_DB,
			ENEMY_PROXIMITY_MUSIC_DUCK_DB
		)
		return
	var music_mix := _compute_music_proximity_mix(encounter_target)
	if encounter_target == _slime_slayer_boss:
		global.set_encounter_music_candidates(
			SLIME_SLAYER_BOSS_MUSIC_PATHS,
			music_mix,
			SLIME_SLAYER_BOSS_MUSIC_VOLUME_DB,
			ENCOUNTER_MUSIC_DUCK_DB
		)
		return
	if encounter_target == _dungeon_ember_warden:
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
	if _is_music_target_alive(_dungeon_ember_warden):
		return _dungeon_ember_warden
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

func _get_nearest_regular_music_enemy() -> Node2D:
	var nearest_enemy: Node2D = null
	var nearest_distance := INF
	for enemy in _spawned_slimes:
		if not _is_music_target_alive(enemy):
			continue
		var distance := _player.global_position.distance_to(enemy.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_enemy = enemy
	# Taro below the boss threshold belongs to the regular proximity layer.
	for enemy in _spawned_taros:
		if not _is_music_target_alive(enemy):
			continue
		var taro_level := int(enemy.get("taro_level"))
		if bool(enemy.get("is_slayer_summon")) and taro_level >= 3:
			continue
		var distance := _player.global_position.distance_to(enemy.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_enemy = enemy
	return nearest_enemy

func _is_music_target_alive(target) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var target_node := target as Node
	if target_node == null or not target_node.is_inside_tree():
		return false
	if target_node.has_method("is_alive"):
		return bool(target_node.call("is_alive"))
	var alive_value: Variant = target_node.get("alive")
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
	# Full presence at close range, then a steep exponential falloff: a foe is
	# audible right beside the player but its combat layer quickly vanishes into
	# the world ambience as the distance opens up.
	return pow(1.0 - t, 3.6)

func _change_scene_safe(target_scene: String, allow_reload_same_scene: bool = false) -> void:
	var scene_path := target_scene
	if scene_path.is_empty():
		return
	if not ResourceLoader.exists(scene_path):
		# Dungeon fallback if old path names drifted.
		if scene_path.find("dungeon_1_etage") != -1 and ResourceLoader.exists("res://scenes/dungeon_1_etage_x.tscn"):
			scene_path = "res://scenes/dungeon_1_etage_x.tscn"
		else:
			global.transition_scene = false
			global.queue_tutorial_text("Scene fehlt: %s" % scene_path)
			return
	var current_path := _current_scene_path()
	if not allow_reload_same_scene and not current_path.is_empty() and current_path == scene_path:
		global.transition_scene = false
		return
	if _is_dungeon_etage_scene() and scene_path.to_lower().find("dungeon_1_etage_x.tscn") == -1 and _player != null and _player.has_method("end_dungeon_accessory_run"):
		_player.call("end_dungeon_accessory_run")
	if not global.transition_with_loading(scene_path, "Loading", 0.78, 0.62):
		global.transition_scene = false

func _post_ready_transition_fix() -> void:
	_sync_transition_collision_masks()
	_ensure_transition_signal_connections()

func _setup_atmosphere_overlay() -> void:
	_atmo_layer = CanvasLayer.new()
	_atmo_layer.name = "PathLightingLayer"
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

	_atmo_day_shader = load(FORREST_ATMO_SHADER_PATH) as Shader
	_atmo_night_shader = load(FORREST_NIGHT_ATMO_SHADER_PATH) as Shader
	if _atmo_day_shader == null:
		return
	_atmo_material = ShaderMaterial.new()
	_atmo_material.shader = _atmo_day_shader
	_atmo_material.set_shader_parameter("evening_tint", Vector3(0.76, 0.84, 0.98))
	_atmo_material.set_shader_parameter("evening_strength", 0.36)
	_atmo_material.set_shader_parameter("contrast", 1.06)
	_atmo_material.set_shader_parameter("global_darkness", 0.42)
	_atmo_material.set_shader_parameter("forest_tint", Vector3(0.92, 1.02, 0.88))
	_atmo_material.set_shader_parameter("forest_strength", 0.10)
	_atmo_material.set_shader_parameter("saturation", 1.08)
	_atmo_material.set_shader_parameter("exposure", 1.06)
	_atmo_material.set_shader_parameter("cloud_strength", 0.0)
	_atmo_material.set_shader_parameter("sunlight_tint", Vector3(1.0, 0.88, 0.58))
	_atmo_material.set_shader_parameter("sunlight_strength", 0.06)
	_atmo_material.set_shader_parameter("canopy_shadow_strength", 0.04)
	_atmo_material.set_shader_parameter("mist_tint", Vector3(0.64, 0.72, 0.68))
	_atmo_material.set_shader_parameter("shadow_strength", 0.0)
	_atmo_material.set_shader_parameter("shadow_scale", 1.0)
	_atmo_material.set_shader_parameter("shadow_speed", 0.0)
	_atmo_material.set_shader_parameter("heat_strength", _weather_heat * 0.020)
	_atmo_material.set_shader_parameter("wind_dir", Vector2(0.72, 0.48))
	_atmo_material.set_shader_parameter("vignette_strength", 0.0)
	_atmo_material.set_shader_parameter("rain_strength", 0.0)
	_atmo_material.set_shader_parameter("rain_speed", 0.0)
	_atmo_material.set_shader_parameter("mist_strength", 0.0)
	_atmo_material.set_shader_parameter("terrain_edge_shadow_strength", 0.28)
	_atmo_material.set_shader_parameter("flow_offset", _fog_flow_offset)
	_atmo_material.set_shader_parameter("world_offset", Vector2.ZERO)
	_atmo_rect.material = _atmo_material
	_apply_terrain_visibility_shader_params(Vector2.ZERO)
	_apply_day_night_atmosphere()


func _setup_dungeon_world_shader() -> void:
	# The entrance and every dungeon floor share the World day-cycle grade.
	# It is separate from the forest atmosphere so it does not affect overworld
	# scenes or the mobile HUD.
	_world_shader_layer = CanvasLayer.new()
	_world_shader_layer.name = "DungeonWorldShaderLayer"
	_world_shader_layer.layer = 2
	add_child(_world_shader_layer)
	_world_shader_rect = ColorRect.new()
	_world_shader_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_world_shader_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_shader_rect.color = Color.WHITE
	_world_shader_layer.add_child(_world_shader_rect)
	_world_shader_material = ShaderMaterial.new()
	_world_shader_material.shader = WORLD_DAY_CYCLE_SHADER
	_world_shader_rect.material = _world_shader_material
	_update_dungeon_world_shader()


func _update_dungeon_world_shader() -> void:
	if _world_shader_rect == null or _world_shader_material == null:
		return
	var active := _is_dungeon_scene()
	_world_shader_rect.visible = active
	if not active:
		return
	var cycle_state := global.get_current_world_day_cycle_state()
	var night := float(cycle_state.get("night", 0.0))
	var twilight := maxf(float(cycle_state.get("dawn", 0.0)), float(cycle_state.get("dusk", 0.0)))
	_world_shader_material.set_shader_parameter("brightness_lift", 0.012)
	_world_shader_material.set_shader_parameter("darkness_strength", 0.12 + night * 0.20 + twilight * 0.08)
	_world_shader_material.set_shader_parameter("tint_color", Vector3(0.62, 0.74, 0.90))
	_world_shader_material.set_shader_parameter("tint_strength", 0.10 + night * 0.18)
	_world_shader_material.set_shader_parameter("sun_strength", 0.0)
	_world_shader_material.set_shader_parameter("reflection_strength", 0.0)
	_world_shader_material.set_shader_parameter("player_light_color", Vector3(0.82, 0.90, 1.0))
	_world_shader_material.set_shader_parameter("player_light_radius", 0.17)
	_world_shader_material.set_shader_parameter("player_light_softness", 0.16)
	_world_shader_material.set_shader_parameter("player_light_strength", 0.28 + night * 0.22)
	_world_shader_material.set_shader_parameter("player_light_flicker_strength", 0.08)
	_world_shader_material.set_shader_parameter("player_light_flicker_speed", 4.0)
	_world_shader_material.set_shader_parameter("vignette_strength", 0.13 + night * 0.12)
	var vp := get_viewport()
	if vp != null and _player != null and is_instance_valid(_player):
		var vp_size := vp.get_visible_rect().size
		if vp_size.x > 1.0 and vp_size.y > 1.0:
			_world_shader_material.set_shader_parameter("player_screen_uv", _world_to_screen_uv(_player.global_position, vp_size))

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
	_apply_valley_style_parameters()

func _on_viewport_resized() -> void:
	if _atmo_rect == null or not is_instance_valid(_atmo_rect):
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	_atmo_rect.offset_left = 0.0
	_atmo_rect.offset_top = 0.0
	_atmo_rect.offset_right = 0.0
	_atmo_rect.offset_bottom = 0.0
	if _autumn_style_rect != null and is_instance_valid(_autumn_style_rect):
		_autumn_style_rect.offset_left = 0.0
		_autumn_style_rect.offset_top = 0.0
		_autumn_style_rect.offset_right = 0.0
		_autumn_style_rect.offset_bottom = 0.0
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
	_apply_terrain_visibility_shader_params(vp_size)
	if _atmo_using_night_shader:
		_update_night_visibility_overlay(vp_size)

func _apply_day_night_atmosphere() -> void:
	if _atmo_material == null:
		return
	var cycle_state := global.get_current_world_day_cycle_state()
	var daylight := float(cycle_state.get("daylight", 1.0))
	var night := float(cycle_state.get("night", 0.0))
	var dawn := float(cycle_state.get("dawn", 0.0))
	var dusk := float(cycle_state.get("dusk", 0.0))
	var twilight := maxf(dawn, dusk)
	_sync_atmo_shader_variant(night, twilight)
	var day_tint := Vector3(0.98, 1.02, 0.94)
	var dawn_tint := Vector3(1.08, 0.98, 0.76)
	var dusk_tint := Vector3(1.10, 0.84, 0.64)
	var night_tint := Vector3(0.40, 0.55, 0.78)
	var tint := day_tint.lerp(dawn_tint, dawn)
	tint = tint.lerp(dusk_tint, dusk)
	tint = tint.lerp(night_tint, night)
	_atmo_material.set_shader_parameter("evening_tint", tint)
	_atmo_material.set_shader_parameter("evening_strength", 0.06 + twilight * 0.18 + night * 0.42)
	_atmo_material.set_shader_parameter("forest_tint", Vector3(0.92, 1.02, 0.88).lerp(Vector3(0.62, 0.77, 0.78), night))
	_atmo_material.set_shader_parameter("forest_strength", lerpf(0.10, 0.18, night))
	_atmo_material.set_shader_parameter("saturation", lerpf(1.08, 0.88, night) - _weather_rain * 0.07)
	_atmo_material.set_shader_parameter("exposure", lerpf(1.08, 0.80, night) + dawn * 0.04 - _weather_cloud * 0.08)
	_atmo_material.set_shader_parameter("cloud_strength", _weather_cloud)
	_atmo_material.set_shader_parameter("contrast", lerpf(1.04, 1.11, night))
	_atmo_material.set_shader_parameter("global_darkness", clampf(lerpf(0.05, 0.68, night) + _weather_cloud * 0.08, 0.0, 0.82))
	_atmo_material.set_shader_parameter("terrain_edge_shadow_strength", clampf(lerpf(0.24, 0.34, night) + _weather_cloud * 0.05, 0.0, 0.42))
	_atmo_material.set_shader_parameter("sunlight_tint", Vector3(1.0, 0.90, 0.62).lerp(Vector3(1.0, 0.68, 0.38), dusk))
	_atmo_material.set_shader_parameter("sunlight_strength", (daylight * 0.065 + dawn * 0.06 + dusk * 0.045) * (1.0 - _weather_cloud * 0.82))
	_atmo_material.set_shader_parameter("canopy_shadow_strength", 0.035 * (1.0 - _weather_cloud * 0.45))
	_atmo_material.set_shader_parameter("mist_tint", Vector3(0.66, 0.74, 0.70).lerp(Vector3(0.30, 0.42, 0.52), night))
	_atmo_material.set_shader_parameter("shadow_strength", 0.0)
	_atmo_material.set_shader_parameter("heat_strength", 0.0)
	_atmo_material.set_shader_parameter("vignette_strength", lerpf(0.08, 0.26, night))
	_atmo_material.set_shader_parameter("mist_strength", 0.05 + dawn * 0.08 + _weather_mist * 0.24 + _weather_rain * 0.07)
	_atmo_material.set_shader_parameter("rain_strength", _weather_rain)
	_atmo_material.set_shader_parameter("rain_speed", lerpf(1.0, 2.6, _weather_rain))
	_atmo_material.set_shader_parameter("lightning_flash", 0.0)
	_apply_valley_style_parameters(cycle_state)
	if _atmo_using_night_shader:
		_atmo_material.set_shader_parameter("player_light_radius", lerpf(0.10, 0.145, night))
		_atmo_material.set_shader_parameter("player_light_softness", lerpf(0.075, 0.12, night))
		_atmo_material.set_shader_parameter("player_light_strength", 1.0)
		_atmo_material.set_shader_parameter("player_light_tint", Vector3(1.0, 0.72, 0.38))
		_atmo_material.set_shader_parameter("player_core_tint", Vector3(1.0, 0.87, 0.62))
		_atmo_material.set_shader_parameter("player_flicker_strength", 0.11)
		_atmo_material.set_shader_parameter("player_flicker_speed", 5.4)
		_atmo_material.set_shader_parameter("reveal_softness", 0.034)
		_atmo_material.set_shader_parameter("reveal_boost", 0.16)

func _update_valley_weather(delta: float, immediate: bool = false) -> void:
	var weather := global.get_current_world_weather_state()
	var target_cloud := float(weather.get("cloud", 0.0))
	var target_mist := float(weather.get("mist", 0.0))
	var target_rain := float(weather.get("rain", 0.0))
	var target_wind := float(weather.get("wind", 0.18))
	var target_heat := float(weather.get("heat", 0.0))
	var target_storm := float(weather.get("storm", 0.0))
	if _is_dungeon_scene():
		target_cloud = 0.0
		target_mist = 0.0
		target_rain = 0.0
		target_wind = 0.0
		target_heat = 0.0
		target_storm = 0.0
	if immediate:
		_weather_cloud = target_cloud
		_weather_mist = target_mist
		_weather_rain = target_rain
		_weather_wind = target_wind
		_weather_heat = target_heat
		_weather_storm = target_storm
	else:
		var blend_speed := delta * 0.24
		_weather_cloud = move_toward(_weather_cloud, target_cloud, blend_speed)
		_weather_mist = move_toward(_weather_mist, target_mist, blend_speed)
		_weather_rain = move_toward(_weather_rain, target_rain, blend_speed)
		_weather_wind = move_toward(_weather_wind, target_wind, blend_speed)
		_weather_heat = move_toward(_weather_heat, target_heat, blend_speed)
		_weather_storm = move_toward(_weather_storm, target_storm, blend_speed)
	if _foliage_wind_material != null:
		_foliage_wind_material.set_shader_parameter("wind_strength", _weather_wind)
	var rain_visible := _weather_rain > 0.015 and not _is_dungeon_scene()
	var rain_alpha := smoothstep(0.0, 0.34, _weather_rain)
	if _rain_particles_far != null:
		_rain_particles_far.emitting = rain_visible
		_rain_particles_far.modulate = Color(1.0, 1.0, 1.0, rain_alpha)
	if _rain_particles_near != null:
		_rain_particles_near.emitting = rain_visible
		_rain_particles_near.modulate = Color(1.0, 1.0, 1.0, rain_alpha)
	var leaf_fall_strength := smoothstep(0.18, 0.95, _weather_wind)
	_update_windblown_leaves(leaf_fall_strength)
	var leaf_alpha := clampf(leaf_fall_strength * (1.0 - _weather_rain * 0.15), 0.0, 1.0)
	if _autumn_particles_far != null:
		_autumn_particles_far.modulate = Color(1.0, 1.0, 1.0, leaf_alpha)
	if _autumn_particles_near != null:
		_autumn_particles_near.modulate = Color(1.0, 1.0, 1.0, leaf_alpha)

func _update_windblown_leaves(fall_strength: float) -> void:
	var wind_active := fall_strength > 0.015 and not _is_dungeon_scene()
	_apply_wind_to_leaf_particles(_autumn_particles_far, wind_active, fall_strength, 96, 22.0, 38.0)
	_apply_wind_to_leaf_particles(_autumn_particles_near, wind_active, fall_strength, 54, 36.0, 62.0)

func _apply_wind_to_leaf_particles(
	particles: GPUParticles2D,
	wind_active: bool,
	fall_strength: float,
	peak_amount: int,
	base_speed_min: float,
	base_speed_max: float
) -> void:
	if particles == null or not is_instance_valid(particles):
		return
	particles.emitting = wind_active
	particles.amount = maxi(1, roundi(lerpf(4.0, float(peak_amount), fall_strength)))
	particles.lifetime = lerpf(12.0, 5.0, fall_strength)
	if not (particles.process_material is ParticleProcessMaterial):
		return
	var material := particles.process_material as ParticleProcessMaterial
	material.direction = Vector3(-lerpf(0.04, 0.86, _weather_wind), 1.0, 0.0)
	material.spread = lerpf(12.0, 74.0, fall_strength)
	material.gravity = Vector3(-lerpf(4.0, 132.0, _weather_wind), lerpf(58.0, 166.0, fall_strength), 0.0)
	material.initial_velocity_min = lerpf(base_speed_min, base_speed_min * 2.4, fall_strength)
	material.initial_velocity_max = lerpf(base_speed_max, base_speed_max * 2.8, fall_strength)
	material.angular_velocity_min = lerpf(-0.8, -5.0, fall_strength)
	material.angular_velocity_max = lerpf(0.8, 5.0, fall_strength)

func _apply_valley_style_parameters(cycle_state: Dictionary = {}) -> void:
	if _autumn_style_rect != null and is_instance_valid(_autumn_style_rect):
		_autumn_style_rect.visible = not _is_dungeon_scene()
	if _autumn_style_material == null or _is_dungeon_scene():
		return
	var state := cycle_state
	if state.is_empty():
		state = global.get_current_world_day_cycle_state()
	var daylight := float(state.get("daylight", 1.0))
	var night := float(state.get("night", 0.0))
	var dawn := float(state.get("dawn", 0.0))
	var dusk := float(state.get("dusk", 0.0))
	var warm_tint := Vector3(1.14, 1.04, 0.76).lerp(Vector3(1.18, 1.06, 0.72), dawn)
	warm_tint = warm_tint.lerp(Vector3(1.20, 0.91, 0.66), dusk)
	warm_tint = warm_tint.lerp(Vector3(0.72, 0.84, 1.06), night)
	_autumn_style_material.set_shader_parameter("warm_tint", warm_tint)
	_autumn_style_material.set_shader_parameter("warm_strength", 0.28 + dawn * 0.12 + dusk * 0.16 + night * 0.05)
	_autumn_style_material.set_shader_parameter("contrast", 1.06 + night * 0.04 - _weather_cloud * 0.025)
	_autumn_style_material.set_shader_parameter("saturation", 1.08 - night * 0.16 - _weather_rain * 0.08)
	_autumn_style_material.set_shader_parameter("shadow_strength", (0.16 + _weather_cloud * 0.16) * (1.0 - night * 0.45))
	_autumn_style_material.set_shader_parameter("shadow_speed", lerpf(0.010, 0.034, _weather_wind))
	_autumn_style_material.set_shader_parameter("ray_strength", (daylight * 0.24 + dawn * 0.20 + dusk * 0.14) * (1.0 - _weather_cloud * 0.90))
	_autumn_style_material.set_shader_parameter("valley_haze_strength", 0.15 + dawn * 0.14 + _weather_mist * 0.34 + _weather_rain * 0.08)
	_autumn_style_material.set_shader_parameter("valley_grade_strength", lerpf(0.34, 0.08, night) * (1.0 - _weather_rain * 0.25))
	_autumn_style_material.set_shader_parameter("cloud_strength", _weather_cloud)
	_autumn_style_material.set_shader_parameter("rain_strength", _weather_rain)
	_autumn_style_material.set_shader_parameter("wind_strength", _weather_wind)
	_autumn_style_material.set_shader_parameter("night_factor", night)

func _sync_atmo_shader_variant(night: float, twilight: float) -> void:
	if _atmo_material == null or _atmo_day_shader == null:
		return
	var should_use_night_shader := _atmo_using_night_shader
	if _atmo_using_night_shader:
		should_use_night_shader = night >= 0.05 or twilight >= 0.06
	else:
		should_use_night_shader = night >= 0.18 or twilight >= 0.14
	var target_shader := _atmo_night_shader if should_use_night_shader and _atmo_night_shader != null else _atmo_day_shader
	if target_shader == null:
		return
	if _atmo_material.shader == target_shader and _atmo_using_night_shader == should_use_night_shader:
		return
	_atmo_material.shader = target_shader
	_atmo_using_night_shader = should_use_night_shader
	if _atmo_using_night_shader:
		_night_reveal_points = PackedVector3Array()
		_atmo_material.set_shader_parameter("reveal_points", _night_reveal_points)
		_atmo_material.set_shader_parameter("reveal_count", 0)
		_apply_terrain_visibility_shader_params(Vector2.ZERO)

func _update_night_visibility_overlay(vp_size: Vector2) -> void:
	if _atmo_material == null or vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
	if _player != null and is_instance_valid(_player):
		_atmo_material.set_shader_parameter("player_screen_uv", _world_to_screen_uv(_player.global_position, vp_size))
		var player_on_cliff := _is_world_position_on_cliff(_player.global_position)
		_atmo_material.set_shader_parameter("player_on_cliff", 1.0 if player_on_cliff else 0.0)
	var reveal_points := PackedVector3Array()
	_append_enemy_reveal_points(reveal_points, vp_size)
	_append_torch_reveal_points(reveal_points, vp_size)
	_night_reveal_points = reveal_points
	_atmo_material.set_shader_parameter("reveal_points", _night_reveal_points)
	_atmo_material.set_shader_parameter("reveal_count", _night_reveal_points.size())

func _append_enemy_reveal_points(points: PackedVector3Array, vp_size: Vector2) -> void:
	for enemy_variant in get_tree().get_nodes_in_group("damageable_enemy"):
		if points.size() >= NIGHT_REVEAL_POINT_LIMIT:
			return
		if enemy_variant == null or not is_instance_valid(enemy_variant):
			continue
		var enemy_node := enemy_variant as Node2D
		if enemy_node == null or not is_instance_valid(enemy_node):
			continue
		if not enemy_node.has_method("get_night_glow_points"):
			continue
		var glow_points: Variant = enemy_node.call("get_night_glow_points")
		if not (glow_points is Array):
			continue
		for glow_point in glow_points as Array:
			if points.size() >= NIGHT_REVEAL_POINT_LIMIT:
				return
			if not (glow_point is Dictionary):
				continue
			var glow_dict := glow_point as Dictionary
			var world_position: Variant = glow_dict.get("world_position", null)
			if not (world_position is Vector2):
				continue
			var radius_px := float(glow_dict.get("radius_px", 16.0))
			var glow_uv := _world_to_screen_uv(world_position as Vector2, vp_size)
			points.append(Vector3(glow_uv.x, glow_uv.y, _radius_px_to_uv(radius_px, vp_size)))

func _append_torch_reveal_points(points: PackedVector3Array, vp_size: Vector2) -> void:
	for torch_variant in get_tree().get_nodes_in_group("placed_torch"):
		if points.size() >= NIGHT_REVEAL_POINT_LIMIT:
			return
		if torch_variant == null or not is_instance_valid(torch_variant):
			continue
		var torch_node := torch_variant as Node2D
		if torch_node == null or not is_instance_valid(torch_node):
			continue
		if torch_node.has_method("is_torch_alive") and not bool(torch_node.call("is_torch_alive")):
			continue
		if not torch_node.has_method("get_night_glow_points"):
			continue
		var glow_points: Variant = torch_node.call("get_night_glow_points")
		if not (glow_points is Array):
			continue
		for glow_point in glow_points as Array:
			if points.size() >= NIGHT_REVEAL_POINT_LIMIT:
				return
			if not (glow_point is Dictionary):
				continue
			var glow_dict := glow_point as Dictionary
			var world_position: Variant = glow_dict.get("world_position", null)
			if not (world_position is Vector2):
				continue
			var radius_px := float(glow_dict.get("radius_px", 18.0))
			var glow_uv := _world_to_screen_uv(world_position as Vector2, vp_size)
			points.append(Vector3(glow_uv.x, glow_uv.y, _radius_px_to_uv(radius_px, vp_size)))

func _world_to_screen_uv(world_position: Vector2, vp_size: Vector2) -> Vector2:
	var canvas_transform := get_viewport().get_canvas_transform()
	var screen_position := canvas_transform * world_position
	return Vector2(screen_position.x / vp_size.x, screen_position.y / vp_size.y)

func _radius_px_to_uv(radius_px: float, vp_size: Vector2) -> float:
	return radius_px / maxf(1.0, minf(vp_size.x, vp_size.y))

func _setup_terrain_visibility_data() -> void:
	_ground_tilemap = get_node_or_null("ground") as TileMapLayer
	_cliff_tilemap = get_node_or_null("ground/cliff") as TileMapLayer
	_rebuild_cliff_mask_texture()

func _rebuild_cliff_mask_texture() -> void:
	var empty_image := Image.create(1, 1, false, Image.FORMAT_RF)
	empty_image.fill(Color(0.0, 0.0, 0.0, 1.0))
	_cliff_mask_texture = ImageTexture.create_from_image(empty_image)
	_cliff_mask_origin = Vector2.ZERO
	_cliff_mask_world_size = Vector2.ONE
	if _cliff_tilemap == null or _cliff_tilemap.tile_set == null:
		return
	var base_rect := _cliff_tilemap.get_used_rect()
	if base_rect.size.x <= 0 or base_rect.size.y <= 0:
		return
	var padded_rect := base_rect.grow(CLIFF_MASK_PADDING_CELLS)
	var mask_image := Image.create(padded_rect.size.x, padded_rect.size.y, false, Image.FORMAT_RF)
	mask_image.fill(Color(0.0, 0.0, 0.0, 1.0))
	var occupied_cells: Dictionary = {}
	for y in range(base_rect.position.y, base_rect.position.y + base_rect.size.y):
		for x in range(base_rect.position.x, base_rect.position.x + base_rect.size.x):
			var cell := Vector2i(x, y)
			if _cliff_tilemap.get_cell_source_id(cell) != -1:
				occupied_cells[cell] = true
	var cardinal_neighbors := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for cell_variant in occupied_cells:
		var cell := cell_variant as Vector2i
		var is_edge := false
		for neighbor_offset in cardinal_neighbors:
			if not occupied_cells.has(cell + neighbor_offset):
				is_edge = true
				break
		if not is_edge:
			continue
		for offset_y in range(-CLIFF_MASK_PADDING_CELLS, CLIFF_MASK_PADDING_CELLS + 1):
			for offset_x in range(-CLIFF_MASK_PADDING_CELLS, CLIFF_MASK_PADDING_CELLS + 1):
				var ring_distance := maxi(abs(offset_x), abs(offset_y))
				var influence := 1.0
				match ring_distance:
					0:
						influence = 1.0
					1:
						influence = 0.58
					2:
						influence = 0.24
					_:
						influence = 0.0
				if influence <= 0.0:
					continue
				var sample_cell := cell + Vector2i(offset_x, offset_y)
				var pixel := sample_cell - padded_rect.position
				if pixel.x < 0 or pixel.y < 0 or pixel.x >= padded_rect.size.x or pixel.y >= padded_rect.size.y:
					continue
				var existing := mask_image.get_pixel(pixel.x, pixel.y).r
				if influence > existing:
					mask_image.set_pixel(pixel.x, pixel.y, Color(influence, 0.0, 0.0, 1.0))
	_cliff_mask_texture = ImageTexture.create_from_image(mask_image)
	var cell_size := Vector2(_cliff_tilemap.tile_set.tile_size)
	var top_left_local := _cliff_tilemap.map_to_local(padded_rect.position) - (cell_size * 0.5)
	_cliff_mask_origin = _cliff_tilemap.to_global(top_left_local)
	_cliff_mask_world_size = Vector2(padded_rect.size) * cell_size

func _apply_terrain_visibility_shader_params(vp_size: Vector2) -> void:
	if _atmo_material == null:
		return
	_atmo_material.set_shader_parameter("cliff_mask", _cliff_mask_texture)
	_atmo_material.set_shader_parameter("cliff_mask_origin", _cliff_mask_origin)
	_atmo_material.set_shader_parameter("cliff_mask_world_size", _cliff_mask_world_size)
	var viewport := get_viewport()
	if viewport == null:
		return
	var safe_vp_size := vp_size
	if safe_vp_size.x <= 1.0 or safe_vp_size.y <= 1.0:
		safe_vp_size = viewport.get_visible_rect().size
	if safe_vp_size.x <= 1.0 or safe_vp_size.y <= 1.0:
		return
	var canvas_transform := viewport.get_canvas_transform()
	var canvas_scale := Vector2(canvas_transform.x.x, canvas_transform.y.y)
	if absf(canvas_scale.x) < 0.001:
		canvas_scale.x = 1.0
	if absf(canvas_scale.y) < 0.001:
		canvas_scale.y = 1.0
	var screen_world_origin := Vector2(
		-canvas_transform.origin.x / canvas_scale.x,
		-canvas_transform.origin.y / canvas_scale.y
	)
	var screen_world_size := Vector2(
		safe_vp_size.x / absf(canvas_scale.x),
		safe_vp_size.y / absf(canvas_scale.y)
	)
	_atmo_material.set_shader_parameter("screen_world_origin", screen_world_origin)
	_atmo_material.set_shader_parameter("screen_world_size", screen_world_size)

func _is_world_position_on_cliff(world_position: Vector2) -> bool:
	if _cliff_tilemap == null:
		return false
	var local_position := _cliff_tilemap.to_local(world_position)
	var map_position := _cliff_tilemap.local_to_map(local_position)
	return _cliff_tilemap.get_cell_source_id(map_position) != -1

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
