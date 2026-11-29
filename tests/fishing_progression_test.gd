extends SceneTree

const PROGRESSION := preload("res://scripts/fishing_progression.gd")
var failures := 0

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var low_rng := RandomNumberGenerator.new()
	var high_rng := RandomNumberGenerator.new()
	low_rng.seed = 1037
	high_rng.seed = 1037
	for _i in range(100):
		var low_wait := PROGRESSION.bite_wait_seconds(low_rng, 1, false)
		var high_wait := PROGRESSION.bite_wait_seconds(high_rng, 50, false)
		_check(low_wait >= 6.0 and low_wait <= 8.5, "Level 1 wait is outside its range")
		_check(high_wait >= 3.0 and high_wait < low_wait, "Fishing levels must shorten the wait without dropping below three seconds")
	_check(PROGRESSION.xp_required(2) > PROGRESSION.xp_required(1), "Fishing XP curve must rise")
	_check(PROGRESSION.catch_xp({"kind": "treasure", "tier": 3}) > PROGRESSION.catch_xp({"kind": "fish", "tier": 0}), "Rare treasure should award more Fishing XP")
	_check(PROGRESSION.sea_creature_chance(25, true) > PROGRESSION.sea_creature_chance(1, false), "Levels and hotspots should increase sea creature chance")
	var creature_rng := RandomNumberGenerator.new()
	creature_rng.seed = 801
	for _i in range(1000):
		var creature: Dictionary = PROGRESSION.roll_sea_creature(creature_rng, 1, true)
		if not creature.is_empty():
			_check(int(creature["min_level"]) == 1, "Level-gated sea creature appeared too early")
	if failures == 0:
		print("FISHING_PROGRESSION_TEST_OK")
	quit(1 if failures else 0)
