extends Node2D

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")

const RIMURU_TRIAL_MIN_LEVEL := 4
const FORREST_ATMO_SHADER_PATH := "res://shaders/forrest_atmosphere.gdshader"
const FORREST_NIGHT_ATMO_SHADER_PATH := "res://shaders/forrest_night_atmosphere.gdshader"
const FOLIAGE_WIND_SHADER := preload("res://shaders/foliage_wind.gdshader")
const FORREST_MUSIC_PATHS: Array[String] = [
	"res://music/Forrest.mp3",
	"res://music/forrest.mp3"
]
const FORREST_MUSIC_VOLUME_DB := -12.0
const FIREFLY_LIGHT_COUNT := 8
const FIREFLY_LIGHT_RADIUS := 38.0
const NIGHT_REVEAL_POINT_LIMIT := 24
const CLIFF_MASK_PADDING_CELLS := 2
const WILDLIFE_SCENE := preload("res://scenes/Wildlife/wildlife_animal.tscn")
const DEER_RESPAWN_INTERVAL := 18.0
const TARGET_DEER_COUNT := 4

var _hint_layer: CanvasLayer
var _hint_label: Label
var _hint_timer: Timer
var _level_gate_cooldown_until: float = 0.0
var _rift_purchase_confirm_until: float = -1.0
var _player: Node2D
var _spawn_root: Node2D
var _schild_node: Node2D
var _schild_bubble_root: Node2D
var _schild_bubble_panel: PanelContainer
var _schild_bubble_label: Label
var _schild_bubble_tail: Polygon2D
var _schild_hint_elapsed: float = 0.0
var _schild_hint_in_range_prev: bool = false
var _leaf_texture: Texture2D
var _firefly_texture: Texture2D
var _firefly_light_texture: Texture2D
var _firefly_root: Node2D
var _firefly_far: GPUParticles2D
var _firefly_near: GPUParticles2D
var _firefly_light_root: Node2D
var _firefly_lights: Array[PointLight2D] = []
var _firefly_light_base_offsets: Array[Vector2] = []
var _firefly_light_motion: Array[Vector2] = []
var _firefly_light_phase: Array[float] = []
var _firefly_light_speed: Array[float] = []
var _firefly_spawn_half_extents: Vector2 = Vector2(480.0, 180.0)
var _firefly_visibility: float = 0.0
var _rain_texture: Texture2D
var _autumn_root: Node2D
var _leaf_far: GPUParticles2D
var _leaf_near: GPUParticles2D
var _atmo_layer: CanvasLayer
var _atmo_rect: ColorRect
var _atmo_material: ShaderMaterial
var _atmo_day_shader: Shader
var _atmo_night_shader: Shader
var _atmo_using_night_shader: bool = false
var _foliage_wind_material: ShaderMaterial
var _night_reveal_points := PackedVector3Array()
var _ground_tilemap: TileMapLayer
var _cliff_tilemap: TileMapLayer
var _cliff_mask_texture: Texture2D
var _cliff_mask_origin: Vector2 = Vector2.ZERO
var _cliff_mask_world_size: Vector2 = Vector2.ONE
var _fog_flow_offset: Vector2 = Vector2.ZERO
var _storm_root: Node2D
var _rain_far: GPUParticles2D
var _rain_near: GPUParticles2D
var _day_cycle_elapsed: float = 0.0
var _weather_cloud: float = 0.0
var _weather_mist: float = 0.0
var _weather_rain: float = 0.0
var _weather_wind: float = 0.18
var _weather_heat: float = 0.0
var _weather_storm: float = 0.0
var _wildlife_rng := RandomNumberGenerator.new()
var _spawned_wildlife: Array[Node2D] = []
var _deer_respawn_cooldown: float = DEER_RESPAWN_INTERVAL

@export var schild_hint_distance: float = 130.0
@export var schild_hint_duration: float = 10.0

func _ready() -> void:
	global.play_background_music_candidates(FORREST_MUSIC_PATHS, FORREST_MUSIC_VOLUME_DB)
	_day_cycle_elapsed = global.world_day_cycle_elapsed_seconds
	_setup_atmosphere_overlay()
	_setup_path_lock_hint()
	_wildlife_rng.randomize()
	_player = get_node_or_null("ground/cliff/ysort/player")
	_ensure_spawn_root()
	call_deferred("_spawn_initial_wildlife")
	_apply_pending_spawn_marker()
	_setup_terrain_visibility_data()
	_setup_foliage_wind()
	_setup_autumn_leaves()
	_setup_fireflies()
	_setup_storm_rain()
	_update_weather_cycle(0.0, true)
	_setup_schild_hint()
	var viewport := get_viewport()
	if viewport != null:
		var resize_call := Callable(self, "_on_viewport_resized")
		if not viewport.size_changed.is_connected(resize_call):
			viewport.size_changed.connect(resize_call)
	_on_viewport_resized()
	_update_day_night_cycle(0.0)

func _ensure_spawn_root() -> void:
	var ysort_root := get_node_or_null("ground/cliff/ysort") as Node2D
	if ysort_root == null:
		return
	if ysort_root.has_node("runtime_spawns"):
		_spawn_root = ysort_root.get_node("runtime_spawns") as Node2D
	else:
		_spawn_root = Node2D.new()
		_spawn_root.name = "runtime_spawns"
		ysort_root.add_child(_spawn_root)

func _setup_foliage_wind() -> void:
	var foliage_layer := get_node_or_null("ground/cliff/ysort") as TileMapLayer
	if foliage_layer == null:
		return
	# The tile layer previously inherited its parent's material, which prevented
	# the foliage shader from ever being drawn.
	foliage_layer.use_parent_material = false
	_foliage_wind_material = ShaderMaterial.new()
	_foliage_wind_material.shader = FOLIAGE_WIND_SHADER
	_foliage_wind_material.set_shader_parameter("wind_strength", _weather_wind)
	foliage_layer.material = _foliage_wind_material

func _spawn_initial_wildlife() -> void:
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
			continue
		var animal_instance := WILDLIFE_SCENE.instantiate()
		if animal_instance == null or not (animal_instance is Node2D):
			continue
		var animal_node := animal_instance as Node2D
		animal_node.global_position = spawn_position
		_spawn_root.add_child(animal_node)
		if animal_node.has_method("configure_animal"):
			animal_node.call("configure_animal", kind_value, _player)
		_spawned_wildlife.append(animal_node)

func _pick_wildlife_spawn_position_for_kind(kind_value: StringName) -> Vector2:
	if _player == null or not is_instance_valid(_player):
		return Vector2.ZERO
	var min_distance := 180.0
	var max_distance := 520.0
	var attempts := 40
	if kind_value == &"fox":
		min_distance = 120.0
		max_distance = 320.0
		attempts = 56
	elif kind_value == &"deer":
		min_distance = 220.0
		max_distance = 430.0
		attempts = 44
	elif kind_value == &"turkey":
		min_distance = 200.0
		max_distance = 360.0
		attempts = 36
	for _i in range(attempts):
		var angle := _wildlife_rng.randf_range(0.0, TAU)
		var distance := _wildlife_rng.randf_range(min_distance, max_distance)
		var candidate := _player.global_position + Vector2.RIGHT.rotated(angle) * distance
		if _is_wildlife_position_free(candidate):
			return candidate
	return Vector2.ZERO

func _is_wildlife_position_free(pos: Vector2) -> bool:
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

func _cleanup_wildlife_array() -> void:
	var alive_wildlife: Array[Node2D] = []
	for e in _spawned_wildlife:
		if e != null and is_instance_valid(e) and e.is_inside_tree():
			alive_wildlife.append(e)
	_spawned_wildlife = alive_wildlife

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

func _apply_pending_spawn_marker() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var marker_name := global.consume_scene_spawn_marker(String(scene_file_path))
	if marker_name.is_empty():
		return
	var marker := find_child(marker_name, true, false) as Node2D
	if marker == null:
		return
	var marker_collision := marker.get_node_or_null("CollisionShape2D") as Node2D
	_player.global_position = marker_collision.global_position if marker_collision != null else marker.global_position
	_player.set("velocity", Vector2.ZERO)
	global.current_scene = global.SceneType.FORREST

func _process(delta: float) -> void:
	_update_weather_cycle(delta)
	_update_day_night_cycle(delta)
	_fog_flow_offset += Vector2(0.055, -0.028) * delta
	if _atmo_material != null:
		_atmo_material.set_shader_parameter("flow_offset", _fog_flow_offset)
	_update_atmosphere_overlay()
	_update_schild_hint(delta)
	_update_wildlife_respawns(delta)

func _on_transition_point_path_1_body_entered(body: Node2D) -> void:
	if body == null or body.name != "player":
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _level_gate_cooldown_until:
		return
	global.in_rimuru_trial = false
	if not global.rimuru_trial_completed:
		if _get_player_level(body) < RIMURU_TRIAL_MIN_LEVEL:
			global.queue_tutorial_text("Reach level 4 to enter this realm.")
			_show_path_lock_hint("Reach level 4 to enter this realm.")
			_level_gate_cooldown_until = now + 0.45
			_bounce_player_from_gate.call_deferred(body, "transition_point_path_1")
			global.transition_scene = false
			return
		global.transition_scene = true
		global.in_rimuru_trial = true
		get_tree().call_deferred("change_scene_to_file", "res://scenes/World/rimuru_trial.tscn")
		return
	if not global.rimuru_phase3_defeated:
		global.rimuru_phase3_defeated = true
	global.transition_scene = true
	global.transition_with_loading("res://scenes/World/path_1.tscn")

func _on_transition_point_path_1_body_exited(body: Node2D) -> void:
	if body != null and body.name == "player":
		global.transition_scene = false

func _on_transition_point_path_2_body_entered(body: Node2D) -> void:
	if body == null or body.name != "player":
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _level_gate_cooldown_until:
		return
	if global.is_transition_in_progress():
		_level_gate_cooldown_until = now + 0.45
		return
	if not global.has_reached_rift_requirement():
		_level_gate_cooldown_until = now + 0.45
		_show_path_lock_hint("Reach Dungeon Floor %d to enter %s." % [global.RIFT_REQUIRED_DUNGEON_FLOOR, global.FOGGY_COAST_NAME])
		_bounce_player_from_gate(body, "transition_point_path_2")
		return
	var rift_cooldown_remaining := global.get_rift_cooldown_remaining_seconds()
	if rift_cooldown_remaining > 0:
		_level_gate_cooldown_until = now + 0.45
		var buy_cost := global.get_next_rift_buy_cost()
		var remaining_text := _format_duration_mm_ss(rift_cooldown_remaining)
		if buy_cost > 0 and body.has_method("get_coins") and body.has_method("spend_coins"):
			var player_coins := int(body.call("get_coins"))
			if now <= _rift_purchase_confirm_until and player_coins >= buy_cost:
				if bool(body.call("spend_coins", buy_cost)):
					_rift_purchase_confirm_until = -1.0
					if global.begin_rift_session(true):
						global.transition_scene = true
						global.transition_with_loading(global.WARP_SCENE_RIFT_PATH_2)
						return
			if player_coins >= buy_cost:
				_rift_purchase_confirm_until = now + 3.0
				_show_path_lock_hint("Foggy cooldown %s. Touch again within 3s to buy 10m for %d coins." % [remaining_text, buy_cost])
			else:
				_show_path_lock_hint("Foggy cooldown %s. Need %d coins for a 10m entry." % [remaining_text, buy_cost])
		else:
			_show_path_lock_hint("Foggy cooldown %s. Wait for it to stabilize." % remaining_text)
		_bounce_player_from_gate(body, "transition_point_path_2")
		return
	_level_gate_cooldown_until = now + 0.45
	_rift_purchase_confirm_until = -1.0
	if not global.begin_rift_session(false):
		_show_path_lock_hint("The Foggy is unstable right now.")
		_bounce_player_from_gate(body, "transition_point_path_2")
		return
	global.transition_scene = true
	global.transition_with_loading(global.WARP_SCENE_RIFT_PATH_2)

func _on_transition_point_path_2_body_exited(body: Node2D) -> void:
	if body != null and body.name == "player":
		global.transition_scene = false

func change_scene() -> void:
	if global.transition_scene != true:
		return
	if global.current_scene == global.SceneType.FORREST:
		global.transition_with_loading("res://scenes/World/path_1.tscn")
		global.finish_changescenes()

func _setup_path_lock_hint() -> void:
	_hint_layer = CanvasLayer.new()
	_hint_layer.layer = 40
	add_child(_hint_layer)

	_hint_label = Label.new()
	_hint_label.anchor_left = 0.5
	_hint_label.anchor_right = 0.5
	_hint_label.anchor_top = 0.0
	_hint_label.anchor_bottom = 0.0
	_hint_label.offset_left = -230
	_hint_label.offset_right = 230
	_hint_label.offset_top = 82
	_hint_label.offset_bottom = 122
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.visible = false
	_hint_layer.add_child(_hint_label)

	_hint_timer = Timer.new()
	_hint_timer.one_shot = true
	_hint_timer.wait_time = 2.0
	add_child(_hint_timer)
	_hint_timer.timeout.connect(_on_hint_timeout)

func _show_path_lock_hint(text: String) -> void:
	if _hint_label == null or _hint_timer == null:
		return
	_hint_label.text = text
	_hint_label.modulate = Color(1.0, 0.84, 0.64, 0.95)
	_hint_label.visible = true
	_hint_timer.start()

func _on_hint_timeout() -> void:
	if _hint_label != null:
		_hint_label.visible = false

func _get_player_level(body: Node2D) -> int:
	if body == null:
		return 1
	var level_value: Variant = body.get("level")
	if level_value == null:
		return 1
	return int(level_value)

func _bounce_player_from_gate(body: Node2D, gate_name: String = "transition_point_path_1") -> void:
	if body == null or not is_instance_valid(body):
		return
	if gate_name == "transition_point_path_2":
		var kickback_shape := find_child("kickback_point", true, false) as Node2D
		if kickback_shape != null:
			var kickback_collision := kickback_shape.get_node_or_null("CollisionShape2D") as Node2D
			body.global_position = kickback_collision.global_position if kickback_collision != null else kickback_shape.global_position
			body.set("velocity", Vector2.ZERO)
			return
	var gate_center := global_position
	var gate_node := find_child(gate_name, true, false) as Node2D
	if gate_node != null:
		var gate_collision := gate_node.get_node_or_null("CollisionShape2D") as Node2D
		gate_center = gate_collision.global_position if gate_collision != null else gate_node.global_position
	var away := (body.global_position - gate_center).normalized()
	if away == Vector2.ZERO:
		away = Vector2.LEFT
	body.global_position += away * 148.0
	body.set("velocity", Vector2.ZERO)

func _format_duration_mm_ss(total_seconds: int) -> String:
	var safe_seconds := maxi(0, total_seconds)
	var minutes := safe_seconds / 60
	var seconds := safe_seconds % 60
	return "%02d:%02d" % [minutes, seconds]

func _setup_schild_hint() -> void:
	_schild_node = _find_schild_node()
	if _schild_node == null:
		return
	_schild_bubble_root = Node2D.new()
	_schild_bubble_root.name = "SchildBubble"
	var bubble_anchor := Vector2(0.0, -10.0)
	var collision_node := _schild_node.get_node_or_null("CollisionShape2D") as Node2D
	if collision_node != null:
		bubble_anchor = collision_node.position + Vector2(0.0, -10.0)
	_schild_bubble_root.position = bubble_anchor
	_schild_bubble_root.visible = false
	_schild_bubble_root.modulate.a = 0.0
	_schild_bubble_root.scale = Vector2(0.92, 0.92)
	_schild_node.add_child(_schild_bubble_root)

	var mini_bubble_1 := Polygon2D.new()
	mini_bubble_1.polygon = _make_circle_polygon(7.0, 18)
	mini_bubble_1.color = Color(1.0, 1.0, 1.0, 0.93)
	mini_bubble_1.position = Vector2(-14.0, -2.0)
	_schild_bubble_root.add_child(mini_bubble_1)

	var mini_bubble_2 := Polygon2D.new()
	mini_bubble_2.polygon = _make_circle_polygon(5.0, 16)
	mini_bubble_2.color = Color(1.0, 1.0, 1.0, 0.9)
	mini_bubble_2.position = Vector2(-24.0, 8.0)
	_schild_bubble_root.add_child(mini_bubble_2)

	_schild_bubble_tail = Polygon2D.new()
	_schild_bubble_tail.polygon = _make_smooth_tail_polygon(10.0, 16.0, 12)
	_schild_bubble_tail.color = Color(1.0, 1.0, 1.0, 0.96)
	_schild_bubble_tail.position = Vector2(0.0, -4.0)
	_schild_bubble_root.add_child(_schild_bubble_tail)

	_schild_bubble_panel = PanelContainer.new()
	_schild_bubble_panel.position = Vector2(-158.0, -70.0)
	_schild_bubble_panel.size = Vector2(316.0, 70.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.97)
	style.border_color = Color(0.84, 0.84, 0.84, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(28)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.22)
	style.shadow_size = 8
	_schild_bubble_panel.add_theme_stylebox_override("panel", style)
	_schild_bubble_root.add_child(_schild_bubble_panel)

	var margins := MarginContainer.new()
	margins.anchor_right = 1.0
	margins.anchor_bottom = 1.0
	margins.offset_left = 12.0
	margins.offset_top = 8.0
	margins.offset_right = -12.0
	margins.offset_bottom = -8.0
	_schild_bubble_panel.add_child(margins)

	_schild_bubble_label = Label.new()
	_schild_bubble_label.anchor_right = 1.0
	_schild_bubble_label.anchor_bottom = 1.0
	_schild_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_schild_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_schild_bubble_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_schild_bubble_label.add_theme_font_size_override("font_size", 16)
	_schild_bubble_label.add_theme_color_override("font_color", Color(0.14, 0.14, 0.14, 1.0))
	_schild_bubble_label.text = "Enter the Skill Tree and buy a core."
	margins.add_child(_schild_bubble_label)

func _update_schild_hint(delta: float) -> void:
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
	var should_show := false
	var in_range := _player.global_position.distance_to(_schild_node.global_position) <= schild_hint_distance
	if in_range:
		if not _schild_hint_in_range_prev:
			_schild_hint_elapsed = 0.0
		_schild_hint_elapsed += delta
		should_show = _schild_hint_elapsed <= maxf(0.1, schild_hint_duration)
	else:
		_schild_hint_elapsed = 0.0
	_schild_hint_in_range_prev = in_range
	var target_alpha := 1.0 if should_show else 0.0
	_schild_bubble_root.modulate.a = move_toward(_schild_bubble_root.modulate.a, target_alpha, delta * 6.0)
	var target_scale := Vector2.ONE if should_show else Vector2(0.92, 0.92)
	_schild_bubble_root.scale = _schild_bubble_root.scale.lerp(target_scale, clampf(delta * 8.0, 0.0, 1.0))
	_schild_bubble_root.visible = _schild_bubble_root.modulate.a > 0.01

func _find_schild_node() -> Node2D:
	var node := find_child("Schild", true, false)
	if node != null and node is Node2D:
		return node as Node2D
	return null

func _make_circle_polygon(radius: float, points_count: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(points_count):
		var a := TAU * float(i) / float(points_count)
		result.append(Vector2(cos(a), sin(a)) * radius)
	return result

func _make_smooth_tail_polygon(radius: float, tip_length: float, steps: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var angle := lerpf(PI, 0.0, t)
		result.append(Vector2(cos(angle) * radius, sin(angle) * radius * 0.55))
	result.append(Vector2(0.0, tip_length))
	return result

func _setup_autumn_leaves() -> void:
	_autumn_root = get_node_or_null("ground/cliff/ysort/ForrestAutumnFX") as Node2D
	if _autumn_root == null:
		return
	_leaf_far = _autumn_root.get_node_or_null("LeavesFar") as GPUParticles2D
	_leaf_near = _autumn_root.get_node_or_null("LeavesNear") as GPUParticles2D
	if _leaf_far == null or _leaf_near == null:
		return
	_leaf_texture = _build_leaf_texture()
	_apply_leaf_particles_setup(
		_leaf_far,
		90,
		10.5,
		Color(0.30, 0.55, 0.20, 0.30),
		Color(0.13, 0.31, 0.11, 0.16),
		18.0,
		34.0,
		Vector2(0.42, 0.72),
		22.0
	)
	_apply_leaf_particles_setup(
		_leaf_near,
		58,
		7.8,
		Color(0.52, 0.76, 0.28, 0.56),
		Color(0.19, 0.40, 0.13, 0.28),
		28.0,
		48.0,
		Vector2(0.68, 1.02),
		26.0
	)

func _build_leaf_texture() -> Texture2D:
	var width: int = 12
	var height: int = 8
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := Vector2(5.5, 3.5)
	for y in range(height):
		for x in range(width):
			var px := Vector2(float(x), float(y))
			var nx := (px.x - center.x) / 5.0
			var ny := (px.y - center.y) / 3.0
			if nx * nx + ny * ny > 1.0:
				continue
			var shade := clampf(0.9 - absf(nx) * 0.45 - absf(ny) * 0.2, 0.35, 0.95)
			var color := Color(0.43 * shade, 0.72 * shade, 0.24 * shade, 1.0)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func _apply_leaf_particles_setup(
	particles: GPUParticles2D,
	amount_value: int,
	lifetime_value: float,
	start_color: Color,
	end_color: Color,
	speed_min: float,
	speed_max: float,
	scale_range: Vector2,
	spread: float
) -> void:
	if particles == null:
		return
	particles.emitting = true
	particles.amount = amount_value
	particles.one_shot = false
	particles.lifetime = lifetime_value
	particles.explosiveness = 0.0
	particles.randomness = 0.38
	particles.local_coords = false
	particles.z_index = 14
	particles.texture = _leaf_texture

	var particle_material := ParticleProcessMaterial.new()
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents = Vector3(1220.0, 420.0, 1.0)
	particle_material.direction = Vector3(-0.09, 1.0, 0.0)
	particle_material.spread = spread
	particle_material.gravity = Vector3(8.0, 58.0, 0.0)
	particle_material.initial_velocity_min = speed_min
	particle_material.initial_velocity_max = speed_max
	particle_material.damping_min = 1.1
	particle_material.damping_max = 2.4
	particle_material.angular_velocity_min = -1.1
	particle_material.angular_velocity_max = 1.1
	particle_material.scale_min = scale_range.x
	particle_material.scale_max = scale_range.y

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	gradient.colors = PackedColorArray([
		start_color,
		Color(
			(start_color.r + end_color.r) * 0.5,
			(start_color.g + end_color.g) * 0.5,
			(start_color.b + end_color.b) * 0.5,
			(start_color.a + end_color.a) * 0.5
		),
		end_color
	])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	particle_material.color_ramp = ramp

	particles.process_material = particle_material

func _setup_fireflies() -> void:
	_firefly_root = get_node_or_null("ground/cliff/ysort/ForrestFireflies") as Node2D
	if _firefly_root == null:
		return
	_firefly_far = _firefly_root.get_node_or_null("FirefliesFar") as GPUParticles2D
	_firefly_near = _firefly_root.get_node_or_null("FirefliesNear") as GPUParticles2D
	if _firefly_far == null or _firefly_near == null:
		return
	_firefly_texture = _build_firefly_texture()
	_firefly_light_texture = _build_firefly_light_texture()
	_apply_firefly_particles_setup(
		_firefly_far,
		220,
		18.0,
		Color(0.98, 0.87, 0.53, 0.0),
		Color(1.00, 0.92, 0.62, 0.76),
		2.0,
		7.0,
		Vector2(0.08, 0.16)
	)
	_apply_firefly_particles_setup(
		_firefly_near,
		150,
		14.0,
		Color(1.00, 0.90, 0.56, 0.0),
		Color(1.00, 0.96, 0.75, 0.94),
		4.0,
		9.0,
		Vector2(0.10, 0.22)
	)
	_firefly_root.visible = false
	_firefly_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_firefly_far.emitting = false
	_firefly_near.emitting = false
	_setup_firefly_lights()

func _build_firefly_texture() -> Texture2D:
	var size: int = 6
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := Vector2(2.5, 2.5)
	for y in range(size):
		for x in range(size):
			var p := Vector2(float(x), float(y))
			var d := p.distance_to(center)
			if d > 2.2:
				continue
			var alpha := clampf(1.0 - d / 2.2, 0.0, 1.0)
			var glow := pow(alpha, 4.0)
			image.set_pixel(x, y, Color(1.0, 0.95, 0.68, glow))
	return ImageTexture.create_from_image(image)

func _build_firefly_light_texture() -> Texture2D:
	var size := 256
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := Vector2(float(size - 1) * 0.5, float(size - 1) * 0.5)
	var max_dist := center.x
	for y in range(size):
		for x in range(size):
			var dist := Vector2(float(x), float(y)).distance_to(center) / max_dist
			if dist >= 1.0:
				continue
			var glow := pow(1.0 - dist, 2.8)
			image.set_pixel(x, y, Color(1.0, 0.62, 0.24, glow))
	return ImageTexture.create_from_image(image)

func _apply_firefly_particles_setup(
	particles: GPUParticles2D,
	amount_value: int,
	lifetime_value: float,
	start_color: Color,
	mid_color: Color,
	speed_min: float,
	speed_max: float,
	scale_range: Vector2
) -> void:
	if particles == null:
		return
	particles.emitting = true
	particles.amount = amount_value
	particles.one_shot = false
	particles.lifetime = lifetime_value
	particles.explosiveness = 0.0
	particles.randomness = 0.78
	particles.local_coords = false
	particles.z_index = 18
	particles.texture = _firefly_texture

	var particle_material := ParticleProcessMaterial.new()
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents = Vector3(1220.0, 420.0, 1.0)
	particle_material.direction = Vector3(0.0, -1.0, 0.0)
	particle_material.spread = 180.0
	particle_material.gravity = Vector3(0.0, -1.0, 0.0)
	particle_material.initial_velocity_min = speed_min
	particle_material.initial_velocity_max = speed_max
	particle_material.damping_min = 0.08
	particle_material.damping_max = 0.32
	particle_material.angular_velocity_min = -0.25
	particle_material.angular_velocity_max = 0.25
	particle_material.radial_accel_min = -4.0
	particle_material.radial_accel_max = 4.0
	particle_material.tangential_accel_min = -5.0
	particle_material.tangential_accel_max = 5.0
	particle_material.scale_min = scale_range.x
	particle_material.scale_max = scale_range.y

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([
		start_color,
		mid_color,
		start_color
	])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	particle_material.color_ramp = ramp
	particles.process_material = particle_material

func _setup_firefly_lights() -> void:
	if _firefly_root == null or _firefly_light_texture == null:
		return
	if _firefly_light_root != null and is_instance_valid(_firefly_light_root):
		_firefly_light_root.queue_free()
	_firefly_lights.clear()
	_firefly_light_base_offsets.clear()
	_firefly_light_motion.clear()
	_firefly_light_phase.clear()
	_firefly_light_speed.clear()
	_firefly_light_root = Node2D.new()
	_firefly_light_root.name = "FireflyLights"
	_firefly_root.add_child(_firefly_light_root)
	for i in range(FIREFLY_LIGHT_COUNT):
		var light := PointLight2D.new()
		light.name = "FireflyLight%d" % i
		light.texture = _firefly_light_texture
		light.texture_scale = FIREFLY_LIGHT_RADIUS / 128.0
		light.color = Color(1.0, 0.60, 0.22, 1.0)
		light.energy = 0.0
		light.height = 0.0
		light.shadow_enabled = false
		light.enabled = true
		light.blend_mode = Light2D.BLEND_MODE_ADD
		_firefly_light_root.add_child(light)
		_firefly_lights.append(light)
		_firefly_light_base_offsets.append(_random_firefly_light_offset())
		_firefly_light_motion.append(Vector2(randf_range(6.0, 18.0), randf_range(4.0, 12.0)))
		_firefly_light_phase.append(randf_range(0.0, TAU))
		_firefly_light_speed.append(randf_range(0.9, 1.8))

func _random_firefly_light_offset() -> Vector2:
	return Vector2(
		randf_range(-_firefly_spawn_half_extents.x, _firefly_spawn_half_extents.x),
		randf_range(-_firefly_spawn_half_extents.y, _firefly_spawn_half_extents.y)
	)

func _setup_atmosphere_overlay() -> void:
	_atmo_layer = CanvasLayer.new()
	_atmo_layer.name = "ForrestLightingLayer"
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
	_atmo_material.set_shader_parameter("forest_tint", Vector3(0.66, 1.04, 0.68))
	_atmo_material.set_shader_parameter("forest_strength", 0.52)
	_atmo_material.set_shader_parameter("saturation", 1.12)
	_atmo_material.set_shader_parameter("exposure", 1.04)
	_atmo_material.set_shader_parameter("cloud_strength", 0.0)
	_atmo_material.set_shader_parameter("sunlight_tint", Vector3(1.0, 0.88, 0.50))
	_atmo_material.set_shader_parameter("sunlight_strength", 0.15)
	_atmo_material.set_shader_parameter("canopy_shadow_strength", 0.19)
	_atmo_material.set_shader_parameter("mist_tint", Vector3(0.38, 0.60, 0.42))
	_atmo_material.set_shader_parameter("shadow_strength", 0.0)
	_atmo_material.set_shader_parameter("shadow_scale", 1.0)
	_atmo_material.set_shader_parameter("shadow_speed", 0.0)
	_atmo_material.set_shader_parameter("heat_strength", 0.0)
	_atmo_material.set_shader_parameter("wind_dir", Vector2(0.72, 0.48))
	_atmo_material.set_shader_parameter("vignette_strength", 0.22)
	_atmo_material.set_shader_parameter("rain_strength", 0.0)
	_atmo_material.set_shader_parameter("rain_speed", 0.0)
	_atmo_material.set_shader_parameter("mist_strength", 0.10)
	_atmo_material.set_shader_parameter("flow_offset", _fog_flow_offset)
	_atmo_material.set_shader_parameter("world_offset", Vector2.ZERO)
	_atmo_rect.material = _atmo_material
	_apply_terrain_visibility_shader_params(Vector2.ZERO)

func _on_viewport_resized() -> void:
	if _atmo_rect == null or not is_instance_valid(_atmo_rect):
		return
	_atmo_rect.offset_left = 0.0
	_atmo_rect.offset_top = 0.0
	_atmo_rect.offset_right = 0.0
	_atmo_rect.offset_bottom = 0.0
	_update_forrest_weather_bounds()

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

func _update_day_night_cycle(_delta: float) -> void:
	_day_cycle_elapsed = global.world_day_cycle_elapsed_seconds
	var cycle_state := global.get_current_world_day_cycle_state()
	var daylight := float(cycle_state.get("daylight", 1.0))
	var night := float(cycle_state.get("night", 0.0))
	var dawn := float(cycle_state.get("dawn", 0.0))
	var dusk := float(cycle_state.get("dusk", 0.0))
	_apply_day_night_atmosphere(daylight, night, dawn, dusk)
	_update_firefly_activity(night, _delta)
	_update_firefly_lights(_delta)

func _update_weather_cycle(delta: float, immediate: bool = false) -> void:
	var weather := global.get_current_world_weather_state()
	var target_cloud := float(weather.get("cloud", 0.0))
	var target_mist := float(weather.get("mist", 0.0))
	var target_rain := float(weather.get("rain", 0.0))
	var target_wind := float(weather.get("wind", 0.18))
	var target_heat := float(weather.get("heat", 0.0))
	var target_storm := float(weather.get("storm", 0.0))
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
	var rain_visible := _weather_rain > 0.015
	if _storm_root != null and is_instance_valid(_storm_root):
		_storm_root.visible = rain_visible
		_storm_root.modulate = Color(1.0, 1.0, 1.0, smoothstep(0.0, 0.32, _weather_rain))
	if _rain_far != null:
		_rain_far.emitting = rain_visible
	if _rain_near != null:
		_rain_near.emitting = rain_visible
	var leaf_fall_strength := smoothstep(0.18, 0.95, _weather_wind)
	_update_windblown_leaves(leaf_fall_strength)
	var leaf_alpha := clampf(leaf_fall_strength * (1.0 - _weather_rain * 0.12), 0.0, 1.0)
	if _autumn_root != null and is_instance_valid(_autumn_root):
		_autumn_root.modulate = Color(1.0, 1.0, 1.0, leaf_alpha)

func _update_windblown_leaves(fall_strength: float) -> void:
	var wind_active := fall_strength > 0.015
	_apply_wind_to_leaf_particles(_leaf_far, wind_active, fall_strength, 90, 18.0, 34.0)
	_apply_wind_to_leaf_particles(_leaf_near, wind_active, fall_strength, 58, 28.0, 48.0)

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
	particles.lifetime = lerpf(13.0, 5.4, fall_strength)
	if not (particles.process_material is ParticleProcessMaterial):
		return
	var material := particles.process_material as ParticleProcessMaterial
	material.direction = Vector3(-lerpf(0.04, 0.82, _weather_wind), 1.0, 0.0)
	material.spread = lerpf(12.0, 72.0, fall_strength)
	material.gravity = Vector3(-lerpf(4.0, 126.0, _weather_wind), lerpf(54.0, 156.0, fall_strength), 0.0)
	material.initial_velocity_min = lerpf(base_speed_min, base_speed_min * 2.4, fall_strength)
	material.initial_velocity_max = lerpf(base_speed_max, base_speed_max * 2.8, fall_strength)
	material.angular_velocity_min = lerpf(-0.8, -4.8, fall_strength)
	material.angular_velocity_max = lerpf(0.8, 4.8, fall_strength)

func _apply_day_night_atmosphere(daylight: float, night: float, dawn: float, dusk: float) -> void:
	if _atmo_material == null:
		return
	var twilight := maxf(dawn, dusk)
	_sync_atmo_shader_variant(night, twilight)
	var day_tint := Vector3(0.91, 1.03, 0.91)
	var dawn_tint := Vector3(1.02, 0.94, 0.74)
	var dusk_tint := Vector3(1.04, 0.89, 0.67)
	var night_tint := Vector3(0.36, 0.53, 0.58)
	var tint := day_tint.lerp(dawn_tint, dawn)
	tint = tint.lerp(dusk_tint, dusk)
	tint = tint.lerp(night_tint, night)
	var day_forest_tint := Vector3(0.66, 1.04, 0.68)
	var dawn_forest_tint := Vector3(0.72, 1.07, 0.66)
	var dusk_forest_tint := Vector3(0.78, 1.03, 0.62)
	var night_forest_tint := Vector3(0.48, 0.76, 0.64)
	var forest_tint := day_forest_tint.lerp(dawn_forest_tint, dawn)
	forest_tint = forest_tint.lerp(dusk_forest_tint, dusk)
	forest_tint = forest_tint.lerp(night_forest_tint, night)
	_atmo_material.set_shader_parameter("evening_tint", tint)
	_atmo_material.set_shader_parameter("evening_strength", 0.10 + (twilight * 0.16) + (night * 0.46))
	_atmo_material.set_shader_parameter("forest_tint", forest_tint)
	_atmo_material.set_shader_parameter("forest_strength", lerpf(0.52, 0.38, night))
	_atmo_material.set_shader_parameter("saturation", lerpf(1.14, 0.90, night) - (_weather_cloud * 0.08) - (_weather_rain * 0.06))
	_atmo_material.set_shader_parameter("exposure", lerpf(1.11, 0.78, night) + (dawn * 0.04) - (_weather_cloud * 0.08))
	_atmo_material.set_shader_parameter("cloud_strength", _weather_cloud)
	_atmo_material.set_shader_parameter("contrast", lerpf(1.07, 1.13, night))
	_atmo_material.set_shader_parameter("global_darkness", clampf(lerpf(0.09, 0.72, night) + (_weather_cloud * 0.08) + (_weather_rain * 0.05), 0.0, 0.86))
	var sunlight_tint := Vector3(1.0, 0.86, 0.46).lerp(Vector3(1.0, 0.91, 0.62), dawn)
	sunlight_tint = sunlight_tint.lerp(Vector3(1.0, 0.62, 0.31), dusk)
	_atmo_material.set_shader_parameter("sunlight_tint", sunlight_tint)
	_atmo_material.set_shader_parameter("sunlight_strength", ((daylight * 0.18) + (dawn * 0.12) + (dusk * 0.09)) * (1.0 - _weather_cloud * 0.80))
	_atmo_material.set_shader_parameter("canopy_shadow_strength", lerpf(0.19, 0.08, night) * (1.0 - _weather_cloud * 0.52))
	_atmo_material.set_shader_parameter("mist_tint", Vector3(0.38, 0.60, 0.42).lerp(Vector3(0.20, 0.34, 0.32), night))
	_atmo_material.set_shader_parameter("shadow_strength", 0.0)
	_atmo_material.set_shader_parameter("heat_strength", _weather_heat * 0.020)
	_atmo_material.set_shader_parameter("vignette_strength", lerpf(0.22, 0.34, night) + (_weather_cloud * 0.05))
	_atmo_material.set_shader_parameter("mist_strength", lerpf(0.10, 0.22, night) + (dawn * 0.07) + (_weather_mist * 0.30) + (_weather_rain * 0.08))
	_atmo_material.set_shader_parameter("rain_strength", _weather_rain)
	_atmo_material.set_shader_parameter("rain_speed", lerpf(1.2, 2.8, _weather_rain))
	_atmo_material.set_shader_parameter("lightning_flash", 0.0)
	if _atmo_using_night_shader:
		_atmo_material.set_shader_parameter("player_light_radius", lerpf(0.10, 0.14, night))
		_atmo_material.set_shader_parameter("player_light_softness", lerpf(0.075, 0.12, night))
		_atmo_material.set_shader_parameter("player_light_strength", 1.0)
		_atmo_material.set_shader_parameter("player_light_tint", Vector3(1.0, 0.72, 0.38))
		_atmo_material.set_shader_parameter("player_core_tint", Vector3(1.0, 0.87, 0.62))
		_atmo_material.set_shader_parameter("player_flicker_strength", 0.11)
		_atmo_material.set_shader_parameter("player_flicker_speed", 5.4)
		_atmo_material.set_shader_parameter("reveal_softness", 0.034)
		_atmo_material.set_shader_parameter("reveal_boost", 0.16)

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
	_append_firefly_reveal_points(reveal_points, vp_size)
	_append_enemy_reveal_points(reveal_points, vp_size)
	_append_torch_reveal_points(reveal_points, vp_size)
	_night_reveal_points = reveal_points
	_atmo_material.set_shader_parameter("reveal_points", _night_reveal_points)
	_atmo_material.set_shader_parameter("reveal_count", _night_reveal_points.size())

func _append_firefly_reveal_points(points: PackedVector3Array, vp_size: Vector2) -> void:
	if _firefly_light_root == null or not is_instance_valid(_firefly_light_root):
		return
	for light in _firefly_lights:
		if points.size() >= NIGHT_REVEAL_POINT_LIMIT:
			return
		if light == null or not is_instance_valid(light) or not light.visible or light.energy <= 0.02:
			continue
		var world_pos := _firefly_light_root.global_position + light.position
		var firefly_uv := _world_to_screen_uv(world_pos, vp_size)
		points.append(Vector3(firefly_uv.x, firefly_uv.y, _radius_px_to_uv(FIREFLY_LIGHT_RADIUS * 0.58, vp_size)))

func _append_enemy_reveal_points(points: PackedVector3Array, vp_size: Vector2) -> void:
	var enemy_nodes := get_tree().get_nodes_in_group("damageable_enemy")
	for enemy_node in enemy_nodes:
		if points.size() >= NIGHT_REVEAL_POINT_LIMIT:
			return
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
	for y in range(base_rect.position.y, base_rect.position.y + base_rect.size.y):
		for x in range(base_rect.position.x, base_rect.position.x + base_rect.size.x):
			var cell := Vector2i(x, y)
			if _cliff_tilemap.get_cell_source_id(cell) == -1:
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

func _update_firefly_activity(night: float, delta: float) -> void:
	if _firefly_root == null or _firefly_far == null or _firefly_near == null:
		return
	var target_visibility := smoothstep(0.34, 0.78, night)
	_firefly_visibility = move_toward(_firefly_visibility, target_visibility, delta * 0.65)
	_firefly_root.visible = _firefly_visibility > 0.01
	_firefly_root.modulate = Color(1.0, 1.0, 1.0, _firefly_visibility)
	_firefly_far.emitting = _firefly_visibility > 0.08
	_firefly_near.emitting = _firefly_visibility > 0.08
	_firefly_far.amount = maxi(70, int(round(lerpf(70.0, 220.0, _firefly_visibility))))
	_firefly_near.amount = maxi(40, int(round(lerpf(40.0, 150.0, _firefly_visibility))))

func _update_firefly_lights(delta: float) -> void:
	if _firefly_light_root == null or _firefly_lights.is_empty():
		return
	_firefly_light_root.visible = _firefly_visibility > 0.01
	var time_now := Time.get_ticks_msec() / 1000.0
	for i in range(_firefly_lights.size()):
		var light := _firefly_lights[i]
		if light == null or not is_instance_valid(light):
			continue
		var phase := _firefly_light_phase[i] + time_now * _firefly_light_speed[i]
		var base_offset := _firefly_light_base_offsets[i]
		var motion := _firefly_light_motion[i]
		var orbit := Vector2(
			sin(phase * 1.13) * motion.x,
			cos(phase * 0.87) * motion.y
		)
		var drift := Vector2(
			cos(phase * 0.41 + float(i)) * 8.0,
			sin(phase * 0.36 + float(i) * 0.8) * 6.0
		)
		light.position = base_offset + orbit + drift
		var flicker := 0.42 + (0.58 * (0.5 + 0.5 * sin(phase * 5.8 + float(i) * 1.2)))
		light.energy = _firefly_visibility * flicker * 0.72
		light.color = Color(1.0, 0.56 + (0.06 * flicker), 0.20 + (0.04 * flicker), 1.0)
		light.texture_scale = (FIREFLY_LIGHT_RADIUS / 128.0) * (0.68 + 0.22 * flicker)
		if _firefly_visibility > 0.08 and light.position.length() > maxf(_firefly_spawn_half_extents.x, _firefly_spawn_half_extents.y) * 1.35:
			_firefly_light_base_offsets[i] = _random_firefly_light_offset()

func _setup_storm_rain() -> void:
	var ysort := get_node_or_null("ground/cliff/ysort") as Node2D
	if ysort == null:
		return
	_storm_root = Node2D.new()
	_storm_root.name = "ForrestStormFX"
	ysort.add_child(_storm_root)

	_rain_far = GPUParticles2D.new()
	_rain_far.name = "RainFar"
	_storm_root.add_child(_rain_far)

	_rain_near = GPUParticles2D.new()
	_rain_near.name = "RainNear"
	_storm_root.add_child(_rain_near)

	_rain_texture = _build_rain_texture()
	_apply_rain_particles_setup(
		_rain_far,
		300,
		1.8,
		Color(0.72, 0.82, 0.94, 0.18),
		Color(0.66, 0.76, 0.88, 0.0),
		460.0,
		620.0,
		Vector2(0.72, 1.05),
		6.0,
		26
	)
	_apply_rain_particles_setup(
		_rain_near,
		460,
		1.1,
		Color(0.86, 0.92, 1.0, 0.42),
		Color(0.80, 0.88, 0.98, 0.0),
		720.0,
		940.0,
		Vector2(1.0, 1.5),
		4.0,
		32
	)
	_update_forrest_weather_bounds()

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
	particle_material.direction = Vector3(-0.20, 1.0, 0.0)
	particle_material.spread = spread
	particle_material.gravity = Vector3(-30.0, 160.0, 0.0)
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

func _update_forrest_weather_bounds() -> void:
	var world_rect := _get_forrest_world_rect()
	if world_rect.size.x <= 1.0 or world_rect.size.y <= 1.0:
		return
	if _autumn_root != null and is_instance_valid(_autumn_root):
		_autumn_root.global_position = Vector2(
			world_rect.get_center().x,
			world_rect.position.y - maxf(60.0, world_rect.size.y * 0.10)
		)
		var leaf_half_width := maxf(520.0, world_rect.size.x * 0.58)
		var leaf_half_height := maxf(90.0, world_rect.size.y * 0.18)
		if _leaf_far != null and _leaf_far.process_material is ParticleProcessMaterial:
			var far_leaf_mat := _leaf_far.process_material as ParticleProcessMaterial
			far_leaf_mat.emission_box_extents = Vector3(leaf_half_width, leaf_half_height, 1.0)
		if _leaf_near != null and _leaf_near.process_material is ParticleProcessMaterial:
			var near_leaf_mat := _leaf_near.process_material as ParticleProcessMaterial
			near_leaf_mat.emission_box_extents = Vector3(leaf_half_width, leaf_half_height, 1.0)
	if _firefly_root != null and is_instance_valid(_firefly_root):
		_firefly_root.global_position = Vector2(
			world_rect.get_center().x,
			world_rect.get_center().y + maxf(20.0, world_rect.size.y * 0.06)
		)
		var firefly_half_width := maxf(480.0, world_rect.size.x * 0.54)
		var firefly_half_height := maxf(180.0, world_rect.size.y * 0.26)
		_firefly_spawn_half_extents = Vector2(firefly_half_width, firefly_half_height)
		if _firefly_far != null and _firefly_far.process_material is ParticleProcessMaterial:
			var far_firefly_mat := _firefly_far.process_material as ParticleProcessMaterial
			far_firefly_mat.emission_box_extents = Vector3(firefly_half_width, firefly_half_height, 1.0)
		if _firefly_near != null and _firefly_near.process_material is ParticleProcessMaterial:
			var near_firefly_mat := _firefly_near.process_material as ParticleProcessMaterial
			near_firefly_mat.emission_box_extents = Vector3(firefly_half_width, firefly_half_height, 1.0)
		for i in range(_firefly_light_base_offsets.size()):
			_firefly_light_base_offsets[i] = _firefly_light_base_offsets[i].clamp(
				-_firefly_spawn_half_extents,
				_firefly_spawn_half_extents
			)
	if _storm_root != null and is_instance_valid(_storm_root):
		_storm_root.global_position = Vector2(
			world_rect.get_center().x,
			world_rect.position.y - maxf(80.0, world_rect.size.y * 0.12)
		)
		var rain_half_width := maxf(620.0, world_rect.size.x * 0.60)
		var rain_half_height := maxf(320.0, world_rect.size.y * 0.62)
		if _rain_far != null and _rain_far.process_material is ParticleProcessMaterial:
			var far_rain_mat := _rain_far.process_material as ParticleProcessMaterial
			far_rain_mat.emission_box_extents = Vector3(rain_half_width, rain_half_height, 1.0)
		if _rain_near != null and _rain_near.process_material is ParticleProcessMaterial:
			var near_rain_mat := _rain_near.process_material as ParticleProcessMaterial
			near_rain_mat.emission_box_extents = Vector3(rain_half_width, rain_half_height, 1.0)

func _get_forrest_world_rect() -> Rect2:
	var ground_root := get_node_or_null("ground")
	if ground_root == null:
		return Rect2(Vector2(-640.0, -360.0), Vector2(1280.0, 720.0))
	var state := [INF, INF, -INF, -INF]
	_accumulate_forrest_bounds_recursive(ground_root, state)
	var min_x := float(state[0])
	var min_y := float(state[1])
	var max_x := float(state[2])
	var max_y := float(state[3])
	if not is_finite(min_x) or not is_finite(min_y) or not is_finite(max_x) or not is_finite(max_y):
		return Rect2(Vector2(-640.0, -360.0), Vector2(1280.0, 720.0))
	var padding := Vector2(220.0, 180.0)
	return Rect2(
		Vector2(min_x, min_y) - padding,
		(Vector2(max_x, max_y) - Vector2(min_x, min_y)) + (padding * 2.0)
	)

func _accumulate_forrest_bounds_recursive(node: Node, state: Array) -> void:
	if node is Node2D:
		var node_2d := node as Node2D
		state[0] = minf(float(state[0]), node_2d.global_position.x)
		state[1] = minf(float(state[1]), node_2d.global_position.y)
		state[2] = maxf(float(state[2]), node_2d.global_position.x)
		state[3] = maxf(float(state[3]), node_2d.global_position.y)
	for child in node.get_children():
		_accumulate_forrest_bounds_recursive(child, state)
