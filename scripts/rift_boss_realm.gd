extends Node2D

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")

const RIFT_SCENE := "res://scenes/World/rift_(path_2).tscn"
const FORREST_SCENE := "res://scenes/World/forrest.tscn"
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const LUMI_SCENE := preload("res://scenes/World/Lumi.tscn")
const VAMPIRE_BOSS_SCENE := preload("res://scenes/Enemies/vampire_rift_boss.tscn")
const RIDDLE_FOG_SHADER := preload("res://shaders/rift_riddle_fog.gdshader")
const REALM_NAMES: Array[String] = [
	"DAS TAL DER TARO",
	"DER ENGPASS DES EWIGEN NEBELS",
	"TAROS SCHLOSS",
]
const REALM_COLORS: Array[Color] = [
	Color(0.22, 0.42, 0.48, 1.0),
	Color(0.54, 0.12, 0.25, 1.0),
	Color(0.72, 0.25, 0.08, 1.0),
]
const RIDDLE_QUESTIONS: Array[Dictionary] = [
	{
		"question": "I woke beside the wanderer, though his own name slept. What am I?",
		"answers": ["The Sword of Forgetting", "The Memorium", "The Golden Hammer"],
		"correct": "The Sword of Forgetting",
	},
	{
		"question": "Of three masteries, which path did Necron choose first?",
		"answers": ["Strength", "Speed", "Resilience"],
		"correct": "Strength",
	},
	{
		"question": "Who served Lumi and first guided the nameless Necron?",
		"answers": ["Käman", "Stahlhammer", "Raimund"],
		"correct": "Käman",
	},
	{
		"question": "Where did Taro make his first move and imprison Lumi?",
		"answers": ["The Pass of Eternal Fog", "The Valley of Taro", "Eisenwacht"],
		"correct": "The Pass of Eternal Fog",
	},
	{
		"question": "Which city keeps watch at the living fog's edge?",
		"answers": ["Eisenwacht", "Aurealux", "Zion"],
		"correct": "Eisenwacht",
	},
	{
		"question": "Who forged the armor that grows stronger beside Necron?",
		"answers": ["Stahlhammer", "Siegfried", "Azurio"],
		"correct": "Stahlhammer",
	},
	{
		"question": "Who lived in the Foggy and wielded elemental magic?",
		"answers": ["Sadan", "Aurealux", "Lumi"],
		"correct": "Sadan",
	},
	{
		"question": "What name did Necron's fellowship choose?",
		"answers": ["The Golden Light", "The Forgotten Sword", "The Ten Paths"],
		"correct": "The Golden Light",
	},
	{
		"question": "Before darkness claimed him, Taro was the god of what?",
		"answers": ["Vengeance", "Justice", "Creation"],
		"correct": "Vengeance",
	},
	{
		"question": "How many deaths barred Necron's road to Taro's castle?",
		"answers": ["Seven", "Ten", "Three"],
		"correct": "Seven",
	},
]

@export_range(1, 3, 1) var boss_tier: int = 1

var _player: Node2D
var _boss: Node2D
var _lumi: Node2D
var _returning: bool = false
var _victory_label: Label
var _fog_layer: CanvasLayer
var _fog_rect: ColorRect
var _fog_material: ShaderMaterial
var _riddle_layer: CanvasLayer
var _riddle_panel: PanelContainer
var _riddle_progress: Label
var _riddle_question: Label
var _riddle_status: Label
var _riddle_buttons: Array[Button] = []
var _riddle_index: int = 0
var _riddle_answer_locked: bool = false
var _riddle_rng := RandomNumberGenerator.new()

func _ready() -> void:
	global.transition_scene = false
	if global.get_rift_remaining_seconds() <= 0:
		_return_to_forrest_after_timeout()
		return
	_build_realm()
	_spawn_player()
	_spawn_boss()
	if boss_tier == 2:
		_spawn_lumi_prisoner()
	_setup_realm_title()
	if boss_tier == 2:
		_start_fog_riddle_trial()

func _process(_delta: float) -> void:
	if _returning:
		return
	if global.get_rift_remaining_seconds() <= 0:
		_return_to_forrest_after_timeout()

func _build_realm() -> void:
	var tier_index := boss_tier - 1
	var accent := REALM_COLORS[tier_index]
	var background_layer := CanvasLayer.new()
	background_layer.layer = -20
	add_child(background_layer)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.012, 0.012, 0.022, 1.0).lerp(Color(accent, 1.0), 0.09)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_layer.add_child(backdrop)

	var floor_shadow := Polygon2D.new()
	floor_shadow.polygon = PackedVector2Array([
		Vector2(-462.0, -322.0), Vector2(462.0, -322.0),
		Vector2(462.0, 322.0), Vector2(-462.0, 322.0),
	])
	floor_shadow.color = Color(0.025, 0.025, 0.040, 1.0)
	floor_shadow.z_index = -12
	add_child(floor_shadow)

	var floor := Polygon2D.new()
	floor.polygon = PackedVector2Array([
		Vector2(-430.0, -290.0), Vector2(430.0, -290.0),
		Vector2(430.0, 290.0), Vector2(-430.0, 290.0),
	])
	floor.color = Color(0.075, 0.072, 0.095, 1.0).lerp(accent.darkened(0.62), 0.34)
	floor.z_index = -11
	add_child(floor)

	_add_ritual_circle(Vector2.ZERO, 150.0, Color(accent, 0.32), 3.0)
	_add_ritual_circle(Vector2.ZERO, 86.0, Color(accent.lightened(0.18), 0.26), 2.0)
	_add_ritual_circle(Vector2(0.0, -120.0), 42.0, Color(accent, 0.44), 2.0)
	_add_realm_relics(accent)
	_add_arena_boundaries()

func _add_ritual_circle(center: Vector2, radius: float, color: Color, width: float) -> void:
	var ring := Line2D.new()
	ring.width = width
	ring.default_color = color
	ring.closed = true
	ring.z_index = -8
	for index in range(65):
		var angle := TAU * float(index) / 64.0
		ring.add_point(center + Vector2(cos(angle), sin(angle)) * radius)
	add_child(ring)

func _add_realm_relics(accent: Color) -> void:
	var door_texture := load("res://art/Rift/PNG/Objects_separately/Scull_door_shadow%d.png" % boss_tier) as Texture2D
	var ruin_texture := load("res://art/Rift/PNG/Objects_separately/Ruin_shadow%d_5.png" % boss_tier) as Texture2D
	var crystal_texture := load("res://art/Rift/PNG/Objects_separately/Crystal_shadow%d_4.png" % boss_tier) as Texture2D
	if door_texture != null:
		var throne_gate := Sprite2D.new()
		throne_gate.texture = door_texture
		throne_gate.position = Vector2(0.0, -252.0)
		throne_gate.scale = Vector2.ONE * (1.8 + (float(boss_tier) * 0.12))
		throne_gate.modulate = Color.WHITE.lerp(accent, 0.30)
		throne_gate.z_index = -4
		add_child(throne_gate)
	var relic_positions := [
		Vector2(-350.0, -225.0), Vector2(350.0, -225.0),
		Vector2(-370.0, 105.0), Vector2(370.0, 105.0),
		Vector2(-278.0, 244.0), Vector2(278.0, 244.0),
	]
	for index in range(relic_positions.size()):
		if ruin_texture != null:
			var ruin := Sprite2D.new()
			ruin.texture = ruin_texture
			ruin.position = relic_positions[index]
			ruin.scale = Vector2.ONE * (1.25 + (float(boss_tier) * 0.10))
			ruin.modulate = Color(0.72, 0.72, 0.78, 1.0).lerp(accent, 0.24)
			ruin.z_index = -4
			add_child(ruin)
		if crystal_texture != null:
			var crystal := Sprite2D.new()
			crystal.texture = crystal_texture
			crystal.position = relic_positions[index] + Vector2(28.0 if index % 2 == 0 else -28.0, 8.0)
			crystal.scale = Vector2.ONE * (1.4 + (float(boss_tier) * 0.16))
			crystal.modulate = accent.lightened(0.18)
			crystal.z_index = -3
			add_child(crystal)

func _add_arena_boundaries() -> void:
	var walls := StaticBody2D.new()
	walls.name = "RealmWalls"
	walls.collision_layer = PHYSICS_LAYERS.WORLD
	walls.collision_mask = PHYSICS_LAYERS.ACTORS | PHYSICS_LAYERS.PLAYER
	add_child(walls)
	_add_wall_shape(walls, Vector2(0.0, -306.0), Vector2(920.0, 32.0))
	_add_wall_shape(walls, Vector2(0.0, 306.0), Vector2(920.0, 32.0))
	_add_wall_shape(walls, Vector2(-446.0, 0.0), Vector2(32.0, 640.0))
	_add_wall_shape(walls, Vector2(446.0, 0.0), Vector2(32.0, 640.0))

func _add_wall_shape(parent: StaticBody2D, position_value: Vector2, size_value: Vector2) -> void:
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size_value
	collision.shape = shape
	collision.position = position_value
	parent.add_child(collision)

func _spawn_player() -> void:
	var instance := PLAYER_SCENE.instantiate()
	if instance == null or not (instance is Node2D):
		return
	_player = instance as Node2D
	_player.name = "player"
	_player.position = Vector2(0.0, 220.0)
	add_child(_player)
	var camera := Camera2D.new()
	camera.name = "RiftRealmCamera"
	camera.zoom = Vector2(1.45, 1.45)
	camera.limit_left = -470
	camera.limit_right = 470
	camera.limit_top = -330
	camera.limit_bottom = 330
	camera.position_smoothing_enabled = true
	_player.add_child(camera)
	camera.make_current()

func _spawn_boss() -> void:
	var instance := VAMPIRE_BOSS_SCENE.instantiate()
	if instance == null or not (instance is Node2D):
		return
	_boss = instance as Node2D
	_boss.name = "RiftBoss%d" % boss_tier
	_boss.position = Vector2(0.0, -112.0)
	_boss.set("boss_tier", boss_tier)
	add_child(_boss)
	if _boss.has_method("configure_boss"):
		_boss.call("configure_boss", boss_tier)
	if boss_tier == 2 and _boss.has_method("set_encounter_locked"):
		_boss.call("set_encounter_locked", true)
	if _boss.has_signal("encounter_finished"):
		_boss.connect("encounter_finished", Callable(self, "_on_boss_encounter_finished"))

func _spawn_lumi_prisoner() -> void:
	var instance := LUMI_SCENE.instantiate()
	if instance == null or not (instance is Node2D):
		return
	_lumi = instance as Node2D
	_lumi.name = "Lumi"
	_lumi.position = Vector2(-142.0, -112.0)
	add_child(_lumi)
	if _lumi.has_method("set_player"):
		_lumi.call("set_player", _player)
	if _lumi.has_method("set_combat_target"):
		_lumi.call("set_combat_target", _boss)
	if _lumi.has_method("set_bound"):
		_lumi.call("set_bound", true)

func _start_fog_riddle_trial() -> void:
	if _player == null or _boss == null:
		return
	_riddle_rng.randomize()
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_setup_living_fog()
	_setup_riddle_ui()
	_show_current_riddle()

func _setup_living_fog() -> void:
	_fog_layer = CanvasLayer.new()
	_fog_layer.name = "LivingSilverFog"
	_fog_layer.layer = 26
	_fog_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fog_layer)
	_fog_rect = ColorRect.new()
	_fog_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fog_material = ShaderMaterial.new()
	_fog_material.shader = RIDDLE_FOG_SHADER
	_fog_material.set_shader_parameter("density", 0.76)
	_fog_rect.material = _fog_material
	_fog_layer.add_child(_fog_rect)

func _setup_riddle_ui() -> void:
	_riddle_layer = CanvasLayer.new()
	_riddle_layer.name = "FogRiddleTrial"
	_riddle_layer.layer = 40
	_riddle_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_riddle_layer)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.005, 0.008, 0.012, 0.30)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_riddle_layer.add_child(shade)

	_riddle_panel = PanelContainer.new()
	_riddle_panel.anchor_left = 0.5
	_riddle_panel.anchor_right = 0.5
	_riddle_panel.anchor_top = 0.5
	_riddle_panel.anchor_bottom = 0.5
	_riddle_panel.offset_left = -350.0
	_riddle_panel.offset_right = 350.0
	_riddle_panel.offset_top = -205.0
	_riddle_panel.offset_bottom = 205.0
	_riddle_layer.add_child(_riddle_panel)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.035, 0.042, 0.95)
	panel_style.border_color = Color(0.62, 0.71, 0.74, 0.82)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(6)
	panel_style.content_margin_left = 28.0
	panel_style.content_margin_right = 28.0
	panel_style.content_margin_top = 22.0
	panel_style.content_margin_bottom = 22.0
	_riddle_panel.add_theme_stylebox_override("panel", panel_style)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	_riddle_panel.add_child(content)
	var voice := Label.new()
	voice.text = "THE VOICE BEHIND THE FOG"
	voice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	voice.add_theme_font_size_override("font_size", 13)
	voice.add_theme_color_override("font_color", Color(0.76, 0.84, 0.86, 1.0))
	content.add_child(voice)

	_riddle_progress = Label.new()
	_riddle_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_riddle_progress.add_theme_font_size_override("font_size", 11)
	_riddle_progress.add_theme_color_override("font_color", Color(0.50, 0.59, 0.62, 1.0))
	content.add_child(_riddle_progress)

	_riddle_question = Label.new()
	_riddle_question.custom_minimum_size = Vector2(620.0, 64.0)
	_riddle_question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_riddle_question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_riddle_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_riddle_question.add_theme_font_size_override("font_size", 18)
	_riddle_question.add_theme_color_override("font_color", Color(0.96, 0.95, 0.91, 1.0))
	content.add_child(_riddle_question)

	for index in range(3):
		var button := Button.new()
		button.name = "RiddleAnswer%d" % (index + 1)
		button.custom_minimum_size = Vector2(620.0, 46.0)
		button.add_theme_font_size_override("font_size", 15)
		button.pressed.connect(_on_riddle_button_pressed.bind(button))
		content.add_child(button)
		_riddle_buttons.append(button)

	_riddle_status = Label.new()
	_riddle_status.custom_minimum_size = Vector2(620.0, 28.0)
	_riddle_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_riddle_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_riddle_status.add_theme_font_size_override("font_size", 12)
	content.add_child(_riddle_status)

func _show_current_riddle() -> void:
	if _riddle_index >= RIDDLE_QUESTIONS.size():
		_finish_riddle_trial()
		return
	_riddle_answer_locked = false
	var riddle: Dictionary = RIDDLE_QUESTIONS[_riddle_index]
	_riddle_progress.text = "RIDDLE %d / %d" % [_riddle_index + 1, RIDDLE_QUESTIONS.size()]
	_riddle_question.text = String(riddle["question"])
	_riddle_status.text = "The fog is listening."
	_riddle_status.add_theme_color_override("font_color", Color(0.62, 0.70, 0.72, 1.0))
	var answers: Array = (riddle["answers"] as Array).duplicate()
	for index in range(answers.size() - 1, 0, -1):
		var swap_index := _riddle_rng.randi_range(0, index)
		var held = answers[index]
		answers[index] = answers[swap_index]
		answers[swap_index] = held
	for index in range(_riddle_buttons.size()):
		_riddle_buttons[index].text = String(answers[index])
		_riddle_buttons[index].disabled = false

func _on_riddle_button_pressed(button: Button) -> void:
	_submit_riddle_answer(button.text)

func _submit_riddle_answer(answer: String) -> void:
	if _riddle_answer_locked or _riddle_index >= RIDDLE_QUESTIONS.size():
		return
	var riddle: Dictionary = RIDDLE_QUESTIONS[_riddle_index]
	if answer != String(riddle["correct"]):
		_riddle_status.text = "No. The fog closes around the lie."
		_riddle_status.add_theme_color_override("font_color", Color(0.95, 0.45, 0.48, 1.0))
		_pulse_living_fog()
		return
	_riddle_answer_locked = true
	for button in _riddle_buttons:
		button.disabled = true
	_riddle_status.text = "Truth. One veil falls."
	_riddle_status.add_theme_color_override("font_color", Color(0.66, 0.91, 0.74, 1.0))
	await get_tree().create_timer(0.42).timeout
	if not is_inside_tree() or _returning:
		return
	_riddle_index += 1
	_show_current_riddle()

func _pulse_living_fog() -> void:
	if _fog_material == null:
		return
	_fog_material.set_shader_parameter("pulse", 1.0)
	var pulse_tween := create_tween()
	pulse_tween.tween_method(_set_fog_pulse, 1.0, 0.0, 0.8)

func _set_fog_pulse(value: float) -> void:
	if _fog_material != null:
		_fog_material.set_shader_parameter("pulse", value)

func _finish_riddle_trial() -> void:
	_riddle_answer_locked = true
	_riddle_progress.text = "RIDDLE 10 / 10"
	_riddle_question.text = "The fog has no more lies to shelter."
	_riddle_status.text = "Truth breaks Lumi's chains. The nameless betrayer reveals himself."
	_riddle_status.add_theme_color_override("font_color", Color(0.84, 0.92, 0.86, 1.0))
	var panel_tween := create_tween()
	panel_tween.tween_property(_riddle_panel, "modulate:a", 0.0, 0.9).set_delay(0.45)
	var fog_tween := create_tween()
	fog_tween.tween_method(_set_fog_density, 0.76, 0.0, 1.2).set_delay(0.35)
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree() or _returning:
		return
	_riddle_layer.visible = false
	_fog_layer.visible = false
	if _lumi != null and is_instance_valid(_lumi) and _lumi.has_method("release_from_fog"):
		_lumi.call("release_from_fog")
		await get_tree().create_timer(0.85).timeout
		if not is_inside_tree() or _returning:
			return
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	if _boss.has_method("set_encounter_locked"):
		_boss.call("set_encounter_locked", false)

func _set_fog_density(value: float) -> void:
	if _fog_material != null:
		_fog_material.set_shader_parameter("density", value)

func _setup_realm_title() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var title := Label.new()
	title.anchor_left = 0.5
	title.anchor_right = 0.5
	title.offset_left = -260.0
	title.offset_right = 260.0
	title.offset_top = 126.0
	title.offset_bottom = 151.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = REALM_NAMES[boss_tier - 1]
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", REALM_COLORS[boss_tier - 1].lightened(0.28))
	layer.add_child(title)
	_victory_label = Label.new()
	_victory_label.anchor_left = 0.5
	_victory_label.anchor_right = 0.5
	_victory_label.anchor_top = 0.5
	_victory_label.anchor_bottom = 0.5
	_victory_label.offset_left = -250.0
	_victory_label.offset_right = 250.0
	_victory_label.offset_top = -24.0
	_victory_label.offset_bottom = 24.0
	_victory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_victory_label.add_theme_font_size_override("font_size", 23)
	_victory_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.65, 1.0))
	_victory_label.visible = false
	layer.add_child(_victory_label)

func _on_boss_encounter_finished(victory: bool, tier: int) -> void:
	if not victory or _returning:
		return
	_returning = true
	global.mark_rift_boss_defeated(tier)
	if _lumi != null and is_instance_valid(_lumi) and _lumi.has_method("celebrate"):
		_lumi.call("celebrate")
	if _victory_label != null:
		_victory_label.text = "REALM CONQUERED"
		_victory_label.visible = true
	await get_tree().create_timer(1.7).timeout
	global.queue_scene_spawn_marker(RIFT_SCENE, "RiftBossReturn%d" % tier)
	global.transition_scene = true
	global.transition_with_loading(RIFT_SCENE, "Returning to the Foggy", 0.48, 0.34)

func _return_to_forrest_after_timeout() -> void:
	if _returning:
		return
	_returning = true
	global.queue_scene_spawn_marker(FORREST_SCENE, "kickback_point")
	global.current_scene = global.SceneType.FORREST
	global.end_rift_session(true)
	global.transition_scene = true
	global.transition_with_loading(FORREST_SCENE, "The Foggy recedes", 0.48, 0.34)
