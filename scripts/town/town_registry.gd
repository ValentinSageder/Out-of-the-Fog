class_name TownRegistry
extends RefCounted

## Static data for the town expansion: town definitions, building catalog,
## and town quest definitions. Pure data + lookup helpers — no state here
## (state lives in the `towns` autoload / global.town_states).

const ART_DIR := "res://art/Towns/generated/"
const VALLEY_DIR := "res://art/Towns/valley/"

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
		"texture": VALLEY_DIR + "house_wood_a.png", "burnt": VALLEY_DIR + "house_wood_a_burnt.png",
		"size": Vector2(81, 140), "footprint": Rect2(-35, -25, 71, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"house_wood_b": {
		"texture": VALLEY_DIR + "house_wood_b.png", "burnt": VALLEY_DIR + "house_wood_b_burnt.png",
		"size": Vector2(81, 140), "footprint": Rect2(-35, -25, 71, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"house_stone_a": {
		"texture": VALLEY_DIR + "house_stone_a.png", "burnt": VALLEY_DIR + "house_stone_a_burnt.png",
		"size": Vector2(97, 145), "footprint": Rect2(-43, -25, 87, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"house_wood_c": {
		"texture": VALLEY_DIR + "house_wood_c.png", "burnt": VALLEY_DIR + "house_wood_c_burnt.png",
		"size": Vector2(81, 150), "footprint": Rect2(-35, -25, 71, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"cottage_thatch": {
		"texture": VALLEY_DIR + "cottage_thatch.png", "burnt": VALLEY_DIR + "cottage_thatch_burnt.png",
		"size": Vector2(81, 130), "footprint": Rect2(-35, -25, 71, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"farmhouse": {
		"texture": VALLEY_DIR + "farmhouse.png", "burnt": VALLEY_DIR + "farmhouse_burnt.png",
		"size": Vector2(111, 155), "footprint": Rect2(-50, -25, 101, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"chapel_small": {
		"texture": VALLEY_DIR + "chapel_small.png", "burnt": VALLEY_DIR + "chapel_small_burnt.png",
		"size": Vector2(129, 184), "footprint": Rect2(-59, -25, 95, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"storehouse": {
		"texture": VALLEY_DIR + "storehouse.png", "burnt": VALLEY_DIR + "storehouse_burnt.png",
		"size": Vector2(97, 135), "footprint": Rect2(-43, -25, 87, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"fishmonger": {
		"texture": VALLEY_DIR + "fishmonger.png", "burnt": VALLEY_DIR + "fishmonger_burnt.png",
		"size": Vector2(81, 140), "footprint": Rect2(-35, -25, 71, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"town_hall": {
		"texture": VALLEY_DIR + "town_hall.png", "burnt": VALLEY_DIR + "town_hall_burnt.png",
		"size": Vector2(151, 213), "footprint": Rect2(-70, -25, 141, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"market_stall": {
		"texture": VALLEY_DIR + "market_stall.png", "burnt": VALLEY_DIR + "market_stall_burnt.png",
		"size": Vector2(65, 54), "footprint": Rect2(-28, -18, 57, 14), "hp": HP_VILLAGE_GRADE},
	"well": {
		"texture": VALLEY_DIR + "well.png", "burnt": VALLEY_DIR + "well_burnt.png",
		"size": Vector2(43, 72), "footprint": Rect2(-17, -15, 35, 12), "hp": HP_VILLAGE_GRADE},
	"barn": {
		"texture": VALLEY_DIR + "barn.png", "burnt": VALLEY_DIR + "barn_burnt.png",
		"size": Vector2(127, 167), "footprint": Rect2(-58, -25, 117, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"windmill": {
		"texture": VALLEY_DIR + "windmill.png", "burnt": VALLEY_DIR + "windmill_burnt.png",
		"size": Vector2(53, 159), "footprint": Rect2(-26, -25, 53, 20), "hp": HP_VILLAGE_GRADE, "hub": Vector2(0, -129.5), "blades": VALLEY_DIR + "windmill_blades.png", "blades_burnt": VALLEY_DIR + "windmill_blades_burnt.png"},
	"mine_entrance": {
		"texture": VALLEY_DIR + "mine_entrance.png", "burnt": VALLEY_DIR + "mine_entrance_burnt.png",
		"size": Vector2(99, 76), "footprint": Rect2(-40, -31, 81, 26), "hp": HP_VILLAGE_GRADE},
	"smithy": {
		"texture": VALLEY_DIR + "smithy.png", "burnt": VALLEY_DIR + "smithy_burnt.png",
		"size": Vector2(97, 145), "footprint": Rect2(-43, -25, 87, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"dock_house": {
		"texture": VALLEY_DIR + "dock_house.png", "burnt": VALLEY_DIR + "dock_house_burnt.png",
		"size": Vector2(81, 142), "footprint": Rect2(-35, -37, 71, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"lighthouse": {
		"texture": VALLEY_DIR + "lighthouse.png", "burnt": VALLEY_DIR + "lighthouse_burnt.png",
		"size": Vector2(49, 185), "footprint": Rect2(-20, -23, 41, 18), "hp": HP_VILLAGE_GRADE},
	"fort_keep": {
		"texture": VALLEY_DIR + "fort_keep.png", "burnt": VALLEY_DIR + "fort_keep_burnt.png",
		"size": Vector2(152, 204), "footprint": Rect2(-60, -33, 120, 28), "hp": HP_FORT_GRADE},
	"fort_gate": {
		"texture": VALLEY_DIR + "fort_gate.png", "burnt": VALLEY_DIR + "fort_gate_burnt.png",
		"size": Vector2(140, 124), "footprint": Rect2(-65, -21, 130, 18), "hp": HP_FORT_GRADE, "footprints": [Rect2(-65, -21, 52, 18), Rect2(13, -21, 52, 18)]},
	"fort_wall_h": {
		"texture": VALLEY_DIR + "fort_wall_h.png", "burnt": VALLEY_DIR + "fort_wall_h_burnt.png",
		"size": Vector2(32, 64), "footprint": Rect2(-16, -15, 32, 14), "hp": HP_FORT_GRADE},
	"fort_wall_v": {
		"texture": VALLEY_DIR + "fort_wall_v.png", "burnt": VALLEY_DIR + "fort_wall_v_burnt.png",
		"size": Vector2(32, 32), "footprint": Rect2(-16, -32, 32, 32), "hp": HP_FORT_GRADE},
	"fort_tower": {
		"texture": VALLEY_DIR + "fort_tower.png", "burnt": VALLEY_DIR + "fort_tower_burnt.png",
		"size": Vector2(47, 138), "footprint": Rect2(-18, -21, 37, 18), "hp": HP_FORT_GRADE},
	# --- City tier: civic, trade and quarters --------------------------------
	"guild_hall": {
		"texture": VALLEY_DIR + "guild_hall.png", "burnt": VALLEY_DIR + "guild_hall_burnt.png",
		"size": Vector2(139, 205), "footprint": Rect2(-64, -25, 129, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"temple": {
		"texture": VALLEY_DIR + "temple.png", "burnt": VALLEY_DIR + "temple_burnt.png",
		"size": Vector2(127, 188), "footprint": Rect2(-58, -26, 117, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"courthouse": {
		"texture": VALLEY_DIR + "courthouse.png", "burnt": VALLEY_DIR + "courthouse_burnt.png",
		"size": Vector2(139, 205), "footprint": Rect2(-64, -25, 129, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"bathhouse": {
		"texture": VALLEY_DIR + "bathhouse.png", "burnt": VALLEY_DIR + "bathhouse_burnt.png",
		"size": Vector2(111, 155), "footprint": Rect2(-50, -25, 101, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"manor_a": {
		"texture": VALLEY_DIR + "manor_a.png", "burnt": VALLEY_DIR + "manor_a_burnt.png",
		"size": Vector2(111, 185), "footprint": Rect2(-50, -25, 101, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"manor_b": {
		"texture": VALLEY_DIR + "manor_b.png", "burnt": VALLEY_DIR + "manor_b_burnt.png",
		"size": Vector2(111, 185), "footprint": Rect2(-50, -25, 101, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"inn": {
		"texture": VALLEY_DIR + "inn.png", "burnt": VALLEY_DIR + "inn_burnt.png",
		"size": Vector2(111, 215), "footprint": Rect2(-50, -25, 101, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"tavern": {
		"texture": VALLEY_DIR + "tavern.png", "burnt": VALLEY_DIR + "tavern_burnt.png",
		"size": Vector2(111, 185), "footprint": Rect2(-50, -25, 101, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"bakery": {
		"texture": VALLEY_DIR + "bakery.png", "burnt": VALLEY_DIR + "bakery_burnt.png",
		"size": Vector2(97, 145), "footprint": Rect2(-43, -25, 87, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"butcher": {
		"texture": VALLEY_DIR + "butcher.png", "burnt": VALLEY_DIR + "butcher_burnt.png",
		"size": Vector2(81, 140), "footprint": Rect2(-35, -25, 71, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"apothecary": {
		"texture": VALLEY_DIR + "apothecary.png", "burnt": VALLEY_DIR + "apothecary_burnt.png",
		"size": Vector2(81, 150), "footprint": Rect2(-35, -25, 71, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"tailor": {
		"texture": VALLEY_DIR + "tailor.png", "burnt": VALLEY_DIR + "tailor_burnt.png",
		"size": Vector2(81, 140), "footprint": Rect2(-35, -25, 71, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"brewery": {
		"texture": VALLEY_DIR + "brewery.png", "burnt": VALLEY_DIR + "brewery_burnt.png",
		"size": Vector2(111, 155), "footprint": Rect2(-50, -25, 101, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"stable": {
		"texture": VALLEY_DIR + "stable.png", "burnt": VALLEY_DIR + "stable_burnt.png",
		"size": Vector2(127, 167), "footprint": Rect2(-58, -25, 117, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"warehouse": {
		"texture": VALLEY_DIR + "warehouse.png", "burnt": VALLEY_DIR + "warehouse_burnt.png",
		"size": Vector2(127, 167), "footprint": Rect2(-58, -25, 117, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"granary": {
		"texture": VALLEY_DIR + "granary.png", "burnt": VALLEY_DIR + "granary_burnt.png",
		"size": Vector2(97, 175), "footprint": Rect2(-43, -25, 87, 20), "hp": HP_VILLAGE_GRADE, "states": true},
	"barracks": {
		"texture": VALLEY_DIR + "barracks.png", "burnt": VALLEY_DIR + "barracks_burnt.png",
		"size": Vector2(139, 175), "footprint": Rect2(-64, -25, 129, 20), "hp": HP_FORT_GRADE, "states": true},
	"watchtower": {
		"texture": VALLEY_DIR + "watchtower.png", "burnt": VALLEY_DIR + "watchtower_burnt.png",
		"size": Vector2(45, 146), "footprint": Rect2(-12, -16, 25, 13), "hp": HP_FORT_GRADE},
}

# Sprites that never burn (windmill blades are a separate rotating sprite).
const NO_BURNT_VARIANT := {"windmill_blades": true}

# Props: ysort sprites; solid ones (well-like street furniture) carry a small
# base footprint so actors bump into them.
const PROP_DEFS := {
	"prop_hay": {"texture": VALLEY_DIR + "prop_hay.png", "size": Vector2(31, 18)},
	"prop_scarecrow": {"texture": VALLEY_DIR + "prop_scarecrow.png", "size": Vector2(31, 45)},
	"prop_cart": {"texture": VALLEY_DIR + "prop_cart.png", "size": Vector2(49, 29)},
	"prop_orecart": {"texture": VALLEY_DIR + "prop_orecart.png", "size": Vector2(39, 28)},
	"prop_lantern_post": {"texture": VALLEY_DIR + "prop_lantern_post.png", "size": Vector2(17, 42),
		"footprint": Rect2(-4, -6, 9, 4)},
	"prop_crates": {"texture": VALLEY_DIR + "prop_crates.png", "size": Vector2(29, 24)},
	"prop_barrel": {"texture": VALLEY_DIR + "prop_barrel.png", "size": Vector2(21, 20)},
	"prop_fishrack": {"texture": VALLEY_DIR + "prop_fishrack.png", "size": Vector2(41, 34)},
	"prop_net": {"texture": VALLEY_DIR + "prop_net.png", "size": Vector2(41, 29)},
	"prop_sign": {"texture": VALLEY_DIR + "prop_sign.png", "size": Vector2(15, 30)},
	"prop_town_board": {"texture": VALLEY_DIR + "prop_town_board.png", "size": Vector2(37, 43),
		"footprint": Rect2(-14, -7, 29, 5)},
	"prop_banner_falkenrath": {"texture": VALLEY_DIR + "prop_banner_falkenrath.png", "size": Vector2(19, 53)},
	"prop_banner_drachenstein": {"texture": VALLEY_DIR + "prop_banner_drachenstein.png", "size": Vector2(19, 53)},
	"prop_rubble": {"texture": VALLEY_DIR + "prop_rubble.png", "size": Vector2(47, 21)},
	"prop_mooring_pole": {"texture": VALLEY_DIR + "prop_mooring_pole.png", "size": Vector2(11, 33)},
	"prop_gondola": {"texture": VALLEY_DIR + "prop_gondola.png", "size": Vector2(49, 20)},
	"boat_row": {"texture": VALLEY_DIR + "boat_row.png", "size": Vector2(45, 17)},
	"boat_sail": {"texture": VALLEY_DIR + "boat_sail.png", "size": Vector2(64, 88)},
	"prop_forge_anvil": {"texture": VALLEY_DIR + "prop_forge_anvil.png", "size": Vector2(23, 23)},
	"prop_brazier": {"texture": VALLEY_DIR + "prop_brazier.png", "size": Vector2(21, 28),
		"footprint": Rect2(-5, -6, 11, 4)},
	"prop_dwarf_statue": {"texture": VALLEY_DIR + "prop_dwarf_statue.png", "size": Vector2(35, 59),
		"footprint": Rect2(-12, -9, 25, 7)},
	"prop_fountain": {"texture": VALLEY_DIR + "prop_fountain.png", "size": Vector2(45, 37),
		"footprint": Rect2(-22, -14, 45, 12)},
	"prop_throne": {"texture": VALLEY_DIR + "prop_throne.png", "size": Vector2(39, 59),
		"footprint": Rect2(-14, -8, 29, 6)},
}

# Flat ground decor, drawn under actors.
const DECOR_DEFS := {
	"decor_field": {"texture": VALLEY_DIR + "decor_field.png", "size": Vector2(64, 48)},
	"decor_field_young": {"texture": VALLEY_DIR + "decor_field_young.png", "size": Vector2(64, 48)},
	"decor_plaza_stone": {"texture": VALLEY_DIR + "decor_plaza_stone.png", "size": Vector2(64, 64)},
	"decor_dock_planks": {"texture": VALLEY_DIR + "decor_dock_planks.png", "size": Vector2(64, 32)},
	"decor_road_dirt": {"texture": VALLEY_DIR + "decor_road_dirt.png", "size": Vector2(32, 32)},
	"decor_canal_edge": {"texture": VALLEY_DIR + "decor_canal_edge.png", "size": Vector2(64, 32)},
	"decor_scorched": {"texture": VALLEY_DIR + "decor_scorched.png", "size": Vector2(48, 48)},
	"decor_carpet_red": {"texture": VALLEY_DIR + "decor_carpet_red.png", "size": Vector2(32, 32)},
}

# Every sheet in tools/townart/manifest_npcs.json is reachable: the key is the
# file name minus the `char_` prefix, plus the short alias "elder" that the town
# layouts have always used for char_villager_elder.
const CHAR_SHEETS := {
	# folk
	"farmer_m": "char_farmer_m.png", "farmer_f": "char_farmer_f.png",
	"miner_m": "char_miner_m.png", "fisher_f": "char_fisher_f.png",
	"villager_elder": "char_villager_elder.png", "elder": "char_villager_elder.png",
	"baker": "char_baker.png", "butcher": "char_butcher.png",
	"innkeeper": "char_innkeeper.png", "tailor": "char_tailor.png",
	"apothecary": "char_apothecary.png", "priest": "char_priest.png",
	"scholar": "char_scholar.png", "herbalist": "char_herbalist.png",
	"stablehand": "char_stablehand.png", "child": "char_child.png",
	"beggar": "char_beggar.png", "bard": "char_bard.png",
	"sailor": "char_sailor.png", "fishwife": "char_fishwife.png",
	# martial
	"knight": "char_knight.png", "barbarian": "char_barbarian.png",
	"barbarian_chief": "char_barbarian_chief.png", "royal_guard": "char_royal_guard.png",
	"militia": "char_militia.png", "city_guard": "char_city_guard.png",
	"archer": "char_archer.png", "mercenary": "char_mercenary.png",
	"barbarian_raider": "char_barbarian_raider.png", "squire": "char_squire.png",
	# noble
	"merchant": "char_merchant.png", "venetian_noble": "char_venetian_noble.png",
	"dwarf": "char_dwarf.png", "emperor": "char_emperor.png",
	"noble_drachenstein": "char_noble_drachenstein.png", "gondolier": "char_gondolier.png",
	"doge_councillor": "char_doge_councillor.png", "dwarf_smith": "char_dwarf_smith.png",
	"dwarf_king": "char_dwarf_king.png", "noble_falkenrath": "char_noble_falkenrath.png",
	"court_lady": "char_court_lady.png",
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
	# Farming village: three streets stacked north-to-south off the road spur
	# that drops in at local x ~0. Mill lane at the back, civic row, plaza with
	# the well, then the barn yard and the fields.
	"halmstead": {
		"name": "Halmstead",
		"type": TYPE_FARMING,
		"size": SIZE_VILLAGE,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(-1450, 260),
		"initial_stance": "neutral",
		"knight": {},
		"layout": [
			{"decor": "decor_plaza_stone", "offset": Vector2(-88, 15), "repeat": Vector2i(3, 1)},
			{"decor": "decor_field", "offset": Vector2(207, 360), "repeat": Vector2i(3, 2)},
			{"decor": "decor_field_young", "offset": Vector2(-355, 264), "repeat": Vector2i(2, 2)},
			# mill lane (north)
			{"building": "windmill", "offset": Vector2(-345, -300)},
			{"building": "chapel_small", "offset": Vector2(-152, -300)},
			{"building": "granary", "offset": Vector2(55, -300)},
			# civic row
			{"building": "house_wood_a", "offset": Vector2(-345, -132)},
			{"building": "town_hall", "offset": Vector2(-138, -87)},
			{"building": "house_wood_b", "offset": Vector2(97, -132)},
			{"building": "farmhouse", "offset": Vector2(290, -132)},
			# plaza row
			{"building": "cottage_thatch", "offset": Vector2(-345, 36)},
			{"building": "house_stone_a", "offset": Vector2(-201, 36)},
			{"building": "well", "offset": Vector2(0, 70)},
			{"building": "market_stall", "offset": Vector2(105, 36)},
			{"building": "bakery", "offset": Vector2(276, 36)},
			# barn yard (south)
			{"building": "barn", "offset": Vector2(-207, 210)},
			{"prop": "prop_town_board", "offset": Vector2(41, -60)},
			{"prop": "prop_lantern_post", "offset": Vector2(-41, -54)},
			{"prop": "prop_lantern_post", "offset": Vector2(166, -60)},
			{"prop": "prop_sign", "offset": Vector2(207, -45)},
			{"prop": "prop_cart", "offset": Vector2(-83, 93)},
			{"prop": "prop_hay", "offset": Vector2(-110, 150)},
			{"prop": "prop_barrel", "offset": Vector2(329, 90)},
			{"prop": "prop_crates", "offset": Vector2(-320, 123)},
			{"prop": "prop_scarecrow", "offset": Vector2(290, 375)},
			{"prop": "prop_scarecrow", "offset": Vector2(-386, 344)},
		],
		"npcs": [
			{"kind": "elder", "name": "Elder Mathilde", "offset": Vector2(19, -78), "steward": true},
			{"kind": "farmer_m", "name": "Hannes", "offset": Vector2(-97, 75), "quest_id": "halmstead_wheat", "trades": true},
			{"kind": "farmer_f", "name": "Greta", "offset": Vector2(152, 90), "quest_id": "halmstead_slimes"},
			{"kind": "baker", "name": "Marta", "offset": Vector2(276, 78), "trades": true},
			{"kind": "child", "name": "Friedel", "offset": Vector2(55, 138)},
			{"kind": "priest", "name": "Father Anselm", "offset": Vector2(-152, -237)},
			{"kind": "herbalist", "name": "Kunigunde", "offset": Vector2(-229, -60), "trades": true},
			{"kind": "militia", "name": "Watchman Ruprecht", "offset": Vector2(138, -60)},
			{"kind": "stablehand", "name": "Vitus", "offset": Vector2(-135, 156)},
		],
	},
	# Farming city: walled core (keep plugging the north wall gap, gate on the
	# south road), three interior streets, a mill/barn strip west of the wall, a
	# supply yard east of it and a roadside hamlet outside the gate.
	"muehlbach": {
		"name": "Mühlbach",
		"type": TYPE_FARMING,
		"size": SIZE_CITY,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(-600, -420),
		"initial_stance": "neutral",
		"knight": {"id": "aldric", "name": "Sir Aldric von Mühlbach", "level": 9},
		"layout": [
			{"decor": "decor_plaza_stone", "offset": Vector2(-69, 15), "repeat": Vector2i(3, 2)},
			{"decor": "decor_field", "offset": Vector2(-687, 30), "repeat": Vector2i(2, 3)},
			{"decor": "decor_field_young", "offset": Vector2(-709, -270), "repeat": Vector2i(2, 2)},
			# --- curtain wall, keep and gate ---
			{"building": "fort_keep", "offset": Vector2(0, -375)},
			{"wall_run": true, "from": Vector2(-397, -300), "to": Vector2(-397, 270)},
			{"wall_run": true, "from": Vector2(397, -300), "to": Vector2(397, 270)},
			{"wall_run": true, "from": Vector2(-397, -300), "to": Vector2(-103, -300)},
			{"wall_run": true, "from": Vector2(103, -300), "to": Vector2(397, -300)},
			{"wall_run": true, "from": Vector2(-397, 270), "to": Vector2(-86, 270)},
			{"wall_run": true, "from": Vector2(86, 270), "to": Vector2(397, 270)},
			{"building": "fort_gate", "offset": Vector2(0, 294)},
			{"building": "fort_tower", "offset": Vector2(-397, -324)},
			{"building": "fort_tower", "offset": Vector2(397, -324)},
			# --- civic row, facing the plaza ---
			{"building": "guild_hall", "offset": Vector2(-309, -154)},
			{"building": "town_hall", "offset": Vector2(-166, -126)},
			{"building": "temple", "offset": Vector2(0, -126)},
			{"building": "courthouse", "offset": Vector2(166, -126)},
			{"building": "manor_a", "offset": Vector2(314, -126)},
			# --- market street ---
			{"building": "inn", "offset": Vector2(-309, 61)},
			{"building": "bathhouse", "offset": Vector2(-172, 36)},
			{"building": "well", "offset": Vector2(-64, -22)},
			{"building": "market_stall", "offset": Vector2(64, -21)},
			{"building": "bakery", "offset": Vector2(159, 36)},
			{"building": "manor_b", "offset": Vector2(314, 315)},
			# --- gate street ---
			{"building": "tavern", "offset": Vector2(-314, 314)},
			{"building": "brewery", "offset": Vector2(-204, 191)},
			{"building": "house_wood_a", "offset": Vector2(-102, 186)},
			{"building": "tailor", "offset": Vector2(102, 154)},
			{"building": "granary", "offset": Vector2(245, 154)},
			{"building": "stable", "offset": Vector2(544, 186)},
			# --- mill strip, west of the wall ---
			{"building": "windmill", "offset": Vector2(-515, -240)},
			{"building": "barn", "offset": Vector2(-515, -30)},
			{"building": "farmhouse", "offset": Vector2(-515, 180)},
			{"building": "house_wood_c", "offset": Vector2(-515, 375)},
			# --- garrison yard, east of the wall ---
			{"building": "watchtower", "offset": Vector2(505, -285)},
			{"building": "warehouse", "offset": Vector2(531, -90)},
			{"building": "barracks", "offset": Vector2(646, 135)},
			# --- hamlet along the south road ---
			{"building": "cottage_thatch", "offset": Vector2(-193, 465)},
			{"building": "house_stone_a", "offset": Vector2(-80, 465)},
			{"building": "chapel_small", "offset": Vector2(86, 465)},
			{"building": "smithy", "offset": Vector2(225, 465)},
			{"building": "house_wood_b", "offset": Vector2(354, 465)},
			{"prop": "prop_town_board", "offset": Vector2(-32, 105)},
			{"prop": "prop_fountain", "offset": Vector2(0, 126)},
			{"prop": "prop_lantern_post", "offset": Vector2(-107, 90)},
			{"prop": "prop_lantern_post", "offset": Vector2(107, 90)},
			{"prop": "prop_banner_falkenrath", "offset": Vector2(-107, -285)},
			{"prop": "prop_banner_falkenrath", "offset": Vector2(107, -285)},
			{"prop": "prop_crates", "offset": Vector2(-249, 93)},
			{"prop": "prop_barrel", "offset": Vector2(-230, 102)},
			{"prop": "prop_cart", "offset": Vector2(-129, 93)},
			{"prop": "prop_hay", "offset": Vector2(-451, 15)},
			{"prop": "prop_scarecrow", "offset": Vector2(-666, 105)},
			{"prop": "prop_sign", "offset": Vector2(37, 228)},
		],
		"npcs": [
			{"kind": "elder", "name": "Steward Otto", "offset": Vector2(-32, -60), "steward": true},
			{"kind": "farmer_f", "name": "Liesel", "offset": Vector2(86, -45), "quest_id": "muehlbach_delivery", "trades": true},
			{"kind": "farmer_m", "name": "Jörg", "offset": Vector2(-129, -45), "trades": true},
			{"kind": "farmer_f", "name": "Anna", "offset": Vector2(-64, 138)},
			{"kind": "baker", "name": "Margarete", "offset": Vector2(183, 78), "trades": true},
			{"kind": "tailor", "name": "Sabine", "offset": Vector2(102, 109), "trades": true},
			{"kind": "priest", "name": "Father Konrad", "offset": Vector2(0, -75)},
			{"kind": "innkeeper", "name": "Rosalind", "offset": Vector2(-309, 84), "trades": true},
			{"kind": "scholar", "name": "Magister Veit", "offset": Vector2(166, -60)},
			{"kind": "city_guard", "name": "Watch-Sergeant Emmerich", "offset": Vector2(32, 240)},
			{"kind": "court_lady", "name": "Lady Isolde", "offset": Vector2(314, -60)},
			{"kind": "stablehand", "name": "Cord", "offset": Vector2(316, 123)},
			{"kind": "bard", "name": "Lutz", "offset": Vector2(43, 123)},
			{"kind": "child", "name": "Mina", "offset": Vector2(-150, 134)},
		],
	},
	# Mining village wedged between the pit head and the spur road. It grows west
	# on purpose: everything east of local x ~+40 belongs to Eisenhort's approach.
	"graufels": {
		"name": "Graufels",
		"type": TYPE_MINING,
		"size": SIZE_VILLAGE,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(1050, -560),
		"initial_stance": "hostile",
		"knight": {},
		"layout": [
			{"decor": "decor_road_dirt", "offset": Vector2(-140, -150), "repeat": Vector2i(2, 1)},
			# pit head row
			{"building": "house_wood_b", "offset": Vector2(-445, -240)},
			{"building": "storehouse", "offset": Vector2(-318, -240)},
			{"building": "mine_entrance", "offset": Vector2(-140, -240)},
			{"building": "watchtower", "offset": Vector2(13, -240)},
			# forge row
			{"building": "house_wood_c", "offset": Vector2(-445, -72)},
			{"building": "house_wood_a", "offset": Vector2(-318, -72)},
			{"building": "smithy", "offset": Vector2(-153, -72)},
			{"building": "brewery", "offset": Vector2(0, -72)},
			# lower row
			{"building": "well", "offset": Vector2(-254, 15)},
			{"building": "market_stall", "offset": Vector2(-445, 96)},
			{"building": "cottage_thatch", "offset": Vector2(-318, 96)},
			{"building": "house_stone_a", "offset": Vector2(-165, 96)},
			{"building": "apothecary", "offset": Vector2(-57, 74)},
			{"prop": "prop_town_board", "offset": Vector2(-76, 15)},
			{"prop": "prop_orecart", "offset": Vector2(-140, -177)},
			{"prop": "prop_orecart", "offset": Vector2(-74, -156)},
			{"prop": "prop_lantern_post", "offset": Vector2(-36, -144)},
			{"prop": "prop_forge_anvil", "offset": Vector2(-89, -42)},
			{"prop": "prop_crates", "offset": Vector2(-219, -132)},
			{"prop": "prop_barrel", "offset": Vector2(-239, -123)},
			{"prop": "prop_rubble", "offset": Vector2(43, 94)},
			{"decor": "decor_scorched", "offset": Vector2(76, 45)},
		],
		"npcs": [
			{"kind": "elder", "name": "Elder Gerhard", "offset": Vector2(-216, -15), "steward": true},
			{"kind": "miner_m", "name": "Klaus", "offset": Vector2(-140, -183), "quest_id": "graufels_ore", "trades": true},
			{"kind": "miner_m", "name": "Bertram", "offset": Vector2(-295, -156)},
			{"kind": "apothecary", "name": "Hedda", "offset": Vector2(-25, 30), "trades": true},
			{"kind": "dwarf_smith", "name": "Torvald", "offset": Vector2(-153, -21), "trades": true},
			{"kind": "mercenary", "name": "Sellsword Ruen", "offset": Vector2(15, -168)},
			{"kind": "beggar", "name": "Ash-Lung Otto", "offset": Vector2(-384, 33)},
			{"kind": "child", "name": "Nele", "offset": Vector2(-111, 29)},
		],
	},
	# Mining city: walled core with the keep plugging the north gap, the pit head
	# and garrison outside the west wall, the ore yard outside the east wall, and
	# a hamlet south of the gate along the east-west road.
	"eisenhort": {
		"name": "Eisenhort",
		"type": TYPE_MINING,
		"size": SIZE_CITY,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(1500, -260),
		"initial_stance": "neutral",
		"knight": {"id": "brunhild", "name": "Dame Brunhild Erzfaust", "level": 10},
		"layout": [
			{"decor": "decor_plaza_stone", "offset": Vector2(-78, 55), "repeat": Vector2i(3, 2)},
			{"decor": "decor_scorched", "offset": Vector2(-400, 375)},
			{"decor": "decor_road_dirt", "offset": Vector2(-509, -100), "repeat": Vector2i(2, 1)},
			# --- curtain wall, keep and gate. The east wall stops at local x 320:
			# past that the region's east cliff band begins. ---
			{"building": "fort_keep", "offset": Vector2(0, -300)},
			{"wall_run": true, "from": Vector2(-388, -238), "to": Vector2(-388, 238)},
			{"wall_run": true, "from": Vector2(388, -238), "to": Vector2(388, 238)},
			{"wall_run": true, "from": Vector2(-388, -238), "to": Vector2(-116, -238)},
			{"wall_run": true, "from": Vector2(116, -238), "to": Vector2(388, -238)},
			{"wall_run": true, "from": Vector2(-388, 238), "to": Vector2(-97, 238)},
			{"wall_run": true, "from": Vector2(97, 238), "to": Vector2(378, 238)},
			{"building": "fort_gate", "offset": Vector2(0, 258)},
			{"building": "fort_tower", "offset": Vector2(-388, -258)},
			{"building": "fort_tower", "offset": Vector2(388, -258)},
			# --- civic row ---
			{"building": "guild_hall", "offset": Vector2(-288, -92)},
			{"building": "town_hall", "offset": Vector2(-144, -92)},
			{"building": "temple", "offset": Vector2(0, -92)},
			{"building": "courthouse", "offset": Vector2(144, -92)},
			{"building": "manor_a", "offset": Vector2(288, -92)},
			# --- market street ---
			{"building": "inn", "offset": Vector2(-358, 352)},
			{"building": "bathhouse", "offset": Vector2(-213, 12)},
			{"building": "well", "offset": Vector2(-48, 18)},
			{"building": "market_stall", "offset": Vector2(55, 18)},
			{"building": "butcher", "offset": Vector2(176, 48)},
			{"building": "manor_b", "offset": Vector2(300, 92)},
			# --- gate street ---
			{"building": "tavern", "offset": Vector2(-288, 168)},
			{"building": "brewery", "offset": Vector2(-170, 168)},
			{"building": "apothecary", "offset": Vector2(115, 328)},
			{"building": "storehouse", "offset": Vector2(238, 168)},
			# --- pit head, forge and garrison, west of the wall ---
			{"building": "mine_entrance", "offset": Vector2(-533, -150)},
			{"building": "smithy", "offset": Vector2(-545, 12)},
			{"building": "watchtower", "offset": Vector2(-545, 188)},
			{"building": "barracks", "offset": Vector2(-545, 368)},
			# --- ore yard, north of the wall (the cliffs close in to the east) ---
			{"building": "bakery", "offset": Vector2(158, -375)},
			{"building": "warehouse", "offset": Vector2(287, -375)},
			# --- hamlet south of the east road ---
			{"building": "stable", "offset": Vector2(-400, 523)},
			{"building": "house_stone_a", "offset": Vector2(-242, 427)},
			{"building": "house_wood_a", "offset": Vector2(-97, 427)},
			{"building": "house_wood_b", "offset": Vector2(73, 475)},
			{"building": "house_wood_c", "offset": Vector2(218, 475)},
			{"building": "cottage_thatch", "offset": Vector2(315, 475)},
			{"prop": "prop_town_board", "offset": Vector2(-24, 112)},
			{"prop": "prop_dwarf_statue", "offset": Vector2(-109, 115)},
			{"prop": "prop_forge_anvil", "offset": Vector2(-482, -10)},
			{"prop": "prop_brazier", "offset": Vector2(-48, -38)},
			{"prop": "prop_brazier", "offset": Vector2(48, -38)},
			{"prop": "prop_orecart", "offset": Vector2(-494, -110)},
			{"prop": "prop_orecart", "offset": Vector2(-451, -82)},
			{"prop": "prop_lantern_post", "offset": Vector2(109, 78)},
			{"prop": "prop_lantern_post", "offset": Vector2(-109, 78)},
			{"prop": "prop_crates", "offset": Vector2(271, 98)},
			{"prop": "prop_barrel", "offset": Vector2(291, 95)},
			{"prop": "prop_banner_drachenstein", "offset": Vector2(-109, -232)},
			{"prop": "prop_banner_drachenstein", "offset": Vector2(109, -232)},
		],
		"npcs": [
			{"kind": "elder", "name": "Steward Wilhelmina", "offset": Vector2(-36, -38), "steward": true},
			{"kind": "miner_m", "name": "Falko", "offset": Vector2(-506, -100), "quest_id": "eisenhort_deep", "trades": true},
			{"kind": "dwarf", "name": "Smith Roderick", "offset": Vector2(-545, 52), "trades": true},
			{"kind": "farmer_f", "name": "Elke", "offset": Vector2(55, 85)},
			{"kind": "butcher", "name": "Ulrich", "offset": Vector2(176, 78), "trades": true},
			{"kind": "apothecary", "name": "Ylva", "offset": Vector2(115, 282), "trades": true},
			{"kind": "innkeeper", "name": "Bertha", "offset": Vector2(-288, 82), "trades": true},
			{"kind": "scholar", "name": "Magister Hollen", "offset": Vector2(144, -38)},
			{"kind": "city_guard", "name": "Watch-Sergeant Gunnar", "offset": Vector2(36, 210)},
			{"kind": "squire", "name": "Squire Detlev", "offset": Vector2(-36, 210)},
			{"kind": "archer", "name": "Marksman Ilka", "offset": Vector2(-545, 242)},
			{"kind": "child", "name": "Toby", "offset": Vector2(-124, 120)},
		],
	},
	# Fishing village on the north shore. Three streets step down to the quay;
	# the ferry road hugs local x ~+165 on its way to the pier, so the east side
	# stays clear of it.
	"nebelhafen": {
		"name": "Nebelhafen",
		"type": TYPE_FISHING,
		"size": SIZE_VILLAGE,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(-350, 900),
		"initial_stance": "neutral",
		"knight": {},
		"layout": [
			{"decor": "decor_dock_planks", "offset": Vector2(-140, 110), "repeat": Vector2i(4, 1)},
			{"decor": "decor_dock_planks", "offset": Vector2(-26, 142), "repeat": Vector2i(1, 2)},
			{"decor": "decor_canal_edge", "offset": Vector2(140, 118), "repeat": Vector2i(2, 1)},
			# upper lane
			{"building": "house_stone_a", "offset": Vector2(-355, -315)},
			{"building": "chapel_small", "offset": Vector2(-191, -315)},
			{"building": "house_wood_a", "offset": Vector2(-59, -331)},
			{"building": "market_stall", "offset": Vector2(123, -315)},
			# main street
			{"building": "cottage_thatch", "offset": Vector2(-355, -144)},
			{"building": "town_hall", "offset": Vector2(-164, -102)},
			{"building": "tavern", "offset": Vector2(14, -64)},
			{"building": "house_wood_b", "offset": Vector2(150, -144)},
			# quay row
			{"building": "warehouse", "offset": Vector2(-342, 27)},
			{"building": "fishmonger", "offset": Vector2(-150, 38)},
			{"building": "well", "offset": Vector2(-14, 27)},
			{"building": "dock_house", "offset": Vector2(91, 27)},
			{"building": "dock_house", "offset": Vector2(-232, 158)},
			{"building": "lighthouse", "offset": Vector2(314, 90)},
			{"prop": "prop_town_board", "offset": Vector2(-82, -90)},
			{"prop": "prop_lantern_post", "offset": Vector2(-96, -48)},
			{"prop": "prop_lantern_post", "offset": Vector2(50, -45)},
			{"prop": "prop_fishrack", "offset": Vector2(-169, 78)},
			{"prop": "prop_net", "offset": Vector2(79, 78)},
			{"prop": "prop_barrel", "offset": Vector2(-57, 93)},
			{"prop": "prop_crates", "offset": Vector2(172, 69)},
			{"prop": "prop_mooring_pole", "offset": Vector2(-58, 152)},
			{"prop": "prop_mooring_pole", "offset": Vector2(2, 156)},
			{"prop": "boat_row", "offset": Vector2(-100, 168)},
			{"prop": "boat_sail", "offset": Vector2(60, 200)},
		],
		"npcs": [
			{"kind": "elder", "name": "Elder Wiebke", "offset": Vector2(-130, -84), "steward": true},
			{"kind": "fisher_f", "name": "Marta", "offset": Vector2(-123, 69), "quest_id": "nebelhafen_catch", "trades": true},
			{"kind": "fisher_f", "name": "Ilse", "offset": Vector2(123, 75), "quest_id": "nebelhafen_boat"},
			{"kind": "fishwife", "name": "Brigitta", "offset": Vector2(14, 84), "trades": true},
			{"kind": "sailor", "name": "Milo", "offset": Vector2(-36, 170)},
			{"kind": "innkeeper", "name": "Tove", "offset": Vector2(14, -58), "trades": true},
			{"kind": "priest", "name": "Father Ove", "offset": Vector2(-191, -249)},
			{"kind": "child", "name": "Jannik", "offset": Vector2(-227, 93)},
			{"kind": "beggar", "name": "Salt-Hanne", "offset": Vector2(87, -78)},
		],
	},
	# Fishing city: the keep and gate face the land road to the north, the wall
	# wraps three sides and the harbour opens south. Villas and the lighthouse
	# sit on the east headland, the garrison on the west.
	"seewacht": {
		"name": "Seewacht",
		"type": TYPE_FISHING,
		"size": SIZE_CITY,
		"region_scene": "res://scenes/World/farmlands.tscn",
		"anchor": Vector2(620, 840),
		"initial_stance": "hostile",
		"knight": {"id": "roderich", "name": "Sir Roderich Sturmklinge", "level": 11},
		"layout": [
			{"decor": "decor_plaza_stone", "offset": Vector2(-82, 90), "repeat": Vector2i(3, 1)},
			{"decor": "decor_dock_planks", "offset": Vector2(-100, 170), "repeat": Vector2i(4, 1)},
			{"decor": "decor_canal_edge", "offset": Vector2(180, 172), "repeat": Vector2i(2, 1)},
			# --- curtain wall, keep and gate (north approach) ---
			{"building": "fort_keep", "offset": Vector2(-80, -450)},
			{"wall_run": true, "from": Vector2(-449, -285), "to": Vector2(-449, 195)},
			{"wall_run": true, "from": Vector2(449, -285), "to": Vector2(449, 195)},
			{"wall_run": true, "from": Vector2(-449, -285), "to": Vector2(-123, -285)},
			{"wall_run": true, "from": Vector2(123, -285), "to": Vector2(449, -285)},
			{"building": "fort_gate", "offset": Vector2(0, -261)},
			{"building": "fort_tower", "offset": Vector2(-449, 195)},
			{"building": "fort_tower", "offset": Vector2(449, 195)},
			# --- civic row ---
			{"building": "guild_hall", "offset": Vector2(-344, -105)},
			{"building": "town_hall", "offset": Vector2(-180, -105)},
			{"building": "courthouse", "offset": Vector2(141, -105)},
			{"building": "temple", "offset": Vector2(308, -105)},
			# --- market street ---
			{"building": "inn", "offset": Vector2(-536, 110)},
			{"building": "bathhouse", "offset": Vector2(-249, 12)},
			{"building": "well", "offset": Vector2(-77, 60)},
			{"building": "market_stall", "offset": Vector2(90, 36)},
			{"building": "fishmonger", "offset": Vector2(218, 60)},
			{"building": "manor_b", "offset": Vector2(346, 79)},
			# --- quay row ---
			{"building": "tavern", "offset": Vector2(-336, 178)},
			{"building": "warehouse", "offset": Vector2(-212, 178)},
			{"building": "dock_house", "offset": Vector2(-85, 210)},
			{"building": "bakery", "offset": Vector2(90, 178)},
			{"building": "apothecary", "offset": Vector2(273, 178)},
			{"building": "storehouse", "offset": Vector2(637, 130)},
			# --- east headland ---
			{"building": "manor_a", "offset": Vector2(577, -90)},
			{"building": "lighthouse", "offset": Vector2(568, 180)},
			# --- garrison, west of the wall ---
			{"building": "stable", "offset": Vector2(-590, -300)},
			{"building": "barracks", "offset": Vector2(-605, -90)},
			{"building": "watchtower", "offset": Vector2(-590, 135)},
			# --- hamlet on the north road ---
			{"building": "house_wood_c", "offset": Vector2(-449, -585)},
			{"building": "house_stone_a", "offset": Vector2(-295, -585)},
			{"building": "house_wood_a", "offset": Vector2(-181, -585)},
			{"building": "house_wood_b", "offset": Vector2(141, -585)},
			{"building": "cottage_thatch", "offset": Vector2(295, -585)},
			{"prop": "prop_town_board", "offset": Vector2(-32, 120)},
			{"prop": "prop_lantern_post", "offset": Vector2(-128, 120)},
			{"prop": "prop_lantern_post", "offset": Vector2(128, 120)},
			{"prop": "prop_banner_drachenstein", "offset": Vector2(-90, -264)},
			{"prop": "prop_banner_drachenstein", "offset": Vector2(90, -264)},
			{"prop": "prop_fishrack", "offset": Vector2(-157, 130)},
			{"prop": "prop_net", "offset": Vector2(164, 133)},
			{"prop": "prop_barrel", "offset": Vector2(-5, 168)},
			{"prop": "prop_crates", "offset": Vector2(580, 88)},
			{"prop": "prop_mooring_pole", "offset": Vector2(-10, 186)},
			{"prop": "prop_mooring_pole", "offset": Vector2(44, 190)},
			{"prop": "boat_sail", "offset": Vector2(-60, 218)},
			{"prop": "boat_row", "offset": Vector2(76, 208)},
		],
		"npcs": [
			{"kind": "elder", "name": "Steward Henrik", "offset": Vector2(-77, 120), "steward": true},
			{"kind": "fisher_f", "name": "Svenja", "offset": Vector2(90, 120), "quest_id": "seewacht_pirates", "trades": true},
			{"kind": "fisher_f", "name": "Karin", "offset": Vector2(-85, 159)},
			{"kind": "farmer_m", "name": "Dietmar", "offset": Vector2(218, 120)},
			{"kind": "sailor", "name": "Ari", "offset": Vector2(21, 183), "trades": true},
			{"kind": "innkeeper", "name": "Runa", "offset": Vector2(-344, 105), "trades": true},
			{"kind": "fishwife", "name": "Grete", "offset": Vector2(-180, 124), "trades": true},
			{"kind": "city_guard", "name": "Watch-Sergeant Torben", "offset": Vector2(38, -195)},
			{"kind": "priest", "name": "Father Lubbert", "offset": Vector2(308, -42)},
			{"kind": "bard", "name": "Wenzel", "offset": Vector2(141, -42)},
			{"kind": "mercenary", "name": "Sellsword Kord", "offset": Vector2(-336, 130)},
			{"kind": "child", "name": "Sonja", "offset": Vector2(-231, 120)},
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

# Suffixes of the window-state art; a door-open variant appends "_open".
const STATE_SUFFIXES := {"day": "", "night": "_night", "grey": "_grey", "purple": "_purple"}

## Window/door state art for buildings flagged "states": true; any other
## building keeps its single texture.
static func building_state_texture_path(building_id: String, state: String = "day", door_open: bool = false) -> String:
	var def: Dictionary = BUILDING_DEFS.get(building_id, {})
	var base := String(def.get("texture", ART_DIR + building_id + ".png"))
	if not bool(def.get("states", false)):
		return base
	return "%s%s%s.png" % [base.get_basename(), STATE_SUFFIXES.get(state, ""), "_open" if door_open else ""]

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
