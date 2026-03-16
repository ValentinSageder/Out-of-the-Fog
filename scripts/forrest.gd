extends Node2D

const RIMURU_TRIAL_MIN_LEVEL := 4

var _hint_layer: CanvasLayer
var _hint_label: Label
var _hint_timer: Timer
var _level_gate_cooldown_until: float = 0.0

func _ready() -> void:
	_setup_path_lock_hint()

func _on_transition_point_path_1_body_entered(body: Node2D) -> void:
	if body == null or body.name != "player":
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _level_gate_cooldown_until:
		return
	global.in_rimuru_trial = false
	if not global.rimuru_trial_completed:
		if _get_player_level(body) < RIMURU_TRIAL_MIN_LEVEL:
			global.queue_tutorial_text("reach lvl 4 to enter this realm")
			_show_path_lock_hint("reach lvl 4 to enter this realm")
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
	get_tree().call_deferred("change_scene_to_file", "res://scenes/World/path_1.tscn")

func _on_transition_point_path_1_body_exited(body: Node2D) -> void:
	if body != null and body.name == "player":
		global.transition_scene = false

func change_scene() -> void:
	if global.transition_scene != true:
		return
	if global.current_scene == global.SceneType.FORREST:
		get_tree().change_scene_to_file("res://scenes/World/path_1.tscn")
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
