extends RefCounted

const ICONS: Texture2D = preload("res://art/fishing/bait_icons.png")
const CELL_SIZE := 32

const BAITS := [
	{"id": "bait_nebelmade", "name": "Nebelmade", "price": 18, "wait_multiplier": 0.78, "description": "Der nächste Biss kommt schneller. Die Mindestwartezeit bleibt 3 Sekunden."},
	{"id": "bait_krabbenstueck", "name": "Krabbenstück", "price": 45, "sea_creature_bonus": 0.08, "description": "+8 Prozentpunkte Chance auf eine Wasserkreatur beim nächsten Fang."},
	{"id": "bait_goldflocke", "name": "Goldflocke", "price": 85, "treasure_bonus": 0.12, "description": "+12 Prozentpunkte Schatzchance beim nächsten Fang."},
	{"id": "bait_seegras", "name": "Seegras-Köder", "price": 55, "xp_multiplier": 1.5, "description": "+50 % Fishing-XP beim nächsten Fang."},
	{"id": "bait_sternenstaub", "name": "Sternenstaub", "price": 240, "treasure_bonus": 0.15, "legendary_weight_multiplier": 3.0, "description": "+15 Prozentpunkte Schatzchance und dreifaches Gewicht legendärer Fänge beim nächsten Fang."},
]

static func get_data(item_id: String) -> Dictionary:
	for bait in BAITS:
		if String(bait["id"]) == item_id:
			return bait
	return {}

static func get_item_template(item_id: String) -> Dictionary:
	var bait := get_data(item_id)
	if bait.is_empty():
		return {}
	return {
		"id": item_id,
		"name": String(bait["name"]),
		"type": "Fishing Bait",
		"description": "%s\n\nBenutzen: Köder auswählen. Beim nächsten Auswurf auf Wasser wird 1 verbraucht." % String(bait["description"]),
		"count": 0,
		"usable": true,
		"equippable": false,
		"equip_slot": "",
	}

static func get_icon(item_id: String) -> AtlasTexture:
	for index in range(BAITS.size()):
		if String(BAITS[index]["id"]) == item_id:
			var icon := AtlasTexture.new()
			icon.atlas = ICONS
			icon.region = Rect2(index * CELL_SIZE, 0, CELL_SIZE, CELL_SIZE)
			icon.filter_clip = true
			return icon
	return null
