extends Node3D

@export_file("*.tscn") var next_scene_path: String = "res://scenes/start_gate.tscn"
@export var game_title: String = "OUT OF THE FOG"
@export var subtitle: String = "A PROCEDURAL ODYSSEY"
@export var intro_duration: float = 12.0

const PARTICLE_COUNT := 40000
const GOLD_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform float reveal_progress : hint_range(0.0, 1.0) = 0.0;
varying float sparkle_seed;

void vertex() {
	float id = float(INSTANCE_ID);
	sparkle_seed = fract(sin(id * 12.9898 + 78.233) * 43758.5453);
}

void fragment() {
	if (sparkle_seed > reveal_progress) {
		discard;
	}

	vec2 centered_uv = abs(UV * 2.0 - 1.0);
	float edge_distance = max(centered_uv.x, centered_uv.y);
	float grain = 1.0 - smoothstep(0.84, 0.94, edge_distance);
	if (grain <= 0.01) {
		discard;
	}

	float twinkle = 0.5 + 0.5 * sin(TIME * (2.0 + sparkle_seed * 8.0) + sparkle_seed * 31.0);
	vec3 bronze = vec3(0.38, 0.12, 0.025);
	vec3 gold = vec3(1.25, 0.56, 0.12);
	vec3 whitegold = vec3(2.5, 1.8, 0.95);
	vec3 color = mix(bronze, gold, smoothstep(0.0, 0.72, sparkle_seed));
	color = mix(color, whitegold, pow(twinkle, 8.0) * 0.8);
	float hdr_flash = pow(twinkle, 18.0) * 5.5;
	ALBEDO = color;
	EMISSION = color * (0.25 + hdr_flash);
	ALPHA = grain * (0.45 + twinkle * 0.55);
}
"""

var _elapsed := 0.0
var _is_transitioning := false
var _camera: Camera3D
var _network_material: ShaderMaterial
var _dust_material: ShaderMaterial
var _fade_rect: ColorRect
var _title_label: Label
var _subtitle_label: Label
var _skip_label: Label
var _opening_tween: Tween


func _ready() -> void:
	intro_duration = maxf(intro_duration, 1.0)
	_create_world()
	_create_network()
	_create_dust()
	_create_title_overlay()
	_start_opening_tween()


func _process(delta: float) -> void:
	if _is_transitioning:
		return
	_elapsed += delta
	_move_camera()
	if _elapsed >= intro_duration - 0.8:
		_finish_intro()


func _input(event: InputEvent) -> void:
	if _is_transitioning:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		_finish_intro()
	elif event is InputEventMouseButton and event.pressed:
		_finish_intro()


func _create_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.glow_enabled = true
	environment.glow_intensity = 0.82
	environment.glow_bloom = 0.08
	environment.glow_hdr_threshold = 1.6

	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var camera_attributes := CameraAttributesPractical.new()
	camera_attributes.dof_blur_near_enabled = true
	camera_attributes.dof_blur_far_enabled = true
	camera_attributes.dof_blur_amount = 0.045
	camera_attributes.dof_blur_near_distance = 2.0
	camera_attributes.dof_blur_near_transition = 8.0
	camera_attributes.dof_blur_far_distance = 38.0
	camera_attributes.dof_blur_far_transition = 18.0

	_camera = Camera3D.new()
	_camera.name = "OpeningCamera"
	_camera.current = true
	_camera.fov = 48.0
	_camera.attributes = camera_attributes
	_camera.position = Vector3(0.0, 0.0, 32.0)
	add_child(_camera)
	_camera.look_at(Vector3.ZERO)

	var amber_light := OmniLight3D.new()
	amber_light.name = "AmberBacklight"
	amber_light.light_color = Color(1.0, 0.57, 0.25)
	amber_light.light_energy = 4.0
	amber_light.omni_range = 42.0
	amber_light.position = Vector3(8.0, 4.0, -9.0)
	add_child(amber_light)

	var soft_fill := OmniLight3D.new()
	soft_fill.name = "GoldFill"
	soft_fill.light_color = Color(1.0, 0.78, 0.48)
	soft_fill.light_energy = 1.6
	soft_fill.omni_range = 32.0
	soft_fill.position = Vector3(-9.0, -3.0, 7.0)
	add_child(soft_fill)


func _create_network() -> void:
	var segments := _build_network_segments()
	if segments.size() < 2:
		return

	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_network_material = _make_gold_material()
	quad.material = _network_material

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quad
	multimesh.instance_count = PARTICLE_COUNT

	var random := RandomNumberGenerator.new()
	random.randomize()
	var camera_basis := _camera.global_transform.basis.orthonormalized()
	var edge_count := segments.size() / 2
	for index in range(PARTICLE_COUNT):
		var edge_index := int(index * edge_count / PARTICLE_COUNT)
		var start := segments[edge_index * 2]
		var finish := segments[edge_index * 2 + 1]
		var point := start.lerp(finish, random.randf())
		point += Vector3(
			random.randf_range(-0.12, 0.12),
			random.randf_range(-0.12, 0.12),
			random.randf_range(-0.12, 0.12)
		)
		var particle_scale := random.randf_range(0.028, 0.075)
		var particle_basis := camera_basis.scaled(Vector3.ONE * particle_scale)
		multimesh.set_instance_transform(index, Transform3D(particle_basis, point))

	var network := MultiMeshInstance3D.new()
	network.name = "GoldSandNetwork"
	network.multimesh = multimesh
	network.material_override = _network_material
	network.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	network.extra_cull_margin = 32.0
	add_child(network)


func _build_network_segments() -> Array[Vector3]:
	var segments: Array[Vector3] = []
	var shell_radii: Array[float] = [8.0, 13.0, 18.0]
	var latitude_count := 10
	var longitude_count := 28

	for shell_index in range(shell_radii.size()):
		var shell_radius := shell_radii[shell_index]
		var rings: Array[Array] = []
		for latitude in range(1, latitude_count):
			var theta := PI * float(latitude) / float(latitude_count)
			var ring: Array[Vector3] = []
			for longitude in range(longitude_count):
				var phi := TAU * float(longitude) / float(longitude_count)
				var ripple := sin(phi * 3.0 + theta * 4.0 + float(shell_index)) * 0.38
				ripple += sin(phi * 7.0 - theta * 3.0) * 0.12
				var radius := shell_radius + ripple
				var point := Vector3(
					radius * sin(theta) * cos(phi),
					radius * cos(theta),
					radius * sin(theta) * sin(phi)
				)
				point.z += sin(theta * 5.0 + phi * 2.0) * 0.5
				ring.append(point)
			rings.append(ring)

		for ring_index in range(rings.size()):
			var ring: Array = rings[ring_index]
			for longitude in range(longitude_count):
				var next_longitude := (longitude + 1) % longitude_count
				_add_segment(segments, ring[longitude], ring[next_longitude])
				if ring_index + 1 < rings.size():
					var next_ring: Array = rings[ring_index + 1]
					_add_segment(segments, ring[longitude], next_ring[longitude])
					if (longitude + ring_index + shell_index) % 2 == 0:
						_add_segment(segments, ring[longitude], next_ring[next_longitude])
					else:
						_add_segment(segments, ring[next_longitude], next_ring[longitude])

		var top := Vector3(0.0, shell_radius * 0.92, 0.0)
		var bottom := Vector3(0.0, -shell_radius * 0.92, 0.0)
		for longitude in range(longitude_count):
			_add_segment(segments, top, rings[0][longitude])
			_add_segment(segments, bottom, rings[rings.size() - 1][longitude])

	return segments


func _add_segment(segments: Array[Vector3], start: Vector3, finish: Vector3) -> void:
	segments.append(start)
	segments.append(finish)


func _create_dust() -> void:
	var dust_quad := QuadMesh.new()
	dust_quad.size = Vector2(0.4, 0.4)
	_dust_material = _make_gold_material()
	dust_quad.material = _dust_material

	var process_material := ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process_material.emission_sphere_radius = 20.0
	process_material.direction = Vector3.ZERO
	process_material.spread = 180.0
	process_material.gravity = Vector3.ZERO
	process_material.initial_velocity_min = 0.04
	process_material.initial_velocity_max = 0.35
	process_material.scale_min = 0.035
	process_material.scale_max = 0.18
	process_material.turbulence_enabled = true
	process_material.turbulence_noise_scale = 1.8
	process_material.turbulence_noise_speed = Vector3(0.12, 0.08, 0.1)
	process_material.turbulence_influence = Vector2(0.28, 0.28)

	var dust := GPUParticles3D.new()
	dust.name = "FloatingGoldDust"
	dust.amount = 1800
	dust.lifetime = 8.0
	dust.preprocess = 2.0
	dust.explosiveness = 0.0
	dust.randomness = 0.8
	dust.emitting = true
	dust.visibility_aabb = AABB(Vector3(-24.0, -24.0, -24.0), Vector3(48.0, 48.0, 48.0))
	dust.process_material = process_material
	dust.draw_pass_1 = dust_quad
	add_child(dust)


func _make_gold_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = GOLD_SHADER_CODE
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("reveal_progress", 0.0)
	return material


func _create_title_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "OpeningTitle"
	canvas.layer = 10
	add_child(canvas)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "Fade"
	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(_fade_rect)

	_title_label = Label.new()
	_title_label.name = "GameTitle"
	_title_label.text = _add_letter_spacing(game_title.to_upper())
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.anchor_left = 0.5
	_title_label.anchor_right = 0.5
	_title_label.anchor_top = 0.46
	_title_label.anchor_bottom = 0.46
	_title_label.offset_left = -500.0
	_title_label.offset_right = 500.0
	_title_label.offset_top = -36.0
	_title_label.offset_bottom = 36.0
	_title_label.add_theme_font_size_override("font_size", 46)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.68))
	_title_label.add_theme_color_override("font_shadow_color", Color(1.0, 0.56, 0.18, 0.55))
	_title_label.add_theme_constant_override("shadow_offset_y", 2)
	_title_label.modulate.a = 0.0
	canvas.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.name = "Subtitle"
	_subtitle_label.text = subtitle.to_upper()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.anchor_left = 0.5
	_subtitle_label.anchor_right = 0.5
	_subtitle_label.anchor_top = 0.54
	_subtitle_label.anchor_bottom = 0.54
	_subtitle_label.offset_left = -420.0
	_subtitle_label.offset_right = 420.0
	_subtitle_label.offset_top = -16.0
	_subtitle_label.offset_bottom = 16.0
	_subtitle_label.add_theme_font_size_override("font_size", 16)
	_subtitle_label.add_theme_color_override("font_color", Color(0.86, 0.79, 0.63))
	_subtitle_label.modulate.a = 0.0
	canvas.add_child(_subtitle_label)

	_skip_label = Label.new()
	_skip_label.name = "SkipHint"
	_skip_label.text = "PRESS ENTER, ESC OR CLICK TO SKIP"
	_skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_label.anchor_left = 0.5
	_skip_label.anchor_right = 0.5
	_skip_label.anchor_top = 0.94
	_skip_label.anchor_bottom = 0.94
	_skip_label.offset_left = -220.0
	_skip_label.offset_right = 220.0
	_skip_label.offset_top = -12.0
	_skip_label.offset_bottom = 12.0
	_skip_label.add_theme_font_size_override("font_size", 11)
	_skip_label.add_theme_color_override("font_color", Color(0.72, 0.79, 0.75, 0.72))
	_skip_label.modulate.a = 0.0
	canvas.add_child(_skip_label)


func _start_opening_tween() -> void:
	_opening_tween = create_tween()
	_opening_tween.set_parallel(true)
	_opening_tween.tween_property(_fade_rect, "color:a", 0.0, 2.0).from(1.0)
	_opening_tween.tween_method(_set_reveal_progress, 0.0, 1.0, minf(4.0, intro_duration))
	_opening_tween.tween_property(_title_label, "modulate:a", 1.0, 1.4).set_delay(minf(4.5, intro_duration * 0.48))
	_opening_tween.tween_property(_subtitle_label, "modulate:a", 1.0, 1.2).set_delay(minf(5.2, intro_duration * 0.55))
	_opening_tween.tween_property(_skip_label, "modulate:a", 1.0, 0.6).set_delay(1.5)


func _set_reveal_progress(progress: float) -> void:
	if _network_material != null:
		_network_material.set_shader_parameter("reveal_progress", progress)
	if _dust_material != null:
		_dust_material.set_shader_parameter("reveal_progress", progress)


func _move_camera() -> void:
	var progress := clampf(_elapsed / intro_duration, 0.0, 1.0)
	_camera.position = Vector3(
		sin(progress * TAU * 0.32) * 2.6,
		sin(progress * PI * 0.8) * 1.2,
		lerpf(32.0, 17.0, progress)
	)
	var look_target := Vector3(sin(progress * TAU * 0.18) * 0.8, 0.0, -1.0)
	_camera.look_at(look_target)


func _add_letter_spacing(text: String) -> String:
	var letters := PackedStringArray()
	for index in range(text.length()):
		letters.append(text.substr(index, 1))
	return " ".join(letters)


func _finish_intro() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	if _opening_tween != null and _opening_tween.is_running():
		_opening_tween.kill()

	var outro := create_tween()
	outro.set_parallel(true)
	outro.tween_property(_fade_rect, "color:a", 1.0, 0.8).from(_fade_rect.color.a)
	outro.tween_property(_title_label, "modulate:a", 0.0, 0.6)
	outro.tween_property(_subtitle_label, "modulate:a", 0.0, 0.6)
	outro.tween_property(_skip_label, "modulate:a", 0.0, 0.4)
	await outro.finished

	if not next_scene_path.is_empty() and ResourceLoader.exists(next_scene_path):
		get_tree().change_scene_to_file(next_scene_path)
	else:
		get_tree().reload_current_scene()
