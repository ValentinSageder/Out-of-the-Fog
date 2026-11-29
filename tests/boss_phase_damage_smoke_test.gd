extends Node

const TARO_PRIME_SCENE := preload("res://scenes/Enemies/dungeon_ember_warden.tscn")
const SLIME_SLAYER_SCENE := preload("res://scenes/Enemies/slime_slayer_boss.tscn")

class PlayerDamageSource extends Node2D:
	func get_team() -> StringName:
		return &"player"

func _ready() -> void:
	var neutral_source := Node2D.new()
	add_child(neutral_source)
	var player_source := PlayerDamageSource.new()
	add_child(player_source)
	var taro_prime := TARO_PRIME_SCENE.instantiate()
	add_child(taro_prime)
	taro_prime._open_damage_window()
	taro_prime.take_damage(_lethal_hit(neutral_source))
	assert(taro_prime.alive and not taro_prime.is_queued_for_deletion(), "Taro Prime died after phase one")
	assert(taro_prime.phase == 2 and taro_prime.current_health > 0, "Taro Prime did not enter phase two")
	taro_prime.queue_free()
	var player_taro_prime := TARO_PRIME_SCENE.instantiate()
	add_child(player_taro_prime)
	player_taro_prime._open_damage_window()
	for _hit in range(8):
		player_taro_prime.can_take_damage = true
		player_taro_prime.take_damage({"source": player_source, "team_tag": &"player", "base_damage": player_taro_prime.current_defense + 1, "bypass_invulnerability": true})
	assert(not player_taro_prime._fight_ring_broken, "Prime Taro's invisible fight ring became active")
	player_taro_prime._fight_ring_broken = true # Simulate an old encounter with a stale hidden-ring state.
	player_taro_prime.current_health = 2
	player_taro_prime.can_take_damage = true
	player_taro_prime.take_damage({"source": player_source, "team_tag": &"player", "base_damage": 1, "is_crit": true, "crit_bonus": 3.0, "bypass_invulnerability": true})
	assert(player_taro_prime.alive and not player_taro_prime.is_queued_for_deletion(), "A critical hit killed Prime Taro before the final phase")
	assert(player_taro_prime.phase == 2 and player_taro_prime.current_health > 1, "A critical hit skipped Prime Taro's next phase")
	player_taro_prime.queue_free()
	var multi_phase_taro := TARO_PRIME_SCENE.instantiate()
	multi_phase_taro.configure_floor(20)
	add_child(multi_phase_taro)
	assert(multi_phase_taro.phase_count == 3, "F20 Prime Taro should have three phases")
	for expected_phase in [2, 3]:
		multi_phase_taro._open_damage_window()
		multi_phase_taro.current_health = 2
		multi_phase_taro.can_take_damage = true
		multi_phase_taro.take_damage({"source": player_source, "team_tag": &"player", "base_damage": 1, "is_crit": true, "crit_bonus": 3.0, "bypass_invulnerability": true})
		assert(multi_phase_taro.alive and multi_phase_taro.phase == expected_phase, "Prime Taro skipped a middle phase")
		assert(multi_phase_taro.current_health == multi_phase_taro.current_max_health, "Prime Taro did not restore health for the next phase")
	multi_phase_taro._open_damage_window()
	multi_phase_taro.can_take_damage = true
	multi_phase_taro.take_damage(_lethal_hit(player_source))
	assert(not multi_phase_taro.alive and multi_phase_taro.phase == multi_phase_taro.phase_count, "Prime Taro should die only after the final phase")
	multi_phase_taro.queue_free()
	var weather_taro_prime := TARO_PRIME_SCENE.instantiate()
	add_child(weather_taro_prime)
	weather_taro_prime._open_damage_window()
	weather_taro_prime.apply_weather_lightning_hit(1000000000, neutral_source)
	assert(weather_taro_prime.alive and weather_taro_prime.phase == 2, "Weather skipped Taro Prime's phase boundary")
	weather_taro_prime.queue_free()

	var slime_slayer := SLIME_SLAYER_SCENE.instantiate()
	add_child(slime_slayer)
	slime_slayer.take_damage(_lethal_hit(neutral_source))
	assert(slime_slayer.alive and not slime_slayer.is_queued_for_deletion(), "Slime Slayer died after phase one")
	assert(slime_slayer._phase == 2 and slime_slayer.current_health > 0, "Slime Slayer did not enter phase two")
	assert(slime_slayer._shield_hits_remaining > 0, "Slime Slayer phase two did not raise its Resonance Guard")
	var shield_hits: int = slime_slayer._shield_hits_remaining
	for _hit in range(shield_hits):
		slime_slayer.take_damage({"source": player_source, "team_tag": &"player", "base_damage": 1, "bypass_invulnerability": true})
	assert(slime_slayer._resonance_window_time > 0.0, "Breaking the Resonance Guard did not open a damage window")
	slime_slayer._update_resonance_cycle(slime_slayer._resonance_window_duration + 0.1)
	assert(slime_slayer._shield_hits_remaining > 0, "The Resonance Guard did not reform after a missed window")
	slime_slayer.queue_free()
	var ring_slayer := SLIME_SLAYER_SCENE.instantiate()
	add_child(ring_slayer)
	ring_slayer._fight_ring_broken = true
	ring_slayer.take_damage(_lethal_hit(player_source))
	assert(ring_slayer.alive and ring_slayer._phase == 2, "Broken-ring damage skipped Slime Slayer phase two")
	ring_slayer._shield_hits_remaining = 0
	ring_slayer.can_take_damage = true
	ring_slayer.take_damage(_lethal_hit(player_source))
	assert(ring_slayer.alive and ring_slayer._phase == 3, "Broken-ring damage killed Slime Slayer before final phase")
	ring_slayer.queue_free()
	var weather_slayer := SLIME_SLAYER_SCENE.instantiate()
	add_child(weather_slayer)
	weather_slayer.apply_weather_lightning_hit(1000000000, neutral_source)
	assert(weather_slayer.alive and weather_slayer._phase == 2, "Weather skipped Slime Slayer's phase boundary")
	weather_slayer.queue_free()
	await get_tree().process_frame
	print("BOSS_PHASE_DAMAGE_SMOKE_TEST_OK")
	get_tree().quit(0)

func _lethal_hit(source: Node) -> Dictionary:
	return {
		"source": source,
		"team_tag": source.get_team() if source.has_method("get_team") else &"neutral",
		"base_damage": 1000000000,
		"is_crit": false,
		"knockback": 0.0,
	}
