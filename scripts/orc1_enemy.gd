extends "res://scripts/enemy.gd"

func _ready() -> void:
	super._ready()
	base_max_health = 330
	base_attack = 24
	base_defense = 6
	base_speed = 56.0
	health_growth = 0
	attack_growth = 0
	defense_growth = 0
	speed_growth = 0.0
	crit_growth = 0.0
	xp_reward = 120
	_recalculate_stats(false)
	apply_player_strength_scaling(true)
	current_health = current_max_health
	_update_healthbar(false)

func _play_walk_animation(direction: Vector2) -> void:
	if not has_node("AnimatedSprite2D"):
		return
	if abs(direction.x) > abs(direction.y):
		$AnimatedSprite2D.play("walk_side")
		$AnimatedSprite2D.flip_h = direction.x > 0
	else:
		if direction.y < 0:
			$AnimatedSprite2D.play("walk_front")
		else:
			$AnimatedSprite2D.play("walk_back")
