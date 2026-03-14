extends "res://scripts/enemy.gd"

@export var rage_threshold: int = 300
@export var rage_attack_multiplier: float = 1.6
@export var rage_speed_multiplier: float = 1.35
@export var rage_defense_bonus: int = 6

var enraged: bool = false

func _ready() -> void:
	team_tag = &"boss"
	base_max_health = 1200
	base_attack = 42
	base_defense = 14
	base_speed = 84.0
	base_crit_chance = 0.12
	health_growth = 35
	attack_growth = 8
	defense_growth = 4
	speed_growth = 2.6
	crit_growth = 0.01
	xp_reward = 260
	attack_range = 40.0
	stuck_frame_threshold = 12
	detection_layer_mask = 3
	super._ready()

func _physics_process(delta: float) -> void:
	if alive and not enraged and current_health <= rage_threshold:
		_activate_rage_mode()
	super._physics_process(delta)

func _activate_rage_mode() -> void:
	enraged = true
	current_attack = int(round(current_attack * rage_attack_multiplier))
	current_speed = current_speed * rage_speed_multiplier
	current_defense += rage_defense_bonus

	if has_node("AnimatedSprite2D"):
		var sprite: AnimatedSprite2D = $AnimatedSprite2D
		if sprite.sprite_frames.has_animation("rage_start"):
			sprite.play("rage_start")
		elif sprite.sprite_frames.has_animation("rage_idle"):
			sprite.play("rage_idle")
