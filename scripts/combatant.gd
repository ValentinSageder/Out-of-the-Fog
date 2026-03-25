extends CharacterBody2D
class_name Combatant

signal health_changed(current: int, max_value: int)
signal xp_changed(current_xp: int, xp_required: int, level_value: int)
signal leveled_up(level_value: int)
signal damage_taken(attacker: Node, amount: int, is_crit: bool)
signal damage_dealt(target: Node, amount: int, is_crit: bool)
signal died(victim: Node, killer: Node)

@export var team_tag: StringName = &"neutral"

@export_group("Base Stats")
@export var base_max_health: int = 100
@export var base_attack: int = 12
@export var base_defense: int = 4
@export var base_speed: float = 120.0
@export_range(0.0, 1.0, 0.01) var base_crit_chance: float = 0.1

@export_group("Growth Per Level")
@export var health_growth: int = 15
@export var attack_growth: int = 3
@export var defense_growth: int = 2
@export var speed_growth: float = 2.0
@export_range(0.0, 0.2, 0.005) var crit_growth: float = 0.01

@export_group("Progression")
@export var level: int = 1
@export var base_xp_to_next_level: int = 40
@export var xp_curve_multiplier: float = 1.35
@export var xp_reward: int = 0

@export_group("Combat")
@export var invulnerability_duration: float = 0.35
@export_range(0.5, 3.0, 0.1) var crit_bonus_multiplier: float = 1.5
@export var knockback_resistance: float = 0.0
@export var floating_text_enabled: bool = true

const DAMAGE_TEXT_MIN_INTERVAL := 0.08
const DAMAGE_TEXT_HARD_INTERVAL := 0.16
const DAMAGE_TEXT_HARD_THRESHOLD := 50000
const MAX_COMBAT_INT := 9000000000000000000

var current_health: int = 1
var current_max_health: int = 1
var current_attack: int = 1
var current_defense: int = 0
var current_speed: float = 0.0
var current_crit_chance: float = 0.0

var current_xp: int = 0
var xp_to_next_level: int = 40
var can_take_damage: bool = true
var alive: bool = true

var _rng := RandomNumberGenerator.new()
var _invuln_timer: Timer
var _sprite: AnimatedSprite2D = null
var _healthbar: ProgressBar = null
var _last_damage_text_at: float = -1000.0

func _ready() -> void:
	_rng.randomize()
	if has_node("AnimatedSprite2D"):
		_sprite = $AnimatedSprite2D
	if has_node("healthbar"):
		_healthbar = $healthbar

	_invuln_timer = Timer.new()
	_invuln_timer.one_shot = true
	_invuln_timer.wait_time = invulnerability_duration
	add_child(_invuln_timer)
	_invuln_timer.timeout.connect(_on_invulnerability_timeout)

	_recalculate_stats(true)
	_update_healthbar(false)
	emit_signal("xp_changed", current_xp, xp_to_next_level, level)

func get_team() -> StringName:
	return team_tag

func is_alive() -> bool:
	return alive

func heal(amount: int) -> void:
	if not alive:
		return
	current_health = mini(current_max_health, current_health + maxi(0, amount))
	_update_healthbar(true)
	emit_signal("health_changed", current_health, current_max_health)

func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	current_xp += amount
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		level += 1
		xp_to_next_level = maxi(1, int(round(float(xp_to_next_level) * xp_curve_multiplier)))
		_recalculate_stats(true)
		current_health = current_max_health
		emit_signal("leveled_up", level)
		emit_signal("health_changed", current_health, current_max_health)
	emit_signal("xp_changed", current_xp, xp_to_next_level, level)

func make_damage_payload(target: Node = null, bonus_damage: int = 0, knockback_strength: float = 26.0, forced_crit: bool = false) -> Dictionary:
	var crit_roll := _rng.randf() < clampf(current_crit_chance, 0.0, 1.0)
	var is_crit := forced_crit or crit_roll
	var payload := {
		"source": self,
		"base_damage": _clamp_positive_combat_int(float(current_attack) + float(bonus_damage), 1),
		"crit_bonus": crit_bonus_multiplier,
		"is_crit": is_crit,
		"knockback": knockback_strength,
		"team_tag": team_tag,
	}
	if target != null:
		payload["target"] = target
	return payload

func take_damage(damage_info: Dictionary) -> int:
	var bypass_invulnerability := bool(damage_info.get("bypass_invulnerability", false))
	if not alive or (not can_take_damage and not bypass_invulnerability):
		return 0

	var source: Node = damage_info.get("source", null)
	var source_team: StringName = damage_info.get("team_tag", &"neutral")
	if source_team == team_tag and source_team != &"neutral":
		return 0

	var base_damage := int(damage_info.get("base_damage", 1))
	var is_crit := bool(damage_info.get("is_crit", false))
	var crit_bonus := float(damage_info.get("crit_bonus", 1.5))
	var knockback_strength := float(damage_info.get("knockback", 0.0))

	var mitigated := maxi(1, base_damage - current_defense)
	if is_crit:
		mitigated = _scale_combat_int(mitigated, crit_bonus, 1)

	current_health = maxi(0, current_health - mitigated)
	can_take_damage = false
	_invuln_timer.wait_time = invulnerability_duration
	_invuln_timer.start()

	_apply_knockback(source, knockback_strength)
	_flash_sprite()
	_spawn_damage_text(mitigated, is_crit)

	emit_signal("damage_taken", source, mitigated, is_crit)
	emit_signal("health_changed", current_health, current_max_health)
	_update_healthbar(true)

	if source is Combatant:
		var combat_source: Combatant = source as Combatant
		if combat_source != null:
			combat_source._emit_damage_dealt(self, mitigated, is_crit)
	elif source != null and source.has_signal("damage_dealt"):
		source.emit_signal("damage_dealt", self, mitigated, is_crit)

	if current_health <= 0:
		_die(source)

	return mitigated

func _die(killer: Node) -> void:
	if not alive:
		return
	alive = false
	current_health = 0
	if killer != null and xp_reward > 0 and killer.has_method("add_xp"):
		killer.add_xp(xp_reward)
	emit_signal("died", self, killer)
	_on_died(killer)

func _on_died(_killer: Node) -> void:
	queue_free()

func _emit_damage_dealt(target: Node, amount: int, is_crit: bool) -> void:
	damage_dealt.emit(target, amount, is_crit)

func _on_invulnerability_timeout() -> void:
	can_take_damage = true

func _recalculate_stats(reset_xp_threshold: bool = false) -> void:
	var level_offset := maxi(0, level - 1)
	current_max_health = _clamp_positive_combat_int(float(base_max_health) + (float(health_growth) * float(level_offset)), 1)
	current_attack = _clamp_positive_combat_int(float(base_attack) + (float(attack_growth) * float(level_offset)), 1)
	current_defense = maxi(0, _clamp_positive_combat_int(float(base_defense) + (float(defense_growth) * float(level_offset)), 0))
	current_speed = base_speed + (speed_growth * float(level_offset))
	current_crit_chance = clampf(base_crit_chance + (crit_growth * float(level_offset)), 0.0, 1.0)
	current_health = clampi(current_health, 0, current_max_health)
	if reset_xp_threshold:
		xp_to_next_level = maxi(1, base_xp_to_next_level)
	emit_signal("health_changed", current_health, current_max_health)

func _apply_knockback(source: Node, knockback_strength: float) -> void:
	if source == null:
		return
	if not (source is Node2D):
		return
	if knockback_strength <= 0.0:
		return
	var source_2d: Node2D = source as Node2D
	if source_2d == null:
		return
	var from_vector: Vector2 = global_position - source_2d.global_position
	if from_vector.length() <= 0.001:
		return
	var scaled_vector: Vector2 = from_vector.normalized() * knockback_strength * (1.0 - clampf(knockback_resistance, 0.0, 0.95))
	global_position += scaled_vector

func _flash_sprite() -> void:
	if _sprite == null:
		return
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate", Color(1.0, 0.45, 0.45), 0.06)
	tween.tween_property(_sprite, "modulate", Color(1, 1, 1), 0.12)

func _spawn_damage_text(amount: int, is_crit: bool) -> void:
	if not floating_text_enabled:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var interval := DAMAGE_TEXT_HARD_INTERVAL if amount >= DAMAGE_TEXT_HARD_THRESHOLD else DAMAGE_TEXT_MIN_INTERVAL
	if now - _last_damage_text_at < interval:
		return
	_last_damage_text_at = now
	var label := Label.new()
	label.text = ("CRIT " if is_crit else "") + _format_compact_damage_text(amount)
	label.z_index = 200
	label.position = Vector2(-14, -24)
	add_child(label)

	var tween := create_tween()
	tween.tween_property(label, "position", label.position + Vector2(0, -22), 0.5)
	tween.parallel().tween_property(label, "modulate", Color(1, 1, 1, 0), 0.5)
	tween.finished.connect(func():
		if is_instance_valid(label):
			label.queue_free()
	)

func _format_compact_damage_text(amount: int) -> String:
	if amount >= 1000000000:
		return "%.1fB" % (float(amount) / 1000000000.0)
	if amount >= 1000000:
		return "%.1fM" % (float(amount) / 1000000.0)
	if amount >= 1000:
		return "%.1fK" % (float(amount) / 1000.0)
	return str(amount)

func _clamp_positive_combat_int(value: float, minimum: int = 1) -> int:
	if not is_finite(value):
		return MAX_COMBAT_INT
	if value >= float(MAX_COMBAT_INT):
		return MAX_COMBAT_INT
	if value <= float(minimum):
		return minimum
	return int(round(value))

func _scale_combat_int(value: int, multiplier: float, minimum: int = 1) -> int:
	return _clamp_positive_combat_int(float(maxi(minimum, value)) * multiplier, minimum)

func _update_healthbar(in_combat: bool) -> void:
	if _healthbar == null:
		return
	_healthbar.max_value = current_max_health
	_healthbar.value = current_health
	_healthbar.visible = in_combat and alive and current_health < current_max_health
