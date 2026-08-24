extends CanvasLayer

const OUTDOOR_SCENE_MARKERS := ["/forrest.tscn", "/path_1.tscn", "/rift_(path_2).tscn"]
const PIXEL_WEATHER_CANVAS := preload("res://scripts/pixel_weather_canvas.gd")
const HEAT_HAZE_SHADER := preload("res://shaders/pixel_heat_haze.gdshader")
const PIXEL_FOG_SHADER := preload("res://shaders/pixel_fog_atmosphere.gdshader")
const WEATHER_LIGHTNING_STRIKE := preload("res://scripts/weather_lightning_strike.gd")

const GAMEPLAY_LIGHTNING_MIN_INTENSITY := 0.28
const GAMEPLAY_LIGHTNING_TARGET_CHANCE := 0.46
const MAJOR_LIGHTNING_CHANCE := 0.18
const MAJOR_LIGHTNING_FOLLOW_UP_COUNT := 10

var _heat_haze: ColorRect
var _heat_material: ShaderMaterial
var _fog_atmosphere: ColorRect
var _fog_material: ShaderMaterial
var _weather_canvas: Control
var _global: Node
var _lightning_rng := RandomNumberGenerator.new()
var _gameplay_lightning_timer: float = 2.4
var _gameplay_storm_active: bool = false
var _active_strike: Node2D

func _ready() -> void:
	# World weather shares the atmosphere layer; the player's CanvasLayer HUD remains crisp above it.
	layer = 1
	process_mode = Node.PROCESS_MODE_ALWAYS
	_global = get_node_or_null("/root/global")
	_lightning_rng.randomize()
	_build_weather_layer()

func _process(delta: float) -> void:
	if _weather_canvas == null or _heat_haze == null or _fog_atmosphere == null:
		return
	var outdoor := _is_current_scene_outdoors()
	_weather_canvas.visible = outdoor
	_heat_haze.visible = outdoor
	_fog_atmosphere.visible = outdoor
	if not outdoor or _global == null or not _global.has_method("get_current_world_weather_state"):
		_gameplay_storm_active = false
		return
	var state: Dictionary = _global.call("get_current_world_weather_state")
	_weather_canvas.call("set_weather_state", state)
	_heat_material.set_shader_parameter("heat_strength", float(state.get("heat", 0.0)))
	_fog_material.set_shader_parameter("weather_mist", float(state.get("mist", 0.0)))
	_update_gameplay_lightning(delta, state)

func _build_weather_layer() -> void:
	_fog_atmosphere = ColorRect.new()
	_fog_atmosphere.name = "PixelFogAtmosphere"
	_fog_atmosphere.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fog_atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fog_material = ShaderMaterial.new()
	_fog_material.shader = PIXEL_FOG_SHADER
	_fog_atmosphere.material = _fog_material
	add_child(_fog_atmosphere)

	_heat_haze = ColorRect.new()
	_heat_haze.name = "PixelHeatHaze"
	_heat_haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_heat_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heat_material = ShaderMaterial.new()
	_heat_material.shader = HEAT_HAZE_SHADER
	_heat_haze.material = _heat_material
	add_child(_heat_haze)

	_weather_canvas = PIXEL_WEATHER_CANVAS.new()
	_weather_canvas.name = "PixelWeatherCanvas"
	_weather_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_weather_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_weather_canvas)

func _is_current_scene_outdoors() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var scene_path := String(scene.scene_file_path).to_lower()
	for marker in OUTDOOR_SCENE_MARKERS:
		if scene_path.ends_with(marker):
			return true
	return false

func _update_gameplay_lightning(delta: float, state: Dictionary) -> void:
	if get_tree().paused:
		return
	var intensity := clampf(float(state.get("lightning", 0.0)), 0.0, 1.0)
	var scene := get_tree().current_scene
	if scene != null and String(scene.scene_file_path).to_lower().ends_with("/rift_(path_2).tscn"):
		if bool(_global.get("rift_weather_storm")):
			intensity = maxf(intensity, 0.86)
	var storm_active := intensity >= GAMEPLAY_LIGHTNING_MIN_INTENSITY
	if not storm_active:
		_gameplay_storm_active = false
		_gameplay_lightning_timer = minf(_gameplay_lightning_timer, 2.4)
		return
	if not _gameplay_storm_active:
		_gameplay_storm_active = true
		_gameplay_lightning_timer = _lightning_rng.randf_range(1.4, 3.4)
	if _active_strike != null and is_instance_valid(_active_strike):
		return
	_gameplay_lightning_timer -= delta * lerpf(0.82, 1.38, intensity)
	if _gameplay_lightning_timer > 0.0:
		return
	_spawn_gameplay_lightning(intensity)
	_gameplay_lightning_timer = _lightning_rng.randf_range(2.8, 6.8) / lerpf(0.86, 1.34, intensity)

func _spawn_gameplay_lightning(intensity: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var major_strike := intensity >= 0.55 and _lightning_rng.randf() < MAJOR_LIGHTNING_CHANCE
	var strike_position := _choose_major_strike_position(scene) if major_strike else _choose_strike_position(scene)
	var strike := WEATHER_LIGHTNING_STRIKE.new() as Node2D
	strike.call(
		"configure",
		lerpf(68.0, 82.0, intensity) if major_strike else lerpf(34.0, 44.0, intensity),
		1.05 if major_strike else lerpf(0.86, 0.58, intensity),
		1.75 if major_strike else lerpf(0.72, 1.0, intensity),
		0.0 if major_strike else lerpf(76.0, 104.0, intensity),
		-1.0,
		major_strike
	)
	if scene is Node2D:
		strike.position = (scene as Node2D).to_local(strike_position)
	scene.add_child(strike)
	strike.global_position = strike_position
	_active_strike = strike
	strike.connect("struck", Callable(self, "_on_gameplay_lightning_struck"))
	if major_strike:
		strike.connect("struck", Callable(self, "_on_major_lightning_struck"))
		strike.connect("major_player_hit", Callable(self, "_on_major_lightning_player_hit").bind(scene))
		strike.connect("major_slime_hit", Callable(self, "_on_major_lightning_slime_hit").bind(scene))
	strike.tree_exited.connect(_on_active_strike_exited)

func _choose_major_strike_position(scene: Node) -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var slime_targets: Array[Node2D] = []
	var visible_rect := _get_visible_world_rect()
	for enemy_node in get_tree().get_nodes_in_group("damageable_enemy"):
		var enemy := enemy_node as Node2D
		if enemy == null or not is_instance_valid(enemy) or not scene.is_ancestor_of(enemy):
			continue
		if not visible_rect.has_point(enemy.global_position) or not String(enemy.name).to_lower().contains("slime"):
			continue
		slime_targets.append(enemy)
	if not slime_targets.is_empty() and _lightning_rng.randf() < 0.35:
		return slime_targets[_lightning_rng.randi_range(0, slime_targets.size() - 1)].global_position
	if player != null and scene.is_ancestor_of(player):
		return player.global_position
	return _choose_strike_position(scene)

func _on_major_lightning_player_hit(impact_position: Vector2, scene: Node) -> void:
	if scene == null or not is_instance_valid(scene):
		return
	_shake_camera_once()
	for strike_index in range(MAJOR_LIGHTNING_FOLLOW_UP_COUNT):
		_spawn_major_follow_up(scene, impact_position, strike_index)

func _on_major_lightning_slime_hit(slime: Node2D, scene: Node) -> void:
	if slime == null or not is_instance_valid(slime) or scene == null or not is_instance_valid(scene):
		return
	if slime.has_method("activate_storm_slime"):
		slime.call("activate_storm_slime")
	var jump_callback := Callable(self, "_on_storm_slime_third_jump").bind(scene)
	if slime.has_signal("storm_slime_third_jump") and not slime.is_connected("storm_slime_third_jump", jump_callback):
		slime.connect("storm_slime_third_jump", jump_callback)

func _on_storm_slime_third_jump(world_position: Vector2, lightning_radius: float, scene: Node) -> void:
	if scene == null or not is_instance_valid(scene):
		return
	var angle := _lightning_rng.randf_range(0.0, TAU)
	var distance := sqrt(_lightning_rng.randf()) * maxf(8.0, lightning_radius)
	var strike := WEATHER_LIGHTNING_STRIKE.new() as Node2D
	strike.call("configure", 20.0, 0.28, 0.32, 16.0)
	if scene is Node2D:
		strike.position = (scene as Node2D).to_local(world_position)
	scene.add_child(strike)
	strike.global_position = world_position + Vector2.RIGHT.rotated(angle) * distance
	strike.connect("struck", Callable(self, "_on_gameplay_lightning_struck"))

func _shake_camera_once() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var original_offset := camera.offset
	var shake := create_tween()
	shake.tween_property(camera, "offset", original_offset + Vector2(24.0, -14.0), 0.035)
	shake.tween_property(camera, "offset", original_offset + Vector2(-19.0, 12.0), 0.045)
	shake.tween_property(camera, "offset", original_offset + Vector2(10.0, -6.0), 0.040)
	shake.tween_property(camera, "offset", original_offset, 0.070)

func _spawn_major_follow_up(scene: Node, impact_position: Vector2, strike_index: int) -> void:
	var angle := TAU * float(strike_index) / float(MAJOR_LIGHTNING_FOLLOW_UP_COUNT) + _lightning_rng.randf_range(-0.18, 0.18)
	var distance := _lightning_rng.randf_range(68.0, 148.0)
	var strike := WEATHER_LIGHTNING_STRIKE.new() as Node2D
	strike.call("configure", 22.0, 0.16 + float(strike_index) * 0.025, 0.30, 18.0)
	if scene is Node2D:
		strike.position = (scene as Node2D).to_local(impact_position)
	scene.add_child(strike)
	strike.global_position = impact_position + Vector2.RIGHT.rotated(angle) * distance
	strike.connect("struck", Callable(self, "_on_gameplay_lightning_struck"))

func _choose_strike_position(scene: Node) -> Vector2:
	var visible_rect := _get_visible_world_rect()
	var candidates: Array[Node2D] = []
	var candidate_ids: Dictionary = {}
	for group_name in [&"player", &"damageable_enemy", &"friendly_summon", &"wildlife", &"player_ally"]:
		for candidate_node in get_tree().get_nodes_in_group(group_name):
			var candidate := candidate_node as Node2D
			if candidate == null or not is_instance_valid(candidate) or not scene.is_ancestor_of(candidate):
				continue
			if not visible_rect.grow(36.0).has_point(candidate.global_position):
				continue
			if candidate_ids.has(candidate.get_instance_id()):
				continue
			candidate_ids[candidate.get_instance_id()] = true
			candidates.append(candidate)
	if not candidates.is_empty() and _lightning_rng.randf() < GAMEPLAY_LIGHTNING_TARGET_CHANCE:
		var target := candidates[_lightning_rng.randi_range(0, candidates.size() - 1)]
		return target.global_position + Vector2.RIGHT.rotated(_lightning_rng.randf_range(0.0, TAU)) * _lightning_rng.randf_range(0.0, 12.0)
	var margin_x := minf(72.0, visible_rect.size.x * 0.16)
	var margin_y := minf(64.0, visible_rect.size.y * 0.16)
	return Vector2(
		_lightning_rng.randf_range(visible_rect.position.x + margin_x, visible_rect.end.x - margin_x),
		_lightning_rng.randf_range(visible_rect.position.y + margin_y, visible_rect.end.y - margin_y)
	)

func _get_visible_world_rect() -> Rect2:
	var viewport := get_viewport()
	var viewport_size := viewport.get_visible_rect().size
	var camera := viewport.get_camera_2d()
	if camera != null:
		var zoom := Vector2(maxf(absf(camera.zoom.x), 0.001), maxf(absf(camera.zoom.y), 0.001))
		var world_size := viewport_size / zoom
		return Rect2(camera.get_screen_center_position() - world_size * 0.5, world_size)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var center := player.global_position if player != null else Vector2.ZERO
	return Rect2(center - viewport_size * 0.5, viewport_size)

func _on_gameplay_lightning_struck(_world_position: Vector2, _hit_count: int) -> void:
	get_tree().call_group("scarlet_taro_illusions", "reveal_by_lightning")
	if _weather_canvas != null and _weather_canvas.has_method("trigger_world_lightning_flash"):
		_weather_canvas.call("trigger_world_lightning_flash")

func _on_major_lightning_struck(world_position: Vector2, _hit_count: int) -> void:
	if _weather_canvas == null or not _weather_canvas.has_method("trigger_major_lightning_visual"):
		return
	var visible_rect := _get_visible_world_rect()
	var viewport_size := get_viewport().get_visible_rect().size
	var screen_position := (world_position - visible_rect.position) / visible_rect.size * viewport_size
	_weather_canvas.call("trigger_major_lightning_visual", screen_position)

func _on_active_strike_exited() -> void:
	_active_strike = null
