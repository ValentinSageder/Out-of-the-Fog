extends SceneTree

const DURATION := 30.0
const SHOTS := [
	{"time": 0.0, "scene": "res://scenes/World/World.tscn", "label": "A WORLD BEYOND THE VEIL"},
	{"time": 4.2, "scene": "res://scenes/World/farmlands.tscn", "label": "ANCIENT WILDS"},
	{"time": 8.2, "scene": "res://scenes/World/velmare.tscn", "label": "FORGOTTEN KINGDOMS"},
	{"time": 12.2, "scene": "res://scenes/dungeon_1.tscn", "label": "DESCEND INTO DARKNESS"},
	{"time": 16.4, "scene": "res://scenes/World/rift_(path_2).tscn", "label": "FACE THE RIFT"},
	{"time": 21.0, "scene": "res://scenes/World/rift_boss_realm_1.tscn", "label": "BREAK THE FOG"},
	{"time": 25.6, "scene": "res://scenes/World/World.tscn", "label": ""},
]

var elapsed := 0.0
var shot_index := -1
var shot_started_at := 0.0
var fog_triggered := false
var overlay_layer: CanvasLayer
var fade_rect: ColorRect
var caption: Label
var title: Label
var subtitle: Label


func _initialize() -> void:
	call_deferred("_setup")


func _setup() -> void:
	for action in [&"move_left", &"move_right", &"move_up", &"move_down", &"attack", &"spin_attack"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	_build_overlay()
	_start_shot(0)


func _process(delta: float) -> bool:
	elapsed += delta
	if elapsed >= DURATION:
		_release_inputs()
		quit()
		return true
	var next_index := shot_index + 1
	if next_index < SHOTS.size() and elapsed >= float(SHOTS[next_index]["time"]):
		_start_shot(next_index)
	_drive_current_shot()
	_update_overlay()
	return false


func _start_shot(index: int) -> void:
	_release_inputs()
	shot_index = index
	shot_started_at = elapsed
	fog_triggered = false
	change_scene_to_file(String(SHOTS[index]["scene"]))
	caption.text = String(SHOTS[index]["label"])
	caption.visible = not caption.text.is_empty()


func _drive_current_shot() -> void:
	var local_time := elapsed - shot_started_at
	if local_time < 0.42:
		return
	_normalize_portrait_camera()
	match shot_index:
		0:
			_press_move(&"move_right", local_time < 3.7)
		1:
			_press_move(&"move_down", local_time < 3.3)
			_pulse_action(&"attack", local_time, 1.0)
		2:
			_press_move(&"move_right", local_time < 3.3)
		3:
			_press_move(&"move_right", local_time < 3.4)
			_pulse_action(&"attack", local_time, 0.82)
		4:
			_press_move(&"move_up", local_time < 3.8)
			_pulse_action(&"spin_attack", local_time, 1.25)
		5:
			_press_move(&"move_right", local_time < 3.5)
			_pulse_action(&"attack", local_time, 0.65)
		6:
			_press_move(&"move_up", local_time < 2.0)
			if local_time >= 0.65 and not fog_triggered:
				fog_triggered = true
				var player := get_first_node_in_group("player")
				if player != null and player.has_method("request_mobile_bracelet_power"):
					player.call("request_mobile_bracelet_power")


func _normalize_portrait_camera() -> void:
	var viewport_size := root.get_viewport().get_visible_rect().size
	if viewport_size.x >= viewport_size.y:
		return
	var camera := root.get_viewport().get_camera_2d()
	if camera == null or camera.has_meta("trailer_portrait_zoom"):
		return
	camera.set_meta("trailer_portrait_zoom", true)
	var scale_factor := viewport_size.y / viewport_size.x
	camera.zoom *= scale_factor


func _press_move(action: StringName, active: bool) -> void:
	if active:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _pulse_action(action: StringName, local_time: float, interval: float) -> void:
	if fmod(local_time, interval) < 0.12:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _release_inputs() -> void:
	for action in [&"move_left", &"move_right", &"move_up", &"move_down", &"attack", &"spin_attack"]:
		Input.action_release(action)


func _build_overlay() -> void:
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 1000
	root.add_child(overlay_layer)
	fade_rect = ColorRect.new()
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color.BLACK
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_layer.add_child(fade_rect)
	caption = Label.new()
	caption.anchor_left = 0.06
	caption.anchor_top = 0.84
	caption.anchor_right = 0.94
	caption.anchor_bottom = 0.94
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 26)
	caption.add_theme_color_override("font_color", Color(0.93, 0.91, 0.82))
	caption.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	caption.add_theme_constant_override("shadow_offset_x", 2)
	caption.add_theme_constant_override("shadow_offset_y", 2)
	overlay_layer.add_child(caption)
	title = Label.new()
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text = "OUT OF THE FOG"
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color(0.94, 0.95, 1.0))
	title.visible = false
	overlay_layer.add_child(title)
	subtitle = Label.new()
	subtitle.anchor_left = 0.1
	subtitle.anchor_top = 0.60
	subtitle.anchor_right = 0.9
	subtitle.anchor_bottom = 0.72
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.text = "THE MIST REMEMBERS"
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.55, 0.78, 0.84))
	subtitle.visible = false
	overlay_layer.add_child(subtitle)


func _update_overlay() -> void:
	var local_time := elapsed - shot_started_at
	var shot_end := DURATION
	if shot_index + 1 < SHOTS.size():
		shot_end = float(SHOTS[shot_index + 1]["time"])
	var remaining := shot_end - elapsed
	var alpha := 0.0
	if local_time < 0.35:
		alpha = 1.0 - local_time / 0.35
	elif remaining < 0.25:
		alpha = 1.0 - remaining / 0.25
	if elapsed >= 27.7:
		alpha = smoothstep(27.7, 28.5, elapsed)
		caption.visible = false
		title.visible = elapsed >= 28.25
		subtitle.visible = title.visible
	fade_rect.color.a = clampf(alpha, 0.0, 1.0)
