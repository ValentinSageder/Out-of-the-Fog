extends RefCounted

## Eleven 32x32 cels from Fisch.aseprite, ordered left to right in the PNG.
const ICONS: Texture2D = preload("res://art/fishing/fishing_treasure_icons.png")
const CELL_SIZE := 32
const BASE_TREASURE_CHANCE := 0.15
const BETTER_WATER_BONUS := 0.05
const HOTSPOT_BONUS := 0.10
const TREASURE_PITY := 25
const LEGENDARY_PITY := 100

# Weights are exact baseline chances per 10,000 successful catches.
const CATCHES := [
	{"id": "fish_nebelhecht", "name": "Nebelhecht", "kind": "fish", "rarity": "Gewöhnlich", "tier": 0, "weight": 3600, "sell": 8, "description": "Ein häufiger Fisch aus den Nebelgewässern."},
	{"id": "fish_sonnenflosse", "name": "Sonnenflosse", "kind": "fish", "rarity": "Ungewöhnlich", "tier": 1, "weight": 2100, "sell": 16, "description": "Goldene Flossen schimmern selbst im dichten Nebel."},
	{"id": "fish_grauschlund", "name": "Grauschlund", "kind": "fish", "rarity": "Selten", "tier": 2, "weight": 1250, "sell": 35, "description": "Ein kräftiger Räuber aus tieferem Wasser."},
	{"id": "fish_mondrochen", "name": "Mondrochen", "kind": "fish", "rarity": "Episch", "tier": 3, "weight": 650, "sell": 85, "description": "Seine Flügel erinnern an den Nachthimmel."},
	{"id": "fish_versunkener_stiefel", "name": "Versunkener Stiefel", "kind": "junk", "rarity": "Gewöhnlich", "tier": 0, "weight": 900, "sell": 2, "description": "Nicht jeder Biss ist ein Fisch. Immerhin passt er noch jemandem."},
	{"id": "fish_sonnendublone", "name": "Sonnendublone", "kind": "treasure", "rarity": "Ungewöhnlich", "tier": 1, "weight": 550, "sell": 70, "description": "Eine Münze aus einem verlorenen Schatz."},
	{"id": "fish_tiefenkristall", "name": "Tiefenkristall", "kind": "treasure", "rarity": "Selten", "tier": 2, "weight": 450, "sell": 120, "description": "Ein Kristall, der unter der Wasseroberfläche leuchtet."},
	{"id": "fish_gezeitenkern", "name": "Gezeitenkern", "kind": "treasure", "rarity": "Episch", "tier": 3, "weight": 250, "sell": 240, "description": "In seinem Inneren kreist ein kleiner Wirbel."},
	{"id": "fish_wrackfragment", "name": "Wrackfragment", "kind": "treasure", "rarity": "Episch", "tier": 3, "weight": 130, "sell": 400, "description": "Ein Stück eines Schiffs, das niemand mehr kennt."},
	{"id": "fish_kapitaensschluessel", "name": "Kapitänsschlüssel", "kind": "treasure", "rarity": "Legendär", "tier": 4, "weight": 100, "sell": 1200, "description": "Der Schlüssel zu einer versunkenen Truhe."},
	{"id": "fish_nebelauge", "name": "Nebelauge", "kind": "treasure", "rarity": "Mythisch", "tier": 5, "weight": 20, "sell": 5000, "description": "Ein seltenes Relikt, das aus der Tiefe zurückblickt."},
]

static func get_data(item_id: String) -> Dictionary:
	for entry in CATCHES:
		if String(entry["id"]) == item_id:
			return entry
	return {}

static func get_item_template(item_id: String) -> Dictionary:
	var data := get_data(item_id)
	if data.is_empty():
		return {}
	var chance := float(data["weight"]) / 100.0
	return {
		"id": item_id,
		"name": String(data["name"]),
		"type": "Fang / %s" % String(data["rarity"]),
		"description": "%s\n\nBasis-Chance: %.2f%% pro erfolgreichem Fang.\nVerkaufswert: %d Münzen." % [String(data["description"]), chance, int(data["sell"])],
		"count": 0,
		"usable": false,
		"equippable": false,
		"equip_slot": "",
	}

static func get_icon(item_id: String) -> AtlasTexture:
	for index in range(CATCHES.size()):
		if String(CATCHES[index]["id"]) == item_id:
			var icon := AtlasTexture.new()
			icon.atlas = ICONS
			icon.region = Rect2(index * CELL_SIZE, 0, CELL_SIZE, CELL_SIZE)
			icon.filter_clip = true
			return icon
	return null

static func get_rarity_color(tier: int) -> Color:
	match tier:
		0: return Color(0.86, 0.91, 0.96)
		1: return Color(0.42, 0.89, 0.58)
		2: return Color(0.36, 0.65, 1.0)
		3: return Color(0.74, 0.43, 1.0)
		4: return Color(1.0, 0.76, 0.18)
		_: return Color(1.0, 0.30, 0.65)

static func get_treasure_chance(successful_catches: int, better_water: bool, hotspot: bool = false, bait_bonus: float = 0.0) -> float:
	return clampf(BASE_TREASURE_CHANCE + minf(0.05, float(successful_catches / 25) * 0.005) + (BETTER_WATER_BONUS if better_water else 0.0) + (HOTSPOT_BONUS if hotspot else 0.0) + bait_bonus, 0.0, 0.90)

static func roll(rng: RandomNumberGenerator, successful_catches: int, treasure_misses: int, legendary_misses: int, better_water: bool, hotspot: bool = false, bait_bonus: float = 0.0, legendary_weight_multiplier: float = 1.0) -> Dictionary:
	var legendary_forced := legendary_misses >= LEGENDARY_PITY - 1
	var treasure_forced := treasure_misses >= TREASURE_PITY - 1 or legendary_forced
	var treasure := treasure_forced or rng.randf() < get_treasure_chance(successful_catches, better_water, hotspot, bait_bonus)
	var pool: Array[Dictionary] = []
	for entry in CATCHES:
		var candidate := entry as Dictionary
		if legendary_forced:
			if int(candidate["tier"]) >= 4:
				pool.append(candidate)
		elif (String(candidate["kind"]) == "treasure") == treasure:
			pool.append(candidate)
	return _weighted_pick(rng, pool, legendary_weight_multiplier)

static func _weighted_pick(rng: RandomNumberGenerator, pool: Array[Dictionary], legendary_weight_multiplier: float = 1.0) -> Dictionary:
	var total := 0
	for entry in pool:
		total += maxi(1, int(round(float(entry["weight"]) * (legendary_weight_multiplier if int(entry["tier"]) >= 4 else 1.0))))
	var remaining := rng.randi_range(1, total)
	for entry in pool:
		remaining -= maxi(1, int(round(float(entry["weight"]) * (legendary_weight_multiplier if int(entry["tier"]) >= 4 else 1.0))))
		if remaining <= 0:
			return entry
	return pool.back()
