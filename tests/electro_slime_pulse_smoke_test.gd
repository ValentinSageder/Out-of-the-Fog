extends Node

const ELECTRO_SLIME_SCENE := preload("res://scenes/Enemies/electro_slime.tscn")

class PulseTarget extends Node2D:
	var damage_taken := 0
	var stun_duration := 0.0

	func is_alive() -> bool:
		return true

	func apply_weather_lightning_hit(damage: int, _source: Node2D, _knockback: float, stun: float, _pull: bool) -> int:
		damage_taken += damage
		stun_duration = stun
		return damage

func _ready() -> void:
	var slime := ELECTRO_SLIME_SCENE.instantiate()
	add_child(slime)
	var target := PulseTarget.new()
	add_child(target)
	target.add_to_group("player")
	target.global_position = slime.global_position + Vector2(35.0, 0.0)
	slime._update_electro_pulse(1.0)
	assert(slime._electro_pulse_warning > 0.0, "Electro Slime did not telegraph its shock")
	target.global_position = slime.global_position + Vector2(120.0, 0.0)
	slime._update_electro_pulse(0.8)
	assert(target.damage_taken == 0 and slime._electro_pulse_warning == 0.0, "Leaving shock range did not cancel the attack")
	target.global_position = slime.global_position + Vector2(35.0, 0.0)
	slime._update_electro_pulse(0.02)
	slime._update_electro_pulse(0.71)
	assert(target.damage_taken > 0, "Electro Slime shock dealt no damage")
	assert(target.stun_duration >= 0.7, "Electro Slime shock did not stun")
	slime._update_electro_pulse(0.1)
	assert(target.damage_taken > 0 and slime._electro_pulse_cooldown > 0.0, "Shock cooldown was not started")
	print("ELECTRO_SLIME_PULSE_SMOKE_TEST_OK")
	get_tree().quit(0)
