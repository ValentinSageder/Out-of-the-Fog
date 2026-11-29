extends Node2D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const GREAT_FOG_OVERLAY := preload("res://scripts/great_fog_finale_overlay.gd")

var _player: CharacterBody2D
var _taro: CharacterBody2D
var _cutscene_started := false
var _fight_started := false
var _fight_finished := false
var _dialogue_layer: CanvasLayer
var _dialogue_label: Label
var _ending_label: Label
var _fog_overlay: GreatFogFinaleOverlay
var _hand_sprite: Sprite2D
var _full_player_stats: Dictionary = {}
var _taro_collision_layer := 0
var _taro_collision_mask := 0

func _ready() -> void:
	queue_redraw()
	_player = PLAYER_SCENE.instantiate() as CharacterBody2D
	_player.name = "player"
	_player.global_position = Vector2(220.0, 360.0)
	add_child(_player)
	_taro = get_node_or_null("ScarletTaro") as CharacterBody2D
	_build_fog_overlay()
	_build_dialogue_ui()
	if _taro != null:
		_taro_collision_layer = _taro.collision_layer
		_taro_collision_mask = _taro.collision_mask
		_taro.set_physics_process(false)
		_taro.visible = false
		_taro.collision_layer = 0
		_taro.collision_mask = 0
		if not _taro.died.is_connected(_on_great_fog_defeated):
			_taro.died.connect(_on_great_fog_defeated)
	if global.great_fog_defeated:
		_prepare_cleared_throne_room()

func _on_cutscene_trigger_body_entered(body: Node2D) -> void:
	if global.great_fog_defeated or _cutscene_started or body != _player:
		return
	_run_arrival_cutscene()

func _run_arrival_cutscene() -> void:
	_cutscene_started = true
	_player.set_physics_process(false)
	_player.velocity = Vector2.ZERO
	var approach := create_tween()
	approach.tween_property(_player, "global_position", Vector2(500.0, 360.0), 1.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await approach.finished
	_full_player_stats = _player.call("get_great_fog_stat_snapshot") as Dictionary
	await _play_severing_cutscene()
	_player.call("begin_great_fog_split")
	if _taro != null and is_instance_valid(_taro):
		_taro.call("configure_scarlet_from_stat_snapshot", _full_player_stats)
		_taro.visible = true
		_taro.collision_layer = _taro_collision_layer
		_taro.collision_mask = _taro_collision_mask
	var speeches := [
		"So you have reached me.",
		"...",
		"You sure are powerful.",
		"You might even be stronger than her.",
		"However, I am beyond strength.",
		"I AM THE GREAT FOG.",
		"I AM GOD.",
		"AND YOU WILL BOW BEFORE ME.",
	]
	for line in speeches:
		_show_line(line)
		await get_tree().create_timer(2.15 if line.length() < 28 else 2.8).timeout
	_hide_line()
	var clear_for_fight := create_tween()
	clear_for_fight.tween_property(_fog_overlay, "fog_amount", 0.32, 1.15)
	await clear_for_fight.finished
	if _taro != null and is_instance_valid(_taro):
		_taro.set_physics_process(true)
	_player.set_physics_process(true)
	_fight_started = true

func _play_severing_cutscene() -> void:
	_hand_sprite = Sprite2D.new()
	_hand_sprite.name = "SeveredHandPixelArt"
	_hand_sprite.texture = _create_severed_hand_texture()
	_hand_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hand_sprite.global_position = _player.global_position + Vector2(8.0, 2.0)
	_hand_sprite.z_index = 300
	add_child(_hand_sprite)
	var camera := get_node_or_null("ThroneRoomCamera") as Camera2D
	var hand_fall := create_tween().set_parallel(true)
	hand_fall.tween_property(_hand_sprite, "global_position", _player.global_position + Vector2(42.0, 64.0), 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	hand_fall.tween_property(_hand_sprite, "rotation", TAU * 1.25, 0.62)
	hand_fall.tween_property(_hand_sprite, "modulate", Color(0.95, 0.18, 0.20, 1.0), 0.18)
	if camera != null:
		var shake := create_tween()
		shake.tween_property(camera, "offset", Vector2(13.0, -7.0), 0.055)
		shake.tween_property(camera, "offset", Vector2(-10.0, 8.0), 0.055)
		shake.tween_property(camera, "offset", Vector2(7.0, -4.0), 0.055)
		shake.tween_property(camera, "offset", Vector2.ZERO, 0.08)
	var fog_in := create_tween()
	fog_in.tween_property(_fog_overlay, "fog_amount", 1.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fog_in.finished
	await get_tree().create_timer(0.45).timeout
	if _hand_sprite != null and is_instance_valid(_hand_sprite):
		_hand_sprite.queue_free()

func _on_great_fog_defeated(_victim: Node, _killer: Node) -> void:
	if _fight_finished:
		return
	_fight_finished = true
	_player.set_physics_process(false)
	_player.velocity = Vector2.ZERO
	_player.call("end_great_fog_split", true)
	global.great_fog_defeated = true
	global.save_to_disk()
	global.unlock_achievement("fogbreaker")
	var final_mist := create_tween()
	final_mist.tween_property(_fog_overlay, "fog_amount", 1.0, 0.7)
	await final_mist.finished
	_show_ending("THE GREAT FOG IS BROKEN")
	await get_tree().create_timer(2.4).timeout
	var dawn := create_tween()
	dawn.tween_property(_fog_overlay, "fog_amount", 0.0, 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await dawn.finished
	_show_ending("OUT OF THE FOG\nTHE REALM HAS AN EMPEROR")
	await get_tree().create_timer(4.0).timeout
	global.transition_with_loading("res://scenes/World/hohenfels.tscn", "A Realm Reborn", 1.0, 0.7)

func _prepare_cleared_throne_room() -> void:
	_cutscene_started = true
	_fog_overlay.fog_amount = 0.0
	if _taro != null and is_instance_valid(_taro):
		_taro.queue_free()
	_show_ending("THE GREAT FOG HAS LIFTED")
	await get_tree().create_timer(2.4).timeout
	if _ending_label != null:
		_ending_label.visible = false
		_dialogue_layer.visible = false

func _build_fog_overlay() -> void:
	var fog_layer := CanvasLayer.new()
	fog_layer.layer = 590
	add_child(fog_layer)
	_fog_overlay = GREAT_FOG_OVERLAY.new() as GreatFogFinaleOverlay
	fog_layer.add_child(_fog_overlay)

func _build_dialogue_ui() -> void:
	_dialogue_layer = CanvasLayer.new()
	_dialogue_layer.layer = 620
	add_child(_dialogue_layer)
	var panel := Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -430.0
	panel.offset_right = 430.0
	panel.offset_top = -155.0
	panel.offset_bottom = -44.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.005, 0.012, 0.94)
	style.border_color = Color(0.9, 0.04, 0.09, 0.92)
	style.set_border_width_all(3)
	style.set_corner_radius_all(5)
	panel.add_theme_stylebox_override("panel", style)
	_dialogue_layer.add_child(panel)
	_dialogue_label = Label.new()
	_dialogue_label.anchor_right = 1.0
	_dialogue_label.anchor_bottom = 1.0
	_dialogue_label.offset_left = 32.0
	_dialogue_label.offset_right = -32.0
	_dialogue_label.offset_top = 24.0
	_dialogue_label.offset_bottom = -20.0
	_dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialogue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_label.add_theme_font_size_override("font_size", 27)
	_dialogue_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.72, 1.0))
	panel.add_child(_dialogue_label)
	_ending_label = Label.new()
	_ending_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ending_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ending_label.add_theme_font_size_override("font_size", 42)
	_ending_label.add_theme_color_override("font_color", Color(0.92, 0.95, 0.94, 1.0))
	_ending_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.03, 0.04, 0.95))
	_ending_label.add_theme_constant_override("shadow_offset_x", 3)
	_ending_label.add_theme_constant_override("shadow_offset_y", 3)
	_dialogue_layer.add_child(_ending_label)
	_dialogue_layer.visible = false

func _show_line(line: String) -> void:
	_dialogue_label.text = "SCARLET TARO\n" + line
	_dialogue_label.get_parent().visible = true
	_ending_label.visible = false
	_dialogue_layer.visible = true

func _hide_line() -> void:
	if _dialogue_layer != null:
		_dialogue_layer.visible = false

func _show_ending(text: String) -> void:
	_dialogue_layer.visible = true
	_dialogue_label.get_parent().visible = false
	_ending_label.text = text
	_ending_label.visible = true

func _create_severed_hand_texture() -> Texture2D:
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var skin := Color("d29a70")
	var shade := Color("79493c")
	var blood := Color("b20f26")
	for y in range(5, 11):
		for x in range(5, 11):
			image.set_pixel(x, y, skin if x < 9 and y < 9 else shade)
	for finger in range(4):
		image.set_pixel(7 + finger, 3 + (finger % 2), skin)
		image.set_pixel(7 + finger, 4 + (finger % 2), skin)
	image.set_pixel(4, 8, skin)
	image.set_pixel(3, 7, skin)
	image.set_pixel(5, 11, blood)
	image.set_pixel(6, 11, blood)
	image.set_pixel(7, 12, blood)
	image.set_pixel(8, 11, blood)
	return ImageTexture.create_from_image(image)

func _draw() -> void:
	draw_rect(Rect2(-80, -64, 1440, 850), Color(0.025, 0.006, 0.012, 1.0))
	for x in range(0, 1280, 32):
		for y in range(64, 688, 32):
			var checker := int(x / 32) + int(y / 32)
			var shade := Color(0.115, 0.025, 0.038, 1.0) if checker % 2 == 0 else Color(0.085, 0.014, 0.027, 1.0)
			draw_rect(Rect2(x, y, 30, 30), shade)
	draw_rect(Rect2(0, 0, 1280, 70), Color(0.09, 0.007, 0.018, 1.0))
	draw_rect(Rect2(0, 650, 1280, 70), Color(0.055, 0.004, 0.012, 1.0))
	draw_colored_polygon(PackedVector2Array([Vector2(108, 650), Vector2(1150, 650), Vector2(860, 260), Vector2(700, 260), Vector2(420, 650)]), Color(0.38, 0.01, 0.04, 0.84))
	draw_rect(Rect2(760, 190, 180, 180), Color(0.055, 0.0, 0.012, 1.0))
	draw_rect(Rect2(780, 170, 140, 210), Color(0.31, 0.006, 0.028, 1.0))
	draw_rect(Rect2(800, 142, 100, 235), Color(0.62, 0.015, 0.055, 1.0))
	draw_rect(Rect2(820, 210, 60, 160), Color(0.08, 0.0, 0.012, 1.0))
	for x in [112.0, 1168.0]:
		draw_rect(Rect2(x, 120, 20, 380), Color(0.18, 0.012, 0.025, 1.0))
		draw_rect(Rect2(x + 4, 130, 12, 350), Color(0.78, 0.03, 0.065, 0.9))
