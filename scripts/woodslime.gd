extends "res://scripts/enemy.gd"

const WAKE_DISTANCE := 150.0
const SLEEP_DISTANCE := 245.0
const SLEEP_DELAY := 3.0

var host_log: Node2D
var _hidden_in_log := true
var _sleep_timer := 0.0
var _home_position := Vector2.ZERO
var _player_probe_timer := 0.0

@onready var _body_shape: CollisionShape2D = $CollisionShape2D
@onready var _detection_shape: CollisionShape2D = $detection_area/CollisionShape2D
@onready var _hit_shape: CollisionShape2D = $enemy_hitbox/CollisionShape2D

func _draw() -> void:
	if not show_fight_ring or _fight_ring_broken:
		return
	# The large sprite is drawn above its foot-point; move its ring to the
	# visible body center so the safe sector actually surrounds the Woodslime.
	draw_set_transform(Vector2(0.0, -40.0))
	super._draw()
	draw_set_transform(Vector2.ZERO)

func _ready() -> void:
	super._ready()
	base_max_health = 90
	base_attack = 14
	base_defense = 8
	base_speed = 42.0
	xp_reward = 35
	apply_player_strength_scaling(true)
	_home_position = position
	_set_hidden(true)

func configure_log(log: Node2D) -> void:
	host_log = log

func _process(delta: float) -> void:
	if not alive:
		return
	_player_probe_timer -= delta
	if _player_probe_timer > 0.0:
		return
	_player_probe_timer = 0.15
	var player_node := get_tree().get_first_node_in_group("player") as Node2D
	if player_node == null or not is_instance_valid(player_node):
		return
	var distance := global_position.distance_to(player_node.global_position)
	if _hidden_in_log:
		if distance <= WAKE_DISTANCE:
			_emerge()
		return
	if distance > SLEEP_DISTANCE and not player_in_attack_zone and current_health >= current_max_health:
		_sleep_timer += delta
		if _sleep_timer >= SLEEP_DELAY:
			_hide_in_log()
	else:
		_sleep_timer = 0.0

func _emerge() -> void:
	if not _hidden_in_log:
		return
	_hidden_in_log = false
	_sleep_timer = 0.0
	visible = true
	position = _home_position
	if _body_shape != null:
		_body_shape.set_deferred("disabled", false)
	if _detection_shape != null:
		_detection_shape.set_deferred("disabled", false)
	if _hit_shape != null:
		_hit_shape.set_deferred("disabled", false)
	set_collision_layer(2)
	set_collision_mask(7)
	set_physics_process(true)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", _home_position + Vector2(48.0, -2.0), 0.42)

func _hide_in_log() -> void:
	if _hidden_in_log or not alive:
		return
	_hidden_in_log = true
	_sleep_timer = 0.0
	if _body_shape != null:
		_body_shape.set_deferred("disabled", true)
	if _detection_shape != null:
		_detection_shape.set_deferred("disabled", true)
	if _hit_shape != null:
		_hit_shape.set_deferred("disabled", true)
	set_collision_layer(0)
	set_collision_mask(0)
	set_physics_process(false)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "position", _home_position, 0.34)
	tween.parallel().tween_property($AnimatedSprite2D, "modulate:a", 0.0, 0.34)
	tween.finished.connect(func() -> void:
		if is_instance_valid(self) and _hidden_in_log:
			visible = false
			$AnimatedSprite2D.modulate.a = 1.0
	)

func _set_hidden(hidden: bool) -> void:
	_hidden_in_log = hidden
	visible = not hidden
	set_physics_process(not hidden)
	set_collision_layer(0 if hidden else 2)
	set_collision_mask(0 if hidden else 7)
	if _body_shape != null:
		_body_shape.disabled = hidden
	if _detection_shape != null:
		_detection_shape.disabled = hidden
	if _hit_shape != null:
		_hit_shape.disabled = hidden
