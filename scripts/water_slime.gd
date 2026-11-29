extends "res://scripts/enemy.gd"

const BASE_SPECIAL_HEALTH := 110
const BASE_SPECIAL_ATTACK := 13
const SIZE_MULT_MIN := 1
const SIZE_MULT_MAX := 2
const DAMAGE_MULT_MIN := 1.0
const DAMAGE_MULT_MAX := 1.25
const PEACE_DURATION := 10.0
const ATTACK_WINDOW_DURATION := 10.0
const SPECIAL_XP_BASE := 20

var _phase_is_attack: bool = false
var _phase_time_left: float = PEACE_DURATION
var _phase_label: Label

func _ready() -> void:
	super._ready()
	if not is_in_group("water_enemy"):
		add_to_group("water_enemy")
	var size_mult := _roll_size_multiplier()
	var damage_mult := _damage_multiplier_from_size(size_mult)
	base_max_health = int(round(float(BASE_SPECIAL_HEALTH) * size_mult))
	base_attack = int(round(float(BASE_SPECIAL_ATTACK) * damage_mult))
	xp_reward = int(round(float(SPECIAL_XP_BASE) * size_mult))
	health_growth = 0
	attack_growth = 0
	can_dash_toward_player = true
	dash_chance_per_second = 0.2
	dash_speed_multiplier = 2.2
	dash_duration = 0.16
	dash_cooldown = 2.6
	_scale_visual_and_hitboxes(size_mult)
	ring_radius *= size_mult
	ring_width = maxf(2.0, ring_width * (0.8 + 0.2 * size_mult))
	attack_range = ring_radius
	ring_green_color = Color(0.36, 0.74, 1.0, 0.52)
	ring_black_color = Color(0.06, 0.14, 0.24, 0.35)
	_recalculate_stats(false)
	apply_player_strength_scaling(true)
	current_health = current_max_health
	_update_healthbar(false)
	_setup_phase_label()
	_update_phase_label()

func _process(delta: float) -> void:
	if not alive:
		if _phase_label != null:
			_phase_label.visible = false
		return
	_phase_time_left = maxf(0.0, _phase_time_left - delta)
	if _phase_time_left <= 0.0:
		if _phase_is_attack:
			_phase_is_attack = false
			_phase_time_left = PEACE_DURATION
		else:
			_phase_is_attack = true
			_phase_time_left = ATTACK_WINDOW_DURATION
	_update_phase_label()

func _try_attack() -> void:
	if not _phase_is_attack:
		return
	perform_base_attack()

func _roll_size_multiplier() -> float:
	return float(randi_range(SIZE_MULT_MIN, SIZE_MULT_MAX))

func _damage_multiplier_from_size(size_mult: float) -> float:
	var t := inverse_lerp(float(SIZE_MULT_MIN), float(SIZE_MULT_MAX), size_mult)
	return lerpf(DAMAGE_MULT_MIN, DAMAGE_MULT_MAX, clampf(t, 0.0, 1.0))

func _scale_visual_and_hitboxes(mult: float) -> void:
	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.scale = Vector2.ONE * mult
	_align_slime_combat_hitboxes_to_visual_scale(mult)
	_scale_collision_shape_at("CollisionShape2D", mult)
	_scale_collision_shape_at("detection_area/CollisionShape2D", mult)
	_scale_collision_shape_at("enemy_hitbox/CollisionShape2D", mult)

func _scale_collision_shape_at(path: String, mult: float) -> void:
	var shape_node := get_node_or_null(path) as CollisionShape2D
	if shape_node == null or shape_node.shape == null:
		return
	var shape_copy := shape_node.shape.duplicate(true)
	if shape_copy is CircleShape2D:
		(shape_copy as CircleShape2D).radius *= mult
	elif shape_copy is RectangleShape2D:
		(shape_copy as RectangleShape2D).size *= mult
	elif shape_copy is CapsuleShape2D:
		(shape_copy as CapsuleShape2D).radius *= mult
		(shape_copy as CapsuleShape2D).height *= mult
	shape_node.shape = shape_copy

func _setup_phase_label() -> void:
	_phase_label = Label.new()
	_phase_label.z_index = 300
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_phase_label.add_theme_font_size_override("font_size", 16)
	_phase_label.add_theme_constant_override("outline_size", 2)
	_phase_label.add_theme_color_override("font_outline_color", Color(1.0, 1.0, 1.0, 0.95))
	add_child(_phase_label)

func _update_phase_label() -> void:
	if _phase_label == null:
		return
	var shown := int(ceili(_phase_time_left))
	_phase_label.text = str(maxi(0, shown))
	_phase_label.modulate = Color(0.0, 0.0, 0.0, 0.95) if _phase_is_attack else Color(1.0, 1.0, 1.0, 0.95)
	_phase_label.position = Vector2(-10.0, -(ring_radius + 28.0))
