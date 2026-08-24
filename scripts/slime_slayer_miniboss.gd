extends "res://scripts/enemy.gd"

signal slayer_special_defeated(role: String)

var slime_slayer_tier: int = 1
var special_role: String = "miniboss"
var special_index: int = 0
var _configured: bool = false

func _ready() -> void:
	base_max_health = 900
	base_attack = 26
	base_defense = 8
	base_speed = 88.0
	base_crit_chance = 0.08
	health_growth = 0
	attack_growth = 0
	defense_growth = 0
	speed_growth = 0.0
	crit_growth = 0.0
	xp_reward = 2000
	attack_range = 28.0
	can_dash_toward_player = true
	dash_chance_per_second = 0.28
	dash_speed_multiplier = 2.8
	dash_duration = 0.12
	dash_cooldown = 1.3
	super._ready()
	_apply_special_config()

func configure_for_miniboss(tier_value: int, index_value: int = 0) -> void:
	slime_slayer_tier = clampi(tier_value, 1, 6)
	special_role = "miniboss"
	special_index = maxi(0, index_value)
	if is_inside_tree():
		_apply_special_config()

func configure_for_clone(tier_value: int, index_value: int = 0) -> void:
	slime_slayer_tier = clampi(tier_value, 1, 6)
	special_role = "clone"
	special_index = maxi(0, index_value)
	if is_inside_tree():
		_apply_special_config()

func _apply_special_config() -> void:
	if not is_inside_tree():
		return
	_configured = true
	team_tag = &"enemy"
	var hp_value := 28000 * int(pow(2.0, float(slime_slayer_tier - 1)))
	var attack_value := 34 + (slime_slayer_tier * 8)
	var defense_value := 9 + (slime_slayer_tier * 3)
	var speed_value := 92.0 + float(slime_slayer_tier * 6)
	if special_role == "clone":
		hp_value = int(round(float(hp_value) * 0.38))
		attack_value = int(round(float(attack_value) * 0.90))
		defense_value = int(round(float(defense_value) * 0.75))
		xp_reward = 0
	else:
		var multiplier := pow(1.45, float(special_index))
		attack_value = int(round(float(attack_value) * multiplier))
		xp_reward = 2000
	base_max_health = hp_value
	base_attack = attack_value
	base_defense = defense_value
	base_speed = speed_value
	level = 1
	_recalculate_stats(false)
	apply_player_strength_scaling(true)
	current_health = current_max_health
	can_take_damage = true
	alive = true
	if has_node("AnimatedSprite2D"):
		var sprite := $AnimatedSprite2D as AnimatedSprite2D
		var visual_scale := 1.45 if special_role == "clone" else 1.25
		sprite.scale = Vector2.ONE * visual_scale
		sprite.modulate = Color(0.72, 0.95, 1.08, 1.0) if special_role == "clone" else Color(0.76, 1.08, 0.88, 1.0)
		_align_slime_combat_hitboxes_to_visual_scale(visual_scale)
	if has_node("CollisionShape2D"):
		var body_shape: Shape2D = $CollisionShape2D.shape
		if body_shape is CircleShape2D:
			(body_shape as CircleShape2D).radius = 10.0 if special_role == "clone" else 13.0
	if has_node("enemy_hitbox/CollisionShape2D"):
		var hit_shape: Shape2D = $"enemy_hitbox/CollisionShape2D".shape
		if hit_shape is CircleShape2D:
			(hit_shape as CircleShape2D).radius = 18.0 if special_role == "clone" else 20.0
	if has_node("detection_area/CollisionShape2D"):
		var detect_shape: Shape2D = $"detection_area/CollisionShape2D".shape
		if detect_shape is CircleShape2D:
			(detect_shape as CircleShape2D).radius = 180.0 if special_role == "clone" else 220.0
	_update_healthbar(false)

func _try_attack() -> void:
	if player == null or (not player_in_attack_zone and global_position.distance_to(player.global_position) > attack_range):
		return
	if _attack_timer == null or not _attack_timer.is_stopped():
		return
	if not player.has_method("take_damage"):
		return
	var base_damage := get_fight_ring_adjusted_outgoing_base_damage(current_attack, player)
	if slime_slayer_tier >= 6:
		base_damage = int(player.get("current_max_health")) + int(player.get("current_defense")) + 99999
	var payload := {
		"source": self,
		"base_damage": base_damage,
		"crit_bonus": 1.6,
		"is_crit": special_role != "clone",
		"knockback": 14.0,
		"team_tag": team_tag,
	}
	player.take_damage(payload)
	_attack_timer.start()

func _on_died(killer: Node) -> void:
	slayer_special_defeated.emit(special_role)
	super._on_died(killer)
