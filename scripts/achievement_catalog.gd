extends RefCounted

const GAME_LOGO: Texture2D = preload("res://art/fog_sword_app_icon.png")
const BANANA_SHEET: Texture2D = preload("res://art/weapons/banana_rang.png")
const MUSHROOM_SHEET: Texture2D = preload("res://art/foraging/mushrooms.png")

const ENTRIES := [
	{"id": "dungeon_master", "title": "Dungeon Master", "description": "Defeat the Slime Slayer boss.", "description_de": "Besiege den Slime-Slayer-Boss."},
	{"id": "surgical_precision", "title": "Surgical Precision", "description": "Collect every mushroom species twice.", "description_de": "Sammle jede Pilzart zweimal."},
	{"id": "banana_fate", "title": "Banana Fate", "description": "Hit an enemy with a returning Banana Rang.", "description_de": "Triff einen Gegner mit einem zurückkehrenden Banana Rang."},
	{"id": "fogbreaker", "title": "Fogbreaker", "description": "Defeat the Great Fog.", "description_de": "Besiege den Großen Nebel."},
	{"id": "reborn", "title": "Reborn", "description": "Complete your first dungeon rebirth.", "description_de": "Schließe deine erste Dungeon-Wiedergeburt ab."},
	{"id": "taro_conqueror", "title": "Scarlet Conqueror", "description": "Defeat Taro at level 5.", "description_de": "Besiege Taro auf Stufe 5."},
]

static func get_entry(achievement_id: String) -> Dictionary:
	for entry in ENTRIES:
		if String(entry.get("id", "")) == achievement_id:
			return entry
	return {}

static func get_icon(achievement_id: String) -> Texture2D:
	if achievement_id == "banana_fate":
		return _region(BANANA_SHEET, Rect2(0, 0, 32, 32))
	if achievement_id == "surgical_precision":
		return _region(MUSHROOM_SHEET, Rect2(32, 0, 32, 32))
	return GAME_LOGO

static func _region(sheet: Texture2D, rect: Rect2) -> Texture2D:
	var icon := AtlasTexture.new()
	icon.atlas = sheet
	icon.region = rect
	icon.filter_clip = true
	return icon
