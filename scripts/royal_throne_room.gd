extends Node2D

const PLAYER_SCENE := preload("res://scenes/player.tscn")

var _player: CharacterBody2D
var _taro: CharacterBody2D
var _cutscene_started := false
var _dialogue_layer: CanvasLayer
var _dialogue_label: Label

func _ready() -> void:
	queue_redraw()
	_player = PLAYER_SCENE.instantiate() as CharacterBody2D
	_player.name = "player"
	_player.global_position = Vector2(220.0, 360.0)
	add_child(_player)
	_taro = get_node_or_null("ScarletTaro") as CharacterBody2D
	if _taro != null:
		_taro.set_physics_process(false)
	_build_dialogue_ui()

func _on_cutscene_trigger_body_entered(body: Node2D) -> void:
	if _cutscene_started or body != _player:
		return
	_run_arrival_cutscene()

func _run_arrival_cutscene() -> void:
	_cutscene_started = true
	_player.set_physics_process(false)
	_player.velocity = Vector2.ZERO
	var approach := create_tween()
	approach.tween_property(_player, "global_position", Vector2(500.0, 360.0), 1.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await approach.finished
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
	if _taro != null and is_instance_valid(_taro):
		_taro.set_physics_process(true)
	_player.set_physics_process(true)

func _build_dialogue_ui() -> void:
	_dialogue_layer = CanvasLayer.new()
	_dialogue_layer.layer = 420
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
	_dialogue_layer.visible = false

func _show_line(line: String) -> void:
	_dialogue_label.text = "SCARLET TARO\n" + line
	_dialogue_layer.visible = true

func _hide_line() -> void:
	if _dialogue_layer != null:
		_dialogue_layer.visible = false

func _draw() -> void:
	# A self-contained pixel-style throne chamber backdrop; the foreground boss
	# remains a separate scene instance and can later be placed on a TileMap.
	draw_rect(Rect2(-80, -64, 1440, 850), Color(0.025, 0.006, 0.012, 1.0))
	for x in range(0, 1280, 32):
		for y in range(64, 688, 32):
			var checker := int(x / 32) + int(y / 32)
			var shade := Color(0.115, 0.025, 0.038, 1.0) if checker % 2 == 0 else Color(0.085, 0.014, 0.027, 1.0)
			draw_rect(Rect2(x, y, 30, 30), shade)
	draw_rect(Rect2(0, 0, 1280, 70), Color(0.09, 0.007, 0.018, 1.0))
	draw_rect(Rect2(0, 650, 1280, 70), Color(0.055, 0.004, 0.012, 1.0))
	# Red carpet and the black-scarlet throne behind Taro.
	draw_colored_polygon(PackedVector2Array([Vector2(108, 650), Vector2(1150, 650), Vector2(860, 260), Vector2(700, 260), Vector2(420, 650)]), Color(0.38, 0.01, 0.04, 0.84))
	draw_rect(Rect2(760, 190, 180, 180), Color(0.055, 0.0, 0.012, 1.0))
	draw_rect(Rect2(780, 170, 140, 210), Color(0.31, 0.006, 0.028, 1.0))
	draw_rect(Rect2(800, 142, 100, 235), Color(0.62, 0.015, 0.055, 1.0))
	draw_rect(Rect2(820, 210, 60, 160), Color(0.08, 0.0, 0.012, 1.0))
	for x in [112.0, 1168.0]:
		draw_rect(Rect2(x, 120, 20, 380), Color(0.18, 0.012, 0.025, 1.0))
		draw_rect(Rect2(x + 4, 130, 12, 350), Color(0.78, 0.03, 0.065, 0.9))
