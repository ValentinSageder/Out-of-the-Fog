extends SceneTree

const LOOT := preload("res://scripts/fishing_loot.gd")
var failures := 0

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var weight_sum := 0
	for entry in LOOT.CATCHES:
		weight_sum += int(entry["weight"])
		var item_id := String(entry["id"])
		_check(not LOOT.get_item_template(item_id).is_empty(), "Missing item template: " + item_id)
		_check(LOOT.get_icon(item_id) != null, "Missing icon: " + item_id)
	_check(LOOT.CATCHES.size() == 11 and weight_sum == 10000, "Base odds must cover all eleven 32x32 cels")
	_check(is_equal_approx(LOOT.get_treasure_chance(0, false), 0.15), "Base treasure chance is wrong")
	_check(is_equal_approx(LOOT.get_treasure_chance(250, true), 0.25), "Waterbetter/progression bonus is wrong")
	_check(is_equal_approx(LOOT.get_treasure_chance(0, false, true), 0.25), "Hotspot bonus is wrong")
	_check(is_equal_approx(LOOT.get_treasure_chance(250, true, true), 0.35), "Hotspot bonus did not stack")
	var rng := RandomNumberGenerator.new()
	rng.seed = 34567
	var treasures := 0
	for i in range(20000):
		var catch_data := LOOT.roll(rng, 0, 0, 0, false)
		if String(catch_data["kind"]) == "treasure":
			treasures += 1
	_check(treasures >= 2800 and treasures <= 3200, "Normal treasure distribution is outside 14-16%")
	var hotspot_treasures := 0
	for i in range(20000):
		if String(LOOT.roll(rng, 0, 0, 0, false, true)["kind"]) == "treasure":
			hotspot_treasures += 1
	_check(hotspot_treasures >= 4800 and hotspot_treasures <= 5200, "Hotspot treasure distribution is outside 24-26%")
	for i in range(100):
		_check(String(LOOT.roll(rng, 0, 24, 0, false)["kind"]) == "treasure", "Treasure pity failed")
		_check(int(LOOT.roll(rng, 0, 0, 99, false)["tier"]) >= 4, "Legendary pity failed")
	if failures == 0:
		print("FISHING_LOOT_TEST_OK: 11 icons/items, hotspot odds, progression and pity")
	quit(1 if failures else 0)
