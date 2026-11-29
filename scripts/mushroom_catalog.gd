extends RefCounted

const SHEET: Texture2D = preload("res://art/foraging/mushrooms.png")
const FRAME_SIZE := Vector2(32.0, 32.0)

# Each species occupies two consecutive 32x32 cells: grass/world, then preview.
const SPECIES := [
	{"id": "mushroom_blitzling", "name": "Blitzling", "description": "Healthy. A wild Blitzling may shock a forager in rain or thunderstorms.", "weight": 20, "sell": 8, "heal": 0.10},
	{"id": "mushroom_himmelsroehrling", "name": "Himmels-Röhrling", "description": "Poisonous sky-blue bolete. Never eat it raw.", "weight": 16, "sell": 10, "hurt": 0.25},
	{"id": "mushroom_brandling", "name": "Brandling", "description": "Extremely poisonous raw. Intense heat turns it into exceptionally healthy food.", "weight": 13, "sell": 12, "hurt": 0.60, "prepared_id": "mushroom_brandling_seared", "prepare_label": "Heat Intensely"},
	{"id": "mushroom_luftblaetterling", "name": "Luftblätterling", "description": "Poisonous raw, healthy after cooking.", "weight": 15, "sell": 9, "hurt": 0.20, "prepared_id": "mushroom_luftblaetterling_cooked", "prepare_label": "Cook"},
	{"id": "mushroom_erdpilz", "name": "Erdpilz", "description": "A wholesome edible earth mushroom.", "weight": 18, "sell": 8, "heal": 0.16},
	{"id": "mushroom_schleimpilz", "name": "Schleimpilz", "description": "Sweet and pudding-like. Intense heat can turn it into a bomb.", "weight": 6, "sell": 30, "heal": 0.08, "prepared_id": "mushroom_schleim_bomb", "prepare_label": "Heat into Bomb"},
	{"id": "mushroom_hutpilz", "name": "Hutpilz", "description": "Edible, but may cause dizziness when raw. Cooking removes that risk.", "weight": 5, "sell": 28, "heal": 0.08, "dizzy": 1.2, "dizzy_chance": 0.35, "prepared_id": "mushroom_hutpilz_cooked", "prepare_label": "Cook"},
	{"id": "mushroom_stolperpilz", "name": "Gemeiner Stolperpilz", "description": "Inedible; ruins food when added to a cooking batch. Useful in medicine. Often tripped over.", "weight": 4, "sell": 35, "hurt": 0.15, "dizzy": 2.0, "prepared_id": "mushroom_stolper_medicine", "prepare_label": "Make Medicine"},
	{"id": "mushroom_muenzling", "name": "Münzling", "description": "Very rare coin-shaped mushroom. Inedible and extremely poisonous, but valuable for poison-making.", "weight": 1, "sell": 320, "hurt": 0.75},
]

const PRODUCTS := {
	"mushroom_brandling_seared": {"name": "Extrem erhitzter Brandling", "description": "Intensely heated Brandling. Exceptionally healthy.", "species": 2, "heal": 0.45, "sell": 55},
	"mushroom_luftblaetterling_cooked": {"name": "Gekochter Luftblätterling", "description": "The poison is gone; a healthy cooked mushroom.", "species": 3, "heal": 0.22, "sell": 25},
	"mushroom_schleim_bomb": {"name": "Schleimpilz-Bombe", "description": "A hot slime bomb. Use it to damage nearby enemies.", "species": 5, "bomb": true, "sell": 65},
	"mushroom_hutpilz_cooked": {"name": "Gekochter Hutpilz", "description": "Cooked and safe to eat without dizziness.", "species": 6, "heal": 0.17, "sell": 40},
	"mushroom_stolper_medicine": {"name": "Stolperpilz-Medizin", "description": "Medicinal extract from the inedible Stolperpilz.", "species": 7, "heal": 0.28, "sell": 55},
}

static func get_species_index(item_id: String) -> int:
	for index in range(SPECIES.size()):
		if String(SPECIES[index].get("id", "")) == item_id:
			return index
	if PRODUCTS.has(item_id):
		return int(PRODUCTS[item_id].get("species", -1))
	return -1

static func get_data(item_id: String) -> Dictionary:
	var index := get_species_index(item_id)
	if index < 0:
		return {}
	if PRODUCTS.has(item_id):
		return PRODUCTS[item_id]
	return SPECIES[index]

static func get_item_template(item_id: String) -> Dictionary:
	var data := get_data(item_id)
	if data.is_empty():
		return {}
	return {
		"id": item_id,
		"name": String(data.get("name", item_id)),
		"type": "consumable",
		"description": String(data.get("description", "")),
		"count": 0,
		"usable": true,
		"equippable": false,
		"equip_slot": "",
	}

static func get_prepared_id(item_id: String) -> String:
	var index := get_species_index(item_id)
	if index < 0 or PRODUCTS.has(item_id):
		return ""
	return String(SPECIES[index].get("prepared_id", ""))

static func get_prepare_label(item_id: String) -> String:
	var index := get_species_index(item_id)
	if index < 0 or PRODUCTS.has(item_id):
		return ""
	return String(SPECIES[index].get("prepare_label", ""))

static func get_frame(item_id: String, preview: bool) -> AtlasTexture:
	var index := get_species_index(item_id)
	if index < 0:
		return null
	var texture := AtlasTexture.new()
	texture.atlas = SHEET
	texture.region = Rect2(Vector2(float(index * 2 + (1 if preview else 0)), 0.0) * FRAME_SIZE, FRAME_SIZE)
	texture.filter_clip = true
	return texture

static func pick_species(rng: RandomNumberGenerator) -> String:
	var total := 0
	for species in SPECIES:
		total += int(species.get("weight", 0))
	var roll := rng.randi_range(1, total)
	for species in SPECIES:
		roll -= int(species.get("weight", 0))
		if roll <= 0:
			return String(species.get("id", ""))
	return String(SPECIES[0].get("id", ""))
