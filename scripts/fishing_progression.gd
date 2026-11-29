extends RefCounted

const MAX_LEVEL := 50
const MIN_BITE_WAIT := 3.0
const SEA_CREATURES := [
	{"id": "water_slime", "name": "Wasserschleim", "scene": "res://scenes/Enemies/slime3_craftpix.tscn", "min_level": 1, "weight": 70, "xp": 45, "tier": 1},
	{"id": "wind_slime", "name": "Sturmschleim", "scene": "res://scenes/Enemies/slime1_craftpix.tscn", "min_level": 8, "weight": 24, "xp": 90, "tier": 2},
	{"id": "earth_slime", "name": "Tiefenschleim", "scene": "res://scenes/Enemies/slime2_craftpix.tscn", "min_level": 18, "weight": 6, "xp": 170, "tier": 3},
]

static func xp_required(level: int) -> int:
	return maxi(1, int(round(60.0 * pow(1.18, float(clampi(level, 1, MAX_LEVEL) - 1)))))

static func bite_wait_seconds(rng: RandomNumberGenerator, level: int, hotspot: bool, bait_multiplier: float = 1.0) -> float:
	var base_wait := rng.randf_range(4.0, 5.5) if hotspot else rng.randf_range(6.0, 8.5)
	var reduction := pow(0.94, float(maxi(1, level) - 1))
	return maxf(MIN_BITE_WAIT, MIN_BITE_WAIT + (base_wait - MIN_BITE_WAIT) * reduction * maxf(0.0, bait_multiplier))

static func catch_xp(catch_data: Dictionary) -> int:
	var tier := maxi(0, int(catch_data.get("tier", 0)))
	var kind := String(catch_data.get("kind", "fish"))
	var base := 12 if kind == "junk" else (25 if kind == "treasure" else 16)
	return base + tier * tier * 9

static func sea_creature_chance(level: int, hotspot: bool, bait_bonus: float = 0.0) -> float:
	return clampf(minf(0.16, 0.06 + float(maxi(1, level) - 1) * 0.002) + (0.08 if hotspot else 0.0) + bait_bonus, 0.0, 0.85)

static func roll_sea_creature(rng: RandomNumberGenerator, level: int, hotspot: bool, bait_bonus: float = 0.0) -> Dictionary:
	if rng.randf() >= sea_creature_chance(level, hotspot, bait_bonus):
		return {}
	var available: Array[Dictionary] = []
	var total_weight := 0
	for entry in SEA_CREATURES:
		if level < int(entry["min_level"]):
			continue
		available.append(entry)
		total_weight += int(entry["weight"])
	if available.is_empty():
		return {}
	var choice := rng.randi_range(1, total_weight)
	for entry in available:
		choice -= int(entry["weight"])
		if choice <= 0:
			return entry
	return available.back()
