extends Node2D

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")

const SCENE_FORREST := "res://scenes/World/forrest.tscn"
const RIFT_ATMO_SHADER_PATH := "res://shaders/rift_atmosphere.gdshader"
const RIFT_WATER_SHADER_PATH := "res://shaders/rift_water_reflection.gdshader"
const RIFT_SEA_SHADER := preload("res://shaders/rift_sea.gdshader")
const WEAK_ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MEDIUM_ENEMY_SCENE := preload("res://scenes/Enemies/orc1_enemy.tscn")
const STRONG_ENEMY_SCENE := preload("res://scenes/Enemies/orc3_enemy.tscn")
const BOSS_ENEMY_SCENE := preload("res://scenes/Enemies/vampire_rift_boss.tscn")
const RIFT_BOSS_REALM_SCENES: Array[String] = [
	"res://scenes/World/rift_boss_realm_1.tscn",
	"res://scenes/World/rift_boss_realm_2.tscn",
	"res://scenes/World/rift_boss_realm_3.tscn",
]
const RIFT_BOSS_GATE_PATHS: Array[String] = [
	"water/ground/cliff/Rift_Boss_1",
	"water/ground/cliff/Rift_Boss_2",
	"water/ground/cliff/Rift_Boss_3",
]
const ROAD_SURFACE_COLORS: Array[Color] = [
	Color(0.18, 0.25, 0.27, 0.94),
	Color(0.25, 0.14, 0.18, 0.94),
	Color(0.25, 0.16, 0.11, 0.95),
]
const ROAD_ACCENT_COLORS: Array[Color] = [
	Color(0.46, 0.78, 0.84, 0.78),
	Color(0.84, 0.24, 0.42, 0.82),
	Color(0.96, 0.48, 0.16, 0.88),
]
const SPAWN_INTERVAL := 1.8
const MAX_ACTIVE_ENEMIES := 14
const SPAWN_MIN_RADIUS := 180.0
const SPAWN_MAX_RADIUS := 320.0
const PROC_MIN_BLOBS := 7
const PROC_MAX_BLOBS := 14
const PROC_BLOB_STEPS_MIN := 4
const PROC_BLOB_STEPS_MAX := 14
const PROC_BLOB_RADIUS_MIN := 1
const PROC_BLOB_RADIUS_MAX := 2
const PROC_FLOOR_BRANCHES_MIN := 18
const PROC_FLOOR_BRANCHES_MAX := 32
const PROC_FLOOR_STEPS_MIN := 8
const PROC_FLOOR_STEPS_MAX := 24
const PROC_FLOOR_RADIUS_MIN := 1
const PROC_FLOOR_RADIUS_MAX := 3
const PROC_FLOOR_FILL_RATIO_MIN := 0.48
const PROC_FLOOR_FILL_RATIO_MAX := 0.68
const PROC_MOUNTAIN_MARGIN := 3
const PROC_MOUNTAIN_RADIUS_X_MIN := 0.34
const PROC_MOUNTAIN_RADIUS_X_MAX := 0.43
const PROC_MOUNTAIN_RADIUS_Y_MIN := 0.30
const PROC_MOUNTAIN_RADIUS_Y_MAX := 0.40
const PROC_MOUNTAIN_THRESHOLD := 0.10
const PROC_MOUNTAIN_WALL_THICKNESS_MIN := 2
const PROC_MOUNTAIN_WALL_THICKNESS_MAX := 4
const PROC_MIN_OBSTACLE_CELLS := 26
const PROC_MAX_OBSTACLE_CELLS := 92
const PROC_PLAYER_SAFE_RADIUS := 4
const PROC_EXIT_SAFE_RADIUS := 4
const PROC_CORRIDOR_RADIUS := 2
const PROC_NEIGHBOR_DIRECTIONS: Array[Vector2i] = [
	Vector2i.LEFT,
	Vector2i.RIGHT,
	Vector2i.UP,
	Vector2i.DOWN
]

var _transition_cooldown_until: float = 0.0
var _spawn_timer: Timer
var _spawn_root: Node2D
var _player: Node2D
var _active_enemies: Array[Node2D] = []
var _rift_rng := RandomNumberGenerator.new()
var _returning_to_forrest: bool = false
var _water_layer: TileMapLayer
var _atmo_layer: CanvasLayer
var _atmo_rect: ColorRect
var _atmo_material: ShaderMaterial
var _water_reflection_rect: ColorRect
var _water_reflection_material: ShaderMaterial
var _day_cycle_elapsed: float = 0.0
var _ground_layer: TileMapLayer
var _cliff_layer: TileMapLayer
var _ysort_layer: TileMapLayer
var _runtime_obstacle_layer: TileMapLayer
var _rift_walkable_lookup: Dictionary = {}
var _shoreline_collision: StaticBody2D
var _sea_visual: Polygon2D
var _boss_road_cells: Array = []
var _boss_gate_areas: Array[Area2D] = []
var _road_visual_root: Node2D
var _boss_transition_in_progress: bool = false
var _rift_storm_active: bool = false
var _storm_fx_root: Node2D
var _storm_rain_far: GPUParticles2D
var _storm_rain_near: GPUParticles2D
var _storm_rain_texture: Texture2D
var _storm_lightning_timer: float = 4.0
var _storm_lightning_energy: float = 0.0


func _ready() -> void:
	global.transition_scene = false
	_rift_rng.randomize()
	_select_rift_weather()
	if _has_invalid_rift_cooldown():
		_return_to_forrest(false)
		return
	if global.get_rift_remaining_seconds() <= 0:
		if not global.begin_rift_session(false):
			_return_to_forrest(false)
			return
	_day_cycle_elapsed = global.world_day_cycle_elapsed_seconds
	_player = get_node_or_null("water/ground/cliff/ysort/player")
	_setup_rift_layers()
	_cache_boss_gate_areas()
	_generate_procedural_rift_layout()
	_build_boss_road_visuals()
	_apply_pending_spawn_marker()
	_setup_atmosphere_overlay()
	_setup_rift_weather_fx()
	var viewport := get_viewport()
	if viewport != null:
		var resize_call := Callable(self, "_on_viewport_resized")
		if not viewport.size_changed.is_connected(resize_call):
			viewport.size_changed.connect(resize_call)
	_on_viewport_resized()
	_update_day_night_cycle(0.0)
	_ensure_spawn_root()
	_setup_spawn_timer()
	_spawn_initial_wave()

func _process(delta: float) -> void:
	_update_day_night_cycle(delta)
	_update_rift_weather(delta)
	_cleanup_active_enemies()
	if _returning_to_forrest:
		return
	if _has_invalid_rift_cooldown():
		_return_to_forrest(false)
		return
	if global.get_rift_remaining_seconds() > 0:
		return
	_return_to_forrest(true)

func _on_forrest_transition_point_body_entered(body: Node2D) -> void:
	if body == null or body.name != "player":
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _transition_cooldown_until or _returning_to_forrest:
		return
	_transition_cooldown_until = now + 0.45
	_return_to_forrest(false)

func _on_forrest_transition_point_body_exited(body: Node2D) -> void:
	if body != null and body.name == "player":
		global.transition_scene = false

func _on_rift_boss_1_body_entered(body: Node2D) -> void:
	_enter_boss_realm(body, 1)

func _on_rift_boss_2_body_entered(body: Node2D) -> void:
	_enter_boss_realm(body, 2)

func _on_rift_boss_3_body_entered(body: Node2D) -> void:
	_enter_boss_realm(body, 3)

func _enter_boss_realm(body: Node2D, tier: int) -> void:
	if body == null or body.name != "player":
		return
	if tier < 1 or tier > RIFT_BOSS_REALM_SCENES.size():
		return
	if _returning_to_forrest or _boss_transition_in_progress or global.is_transition_in_progress():
		return
	if global.is_rift_boss_defeated(tier):
		return
	_boss_transition_in_progress = true
	global.transition_scene = true
	global.transition_with_loading(RIFT_BOSS_REALM_SCENES[tier - 1], "Entering the sovereign realm", 0.52, 0.38)

func _return_to_forrest(start_cooldown: bool) -> void:
	if _returning_to_forrest:
		return
	_returning_to_forrest = true
	global.queue_scene_spawn_marker(SCENE_FORREST, "kickback_point")
	global.current_scene = global.SceneType.FORREST
	global.end_rift_session(start_cooldown)
	global.transition_scene = true
	global.transition_with_loading(SCENE_FORREST)

func _has_invalid_rift_cooldown() -> bool:
	return global.get_rift_cooldown_remaining_seconds() > 0 and global.get_rift_remaining_seconds() <= 0

func _setup_atmosphere_overlay() -> void:
	_atmo_layer = CanvasLayer.new()
	_atmo_layer.name = "RiftAtmosphereLayer"
	_atmo_layer.layer = 0
	add_child(_atmo_layer)

	_atmo_rect = ColorRect.new()
	_atmo_rect.anchor_left = 0.0
	_atmo_rect.anchor_top = 0.0
	_atmo_rect.anchor_right = 1.0
	_atmo_rect.anchor_bottom = 1.0
	_atmo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atmo_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	_atmo_layer.add_child(_atmo_rect)

	var shader := load(RIFT_ATMO_SHADER_PATH) as Shader
	if shader == null:
		return
	_atmo_material = ShaderMaterial.new()
	_atmo_material.shader = shader
	_atmo_rect.material = _atmo_material
	_atmo_material.set_shader_parameter("storm_strength", 1.0 if _rift_storm_active else 0.0)
	_atmo_material.set_shader_parameter("lightning_flash", 0.0)

func _select_rift_weather() -> void:
	if not global.rift_weather_rolled:
		global.rift_weather_storm = _rift_rng.randi_range(0, 1) == 1
		global.rift_weather_rolled = true
		global.save_to_disk()
	_rift_storm_active = global.rift_weather_storm
	_storm_lightning_timer = _rift_rng.randf_range(3.8, 8.5)

func _setup_rift_weather_fx() -> void:
	if not _rift_storm_active or _atmo_layer == null:
		return
	_storm_fx_root = Node2D.new()
	_storm_fx_root.name = "RiftStormFX"
	_atmo_layer.add_child(_storm_fx_root)
	_storm_rain_texture = _build_rift_rain_texture()
	_storm_rain_far = GPUParticles2D.new()
	_storm_rain_far.name = "RiftRainFar"
	_storm_fx_root.add_child(_storm_rain_far)
	_configure_rift_rain(_storm_rain_far, 320, 1.35, 430.0, 610.0, Color(0.62, 0.74, 0.88, 0.24), Vector2(0.65, 1.0))
	_storm_rain_near = GPUParticles2D.new()
	_storm_rain_near.name = "RiftRainNear"
	_storm_fx_root.add_child(_storm_rain_near)
	_configure_rift_rain(_storm_rain_near, 480, 0.95, 690.0, 890.0, Color(0.76, 0.86, 0.98, 0.46), Vector2(0.9, 1.4))
	_resize_rift_weather_fx()

func _build_rift_rain_texture() -> Texture2D:
	var image := Image.create(3, 18, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in range(1, 17):
		var alpha := sin((float(y) / 18.0) * PI)
		image.set_pixel(1, y, Color(0.88, 0.94, 1.0, alpha))
	return ImageTexture.create_from_image(image)

func _configure_rift_rain(
	particles: GPUParticles2D,
	amount_value: int,
	lifetime_value: float,
	speed_min: float,
	speed_max: float,
	rain_color: Color,
	scale_range: Vector2
) -> void:
	particles.emitting = true
	particles.amount = amount_value
	particles.lifetime = lifetime_value
	particles.preprocess = lifetime_value
	particles.randomness = 0.28
	particles.local_coords = true
	particles.texture = _storm_rain_texture
	particles.z_index = 8
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.direction = Vector3(-0.20, 1.0, 0.0)
	material.spread = 5.0
	material.gravity = Vector3(-42.0, 210.0, 0.0)
	material.initial_velocity_min = speed_min
	material.initial_velocity_max = speed_max
	material.scale_min = scale_range.x
	material.scale_max = scale_range.y
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.15, 0.82, 1.0])
	gradient.colors = PackedColorArray([
		Color(rain_color.r, rain_color.g, rain_color.b, 0.0),
		rain_color,
		Color(rain_color.r, rain_color.g, rain_color.b, rain_color.a * 0.78),
		Color(rain_color.r, rain_color.g, rain_color.b, 0.0),
	])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	material.color_ramp = ramp
	particles.process_material = material

func _resize_rift_weather_fx() -> void:
	if _storm_fx_root == null or not is_instance_valid(_storm_fx_root):
		return
	var viewport_size := get_viewport_rect().size
	_storm_fx_root.position = viewport_size * 0.5
	for particles in [_storm_rain_far, _storm_rain_near]:
		if particles != null and particles.process_material is ParticleProcessMaterial:
			var material := particles.process_material as ParticleProcessMaterial
			material.emission_box_extents = Vector3(viewport_size.x * 0.62, viewport_size.y * 0.66, 1.0)

func _update_rift_weather(delta: float) -> void:
	if not _rift_storm_active:
		return
	_storm_lightning_timer -= delta
	if _storm_lightning_timer <= 0.0:
		_storm_lightning_energy = _rift_rng.randf_range(0.72, 1.0)
		_storm_lightning_timer = _rift_rng.randf_range(4.5, 10.0)
	_storm_lightning_energy = move_toward(_storm_lightning_energy, 0.0, delta * 3.8)
	if _atmo_material != null:
		_atmo_material.set_shader_parameter("lightning_flash", _storm_lightning_energy)

func _setup_water_reflection() -> void:
	_water_layer = get_node_or_null("water") as TileMapLayer
	if _water_layer == null or _atmo_layer == null or not is_instance_valid(_atmo_layer):
		return
	var shader := load(RIFT_WATER_SHADER_PATH) as Shader
	if shader == null:
		return
	_water_reflection_rect = ColorRect.new()
	_water_reflection_rect.anchor_left = 0.0
	_water_reflection_rect.anchor_top = 0.0
	_water_reflection_rect.anchor_right = 1.0
	_water_reflection_rect.anchor_bottom = 1.0
	_water_reflection_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_water_reflection_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	_atmo_layer.add_child(_water_reflection_rect)

	_water_reflection_material = ShaderMaterial.new()
	_water_reflection_material.shader = shader
	_water_reflection_rect.material = _water_reflection_material
	_update_water_reflection()

func _update_water_reflection() -> void:
	if _water_reflection_material == null:
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	var vp_size := viewport.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var water_screen_rect := _get_water_screen_rect(vp_size)
	_water_reflection_material.set_shader_parameter("night_factor", clampf(global.get_active_night_factor(), 0.0, 1.0))
	_water_reflection_material.set_shader_parameter("water_rect_min", water_screen_rect.position)
	_water_reflection_material.set_shader_parameter("water_rect_max", water_screen_rect.position + water_screen_rect.size)

func _on_viewport_resized() -> void:
	if _atmo_rect != null and is_instance_valid(_atmo_rect):
		_atmo_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _water_reflection_rect != null and is_instance_valid(_water_reflection_rect):
		_water_reflection_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_resize_rift_weather_fx()

func _update_day_night_cycle(_delta: float) -> void:
	_day_cycle_elapsed = global.world_day_cycle_elapsed_seconds
	var cycle_state := global.get_current_world_day_cycle_state()
	var daylight := float(cycle_state.get("daylight", 1.0))
	var night := float(cycle_state.get("night", 0.0))
	var dawn := float(cycle_state.get("dawn", 0.0))
	var dusk := float(cycle_state.get("dusk", 0.0))
	var twilight := maxf(dawn, dusk)
	_apply_day_night_atmosphere(daylight, night, twilight)

func _apply_day_night_atmosphere(_daylight: float, night: float, twilight: float) -> void:
	if _atmo_material == null:
		return
	_atmo_material.set_shader_parameter("night_factor", night)
	_atmo_material.set_shader_parameter("twilight_factor", twilight)
	var storm := 1.0 if _rift_storm_active else 0.0
	_atmo_material.set_shader_parameter("contrast", lerpf(1.0, 1.06, night) + (storm * 0.04))
	_atmo_material.set_shader_parameter("saturation", lerpf(1.0, 0.86, night) - (storm * 0.12))
	_atmo_material.set_shader_parameter("max_darkness", minf(0.72, lerpf(0.0, 0.56, night) + (storm * 0.12)))
	_atmo_material.set_shader_parameter("vignette_strength", lerpf(0.02, 0.30, night) + (storm * 0.10))
	_atmo_material.set_shader_parameter("mist_strength", lerpf(0.03, 0.18, night) + (storm * 0.18))
	_atmo_material.set_shader_parameter("star_haze_strength", lerpf(0.0, 0.16, night))

func _get_water_screen_rect(vp_size: Vector2) -> Rect2:
	if _water_layer == null or _water_layer.tile_set == null:
		return Rect2(Vector2(-2.0, -2.0), Vector2.ZERO)
	var used_rect := _water_layer.get_used_rect()
	if used_rect.size.x <= 0 or used_rect.size.y <= 0:
		return Rect2(Vector2(-2.0, -2.0), Vector2.ZERO)
	var cell_size := Vector2(_water_layer.tile_set.tile_size)
	var start_cell := used_rect.position
	var end_cell := used_rect.position + used_rect.size - Vector2i.ONE
	var top_left_local := _water_layer.map_to_local(start_cell) - (cell_size * 0.5)
	var bottom_right_local := _water_layer.map_to_local(end_cell) + (cell_size * 0.5)
	var top_left_uv := _world_to_screen_uv(_water_layer.to_global(top_left_local), vp_size)
	var bottom_right_uv := _world_to_screen_uv(_water_layer.to_global(bottom_right_local), vp_size)
	var rect_min := Vector2(minf(top_left_uv.x, bottom_right_uv.x), minf(top_left_uv.y, bottom_right_uv.y))
	var rect_max := Vector2(maxf(top_left_uv.x, bottom_right_uv.x), maxf(top_left_uv.y, bottom_right_uv.y))
	return Rect2(rect_min, rect_max - rect_min)

func _world_to_screen_uv(world_position: Vector2, vp_size: Vector2) -> Vector2:
	var canvas_transform := get_viewport().get_canvas_transform()
	var screen_position := canvas_transform * world_position
	return Vector2(screen_position.x / vp_size.x, screen_position.y / vp_size.y)

func _ensure_spawn_root() -> void:
	var ysort_root := get_node_or_null("water/ground/cliff/ysort")
	if ysort_root == null:
		return
	_spawn_root = ysort_root.get_node_or_null("runtime_spawns") as Node2D
	if _spawn_root != null:
		return
	_spawn_root = Node2D.new()
	_spawn_root.name = "runtime_spawns"
	ysort_root.add_child(_spawn_root)

func _setup_spawn_timer() -> void:
	_spawn_timer = Timer.new()
	_spawn_timer.one_shot = false
	_spawn_timer.wait_time = SPAWN_INTERVAL
	add_child(_spawn_timer)
	_spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	_spawn_timer.start()

func _spawn_initial_wave() -> void:
	for _i in range(6):
		_spawn_rift_enemy(false)

func _on_spawn_timer_timeout() -> void:
	if _returning_to_forrest:
		return
	if global.get_rift_remaining_seconds() <= 0:
		return
	_spawn_rift_enemy(true)

func _spawn_rift_enemy(allow_boss_roll: bool) -> void:
	_cleanup_active_enemies()
	if _spawn_root == null or _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("water/ground/cliff/ysort/player")
		if _spawn_root == null or _player == null:
			return
	if _active_enemies.size() >= MAX_ACTIVE_ENEMIES:
		return
	var spawn_data := _pick_spawn_data(allow_boss_roll)
	var enemy_scene := spawn_data.get("scene", null) as PackedScene
	if enemy_scene == null:
		return
	var enemy_instance := enemy_scene.instantiate()
	if enemy_instance == null or not (enemy_instance is Node2D):
		return
	var enemy_node := enemy_instance as Node2D
	enemy_node.global_position = _pick_spawn_position()
	_spawn_root.add_child(enemy_node)
	_configure_spawned_enemy(enemy_node, spawn_data)
	_active_enemies.append(enemy_node)

func _pick_spawn_data(allow_boss_roll: bool) -> Dictionary:
	var boss_present := _has_active_rift_boss()
	var roll := _rift_rng.randf()
	if allow_boss_roll and not boss_present and roll <= 0.03:
		return {"scene": BOSS_ENEMY_SCENE, "kind": "boss", "rng": 150}
	if roll <= 0.15:
		return {"scene": STRONG_ENEMY_SCENE, "kind": "strong", "rng": 50}
	if roll <= 0.42:
		return {"scene": MEDIUM_ENEMY_SCENE, "kind": "medium", "rng": 10}
	return {"scene": WEAK_ENEMY_SCENE, "kind": "light", "rng": 1}

func _configure_spawned_enemy(enemy_node: Node2D, spawn_data: Dictionary) -> void:
	var kind := String(spawn_data.get("kind", "light"))
	enemy_node.set_meta("rift_enemy", true)
	enemy_node.set_meta("rift_rng_points", int(spawn_data.get("rng", 1)))
	enemy_node.set_meta("rift_spawn_kind", kind)
	if enemy_node.has_method("set_fight_ring_visible"):
		enemy_node.call("set_fight_ring_visible", false)
	match kind:
		"medium":
			_apply_enemy_stat_multiplier(enemy_node, 1.55)
		"strong":
			_apply_enemy_stat_multiplier(enemy_node, 2.5)
			enemy_node.modulate = Color(0.82, 0.90, 1.12, 1.0)
		"boss":
			if enemy_node.has_method("configure_boss"):
				enemy_node.call("configure_boss", 1)
			enemy_node.modulate = Color(1.0, 0.84, 1.18, 1.0)
		_:
			enemy_node.modulate = Color(0.76, 0.96, 1.08, 1.0)
	if enemy_node.has_method("apply_player_strength_scaling"):
		enemy_node.call("apply_player_strength_scaling", true)

func _apply_enemy_stat_multiplier(enemy_node: Node2D, multiplier: float) -> void:
	if enemy_node == null or not is_instance_valid(enemy_node):
		return
	for property_name in ["base_max_health", "base_attack", "base_defense", "xp_reward"]:
		var current_value: Variant = enemy_node.get(property_name)
		if current_value == null:
			continue
		enemy_node.set(property_name, int(round(float(current_value) * multiplier)))
	if enemy_node.has_method("_recalculate_stats"):
		enemy_node.call("_recalculate_stats", false)
	if enemy_node.has_method("is_alive") and bool(enemy_node.call("is_alive")):
		enemy_node.set("current_health", int(enemy_node.get("current_max_health")))

func _pick_spawn_position() -> Vector2:
	if _player == null or not is_instance_valid(_player):
		return Vector2.ZERO
	for _i in range(24):
		var angle := _rift_rng.randf_range(0.0, TAU)
		var distance := _rift_rng.randf_range(SPAWN_MIN_RADIUS, SPAWN_MAX_RADIUS)
		var candidate := _player.global_position + Vector2.RIGHT.rotated(angle) * distance
		if _is_spawn_position_clear(candidate):
			return candidate
	var walkable_cells := _lookup_keys(_rift_walkable_lookup)
	for _i in range(48):
		if walkable_cells.is_empty():
			break
		var fallback_cell := walkable_cells[_rift_rng.randi_range(0, walkable_cells.size() - 1)]
		var fallback := _ground_layer.to_global(_ground_layer.map_to_local(fallback_cell))
		var fallback_distance := fallback.distance_to(_player.global_position)
		if fallback_distance < SPAWN_MIN_RADIUS or fallback_distance > SPAWN_MAX_RADIUS:
			continue
		if _is_spawn_position_clear(fallback):
			return fallback
	return _player.global_position

func _is_spawn_position_clear(candidate: Vector2) -> bool:
	if _ground_layer != null and not _rift_walkable_lookup.has(_world_to_map(_ground_layer, candidate)):
		return false
	var query := PhysicsPointQueryParameters2D.new()
	query.position = candidate
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.collision_mask = 1
	var hits := get_world_2d().direct_space_state.intersect_point(query, 8)
	return hits.is_empty()

func _cleanup_active_enemies() -> void:
	var alive_enemies: Array[Node2D] = []
	for enemy in _active_enemies:
		if enemy == null or not is_instance_valid(enemy) or not enemy.is_inside_tree():
			continue
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue
		alive_enemies.append(enemy)
	_active_enemies = alive_enemies

func _has_active_rift_boss() -> bool:
	for enemy in _active_enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if String(enemy.get_meta("rift_spawn_kind", "")) == "boss":
			return true
	return false

func _setup_rift_layers() -> void:
	_water_layer = get_node_or_null("water") as TileMapLayer
	_ground_layer = get_node_or_null("water/ground") as TileMapLayer
	_cliff_layer = get_node_or_null("water/ground/cliff") as TileMapLayer
	_ysort_layer = get_node_or_null("water/ground/cliff/ysort") as TileMapLayer

func _cache_boss_gate_areas() -> void:
	_boss_gate_areas.clear()
	for gate_path in RIFT_BOSS_GATE_PATHS:
		var gate := get_node_or_null(gate_path) as Area2D
		if gate != null:
			_boss_gate_areas.append(gate)

func _get_boss_gate_map_cell(tier: int) -> Vector2i:
	if _ground_layer == null or tier < 1 or tier > RIFT_BOSS_GATE_PATHS.size():
		return Vector2i.ZERO
	var gate := get_node_or_null(RIFT_BOSS_GATE_PATHS[tier - 1]) as Area2D
	if gate == null:
		return Vector2i.ZERO
	return _world_to_map(_ground_layer, gate.global_position)

func _build_curved_road_cells(
	from_cell: Vector2i,
	to_cell: Vector2i,
	tier: int,
	allowed_lookup: Dictionary
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var start := Vector2(from_cell)
	var finish := Vector2(to_cell)
	var segment := finish - start
	if segment.length_squared() <= 0.01:
		return [from_cell]
	var normal := Vector2(-segment.y, segment.x).normalized()
	var bend_sign := -1.0 if tier == 1 else 1.0
	if tier == 3:
		bend_sign = -1.0
	var bend := minf(11.0 + (float(tier) * 2.5), segment.length() * 0.17) * bend_sign
	var control_a := start + (segment * 0.28) + (normal * bend)
	var control_b := start + (segment * 0.70) - (normal * bend * 0.62)
	var sample_count := maxi(48, int(ceil(segment.length() * 1.8)))
	for index in range(sample_count + 1):
		var t := float(index) / float(sample_count)
		var inverse := 1.0 - t
		var point := (start * inverse * inverse * inverse) + (control_a * 3.0 * inverse * inverse * t) + (control_b * 3.0 * inverse * t * t) + (finish * t * t * t)
		var cell := Vector2i(roundi(point.x), roundi(point.y))
		if not allowed_lookup.has(cell):
			continue
		if cells.is_empty() or cells.back() != cell:
			cells.append(cell)
	if cells.is_empty() or cells.back() != to_cell:
		cells.append(to_cell)
	return cells

func _build_boss_road_visuals() -> void:
	if _ground_layer == null or _ysort_layer == null or _player == null:
		return
	if _road_visual_root != null and is_instance_valid(_road_visual_root):
		_road_visual_root.queue_free()
	_road_visual_root = Node2D.new()
	_road_visual_root.name = "RiftSovereignRoads"
	_road_visual_root.z_index = 0
	_ground_layer.add_child(_road_visual_root)
	_ground_layer.move_child(_road_visual_root, _cliff_layer.get_index())
	_create_central_fracture_hub()
	for tier in range(1, 4):
		if tier > _boss_road_cells.size():
			continue
		var road_cells := _boss_road_cells[tier - 1] as Array
		var road_points := _road_cells_to_local_points(road_cells)
		if road_points.size() < 2:
			continue
		_create_road_layers(road_points, tier)
		_create_road_relics(road_points, tier)
		_create_castle_approach(road_points, tier)

func _road_cells_to_local_points(road_cells: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(0, road_cells.size(), 3):
		var cell := road_cells[index] as Vector2i
		var world_position := _ground_layer.to_global(_ground_layer.map_to_local(cell))
		points.append(_road_visual_root.to_local(world_position).round())
	if not road_cells.is_empty():
		var final_cell := road_cells.back() as Vector2i
		var final_world_position := _ground_layer.to_global(_ground_layer.map_to_local(final_cell))
		var final_point := _road_visual_root.to_local(final_world_position).round()
		if points.is_empty() or points[points.size() - 1] != final_point:
			points.append(final_point)
	return points

func _create_road_layers(points: PackedVector2Array, tier: int) -> void:
	var border := Line2D.new()
	border.name = "Road%dBorder" % tier
	border.points = points
	border.width = 48.0 + (float(tier) * 2.0)
	border.default_color = Color(0.025, 0.028, 0.040, 0.94)
	border.joint_mode = Line2D.LINE_JOINT_BEVEL
	border.begin_cap_mode = Line2D.LINE_CAP_BOX
	border.end_cap_mode = Line2D.LINE_CAP_BOX
	border.antialiased = false
	border.z_index = 0
	_road_visual_root.add_child(border)
	var shoulder := Line2D.new()
	shoulder.name = "Road%dShoulder" % tier
	shoulder.points = points
	shoulder.width = 38.0 + (float(tier) * 2.0)
	shoulder.default_color = ROAD_SURFACE_COLORS[tier - 1].darkened(0.38)
	shoulder.joint_mode = Line2D.LINE_JOINT_BEVEL
	shoulder.begin_cap_mode = Line2D.LINE_CAP_BOX
	shoulder.end_cap_mode = Line2D.LINE_CAP_BOX
	shoulder.antialiased = false
	shoulder.z_index = 0
	_road_visual_root.add_child(shoulder)
	var surface := Line2D.new()
	surface.name = "Road%dSurface" % tier
	surface.points = points
	surface.width = 28.0 + (float(tier) * 2.0)
	surface.default_color = ROAD_SURFACE_COLORS[tier - 1].lightened(0.55)
	surface.texture = _build_road_stone_texture()
	surface.texture_mode = Line2D.LINE_TEXTURE_TILE
	surface.joint_mode = Line2D.LINE_JOINT_BEVEL
	surface.begin_cap_mode = Line2D.LINE_CAP_BOX
	surface.end_cap_mode = Line2D.LINE_CAP_BOX
	surface.antialiased = false
	surface.z_index = 0
	_road_visual_root.add_child(surface)
	for side in [-1.0, 1.0]:
		var inlay := Line2D.new()
		inlay.name = "Road%dInlay%s" % [tier, "Left" if side < 0.0 else "Right"]
		inlay.points = _offset_road_points(points, side * (12.0 + float(tier)))
		inlay.width = 2.0
		inlay.default_color = Color(ROAD_ACCENT_COLORS[tier - 1], 0.30)
		inlay.joint_mode = Line2D.LINE_JOINT_BEVEL
		inlay.begin_cap_mode = Line2D.LINE_CAP_BOX
		inlay.end_cap_mode = Line2D.LINE_CAP_BOX
		inlay.antialiased = false
		inlay.z_index = 0
		_road_visual_root.add_child(inlay)
	for index in range(2, points.size() - 2, 3):
		var tangent := (points[index + 1] - points[index - 1]).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		var stone_seam := Line2D.new()
		stone_seam.width = 1.0
		stone_seam.default_color = Color(0.015, 0.018, 0.025, 0.38)
		stone_seam.add_point((points[index] - (normal * 12.0)).round())
		stone_seam.add_point((points[index] + (normal * 12.0)).round())
		stone_seam.begin_cap_mode = Line2D.LINE_CAP_BOX
		stone_seam.end_cap_mode = Line2D.LINE_CAP_BOX
		stone_seam.antialiased = false
		stone_seam.z_index = 0
		_road_visual_root.add_child(stone_seam)

func _build_road_stone_texture() -> Texture2D:
	var rift_atlas := load("res://art/Rift/PNG/Ground_rocks.png") as Texture2D
	if rift_atlas == null:
		return null
	var atlas_image := rift_atlas.get_image()
	if atlas_image == null or atlas_image.is_empty():
		return null
	var stone_tile := atlas_image.get_region(Rect2i(400, 160, 16, 16))
	return ImageTexture.create_from_image(stone_tile)

func _offset_road_points(points: PackedVector2Array, distance: float) -> PackedVector2Array:
	var offset_points := PackedVector2Array()
	for index in range(points.size()):
		var previous := points[maxi(0, index - 1)]
		var following := points[mini(points.size() - 1, index + 1)]
		var tangent := (following - previous).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		offset_points.append((points[index] + (normal * distance)).round())
	return offset_points

func _create_road_relics(points: PackedVector2Array, tier: int) -> void:
	var ruin_texture := load("res://art/Rift/PNG/Objects_separately/Ruin_shadow%d_5.png" % tier) as Texture2D
	var crystal_texture := load("res://art/Rift/PNG/Objects_separately/Crystal_shadow%d_4.png" % tier) as Texture2D
	for index in range(8, points.size() - 6, 9):
		var tangent := (points[index + 1] - points[index - 1]).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		var side := -1.0 if ((index / 9) + tier) % 2 == 0 else 1.0
		if ruin_texture != null:
			var ruin := Sprite2D.new()
			ruin.texture = ruin_texture
			ruin.position = points[index] + (normal * side * 40.0)
			ruin.rotation = tangent.angle() + (PI * 0.5)
			ruin.scale = Vector2.ONE * (0.78 + (float(tier) * 0.08))
			ruin.modulate = Color(0.72, 0.76, 0.80, 0.92).lerp(ROAD_ACCENT_COLORS[tier - 1], 0.20)
			ruin.z_index = 0
			_road_visual_root.add_child(ruin)
		if crystal_texture != null and ((index / 9) + tier) % 2 == 0:
			var crystal := Sprite2D.new()
			crystal.texture = crystal_texture
			crystal.position = points[index] - (normal * side * 38.0)
			crystal.scale = Vector2.ONE * (1.15 + (float(tier) * 0.12))
			crystal.modulate = ROAD_ACCENT_COLORS[tier - 1].lightened(0.18)
			crystal.z_index = 0
			_road_visual_root.add_child(crystal)

func _create_central_fracture_hub() -> void:
	var center := _road_visual_root.to_local(_player.global_position).round()
	var hub_fill := Polygon2D.new()
	var hub_shape := PackedVector2Array([
		Vector2(-24.0, -52.0),
		Vector2(24.0, -52.0),
		Vector2(52.0, -24.0),
		Vector2(52.0, 24.0),
		Vector2(24.0, 52.0),
		Vector2(-24.0, 52.0),
		Vector2(-52.0, 24.0),
		Vector2(-52.0, -24.0),
	])
	var hub_points := PackedVector2Array()
	for point in hub_shape:
		hub_points.append(center + point)
	hub_fill.polygon = hub_points
	hub_fill.color = Color(0.10, 0.09, 0.14, 0.96)
	hub_fill.z_index = 0
	_road_visual_root.add_child(hub_fill)
	for scale_factor in [0.58, 0.92]:
		var ring := Line2D.new()
		ring.width = 2.0
		ring.default_color = Color(0.48, 0.30, 0.62, 0.44)
		ring.closed = true
		ring.joint_mode = Line2D.LINE_JOINT_BEVEL
		ring.antialiased = false
		ring.z_index = 0
		for point in hub_shape:
			ring.add_point((center + (point * scale_factor)).round())
		_road_visual_root.add_child(ring)

func _create_castle_approach(points: PackedVector2Array, tier: int) -> void:
	if tier < 1 or tier > _boss_gate_areas.size():
		return
	var gate_area := _boss_gate_areas[tier - 1]
	if gate_area == null:
		return
	var gate_position := _road_visual_root.to_local(gate_area.global_position)
	var incoming := (gate_position - points[maxi(0, points.size() - 8)]).normalized()
	if incoming == Vector2.ZERO:
		incoming = Vector2.UP
	var normal := Vector2(-incoming.y, incoming.x)
	var castle_mass := Polygon2D.new()
	castle_mass.polygon = PackedVector2Array([
		gate_position - (normal * 94.0) - (incoming * 18.0),
		gate_position + (normal * 94.0) - (incoming * 18.0),
		gate_position + (normal * 126.0) + (incoming * 112.0),
		gate_position - (normal * 126.0) + (incoming * 112.0),
	])
	castle_mass.color = Color(0.035, 0.030, 0.050, 0.98).lerp(ROAD_SURFACE_COLORS[tier - 1], 0.18)
	castle_mass.z_index = 0
	_road_visual_root.add_child(castle_mass)
	var door_texture := load("res://art/Rift/PNG/Objects_separately/Scull_door_shadow%d.png" % tier) as Texture2D
	var ruin_texture := load("res://art/Rift/PNG/Objects_separately/Ruin_shadow%d_3.png" % tier) as Texture2D
	var crystal_texture := load("res://art/Rift/PNG/Objects_separately/Crystal_shadow%d_3.png" % tier) as Texture2D
	if door_texture != null:
		var gate_sprite := Sprite2D.new()
		gate_sprite.name = "SovereignGate%d" % tier
		gate_sprite.texture = door_texture
		gate_sprite.position = gate_position
		gate_sprite.scale = Vector2.ONE * (1.72 + (float(tier) * 0.16))
		gate_sprite.modulate = Color.WHITE.lerp(ROAD_ACCENT_COLORS[tier - 1], 0.22)
		if global.is_rift_boss_defeated(tier):
			gate_sprite.modulate = Color(0.28, 0.28, 0.32, 0.78)
		gate_sprite.z_index = 0
		_road_visual_root.add_child(gate_sprite)
	for side in [-1.0, 1.0]:
		if ruin_texture != null:
			var tower := Sprite2D.new()
			tower.texture = ruin_texture
			tower.position = gate_position + (normal * side * 76.0) + (incoming * 20.0)
			tower.scale = Vector2.ONE * (1.7 + (float(tier) * 0.18))
			tower.modulate = Color(0.62, 0.62, 0.70, 1.0).lerp(ROAD_ACCENT_COLORS[tier - 1], 0.22)
			tower.z_index = 0
			_road_visual_root.add_child(tower)
		if crystal_texture != null:
			var crystal := Sprite2D.new()
			crystal.texture = crystal_texture
			crystal.position = gate_position + (normal * side * 48.0) - (incoming * 42.0)
			crystal.scale = Vector2.ONE * (1.55 + (float(tier) * 0.14))
			crystal.modulate = ROAD_ACCENT_COLORS[tier - 1].lightened(0.18)
			crystal.z_index = 0
			_road_visual_root.add_child(crystal)
	var return_marker := Marker2D.new()
	return_marker.name = "RiftBossReturn%d" % tier
	return_marker.global_position = gate_area.global_position - (incoming * 124.0)
	add_child(return_marker)
	if global.is_rift_boss_defeated(tier):
		gate_area.set_deferred("monitoring", false)

func _apply_pending_spawn_marker() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var marker_name := global.consume_scene_spawn_marker(String(scene_file_path))
	if marker_name.is_empty():
		return
	var marker := find_child(marker_name, true, false) as Node2D
	if marker != null:
		_player.global_position = marker.global_position
		_player.set("velocity", Vector2.ZERO)

func _generate_procedural_rift_layout() -> void:
	if _ground_layer == null or _cliff_layer == null or _ysort_layer == null:
		return
	if _player == null or not is_instance_valid(_player):
		return
	_clear_runtime_obstacle_layer()
	var ground_tile_lookup := _collect_tile_lookup(_ground_layer, false)
	var cliff_tile_lookup := _collect_tile_lookup(_cliff_layer, false)
	var ground_palette := _collect_tile_palette(_ground_layer, false)
	var ground_base_tile := _collect_dominant_tile_data(_ground_layer)
	var cliff_palette := _collect_tile_palette(_cliff_layer, false)
	if cliff_palette.is_empty():
		cliff_palette = ground_palette
	if ground_palette.is_empty():
		return
	var player_cell := _world_to_map(_ground_layer, _player.global_position)
	var exit_cell := _get_exit_map_cell()
	var generation_rect := _get_rift_generation_rect()
	if generation_rect.size.x <= 0 or generation_rect.size.y <= 0:
		return
	var allowed_lookup := _rect_to_lookup(generation_rect)
	var reserved_lookup: Dictionary = {}
	_mark_disc_within_lookup(reserved_lookup, allowed_lookup, player_cell, PROC_PLAYER_SAFE_RADIUS)
	_mark_disc_within_lookup(reserved_lookup, allowed_lookup, exit_cell, PROC_EXIT_SAFE_RADIUS)
	_mark_corridor_within_lookup(reserved_lookup, allowed_lookup, player_cell, exit_cell, PROC_CORRIDOR_RADIUS)
	_boss_road_cells.clear()
	for tier in range(1, 4):
		var gate_cell := _get_boss_gate_map_cell(tier)
		_mark_disc_within_lookup(reserved_lookup, allowed_lookup, gate_cell, 7)
		var road_cells := _build_curved_road_cells(player_cell, gate_cell, tier, allowed_lookup)
		_boss_road_cells.append(road_cells)
		for road_cell_variant in road_cells:
			var road_cell := road_cell_variant as Vector2i
			_mark_disc_within_lookup(reserved_lookup, allowed_lookup, road_cell, PROC_CORRIDOR_RADIUS)
	_ensure_rift_sea(generation_rect.grow(12))
	var walkable_lookup := _build_path_island_walkable_lookup(allowed_lookup, reserved_lookup, player_cell, exit_cell)
	_rift_walkable_lookup = walkable_lookup
	var boundary_lookup := _build_mountain_wall_lookup(walkable_lookup, allowed_lookup)
	_ground_layer.clear()
	_cliff_layer.clear()
	_ysort_layer.clear()
	for cell in _lookup_keys(walkable_lookup):
		if ground_base_tile.is_empty():
			_paint_cell_from_lookup(_ground_layer, cell, ground_tile_lookup, ground_palette)
		else:
			_paint_cell_data(_ground_layer, cell, ground_base_tile)
	for cell in _lookup_keys(boundary_lookup):
		_paint_cell_from_lookup(_cliff_layer, cell, cliff_tile_lookup, cliff_palette)
	_build_shoreline_collision(walkable_lookup)

func _build_path_island_walkable_lookup(
	allowed_lookup: Dictionary,
	reserved_lookup: Dictionary,
	player_cell: Vector2i,
	exit_cell: Vector2i
) -> Dictionary:
	var walkable_lookup := reserved_lookup.duplicate()
	_mark_disc_within_lookup(walkable_lookup, allowed_lookup, player_cell, 6)
	_mark_disc_within_lookup(walkable_lookup, allowed_lookup, exit_cell, 5)
	for tier in range(1, 4):
		var gate_cell := _get_boss_gate_map_cell(tier)
		_mark_disc_within_lookup(walkable_lookup, allowed_lookup, gate_cell, 8)
		if tier > _boss_road_cells.size():
			continue
		var road_cells := _boss_road_cells[tier - 1] as Array
		for index in range(14, road_cells.size() - 14, 28):
			var road_cell := road_cells[index] as Vector2i
			var plaza_radius := 3 + ((index / 28 + tier) % 2)
			_mark_disc_within_lookup(walkable_lookup, allowed_lookup, road_cell, plaza_radius)
	var coast_noise := FastNoiseLite.new()
	coast_noise.seed = int(_rift_rng.randi())
	coast_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	coast_noise.frequency = 0.16
	for _pass_index in range(1):
		var coast_candidates := _lookup_keys(_build_boundary_lookup(walkable_lookup))
		for cell in coast_candidates:
			if not allowed_lookup.has(cell):
				continue
			if _count_lookup_neighbors(cell, walkable_lookup) < 2:
				continue
			if coast_noise.get_noise_2d(float(cell.x), float(cell.y)) > 0.22:
				walkable_lookup[cell] = true
	return walkable_lookup

func _collect_dominant_tile_data(layer: TileMapLayer) -> Dictionary:
	var counts: Dictionary = {}
	var entries: Dictionary = {}
	for cell in layer.get_used_cells():
		var source_id := layer.get_cell_source_id(cell)
		if source_id < 0:
			continue
		var atlas_coords := layer.get_cell_atlas_coords(cell)
		var alternative_tile := layer.get_cell_alternative_tile(cell)
		var key := "%d|%d|%d|%d" % [source_id, atlas_coords.x, atlas_coords.y, alternative_tile]
		counts[key] = int(counts.get(key, 0)) + 1
		entries[key] = {
			"source_id": source_id,
			"atlas_coords": atlas_coords,
			"alternative_tile": alternative_tile,
		}
	var best_key := ""
	var best_count := -1
	for key_variant in counts.keys():
		var key := String(key_variant)
		if int(counts[key]) > best_count:
			best_key = key
			best_count = int(counts[key])
	return entries.get(best_key, {}) as Dictionary

func _paint_cell_data(layer: TileMapLayer, cell: Vector2i, tile_data: Dictionary) -> void:
	layer.set_cell(
		cell,
		int(tile_data["source_id"]),
		tile_data["atlas_coords"] as Vector2i,
		int(tile_data["alternative_tile"])
	)

func _ensure_rift_sea(ground_rect: Rect2i) -> void:
	if _water_layer == null or _ground_layer == null or ground_rect.size.x <= 0 or ground_rect.size.y <= 0:
		return
	_water_layer.clear()
	if _sea_visual != null and is_instance_valid(_sea_visual):
		_sea_visual.queue_free()
	_sea_visual = Polygon2D.new()
	_sea_visual.name = "RiftSea"
	_sea_visual.z_index = -20
	var top_left_world := _ground_layer.to_global(_ground_layer.map_to_local(ground_rect.position))
	var bottom_right_cell := ground_rect.end - Vector2i.ONE
	var bottom_right_world := _ground_layer.to_global(_ground_layer.map_to_local(bottom_right_cell))
	var tile_half := Vector2(_ground_layer.tile_set.tile_size) * 0.5
	var top_left := _water_layer.to_local(top_left_world) - tile_half
	var bottom_right := _water_layer.to_local(bottom_right_world) + tile_half
	_sea_visual.polygon = PackedVector2Array([
		top_left,
		Vector2(bottom_right.x, top_left.y),
		bottom_right,
		Vector2(top_left.x, bottom_right.y),
	])
	_sea_visual.uv = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0),
	])
	var sea_material := ShaderMaterial.new()
	sea_material.shader = RIFT_SEA_SHADER
	_sea_visual.material = sea_material
	_water_layer.add_child(_sea_visual)

func _build_shoreline_collision(walkable_lookup: Dictionary) -> void:
	if _ground_layer == null or _ground_layer.tile_set == null:
		return
	if _shoreline_collision != null and is_instance_valid(_shoreline_collision):
		_shoreline_collision.queue_free()
	_shoreline_collision = StaticBody2D.new()
	_shoreline_collision.name = "RiftSeaShoreCollision"
	_shoreline_collision.collision_layer = PHYSICS_LAYERS.WORLD
	_shoreline_collision.collision_mask = PHYSICS_LAYERS.ACTORS | PHYSICS_LAYERS.PLAYER
	_ground_layer.add_child(_shoreline_collision)
	var horizontal_edges: Dictionary = {}
	var vertical_edges: Dictionary = {}
	for cell in _lookup_keys(walkable_lookup):
		if not walkable_lookup.has(cell + Vector2i.UP):
			_append_shore_edge(horizontal_edges, cell.y, cell.x)
		if not walkable_lookup.has(cell + Vector2i.DOWN):
			_append_shore_edge(horizontal_edges, cell.y + 1, cell.x)
		if not walkable_lookup.has(cell + Vector2i.LEFT):
			_append_shore_edge(vertical_edges, cell.x, cell.y)
		if not walkable_lookup.has(cell + Vector2i.RIGHT):
			_append_shore_edge(vertical_edges, cell.x + 1, cell.y)
	_create_shore_edge_runs(horizontal_edges, true)
	_create_shore_edge_runs(vertical_edges, false)

func _append_shore_edge(edge_lookup: Dictionary, coordinate: int, value: int) -> void:
	var values: Array = edge_lookup.get(coordinate, [])
	values.append(value)
	edge_lookup[coordinate] = values

func _create_shore_edge_runs(edge_lookup: Dictionary, horizontal: bool) -> void:
	var tile_size := Vector2(_ground_layer.tile_set.tile_size)
	for coordinate_variant in edge_lookup.keys():
		var coordinate := int(coordinate_variant)
		var values: Array = (edge_lookup[coordinate] as Array).duplicate()
		values.sort()
		if values.is_empty():
			continue
		var run_start := int(values[0])
		var run_end := run_start
		for index in range(1, values.size() + 1):
			var closes_run := index >= values.size() or int(values[index]) != run_end + 1
			if closes_run:
				_add_shore_collision_shape(coordinate, run_start, run_end, horizontal, tile_size)
				if index < values.size():
					run_start = int(values[index])
					run_end = run_start
			else:
				run_end = int(values[index])

func _add_shore_collision_shape(coordinate: int, run_start: int, run_end: int, horizontal: bool, tile_size: Vector2) -> void:
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	if horizontal:
		var first_center := _ground_layer.map_to_local(Vector2i(run_start, coordinate))
		var last_center := _ground_layer.map_to_local(Vector2i(run_end, coordinate))
		collision.position = Vector2((first_center.x + last_center.x) * 0.5, first_center.y - (tile_size.y * 0.5))
		shape.size = Vector2(absf(last_center.x - first_center.x) + tile_size.x + 4.0, 6.0)
	else:
		var first_center := _ground_layer.map_to_local(Vector2i(coordinate, run_start))
		var last_center := _ground_layer.map_to_local(Vector2i(coordinate, run_end))
		collision.position = Vector2(first_center.x - (tile_size.x * 0.5), (first_center.y + last_center.y) * 0.5)
		shape.size = Vector2(6.0, absf(last_center.y - first_center.y) + tile_size.y + 4.0)
	collision.shape = shape
	_shoreline_collision.add_child(collision)

func _clear_runtime_obstacle_layer() -> void:
	if _runtime_obstacle_layer != null and is_instance_valid(_runtime_obstacle_layer):
		_runtime_obstacle_layer.queue_free()
	_runtime_obstacle_layer = null

func _collect_layer_cells(layer: TileMapLayer, collidable_only: bool) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if layer == null:
		return cells
	for cell in layer.get_used_cells():
		if collidable_only and not _layer_cell_has_collision(layer, cell):
			continue
		cells.append(cell)
	return cells

func _collect_tile_palette(layer: TileMapLayer, collidable_only: bool) -> Array[Dictionary]:
	var palette: Array[Dictionary] = []
	var seen: Dictionary = {}
	if layer == null:
		return palette
	for cell in layer.get_used_cells():
		if collidable_only and not _layer_cell_has_collision(layer, cell):
			continue
		var source_id := layer.get_cell_source_id(cell)
		if source_id == -1:
			continue
		var atlas_coords := layer.get_cell_atlas_coords(cell)
		var alternative_tile := layer.get_cell_alternative_tile(cell)
		var key := "%s|%s|%s|%s" % [source_id, atlas_coords.x, atlas_coords.y, alternative_tile]
		if seen.has(key):
			continue
		seen[key] = true
		palette.append({
			"source_id": source_id,
			"atlas_coords": atlas_coords,
			"alternative_tile": alternative_tile
			})
	return palette

func _collect_tile_lookup(layer: TileMapLayer, collidable_only: bool) -> Dictionary:
	var lookup: Dictionary = {}
	if layer == null:
		return lookup
	for cell in layer.get_used_cells():
		if collidable_only and not _layer_cell_has_collision(layer, cell):
			continue
		var source_id := layer.get_cell_source_id(cell)
		if source_id == -1:
			continue
		lookup[cell] = {
			"source_id": source_id,
			"atlas_coords": layer.get_cell_atlas_coords(cell),
			"alternative_tile": layer.get_cell_alternative_tile(cell)
		}
	return lookup

func _paint_cell_from_lookup(layer: TileMapLayer, cell: Vector2i, tile_lookup: Dictionary, fallback_palette: Array[Dictionary]) -> void:
	if tile_lookup.has(cell):
		var tile_data := tile_lookup[cell] as Dictionary
		layer.set_cell(
			cell,
			int(tile_data["source_id"]),
			tile_data["atlas_coords"] as Vector2i,
			int(tile_data["alternative_tile"])
		)
		return
	if fallback_palette.is_empty():
		return
	var fallback_tile := fallback_palette[0]
	layer.set_cell(
		cell,
		int(fallback_tile["source_id"]),
		fallback_tile["atlas_coords"] as Vector2i,
		int(fallback_tile["alternative_tile"])
	)

func _paint_cell_from_palette(layer: TileMapLayer, cell: Vector2i, palette: Array[Dictionary]) -> void:
	if layer == null or palette.is_empty():
		return
	var tile_data := palette[_rift_rng.randi_range(0, palette.size() - 1)]
	layer.set_cell(
		cell,
		int(tile_data["source_id"]),
		tile_data["atlas_coords"] as Vector2i,
		int(tile_data["alternative_tile"])
	)

func _cells_to_lookup(cells: Array[Vector2i]) -> Dictionary:
	var lookup: Dictionary = {}
	for cell in cells:
		lookup[cell] = true
	return lookup

func _rect_to_lookup(rect: Rect2i) -> Dictionary:
	var lookup: Dictionary = {}
	if rect.size.x <= 0 or rect.size.y <= 0:
		return lookup
	for y in range(rect.position.y, rect.position.y + rect.size.y):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			lookup[Vector2i(x, y)] = true
	return lookup

func _layer_cell_has_collision(layer: TileMapLayer, cell: Vector2i) -> bool:
	if layer == null:
		return false
	var tile_data := layer.get_cell_tile_data(cell)
	if tile_data == null:
		return false
	return tile_data.get_collision_polygons_count(0) > 0

func _world_to_map(layer: TileMapLayer, world_position: Vector2) -> Vector2i:
	return layer.local_to_map(layer.to_local(world_position))

func _get_exit_map_cell() -> Vector2i:
	var exit_shape := get_node_or_null("water/ground/cliff/ysort/forrest_transition_point/CollisionShape2D") as CollisionShape2D
	if exit_shape == null or _ground_layer == null:
		return Vector2i.ZERO
	return _world_to_map(_ground_layer, exit_shape.global_position)

func _get_rift_generation_rect() -> Rect2i:
	if _ground_layer == null:
		return Rect2i()
	var water_layer := _water_layer
	if water_layer == null:
		water_layer = get_node_or_null("water") as TileMapLayer
	var source_rect := Rect2i()
	if water_layer != null:
		source_rect = water_layer.get_used_rect()
	if source_rect.size.x <= 0 or source_rect.size.y <= 0:
		source_rect = _ground_layer.get_used_rect().grow(18)
	if source_rect.size.x <= 0 or source_rect.size.y <= 0:
		return Rect2i()
	if water_layer == null:
		return source_rect.grow(-PROC_MOUNTAIN_MARGIN)
	var source_corners: Array[Vector2i] = [
		source_rect.position,
		source_rect.position + Vector2i(source_rect.size.x - 1, 0),
		source_rect.position + Vector2i(0, source_rect.size.y - 1),
		source_rect.position + source_rect.size - Vector2i.ONE
	]
	var min_cell := Vector2i(2147483647, 2147483647)
	var max_cell := Vector2i(-2147483647, -2147483647)
	for corner in source_corners:
		var world_point := water_layer.to_global(water_layer.map_to_local(corner))
		var mapped := _world_to_map(_ground_layer, world_point)
		min_cell.x = mini(min_cell.x, mapped.x)
		min_cell.y = mini(min_cell.y, mapped.y)
		max_cell.x = maxi(max_cell.x, mapped.x)
		max_cell.y = maxi(max_cell.y, mapped.y)
	var rect := Rect2i(min_cell, (max_cell - min_cell) + Vector2i.ONE).grow(-PROC_MOUNTAIN_MARGIN)
	for tier in range(1, 4):
		var gate_cell := _get_boss_gate_map_cell(tier)
		var gate_rect := Rect2i(gate_cell - Vector2i(10, 10), Vector2i(21, 21))
		rect = rect.merge(gate_rect)
	return rect

func _mark_disc_within_lookup(lookup: Dictionary, allowed_lookup: Dictionary, center: Vector2i, radius: int) -> void:
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			var cell := Vector2i(x, y)
			if not allowed_lookup.has(cell):
				continue
			if cell.distance_to(center) > float(radius) + 0.35:
				continue
			lookup[cell] = true

func _mark_corridor_within_lookup(lookup: Dictionary, allowed_lookup: Dictionary, from_cell: Vector2i, to_cell: Vector2i, radius: int) -> void:
	var current := from_cell
	_mark_disc_within_lookup(lookup, allowed_lookup, current, radius)
	while current != to_cell:
		var next_step := current
		if current.y != to_cell.y:
			next_step.y += signi(to_cell.y - current.y)
		elif current.x != to_cell.x:
			next_step.x += signi(to_cell.x - current.x)
		current = next_step
		_mark_disc_within_lookup(lookup, allowed_lookup, current, radius)

func _build_mountain_walkable_lookup(
	generation_rect: Rect2i,
	allowed_lookup: Dictionary,
	reserved_lookup: Dictionary,
	player_cell: Vector2i,
	exit_cell: Vector2i
) -> Dictionary:
	var walkable_lookup: Dictionary = {}
	var rect_center := generation_rect.position + Vector2i(
		int(generation_rect.size.x * 0.5),
		int(generation_rect.size.y * 0.5)
	)
	var anchor_center := Vector2(
		(float(rect_center.x) * 0.58) + (float(player_cell.x + exit_cell.x) * 0.21),
		(float(rect_center.y) * 0.58) + (float(player_cell.y + exit_cell.y) * 0.21)
	)
	var radius_x := maxf(float(generation_rect.size.x) * _rift_rng.randf_range(PROC_MOUNTAIN_RADIUS_X_MIN, PROC_MOUNTAIN_RADIUS_X_MAX), 12.0)
	var radius_y := maxf(float(generation_rect.size.y) * _rift_rng.randf_range(PROC_MOUNTAIN_RADIUS_Y_MIN, PROC_MOUNTAIN_RADIUS_Y_MAX), 10.0)
	var lobe_centers: Array[Vector2] = []
	for index in range(4):
		var angle := (TAU * float(index) / 4.0) + _rift_rng.randf_range(-0.42, 0.42)
		var offset := Vector2(cos(angle) * radius_x * _rift_rng.randf_range(0.42, 0.70), sin(angle) * radius_y * _rift_rng.randf_range(0.38, 0.64))
		lobe_centers.append(anchor_center + offset)
	var macro_noise := FastNoiseLite.new()
	macro_noise.seed = int(_rift_rng.randi())
	macro_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	macro_noise.frequency = 0.08
	macro_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	macro_noise.fractal_octaves = 3
	macro_noise.fractal_gain = 0.55
	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = int(_rift_rng.randi())
	detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	detail_noise.frequency = 0.17
	for cell in _lookup_keys(allowed_lookup):
		var point := Vector2(cell.x, cell.y)
		var normalized := Vector2((point.x - anchor_center.x) / radius_x, (point.y - anchor_center.y) / radius_y)
		var mountain_strength := 1.0 - normalized.length()
		for lobe_center in lobe_centers:
			var lobe_normalized := Vector2((point.x - lobe_center.x) / (radius_x * 0.58), (point.y - lobe_center.y) / (radius_y * 0.58))
			mountain_strength = maxf(mountain_strength, 0.84 - lobe_normalized.length())
		mountain_strength += macro_noise.get_noise_2d(point.x, point.y) * 0.15
		mountain_strength += detail_noise.get_noise_2d(point.x * 1.7, point.y * 1.7) * 0.05
		var corridor_pull := 1.0 - minf(_distance_to_line_cell(cell, player_cell, exit_cell) / maxf(float(PROC_CORRIDOR_RADIUS + 5), 1.0), 1.0)
		mountain_strength += corridor_pull * 0.05
		if mountain_strength > PROC_MOUNTAIN_THRESHOLD:
			walkable_lookup[cell] = true
	for cell in _lookup_keys(reserved_lookup):
		walkable_lookup[cell] = true
	return _prune_sparse_walkable_cells(walkable_lookup, reserved_lookup)

func _build_mountain_wall_lookup(walkable_lookup: Dictionary, allowed_lookup: Dictionary) -> Dictionary:
	var wall_lookup := _build_boundary_lookup(walkable_lookup)
	wall_lookup = _expand_lookup(wall_lookup, allowed_lookup, _rift_rng.randi_range(PROC_MOUNTAIN_WALL_THICKNESS_MIN, PROC_MOUNTAIN_WALL_THICKNESS_MAX))
	for cell in _lookup_keys(walkable_lookup):
		wall_lookup.erase(cell)
	return wall_lookup

func _expand_lookup(source_lookup: Dictionary, allowed_lookup: Dictionary, layers: int) -> Dictionary:
	var expanded: Dictionary = {}
	for cell in _lookup_keys(source_lookup):
		expanded[cell] = true
	for _layer_index in range(layers):
		var next_lookup := expanded.duplicate()
		for cell in _lookup_keys(expanded):
			for direction in PROC_NEIGHBOR_DIRECTIONS:
				var neighbor := cell + direction
				if not allowed_lookup.has(neighbor):
					continue
				next_lookup[neighbor] = true
		expanded = next_lookup
	return expanded

func _prune_sparse_walkable_cells(walkable_lookup: Dictionary, reserved_lookup: Dictionary) -> Dictionary:
	var pruned := walkable_lookup.duplicate()
	for _pass_index in range(2):
		var to_remove: Array[Vector2i] = []
		for cell in _lookup_keys(pruned):
			if reserved_lookup.has(cell):
				continue
			if _count_lookup_neighbors(cell, pruned) >= 2:
				continue
			to_remove.append(cell)
		for cell in to_remove:
			pruned.erase(cell)
	return pruned

func _distance_to_line_cell(cell: Vector2i, start: Vector2i, finish: Vector2i) -> float:
	var point := Vector2(cell.x, cell.y)
	var from := Vector2(start.x, start.y)
	var to := Vector2(finish.x, finish.y)
	var segment := to - from
	var length_squared := segment.length_squared()
	if length_squared <= 0.0001:
		return point.distance_to(from)
	var t := clampf((point - from).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(from + segment * t)

func _grow_walkable_floor(base_floor_lookup: Dictionary, walkable_lookup: Dictionary, target_walkable_cells: int) -> void:
	var branch_count := _rift_rng.randi_range(PROC_FLOOR_BRANCHES_MIN, PROC_FLOOR_BRANCHES_MAX)
	for _branch_index in range(branch_count):
		if walkable_lookup.size() >= target_walkable_cells:
			break
		var start_options := _lookup_keys(walkable_lookup)
		if start_options.is_empty():
			break
		var current := start_options[_rift_rng.randi_range(0, start_options.size() - 1)]
		var steps := _rift_rng.randi_range(PROC_FLOOR_STEPS_MIN, PROC_FLOOR_STEPS_MAX)
		for _step_index in range(steps):
			if walkable_lookup.size() >= target_walkable_cells:
				return
			var radius := _rift_rng.randi_range(PROC_FLOOR_RADIUS_MIN, PROC_FLOOR_RADIUS_MAX)
			_mark_disc_within_lookup(walkable_lookup, base_floor_lookup, current, radius)
			var moved := false
			for _attempt in range(6):
				var direction := PROC_NEIGHBOR_DIRECTIONS[_rift_rng.randi_range(0, PROC_NEIGHBOR_DIRECTIONS.size() - 1)]
				var next_cell := current + direction
				if not base_floor_lookup.has(next_cell):
					continue
				current = next_cell
				moved = true
				break
			if not moved:
				break

func _build_boundary_lookup(walkable_lookup: Dictionary) -> Dictionary:
	var boundary_lookup: Dictionary = {}
	for cell in _lookup_keys(walkable_lookup):
		for direction in PROC_NEIGHBOR_DIRECTIONS:
			var neighbor := cell + direction
			if walkable_lookup.has(neighbor):
				continue
			boundary_lookup[neighbor] = true
	return boundary_lookup

func _lookup_keys(lookup: Dictionary) -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	for key in lookup.keys():
		if key is Vector2i:
			keys.append(key as Vector2i)
	return keys

func _count_lookup_neighbors(cell: Vector2i, lookup: Dictionary) -> int:
	var neighbors := 0
	for direction in PROC_NEIGHBOR_DIRECTIONS:
		if lookup.has(cell + direction):
			neighbors += 1
	return neighbors

func _count_open_neighbors(cell: Vector2i, floor_lookup: Dictionary, blocked_lookup: Dictionary, reserved_lookup: Dictionary) -> int:
	var neighbors := 0
	for direction in PROC_NEIGHBOR_DIRECTIONS:
		var neighbor := cell + direction
		if not floor_lookup.has(neighbor):
			continue
		if blocked_lookup.has(neighbor) or reserved_lookup.has(neighbor):
			continue
		neighbors += 1
	return neighbors

func _build_obstacle_blob(
	candidate_cells: Array[Vector2i],
	floor_lookup: Dictionary,
	static_blocked_lookup: Dictionary,
	reserved_lookup: Dictionary,
	obstacle_lookup: Dictionary
) -> Array[Vector2i]:
	if candidate_cells.is_empty():
		return []
	var blob_lookup: Dictionary = {}
	var center := candidate_cells[_rift_rng.randi_range(0, candidate_cells.size() - 1)]
	var current := center
	var steps := _rift_rng.randi_range(PROC_BLOB_STEPS_MIN, PROC_BLOB_STEPS_MAX)
	for _i in range(steps):
		var radius := _rift_rng.randi_range(PROC_BLOB_RADIUS_MIN, PROC_BLOB_RADIUS_MAX)
		for y in range(current.y - radius, current.y + radius + 1):
			for x in range(current.x - radius, current.x + radius + 1):
				var cell := Vector2i(x, y)
				if not floor_lookup.has(cell):
					continue
				if static_blocked_lookup.has(cell) or obstacle_lookup.has(cell) or reserved_lookup.has(cell):
					continue
				if cell.distance_to(current) > float(radius) + 0.1:
					continue
				if _count_open_neighbors(cell, floor_lookup, static_blocked_lookup, reserved_lookup) < 2:
					continue
				blob_lookup[cell] = true
		current += PROC_NEIGHBOR_DIRECTIONS[_rift_rng.randi_range(0, PROC_NEIGHBOR_DIRECTIONS.size() - 1)]
	var blob: Array[Vector2i] = []
	for cell in blob_lookup.keys():
		blob.append(cell)
	return blob

func _path_exists_between_points(
	floor_lookup: Dictionary,
	static_blocked_lookup: Dictionary,
	obstacle_lookup: Dictionary,
	proposed_blob: Array[Vector2i],
	start: Vector2i,
	goal: Vector2i
) -> bool:
	if not floor_lookup.has(start) or not floor_lookup.has(goal):
		return false
	var proposed_lookup := _cells_to_lookup(proposed_blob)
	if static_blocked_lookup.has(start) or static_blocked_lookup.has(goal):
		return false
	if obstacle_lookup.has(start) or obstacle_lookup.has(goal):
		return false
	if proposed_lookup.has(start) or proposed_lookup.has(goal):
		return false
	var queue: Array[Vector2i] = [start]
	var visited: Dictionary = {start: true}
	var queue_index := 0
	while queue_index < queue.size():
		var current := queue[queue_index]
		queue_index += 1
		if current == goal:
			return true
		for direction in PROC_NEIGHBOR_DIRECTIONS:
			var neighbor := current + direction
			if visited.has(neighbor) or not floor_lookup.has(neighbor):
				continue
			if static_blocked_lookup.has(neighbor) or obstacle_lookup.has(neighbor) or proposed_lookup.has(neighbor):
				continue
			visited[neighbor] = true
			queue.append(neighbor)
	return false
