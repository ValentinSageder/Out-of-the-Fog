class_name TownRegistry
extends RefCounted

## Static data for the town expansion: town definitions, building catalog,
## and town quest definitions. Pure data + lookup helpers — no state here
## (state lives in the `towns` autoload / global.town_states).

const ART_DIR := "res://art/Towns/generated/"

const TYPE_FARMING := "farming"
const TYPE_MINING := "mining"
const TYPE_FISHING := "fishing"
const TYPE_CAPITAL := "capital"

const SIZE_VILLAGE := "village"
const SIZE_CITY := "city"
const SIZE_CAPITAL := "capital"

const HP_VILLAGE_GRADE := 100
const HP_FORT_GRADE := 220

# ---------------------------------------------------------------------------
# Building catalog. size = sprite canvas px (w, h). Sprites anchor at
# bottom-center. footprint = StaticBody2D rect relative to the sprite base
# (bottom-center origin) covering the lower wall band. hp: village grade 100,
# fort grade 220 (raid durability reference).
# ---------------------------------------------------------------------------
const BUILDING_DEFS := {
	"house_wood_a": {
		"texture": ART_DIR + "house_wood_a.png", "burnt": ART_DIR + "house_wood_a_burnt.png",
		"size": Vector2(64, 80), "footprint": Rect2(-24, -14, 48, 22), "hp": HP_VILLAGE_GRADE},
	"house_wood_b": {
		"texture": ART_DIR + "house_wood_b.png", "burnt": ART_DIR + "house_wood_b_burnt.png",
		"size": Vector2(64, 80), "footprint": Rect2(-24, -14, 48, 22), "hp": HP_VILLAGE_GRADE},
	"house_stone_a": {
		"texture": ART_DIR + "house_stone_a.png", "burnt": ART_DIR + "house_stone_a_burnt.png",
		"size": Vector2(64, 88), "footprint": Rect2(-24, -16, 48, 24), "hp": HP_VILLAGE_GRADE},
	"house_wood_c": {
		"texture": ART_DIR + "house_wood_c.png", "burnt": ART_DIR + "house_wood_c_burnt.png",
		"size": Vector2(64, 80), "footprint": Rect2(-24, -14, 48, 22), "hp": HP_VILLAGE_GRADE},
	"cottage_thatch": {
		"texture": ART_DIR + "cottage_thatch.png", "burnt": ART_DIR + "cottage_thatch_burnt.png",
		"size": Vector2(64, 72), "footprint": Rect2(-24, -13, 48, 20), "hp": HP_VILLAGE_GRADE},
	"farmhouse": {
		"texture": ART_DIR + "farmhouse.png", "burnt": ART_DIR + "farmhouse_burnt.png",
		"size": Vector2(96, 88), "footprint": Rect2(-40, -17, 80, 25), "hp": HP_VILLAGE_GRADE},
	"chapel_small": {
		"texture": ART_DIR + "chapel_small.png", "burnt": ART_DIR + "chapel_small_burnt.png",
		"size": Vector2(80, 104), "footprint": Rect2(-30, -17, 60, 25), "hp": HP_VILLAGE_GRADE},
	"storehouse": {
		"texture": ART_DIR + "storehouse.png", "burnt": ART_DIR + "storehouse_burnt.png",
		"size": Vector2(80, 72), "footprint": Rect2(-32, -14, 64, 22), "hp": HP_VILLAGE_GRADE},
	"fishmonger": {
		"texture": ART_DIR + "fishmonger.png", "burnt": ART_DIR + "fishmonger_burnt.png",
		"size": Vector2(64, 72), "footprint": Rect2(-26, -13, 52, 20), "hp": HP_VILLAGE_GRADE},
	"town_hall": {
		"texture": ART_DIR + "town_hall.png", "burnt": ART_DIR + "town_hall_burnt.png",
		"size": Vector2(96, 104), "footprint": Rect2(-40, -20, 80, 28), "hp": HP_VILLAGE_GRADE},
	"market_stall": {
		"texture": ART_DIR + "market_stall.png", "burnt": ART_DIR + "market_stall_burnt.png",
		"size": Vector2(48, 48), "footprint": Rect2(-18, -10, 36, 16), "hp": HP_VILLAGE_GRADE},
	"well": {
		"texture": ART_DIR + "well.png", "burnt": ART_DIR + "well_burnt.png",
		"size": Vector2(32, 40), "footprint": Rect2(-12, -10, 24, 15), "hp": HP_VILLAGE_GRADE},
	"barn": {
		"texture": ART_DIR + "barn.png", "burnt": ART_DIR + "barn_burnt.png",
		"size": Vector2(96, 88), "footprint": Rect2(-40, -18, 80, 26), "hp": HP_VILLAGE_GRADE},
	"windmill": {
		"texture": ART_DIR + "windmill.png", "burnt": ART_DIR + "windmill_burnt.png",
		"size": Vector2(80, 128), "footprint": Rect2(-28, -16, 56, 24), "hp": HP_VILLAGE_GRADE},
	"mine_entrance": {
		"texture": ART_DIR + "mine_entrance.png", "burnt": ART_DIR + "mine_entrance_burnt.png",
		"size": Vector2(80, 72), "footprint": Rect2(-34, -18, 68, 26), "hp": HP_VILLAGE_GRADE},
	"smithy": {
		"texture": ART_DIR + "smithy.png", "burnt": ART_DIR + "smithy_burnt.png",
		"size": Vector2(80, 80), "footprint": Rect2(-32, -16, 64, 24), "hp": HP_VILLAGE_GRADE},
	"dock_house": {
		"texture": ART_DIR + "dock_house.png", "burnt": ART_DIR + "dock_house_burnt.png",
		"size": Vector2(72, 72), "footprint": Rect2(-28, -14, 56, 22), "hp": HP_VILLAGE_GRADE},
	"lighthouse": {
		"texture": ART_DIR + "lighthouse.png", "burnt": ART_DIR + "lighthouse_burnt.png",
		"size": Vector2(48, 112), "footprint": Rect2(-18, -12, 36, 18), "hp": HP_VILLAGE_GRADE},
	"fort_keep": {
		"texture": ART_DIR + "fort_keep.png", "burnt": ART_DIR + "fort_keep_burnt.png",
		"size": Vector2(128, 136), "footprint": Rect2(-56, -24, 112, 34), "hp": HP_FORT_GRADE},
	"fort_gate": {
		"texture": ART_DIR + "fort_gate.png", "burnt": ART_DIR + "fort_gate_burnt.png",
		"size": Vector2(96, 80), "footprint": Rect2(-44, -16, 88, 24), "hp": HP_FORT_GRADE},
	"fort_wall_h": {
		"texture": ART_DIR + "fort_wall_h.png", "burnt": ART_DIR + "fort_wall_h_burnt.png",
		"size": Vector2(32, 48), "footprint": Rect2(-16, -12, 32, 18), "hp": HP_FORT_GRADE},
	"fort_wall_v": {
		"texture": ART_DIR + "fort_wall_v.png", "burnt": ART_DIR + "fort_wall_v_burnt.png",
		"size": Vector2(32, 64), "footprint": Rect2(-16, -20, 32, 26), "hp": HP_FORT_GRADE},
	"fort_tower": {
		"texture": ART_DIR + "fort_tower.png", "burnt": ART_DIR + "fort_tower_burnt.png",
		"size": Vector2(48, 88), "footprint": Rect2(-20, -16, 40, 24), "hp": HP_FORT_GRADE},
}

# Sprites that never burn (windmill blades are a separate rotating sprite).
const NO_BURNT_VARIANT := {"windmill_blades": true}

# Props: ysort sprites; solid ones (well-like street furniture) carry a small
# base footprint so actors bump into them.
const PROP_DEFS := {
	"prop_hay": {"texture": ART_DIR + "prop_hay.png", "size": Vector2(24, 24)},
	"prop_scarecrow": {"texture": ART_DIR + "prop_scarecrow.png", "size": Vector2(24, 40)},
	"prop_cart": {"texture": ART_DIR + "prop_cart.png", "size": Vector2(40, 32)},
	"prop_orecart": {"texture": ART_DIR + "prop_orecart.png", "size": Vector2(32, 28)},
	"prop_lantern_post": {"texture": ART_DIR + "prop_lantern_post.png", "size": Vector2(16, 40),
		"footprint": Rect2(-4, -5, 8, 8)},
	"prop_crates": {"texture": ART_DIR + "prop_crates.png", "size": Vector2(24, 24)},
	"prop_barrel": {"texture": ART_DIR + "prop_barrel.png", "size": Vector2(16, 24)},
	"prop_fishrack": {"texture": ART_DIR + "prop_fishrack.png", "size": Vector2(32, 32)},
	"prop_net": {"texture": ART_DIR + "prop_net.png", "size": Vector2(32, 24)},
	"prop_sign": {"texture": ART_DIR + "prop_sign.png", "size": Vector2(16, 32)},
	"prop_town_board": {"texture": ART_DIR + "prop_town_board.png", "size": Vector2(32, 40),
		"footprint": Rect2(-14, -6, 28, 10)},
	"prop_banner_falkenrath": {"texture": ART_DIR + "prop_banner_falkenrath.png", "size": Vector2(16, 40)},
	"prop_banner_drachenstein": {"texture": ART_DIR + "prop_banner_drachenstein.png", "size": Vector2(16, 40)},
	"prop_rubble": {"texture": ART_DIR + "prop_rubble.png", "size": Vector2(32, 24)},
	"prop_mooring_pole": {"texture": ART_DIR + "prop_mooring_pole.png", "size": Vector2(8, 32)},
	"prop_gondola": {"texture": ART_DIR + "prop_gondola.png", "size": Vector2(48, 24)},
	"boat_row": {"texture": ART_DIR + "boat_row.png", "size": Vector2(40, 24)},
	"boat_sail": {"texture": ART_DIR + "boat_sail.png", "size": Vector2(64, 88)},
	"prop_forge_anvil": {"texture": ART_DIR + "prop_forge_anvil.png", "size": Vector2(24, 24)},
	"prop_brazier": {"texture": ART_DIR + "prop_brazier.png", "size": Vector2(16, 28),
		"footprint": Rect2(-7, -6, 14, 10)},
	"prop_dwarf_statue": {"texture": ART_DIR + "prop_dwarf_statue.png", "size": Vector2(32, 56),
		"footprint": Rect2(-12, -8, 24, 12)},
	"prop_fountain": {"texture": ART_DIR + "prop_fountain.png", "size": Vector2(48, 48),
		"footprint": Rect2(-20, -10, 40, 16)},
	"prop_throne": {"texture": ART_DIR + "prop_throne.png", "size": Vector2(32, 48),
		"footprint": Rect2(-14, -6, 28, 10)},
}

# Flat ground decor, drawn under actors.
const DECOR_DEFS := {
	"decor_field": {"texture": ART_DIR + "decor_field.png", "size": Vector2(64, 48)},
	"decor_field_young": {"texture": ART_DIR + "decor_field_young.png", "size": Vector2(64, 48)},
	"decor_plaza_stone": {"texture": ART_DIR + "decor_plaza_stone.png", "size": Vector2(64, 64)},
	"decor_dock_planks": {"texture": ART_DIR + "decor_dock_planks.png", "size": Vector2(64, 32)},
	"decor_road_dirt": {"texture": ART_DIR + "decor_road_dirt.png", "size": Vector2(32, 32)},
	"decor_canal_edge": {"texture": ART_DIR + "decor_canal_edge.png", "size": Vector2(64, 32)},
	"decor_scorched": {"texture": ART_DIR + "decor_scorched.png", "size": Vector2(48, 48)},
	"decor_carpet_red": {"texture": ART_DIR + "decor_carpet_red.png", "size": Vector2(32, 32)},
}

const CHAR_SHEETS := {
	"farmer_m": "char_farmer_m.png", "farmer_f": "char_farmer_f.png",
	"miner_m": "char_miner_m.png", "fisher_f": "char_fisher_f.png",
	"elder": "char_villager_elder.png", "knight": "char_knight.png",
	"barbarian": "char_barbarian.png", "barbarian_chief": "char_barbarian_chief.png",
	"merchant": "char_merchant.png", "venetian_noble": "char_venetian_noble.png",
	"dwarf": "char_dwarf.png", "royal_guard": "char_royal_guard.png",
	"emperor": "char_emperor.png", "noble_drachenstein": "char_noble_drachenstein.png",
	"baker": "char_baker.png", "apothecary": "char_apothecary.png",
	"butcher": "char_butcher.png", "tailor": "char_tailor.png",
	"innkeeper": "char_innkeeper.png", "herbalist": "char_herbalist.png",
	"sailor": "char_sailor.png", "fishwife": "char_fishwife.png",
	"priest": "char_priest.png", "child": "char_child.png",
	"scholar": "char_scholar.png", "bard": "char_bard.png",
	"stablehand": "char_stablehand.png", "beggar": "char_beggar.png",
}

# ---------------------------------------------------------------------------
# Towns. anchor = town center in region-local px. Layout entries:
#   {"building": id, "offset": Vector2}          -> town_building instance
#   {"prop": id, "offset": Vector2}              -> ysort prop sprite
#   {"decor": id, "offset": Vector2}             -> flat under-actor sprite
#   {"decor": id, "offset": Vector2, "repeat": Vector2i(nx, ny)} -> tiled decor
#   {"wall_run": true, "from": Vector2, "to": Vector2} -> fort wall segments
#     (expanded deterministically into fort_wall_h/v building entries by
#      buildings_for(); indices are stable for damage bookkeeping)
# NPC entries: {"kind": sheet key, "name": display, "offset": Vector2,
#   "quest_id": optional, "trades": optional bool, "steward": optional bool}
# The three capitals build their own scenery inside their region scenes, so
# their layout/npcs stay empty here — the entries exist so the `towns`
# autoload tracks state (stance, quests, popularity) for them too.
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
			{"building": "cottage_thatch", "offset": Vector2(-250, 40)},
			{"building": "farmhouse", "offset": Vector2(260, -110)},
			{"building": "chapel_small", "offset": Vector2(-260, -160)},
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
			{"kind": "baker", "name": "Marta", "offset": Vector2(-36, 68), "trades": true},
			{"kind": "child", "name": "Friedel", "offset": Vector2(136, 118)},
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
			{"building": "windmill", "offset": Vector2(-390, -240)},
			{"building": "farmhouse", "offset": Vector2(-390, 90)},
			{"building": "cottage_thatch", "offset": Vector2(-270, 100)},
			{"building": "house_wood_c", "offset": Vector2(20, -105)},
			{"building": "storehouse", "offset": Vector2(218, 120)},
			{"building": "chapel_small", "offset": Vector2(365, -90)},
			{"prop": "prop_town_board", "offset": Vector2(-40, -6)},
			{"prop": "prop_lantern_post", "offset": Vector2(-90, 20)},
			{"prop": "prop_lantern_post", "offset": Vector2(90, -60)},
			{"prop": "prop_crates", "offset": Vector2(140, -60)},
			{"prop": "prop_hay", "offset": Vector2(230, 20)},
			{"prop": "prop_scarecrow", "offset": Vector2(-360, 120)},
			{"decor": "decor_field", "offset": Vector2(-420, 40), "repeat": Vector2i(2, 3)},
		],
		"npcs": [
			{"kind": "elder", "name": "Steward Otto", "offset": Vector2(-30, -80), "steward": true},
			{"kind": "farmer_f", "name": "Liesel", "offset": Vector2(80, 40), "quest_id": "muehlbach_delivery", "trades": true},
			{"kind": "farmer_m", "name": "Jörg", "offset": Vector2(-120, 30), "trades": true},
			{"kind": "farmer_f", "name": "Anna", "offset": Vector2(40, 110)},
			{"kind": "baker", "name": "Margarete", "offset": Vector2(128, 6), "trades": true},
			{"kind": "tailor", "name": "Sabine", "offset": Vector2(-190, 102), "trades": true},
			{"kind": "priest", "name": "Father Konrad", "offset": Vector2(350, -45)},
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
			{"building": "storehouse", "offset": Vector2(-220, 120)},
			{"building": "house_wood_c", "offset": Vector2(210, 110)},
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
			{"kind": "apothecary", "name": "Hedda", "offset": Vector2(-110, 110), "trades": true},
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
			{"building": "storehouse", "offset": Vector2(-20, 80)},
			{"building": "chapel_small", "offset": Vector2(390, -180)},
			{"building": "house_wood_c", "offset": Vector2(-250, 75)},
			{"prop": "prop_forge_anvil", "offset": Vector2(120, -100)},
			{"prop": "prop_orecart", "offset": Vector2(-180, -140)},
			{"prop": "prop_crates", "offset": Vector2(-150, -100)},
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
			{"kind": "butcher", "name": "Ulrich", "offset": Vector2(-42, 94), "trades": true},
			{"kind": "apothecary", "name": "Ylva", "offset": Vector2(185, 20), "trades": true},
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
			{"building": "fishmonger", "offset": Vector2(50, -50)},
			{"building": "cottage_thatch", "offset": Vector2(-245, -40)},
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
			{"kind": "fishwife", "name": "Brigitta", "offset": Vector2(18, 60), "trades": true},
			{"kind": "sailor", "name": "Milo", "offset": Vector2(-56, 126)},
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
			{"building": "fishmonger", "offset": Vector2(-200, 30)},
			{"building": "storehouse", "offset": Vector2(190, 42)},
			{"building": "house_wood_c", "offset": Vector2(-90, -70)},
			{"building": "chapel_small", "offset": Vector2(370, -90)},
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
			{"kind": "sailor", "name": "Ari", "offset": Vector2(20, 155), "trades": true},
			{"kind": "innkeeper", "name": "Runa", "offset": Vector2(-178, 10), "trades": true},
		],
	},
	# --- Capitals: scenery is built by their own region scripts; entries exist
	# so town_manager tracks stance/quests/popularity for them. ---------------
	"velmare": {
		"name": "Velmare",
		"type": TYPE_CAPITAL,
		"size": SIZE_CAPITAL,
		"region_scene": "res://scenes/World/velmare.tscn",
		"anchor": Vector2(0, 0),
		"initial_stance": "neutral",
		"knight": {},
		"layout": [],
		"npcs": [],
	},
	"khaz_mordain": {
		"name": "Khaz Mordain",
		"type": TYPE_CAPITAL,
		"size": SIZE_CAPITAL,
		"region_scene": "res://scenes/World/khaz_mordain.tscn",
		"anchor": Vector2(0, 0),
		"initial_stance": "neutral",
		"knight": {},
		"layout": [],
		"npcs": [],
	},
	"hohenfels": {
		"name": "Hohenfels",
		"type": TYPE_CAPITAL,
		"size": SIZE_CAPITAL,
		"region_scene": "res://scenes/World/hohenfels.tscn",
		"anchor": Vector2(0, 0),
		"initial_stance": "neutral",
		"knight": {},
		"layout": [],
		"npcs": [],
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

# Wall runs expand into segments every WALL_STEP px (inclusive endpoints).
const WALL_STEP := 32.0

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
	var def: Dictionary = BUILDING_DEFS.get(building_id, {})
	if burnt and not NO_BURNT_VARIANT.has(building_id):
		return String(def.get("burnt", ART_DIR + building_id + "_burnt.png"))
	return String(def.get("texture", ART_DIR + building_id + ".png"))

static func prop_texture_path(prop_id: String) -> String:
	var def: Dictionary = PROP_DEFS.get(prop_id, {})
	return String(def.get("texture", ART_DIR + prop_id + ".png"))

static func decor_texture_path(decor_id: String) -> String:
	var def: Dictionary = DECOR_DEFS.get(decor_id, {})
	return String(def.get("texture", ART_DIR + decor_id + ".png"))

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

## Fully expanded, deterministic list of building entries for a town —
## [{"building": id, "offset": Vector2}, ...] with wall_run entries unrolled
## into individual fort_wall_h/v segments. Array position == building index
## used by the builder AND by town_manager damage bookkeeping.
static func buildings_for(town_id: String) -> Array:
	var out: Array = []
	for entry_variant in (get_town(town_id).get("layout", []) as Array):
		var entry := entry_variant as Dictionary
		if entry.has("building"):
			out.append(entry)
		elif entry.has("wall_run"):
			out.append_array(_expand_wall_run(entry))
	return out

## Back-compat alias (same index basis as buildings_for).
static func building_entries(town_id: String) -> Array:
	return buildings_for(town_id)

static func _expand_wall_run(entry: Dictionary) -> Array:
	var from: Vector2 = entry.get("from", Vector2.ZERO)
	var to: Vector2 = entry.get("to", Vector2.ZERO)
	var horizontal: bool = absf(to.x - from.x) >= absf(to.y - from.y)
	var segment_id := "fort_wall_h" if horizontal else "fort_wall_v"
	var length := (to - from).length()
	var steps := maxi(1, int(round(length / WALL_STEP)))
	var direction := (to - from).normalized() if length > 0.0 else Vector2.RIGHT
	var out: Array = []
	for step in range(steps + 1):
		out.append({"building": segment_id, "offset": from + direction * WALL_STEP * step})
	return out
