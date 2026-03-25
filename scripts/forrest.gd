extends Node2D

const RIMURU_TRIAL_MIN_LEVEL := 4
const FORREST_ATMO_SHADER_PATH := "res://shaders/forrest_atmosphere.gdshader"
const FORREST_MUSIC_PATHS: Array[String] = [
	"res://music/Forrest.mp3",
	"res://music/forrest.mp3"
]
const FORREST_MUSIC_VOLUME_DB := -12.0

var _hint_layer: CanvasLayer
var _hint_label: Label
var _hint_timer: Timer
var _level_gate_cooldown_until: float = 0.0
var _player: Node2D
var _schild_node: Node2D
var _schild_bubble_root: Node2D
var _schild_bubble_panel: PanelContainer
var _schild_bubble_label: Label
var _schild_bubble_tail: Polygon2D
var _schild_hint_elapsed: float = 0.0
var _schild_hint_in_range_prev: bool = false
var _leaf_texture: Texture2D
var _firefly_texture: Texture2D
var _rain_texture: Texture2D
var _autumn_root: Node2D
var _leaf_far: GPUParticles2D
var _leaf_near: GPUParticles2D
var _atmo_layer: CanvasLayer
var _atmo_rect: ColorRect
var _atmo_material: ShaderMaterial
var _fog_flow_offset: Vector2 = Vector2.ZERO
var _storm_root: Node2D
var _rain_far: GPUParticles2D
var _rain_near: GPUParticles2D
var _storm_flash_layer: CanvasLayer
var _storm_flash_rect: ColorRect
var _storm_flash_energy: float = 0.0
var _storm_flash_timer: float = 1.8

@export var schild_hint_distance: float = 130.0
@export var schild_hint_duration: float = 10.0

func _ready() -> void:
	global.play_background_music_candidates(FORREST_MUSIC_PATHS, FORREST_MUSIC_VOLUME_DB)
	_setup_atmosphere_overlay()
	_setup_path_lock_hint()
	_player = get_node_or_null("ground/cliff/ysort/player")
	_setup_autumn_leaves()
	_setup_fireflies()
	_setup_storm_rain()
	_setup_storm_flash()
	_setup_schild_hint()
	var viewport := get_viewport()
	if viewport != null:
		var resize_call := Callable(self, "_on_viewport_resized")
		if not viewport.size_changed.is_connected(resize_call):
			viewport.size_changed.connect(resize_call)
	_on_viewport_resized()

func _process(delta: float) -> void:
	_fog_flow_offset += Vector2(0.055, -0.028) * delta
	if _atmo_material != null:
		_atmo_material.set_shader_parameter("flow_offset", _fog_flow_offset)
	_update_storm_flash(delta)
	_update_atmosphere_overlay()
	_update_schild_hint(delta)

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
			_bounce_player_from_gate.call_deferred(body)
			global.transition_scene = false
			return
		global.transition_scene = true
		global.in_rimuru_trial = true
		get_tree().call_deferred("change_scene_to_file", "res://scenes/World/rimuru_trial.tscn")
		return
	if not global.rimuru_phase3_defeated:
		_show_path_lock_hint("Defeat Rimuru (Phase 3/3) first.")
		global.transition_scene = false
		return
	global.transition_scene = true
	global.transition_with_loading("res://scenes/World/path_1.tscn")

func _on_transition_point_path_1_body_exited(body: Node2D) -> void:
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

func _bounce_player_from_gate(body: Node2D) -> void:
	if body == null or not is_instance_valid(body):
		return
	var gate_center := global_position
	if has_node("ground/transition_point_path_1"):
		var gate_node := $ground/transition_point_path_1 as Node2D
		if gate_node != null:
			gate_center = gate_node.global_position
	var away := (body.global_position - gate_center).normalized()
	if away == Vector2.ZERO:
		away = Vector2.LEFT
	body.global_position += away * 148.0
	if body.has_method("set"):
		body.set("velocity", Vector2.ZERO)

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
		Color(0.69, 0.49, 0.23, 0.34),
		Color(0.58, 0.37, 0.18, 0.18),
		18.0,
		34.0,
		Vector2(0.42, 0.72),
		22.0
	)
	_apply_leaf_particles_setup(
		_leaf_near,
		58,
		7.8,
		Color(0.90, 0.66, 0.30, 0.62),
		Color(0.68, 0.41, 0.20, 0.31),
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
			var color := Color(0.86 * shade, 0.56 * shade, 0.25 * shade, 1.0)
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
	var root := get_node_or_null("ground/cliff/ysort/ForrestFireflies") as Node2D
	if root == null:
		return
	var far_particles := root.get_node_or_null("FirefliesFar") as GPUParticles2D
	var near_particles := root.get_node_or_null("FirefliesNear") as GPUParticles2D
	if far_particles == null or near_particles == null:
		return
	_firefly_texture = _build_firefly_texture()
	_apply_firefly_particles_setup(
		far_particles,
		38,
		14.0,
		Color(0.98, 0.87, 0.53, 0.0),
		Color(1.00, 0.93, 0.62, 0.72),
		6.0,
		16.0,
		Vector2(0.40, 0.72)
	)
	_apply_firefly_particles_setup(
		near_particles,
		22,
		9.5,
		Color(1.00, 0.90, 0.56, 0.0),
		Color(1.00, 0.96, 0.75, 0.95),
		10.0,
		22.0,
		Vector2(0.65, 1.05)
	)
	root.visible = false
	far_particles.emitting = false
	near_particles.emitting = false

func _build_firefly_texture() -> Texture2D:
	var size: int = 14
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := Vector2(6.5, 6.5)
	for y in range(size):
		for x in range(size):
			var p := Vector2(float(x), float(y))
			var d := p.distance_to(center)
			if d > 6.0:
				continue
			var alpha := clampf(1.0 - d / 6.0, 0.0, 1.0)
			var glow := alpha * alpha
			image.set_pixel(x, y, Color(1.0, 0.95, 0.68, glow))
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
	particles.randomness = 0.55
	particles.local_coords = false
	particles.z_index = 18
	particles.texture = _firefly_texture

	var particle_material := ParticleProcessMaterial.new()
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents = Vector3(1220.0, 420.0, 1.0)
	particle_material.direction = Vector3(0.0, -1.0, 0.0)
	particle_material.spread = 180.0
	particle_material.gravity = Vector3(0.0, -2.0, 0.0)
	particle_material.initial_velocity_min = speed_min
	particle_material.initial_velocity_max = speed_max
	particle_material.damping_min = 0.25
	particle_material.damping_max = 0.85
	particle_material.angular_velocity_min = -0.5
	particle_material.angular_velocity_max = 0.5
	particle_material.radial_accel_min = -8.0
	particle_material.radial_accel_max = 8.0
	particle_material.tangential_accel_min = -10.0
	particle_material.tangential_accel_max = 10.0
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

func _setup_atmosphere_overlay() -> void:
	_atmo_layer = CanvasLayer.new()
	_atmo_layer.name = "ForrestGradeLayer"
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

	var shader := load(FORREST_ATMO_SHADER_PATH) as Shader
	if shader == null:
		return
	_atmo_material = ShaderMaterial.new()
	_atmo_material.shader = shader
	_atmo_material.set_shader_parameter("evening_tint", Vector3(0.76, 0.84, 0.98))
	_atmo_material.set_shader_parameter("evening_strength", 0.36)
	_atmo_material.set_shader_parameter("contrast", 1.06)
	_atmo_material.set_shader_parameter("global_darkness", 0.42)
	_atmo_material.set_shader_parameter("shadow_strength", 0.52)
	_atmo_material.set_shader_parameter("shadow_scale", 3.35)
	_atmo_material.set_shader_parameter("shadow_speed", 0.078)
	_atmo_material.set_shader_parameter("heat_strength", 0.0)
	_atmo_material.set_shader_parameter("wind_dir", Vector2(0.72, 0.48))
	_atmo_material.set_shader_parameter("vignette_strength", 0.22)
	_atmo_material.set_shader_parameter("rain_strength", 0.52)
	_atmo_material.set_shader_parameter("rain_speed", 1.4)
	_atmo_material.set_shader_parameter("mist_strength", 0.22)
	_atmo_material.set_shader_parameter("flow_offset", _fog_flow_offset)
	_atmo_material.set_shader_parameter("world_offset", Vector2.ZERO)
	_atmo_rect.material = _atmo_material

func _on_viewport_resized() -> void:
	if _atmo_rect == null or not is_instance_valid(_atmo_rect):
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	_atmo_rect.position = Vector2.ZERO
	_atmo_rect.size = vp_size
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

func _setup_storm_flash() -> void:
	_storm_flash_layer = CanvasLayer.new()
	_storm_flash_layer.name = "ForrestStormFlash"
	_storm_flash_layer.layer = 3
	add_child(_storm_flash_layer)

	_storm_flash_rect = ColorRect.new()
	_storm_flash_rect.anchor_left = 0.0
	_storm_flash_rect.anchor_top = 0.0
	_storm_flash_rect.anchor_right = 1.0
	_storm_flash_rect.anchor_bottom = 1.0
	_storm_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_storm_flash_rect.color = Color(0.88, 0.93, 1.0, 0.0)
	_storm_flash_layer.add_child(_storm_flash_rect)

func _update_storm_flash(delta: float) -> void:
	_storm_flash_timer -= delta
	if _storm_flash_timer <= 0.0:
		_storm_flash_timer = randf_range(4.2, 8.8)
		_storm_flash_energy = randf_range(0.24, 0.42)
		if _atmo_material != null:
			_atmo_material.set_shader_parameter("lightning_flash", _storm_flash_energy)
	_storm_flash_energy = move_toward(_storm_flash_energy, 0.0, delta * 1.8)
	if _storm_flash_rect != null:
		_storm_flash_rect.color.a = _storm_flash_energy * 0.55
	if _atmo_material != null:
		_atmo_material.set_shader_parameter("lightning_flash", _storm_flash_energy)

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
