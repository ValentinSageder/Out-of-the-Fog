class_name TownRegistry
extends RefCounted

## Static data for the town expansion: town definitions, building catalog,
## and town quest definitions. Pure data + lookup helpers — no state here
## (state lives in the `towns` autoload / global.town_states).

const ART_DIR := "res://art/Towns/generated/"

const TYPE_FARMING := "farming"
const TYPE_MINING := "mining"
const TYPE_FISHING := "fishing"

const SIZE_VILLAGE := "village"
const SIZE_CITY := "city"

# ---------------------------------------------------------------------------
# Building catalog. size = sprite canvas px (w, h). Sprites anchor at
# bottom-center. hp is shared raid durability reference.
# ---------------------------------------------------------------------------
const BUILDING_DEFS := {
	"house_wood_a": {"size": Vector2(64, 80), "hp": 100},
	"house_wood_b": {"size": Vector2(64, 80), "hp": 100},
	"house_stone_a": {"size": Vector2(64, 88), "hp": 140},
	"town_hall": {"size": Vector2(96, 104), "hp": 220},
	"market_stall": {"size": Vector2(48, 48), "hp": 60},
	"well": {"size": Vector2(32, 40), "hp": 80},
	"barn": {"size": Vector2(96, 88), "hp": 160},
	"windmill": {"size": Vector2(80, 128), "hp": 180},
	"mine_entrance": {"size": Vector2(80, 72), "hp": 200},
	"smithy": {"size": Vector2(80, 80), "hp": 160},
	"dock_house": {"size": Vector2(72, 72), "hp": 100},
	"lighthouse": {"size": Vector2(48, 112), "hp": 180},
	"fort_keep": {"size": Vector2(128, 136), "hp": 400},
	"fort_gate": {"size": Vector2(96, 80), "hp": 300},
	"fort_wall_h": {"size": Vector2(32, 48), "hp": 150},
	"fort_wall_v": {"size": Vector2(32, 64), "hp": 150},
	"fort_tower": {"size": Vector2(48, 88), "hp": 220},
}

# Buildings that never burn (windmill blades are a separate rotating sprite).
const NO_BURNT_VARIANT := {"windmill_blades": true}

const PROP_DEFS := {
	"prop_hay": Vector2(24, 24), "prop_scarecrow": Vector2(24, 40),
	"prop_cart": Vector2(40, 32), "prop_orecart": Vector2(32, 28),
	"prop_lantern_post": Vector2(16, 40), "prop_crates": Vector2(24, 24),
	"prop_barrel": Vector2(16, 24), "prop_fishrack": Vector2(32, 32),
	"prop_net": Vector2(32, 24), "prop_sign": Vector2(16, 32),
	"prop_town_board": Vector2(32, 40), "prop_banner_falkenrath": Vector2(16, 40),
	"prop_banner_drachenstein": Vector2(16, 40), "prop_rubble": Vector2(32, 24),
	"prop_mooring_pole": Vector2(8, 32), "prop_gondola": Vector2(48, 24),
	"boat_row": Vector2(40, 24), "boat_sail": Vector2(64, 88),
	"prop_forge_anvil": Vector2(24, 24), "prop_brazier": Vector2(16, 28),
	"prop_dwarf_statue": Vector2(32, 56), "prop_fountain": Vector2(48, 48),
	"prop_throne": Vector2(32, 48),
}

const DECOR_DEFS := {
	"decor_field": Vector2(64, 48), "decor_field_young": Vector2(64, 48),
	"decor_plaza_stone": Vector2(64, 64), "decor_dock_planks": Vector2(64, 32),
	"decor_road_dirt": Vector2(32, 32), "decor_canal_edge": Vector2(64, 32),
	"decor_scorched": Vector2(48, 48), "decor_carpet_red": Vector2(32, 32),
}

const CHAR_SHEETS := {
	"farmer_m": "char_farmer_m.png", "farmer_f": "char_farmer_f.png",
	"miner_m": "char_miner_m.png", "fisher_f": "char_fisher_f.png",
	"elder": "char_villager_elder.png", "knight": "char_knight.png",
	"barbarian": "char_barbarian.png", "barbarian_chief": "char_barbarian_chief.png",
	"merchant": "char_merchant.png", "venetian_noble": "char_venetian_noble.png",
	"dwarf": "char_dwarf.png", "royal_guard": "char_royal_guard.png",
	"emperor": "char_emperor.png", "noble_drachenstein": "char_noble_drachenstein.png",
}

# ---------------------------------------------------------------------------
# Towns. anchor = town center in region-local px. Layout entries:
#   {"building": id, "offset": Vector2}          -> town_building instance
#   {"prop": id, "offset": Vector2}              -> ysort prop sprite
#   {"decor": id, "offset": Vector2}             -> flat under-actor sprite
#   {"decor": id, "offset": Vector2, "repeat": Vector2i(nx, ny)} -> tiled decor
#   {"wall_run": true, "from": Vector2, "to": Vector2} -> fort wall segments
# NPC entries: {"kind": sheet key, "name": display, "offset": Vector2,
#   "quest_id": optional, "trades": optional bool, "steward": optional bool}
# ---------------------------------------------------------------------------
const TOWNS := {
	"halmstead": {
		"name": "Halmstead",
		"type": TYPE_FARMING,
		"size": SIZE_VILLAGE,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(-1450, 260),
		"initial_stance": "neutral",
		"knight": {},
		"layout": [
			{"decor": "decor_plaza_stone", "offset": Vector2(-64, -32), "repeat": Vector2i(2, 1)},
			{"building": "town_hall", "offset": Vector2(0, -96)},
			{"building": "house_wood_a", "offset": Vector2(-140, -60)},
			{"building": "house_wood_b", "offset": Vector2(136, -70)},
			{"building": "house_stone_a", "offset": Vector2(-150, 90)},
			{"building": "barn", "offset": Vector2(170, 90)},
			{"building": "windmill", "offset": Vector2(-40, -220)},
			{"building": "well", "offset": Vector2(0, 20)},
			{"building": "market_stall", "offset": Vector2(70, 26)},
			{"decor": "decor_field", "offset": Vector2(120, 150), "repeat": Vector2i(3, 2)},
			{"decor": "decor_field_young", "offset": Vector2(-260, 140), "repeat": Vector2i(2, 2)},
			{"prop": "prop_hay", "offset": Vector2(220, 60)},
			{"prop": "prop_scarecrow", "offset": Vector2(150, 210)},
			{"prop": "prop_cart", "offset": Vector2(-60, 60)},
			{"prop": "prop_town_board", "offset": Vector2(30, -40)},
			{"prop": "prop_lantern_post", "offset": Vector2(-30, -36)},
		],
		"npcs": [
			{"kind": "elder", "name": "Elder Mathilde", "offset": Vector2(14, -52), "steward": true},
			{"kind": "farmer_m", "name": "Hannes", "offset": Vector2(-80, 30), "quest_id": "halmstead_wheat", "trades": true},
			{"kind": "farmer_f", "name": "Greta", "offset": Vector2(90, 60), "quest_id": "halmstead_slimes"},
		],
	},
	"muehlbach": {
		"name": "Mühlbach",
		"type": TYPE_FARMING,
		"size": SIZE_CITY,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(-600, -420),
		"initial_stance": "neutral",
		"knight": {"id": "aldric", "name": "Sir Aldric von Mühlbach", "level": 9},
		"layout": [
			{"decor": "decor_plaza_stone", "offset": Vector2(-96, -64), "repeat": Vector2i(3, 2)},
			{"building": "fort_keep", "offset": Vector2(0, -240)},
			{"wall_run": true, "from": Vector2(-260, -180), "to": Vector2(-260, 160)},
			{"wall_run": true, "from": Vector2(260, -180), "to": Vector2(260, 160)},
			{"wall_run": true, "from": Vector2(-260, -180), "to": Vector2(-80, -180)},
			{"wall_run": true, "from": Vector2(80, -180), "to": Vector2(260, -180)},
			{"wall_run": true, "from": Vector2(-260, 160), "to": Vector2(-64, 160)},
			{"wall_run": true, "from": Vector2(64, 160), "to": Vector2(260, 160)},
			{"building": "fort_gate", "offset": Vector2(0, 176)},
			{"building": "fort_tower", "offset": Vector2(-260, -196)},
			{"building": "fort_tower", "offset": Vector2(260, -196)},
			{"building": "town_hall", "offset": Vector2(-150, -120)},
			{"building": "house_stone_a", "offset": Vector2(150, -110)},
			{"building": "house_wood_a", "offset": Vector2(-170, 60)},
			{"building": "house_wood_b", "offset": Vector2(-60, 90)},
			{"building": "house_stone_a", "offset": Vector2(170, 80)},
			{"building": "market_stall", "offset": Vector2(60, -10)},
			{"building": "market_stall", "offset": Vector2(120, 20)},
			{"building": "well", "offset": Vector2(0, -30)},
			{"building": "barn", "offset": Vector2(190, -30)},
			{"prop": "prop_town_board", "offset": Vector2(-40, -6)},
			{"prop": "prop_lantern_post", "offset": Vector2(-90, 20)},
			{"prop": "prop_lantern_post", "offset": Vector2(90, -60)},
			{"prop": "prop_crates", "offset": Vector2(140, -60)},
			{"decor": "decor_field", "offset": Vector2(-420, 40), "repeat": Vector2i(2, 3)},
		],
		"npcs": [
			{"kind": "elder", "name": "Steward Otto", "offset": Vector2(-30, -80), "steward": true},
			{"kind": "farmer_f", "name": "Liesel", "offset": Vector2(80, 40), "quest_id": "muehlbach_delivery", "trades": true},
			{"kind": "farmer_m", "name": "Jörg", "offset": Vector2(-120, 30), "trades": true},
			{"kind": "farmer_f", "name": "Anna", "offset": Vector2(40, 110)},
		],
	},
	"graufels": {
		"name": "Graufels",
		"type": TYPE_MINING,
		"size": SIZE_VILLAGE,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(1050, -560),
		"initial_stance": "hostile",
		"knight": {},
		"layout": [
			{"building": "mine_entrance", "offset": Vector2(0, -140)},
			{"building": "smithy", "offset": Vector2(120, -60)},
			{"building": "house_wood_a", "offset": Vector2(-130, -70)},
			{"building": "house_wood_b", "offset": Vector2(-120, 70)},
			{"building": "house_stone_a", "offset": Vector2(120, 70)},
			{"building": "well", "offset": Vector2(0, 30)},
			{"prop": "prop_orecart", "offset": Vector2(46, -110)},
			{"prop": "prop_orecart", "offset": Vector2(-50, -100)},
			{"prop": "prop_lantern_post", "offset": Vector2(24, -70)},
			{"prop": "prop_crates", "offset": Vector2(90, -20)},
			{"prop": "prop_barrel", "offset": Vector2(104, -14)},
			{"prop": "prop_town_board", "offset": Vector2(-34, 0)},
			{"decor": "decor_scorched", "offset": Vector2(60, 120)},
		],
		"npcs": [
			{"kind": "elder", "name": "Elder Gerhard", "offset": Vector2(0, -40), "steward": true},
			{"kind": "miner_m", "name": "Klaus", "offset": Vector2(80, -30), "quest_id": "graufels_ore", "trades": true},
			{"kind": "miner_m", "name": "Bertram", "offset": Vector2(-70, 40)},
		],
	},
	"eisenhort": {
		"name": "Eisenhort",
		"type": TYPE_MINING,
		"size": SIZE_CITY,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(1500, -260),
		"initial_stance": "neutral",
		"knight": {"id": "brunhild", "name": "Dame Brunhild Erzfaust", "level": 10},
		"layout": [
			{"decor": "decor_plaza_stone", "offset": Vector2(-64, -64), "repeat": Vector2i(2, 2)},
			{"building": "fort_keep", "offset": Vector2(0, -260)},
			{"building": "mine_entrance", "offset": Vector2(-220, -180)},
			{"wall_run": true, "from": Vector2(-300, -140), "to": Vector2(-300, 150)},
			{"wall_run": true, "from": Vector2(300, -140), "to": Vector2(300, 150)},
			{"wall_run": true, "from": Vector2(-300, 150), "to": Vector2(-64, 150)},
			{"wall_run": true, "from": Vector2(64, 150), "to": Vector2(300, 150)},
			{"building": "fort_gate", "offset": Vector2(0, 166)},
			{"building": "fort_tower", "offset": Vector2(-300, 166)},
			{"building": "fort_tower", "offset": Vector2(300, 166)},
			{"building": "smithy", "offset": Vector2(160, -140)},
			{"building": "house_stone_a", "offset": Vector2(-160, -40)},
			{"building": "house_stone_a", "offset": Vector2(160, -20)},
			{"building": "house_wood_b", "offset": Vector2(-170, 80)},
			{"building": "house_wood_a", "offset": Vector2(170, 80)},
			{"building": "market_stall", "offset": Vector2(-60, 20)},
			{"building": "well", "offset": Vector2(40, 10)},
			{"prop": "prop_forge_anvil", "offset": Vector2(120, -100)},
			{"prop": "prop_orecart", "offset": Vector2(-180, -140)},
			{"prop": "prop_brazier", "offset": Vector2(-40, -160)},
			{"prop": "prop_brazier", "offset": Vector2(40, -160)},
			{"prop": "prop_town_board", "offset": Vector2(-20, 60)},
			{"prop": "prop_lantern_post", "offset": Vector2(100, 50)},
		],
		"npcs": [
			{"kind": "elder", "name": "Steward Wilhelmina", "offset": Vector2(20, -90), "steward": true},
			{"kind": "miner_m", "name": "Falko", "offset": Vector2(-100, 10), "quest_id": "eisenhort_deep", "trades": true},
			{"kind": "dwarf", "name": "Smith Roderick", "offset": Vector2(130, -70), "trades": true},
			{"kind": "farmer_f", "name": "Elke", "offset": Vector2(60, 90)},
		],
	},
	"nebelhafen": {
		"name": "Nebelhafen",
		"type": TYPE_FISHING,
		"size": SIZE_VILLAGE,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(-350, 900),
		"initial_stance": "neutral",
		"knight": {},
		"layout": [
			{"building": "town_hall", "offset": Vector2(-40, -110)},
			{"building": "dock_house", "offset": Vector2(-150, 30)},
			{"building": "dock_house", "offset": Vector2(120, 20)},
			{"building": "house_wood_a", "offset": Vector2(-150, -80)},
			{"building": "house_wood_b", "offset": Vector2(120, -90)},
			{"building": "lighthouse", "offset": Vector2(230, 60)},
			{"decor": "decor_dock_planks", "offset": Vector2(-96, 60), "repeat": Vector2i(3, 1)},
			{"decor": "decor_dock_planks", "offset": Vector2(-32, 92), "repeat": Vector2i(1, 3)},
			{"prop": "boat_row", "offset": Vector2(-80, 120)},
			{"prop": "boat_sail", "offset": Vector2(30, 150)},
			{"prop": "prop_fishrack", "offset": Vector2(-110, -10)},
			{"prop": "prop_net", "offset": Vector2(60, 0)},
			{"prop": "prop_barrel", "offset": Vector2(-60, 10)},
			{"prop": "prop_crates", "offset": Vector2(80, 44)},
			{"prop": "prop_town_board", "offset": Vector2(10, -60)},
			{"prop": "prop_mooring_pole", "offset": Vector2(-14, 100)},
			{"prop": "prop_mooring_pole", "offset": Vector2(-50, 104)},
		],
		"npcs": [
			{"kind": "elder", "name": "Elder Wiebke", "offset": Vector2(-16, -70), "steward": true},
			{"kind": "fisher_f", "name": "Marta", "offset": Vector2(-90, 40), "quest_id": "nebelhafen_catch", "trades": true},
			{"kind": "fisher_f", "name": "Ilse", "offset": Vector2(90, 50), "quest_id": "nebelhafen_boat"},
		],
	},
	"seewacht": {
		"name": "Seewacht",
		"type": TYPE_FISHING,
		"size": SIZE_CITY,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(620, 840),
		"initial_stance": "hostile",
		"knight": {"id": "roderich", "name": "Sir Roderich Sturmklinge", "level": 11},
		"layout": [
			{"decor": "decor_plaza_stone", "offset": Vector2(-64, -96), "repeat": Vector2i(2, 2)},
			{"building": "fort_keep", "offset": Vector2(0, -250)},
			{"wall_run": true, "from": Vector2(-280, -170), "to": Vector2(-280, 90)},
			{"wall_run": true, "from": Vector2(280, -170), "to": Vector2(280, 90)},
			{"wall_run": true, "from": Vector2(-280, -170), "to": Vector2(-80, -170)},
			{"wall_run": true, "from": Vector2(80, -170), "to": Vector2(280, -170)},
			{"building": "fort_gate", "offset": Vector2(0, -154)},
			{"building": "fort_tower", "offset": Vector2(-280, 106)},
			{"building": "fort_tower", "offset": Vector2(280, 106)},
			{"building": "town_hall", "offset": Vector2(-160, -60)},
			{"building": "dock_house", "offset": Vector2(-140, 90)},
			{"building": "dock_house", "offset": Vector2(60, 100)},
			{"building": "house_stone_a", "offset": Vector2(150, -60)},
			{"building": "house_wood_a", "offset": Vector2(40, -70)},
			{"building": "lighthouse", "offset": Vector2(250, 150)},
			{"building": "market_stall", "offset": Vector2(-40, 10)},
			{"decor": "decor_dock_planks", "offset": Vector2(-96, 140), "repeat": Vector2i(4, 1)},
			{"prop": "boat_sail", "offset": Vector2(-40, 210)},
			{"prop": "boat_row", "offset": Vector2(120, 190)},
			{"prop": "prop_fishrack", "offset": Vector2(-90, 50)},
			{"prop": "prop_net", "offset": Vector2(110, 60)},
			{"prop": "prop_town_board", "offset": Vector2(20, 30)},
			{"prop": "prop_lantern_post", "offset": Vector2(-110, -10)},
			{"prop": "prop_barrel", "offset": Vector2(90, 24)},
		],
		"npcs": [
			{"kind": "elder", "name": "Steward Henrik", "offset": Vector2(-60, -20), "steward": true},
			{"kind": "fisher_f", "name": "Svenja", "offset": Vector2(60, 40), "quest_id": "seewacht_pirates", "trades": true},
			{"kind": "fisher_f", "name": "Karin", "offset": Vector2(-120, 60)},
			{"kind": "farmer_m", "name": "Dietmar", "offset": Vector2(120, 10)},
		],
	},
}

# ---------------------------------------------------------------------------
# Town quests (lore-npc style mini quests handed out by villagers).
# type: "item" (deliver N of item_id) | "kill_slimes" (N slime kills after
# accept) | "kill_barbarians" (N barbarian kills after accept).
# ---------------------------------------------------------------------------
const QUESTS := {
	"halmstead_wheat": {
		"town": "halmstead", "title": "Bread for Halmstead",
		"text": "Our stores run low. Bring me 6 wheat and the ovens burn again.",
		"type": "item", "item_id": "wheat", "target": 6,
		"rep": 12, "coins": 80, "xp": 120,
	},
	"halmstead_slimes": {
		"town": "halmstead", "title": "Slimes in the Furrows",
		"text": "Slimes chew through our seedlings at night. Cull 8 of them.",
		"type": "kill_slimes", "target": 8,
		"rep": 14, "coins": 100, "xp": 160,
	},
	"muehlbach_delivery": {
		"town": "muehlbach", "title": "The Mill Tithe",
		"text": "Deliver 4 deer meat for the keep's table and Mühlbach remembers its friends.",
		"type": "item", "item_id": "deer_meat", "target": 4,
		"rep": 14, "coins": 140, "xp": 200,
	},
	"graufels_ore": {
		"town": "graufels", "title": "Trust is Earned",
		"text": "Words are wind. 5 dungeon slime gel for our lamps — then we talk.",
		"type": "item", "item_id": "dungeon_slime_gel", "target": 5,
		"rep": 18, "coins": 120, "xp": 180,
	},
	"eisenhort_deep": {
		"town": "eisenhort", "title": "Clear the Upper Gallery",
		"text": "Slimes ooze from the upper gallery. Crush 12 and the foreman sleeps again.",
		"type": "kill_slimes", "target": 12,
		"rep": 16, "coins": 180, "xp": 240,
	},
	"nebelhafen_catch": {
		"town": "nebelhafen", "title": "The Empty Nets",
		"text": "Something steals our catch. Bring 3 turkey drumsticks to restock the smokehouse.",
		"type": "item", "item_id": "turkey_drumstick", "target": 3,
		"rep": 12, "coins": 90, "xp": 140,
	},
	"nebelhafen_boat": {
		"town": "nebelhafen", "title": "Wood for the Wharf",
		"text": "The Velmare ferry needs repairs. 4 fox pelts to seal the hull seams.",
		"type": "item", "item_id": "fox_pelt", "target": 4,
		"rep": 15, "coins": 130, "xp": 180,
	},
	"seewacht_pirates": {
		"town": "seewacht", "title": "Wolves at the Breakwater",
		"text": "Raiders scout our walls. Kill 5 barbarians anywhere in the Farmlands.",
		"type": "kill_barbarians", "target": 5,
		"rep": 20, "coins": 220, "xp": 300,
	},
}

# ---------------------------------------------------------------------------
# Trade stock per town type (item ids from player.gd templates).
# price = coins; sell prices use the player's sell tables.
# ---------------------------------------------------------------------------
const TRADE_STOCK := {
	TYPE_FARMING: [
		{"id": "wheat", "price": 40},
		{"id": "small_heal_potion", "price": 35},
		{"id": "deer_meat", "price": 55},
		{"id": "cooked_deer", "price": 110},
	],
	TYPE_MINING: [
		{"id": "medium_heal_potion", "price": 110},
		{"id": "dungeon_slime_gel", "price": 70},
		{"id": "dungeon_slime_core", "price": 420},
		{"id": "mana_potion", "price": 45},
	],
	TYPE_FISHING: [
		{"id": "small_heal_potion", "price": 32},
		{"id": "turkey_drumstick", "price": 60},
		{"id": "fox_pelt", "price": 80},
		{"id": "big_heal_potion", "price": 260},
	],
}

const MERCHANT_STOCK := [
	{"id": "small_heal_potion", "price": 30},
	{"id": "medium_heal_potion", "price": 95},
	{"id": "mana_potion", "price": 40},
	{"id": "wheat", "price": 32},
	{"id": "cooked_deer", "price": 95},
	{"id": "bronze_charm", "price": 500},
	{"id": "swift_feather", "price": 900},
]

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

static func get_town(town_id: String) -> Dictionary:
	return TOWNS.get(town_id, {})

static func town_ids() -> Array:
	return TOWNS.keys()

static func towns_for_region(region_scene_path: String) -> Array:
	var out: Array = []
	for id in TOWNS.keys():
		if String(TOWNS[id].get("region_scene", "")) == region_scene_path:
			out.append(id)
	return out

static func is_city(town_id: String) -> bool:
	return String(get_town(town_id).get("size", SIZE_VILLAGE)) == SIZE_CITY

static func has_knight(town_id: String) -> bool:
	return not (get_town(town_id).get("knight", {}) as Dictionary).is_empty()

static func building_texture_path(building_id: String, burnt: bool = false) -> String:
	if burnt and not NO_BURNT_VARIANT.has(building_id):
		return ART_DIR + building_id + "_burnt.png"
	return ART_DIR + building_id + ".png"

static func prop_texture_path(prop_id: String) -> String:
	return ART_DIR + prop_id + ".png"

static func decor_texture_path(decor_id: String) -> String:
	return ART_DIR + decor_id + ".png"

static func char_sheet_path(kind: String) -> String:
	return ART_DIR + String(CHAR_SHEETS.get(kind, "char_farmer_m.png"))

static func get_quest(quest_id: String) -> Dictionary:
	return QUESTS.get(quest_id, {})

static func quests_for_town(town_id: String) -> Array:
	var out: Array = []
	for id in QUESTS.keys():
		if String(QUESTS[id].get("town", "")) == town_id:
			out.append(id)
	return out

static func trade_stock_for_type(town_type: String) -> Array:
	return TRADE_STOCK.get(town_type, [])

## Count of buildings in a town's layout (indexing basis for damage tracking).
static func building_entries(town_id: String) -> Array:
	var out: Array = []
	for entry in (get_town(town_id).get("layout", []) as Array):
		if (entry as Dictionary).has("building"):
			out.append(entry)
	return out
