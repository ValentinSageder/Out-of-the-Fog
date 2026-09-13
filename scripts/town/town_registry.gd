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
		"size": Vector2(80, 80), "footprint": Rect2(-33, -15, 66, 23), "hp": HP_VILLAGE_GRADE},
	"chapel_small": {
		"texture": ART_DIR + "chapel_small.png", "burnt": ART_DIR + "chapel_small_burnt.png",
		"size": Vector2(56, 96), "footprint": Rect2(-22, -17, 44, 25), "hp": HP_VILLAGE_GRADE},
	"storehouse": {
		"texture": ART_DIR + "storehouse.png", "burnt": ART_DIR + "storehouse_burnt.png",
		"size": Vector2(72, 72), "footprint": Rect2(-30, -14, 60, 22), "hp": HP_VILLAGE_GRADE},
	"fishmonger": {
		"texture": ART_DIR + "fishmonger.png", "burnt": ART_DIR + "fishmonger_burnt.png",
		"size": Vector2(64, 64), "footprint": Rect2(-26, -12, 52, 20), "hp": HP_VILLAGE_GRADE},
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
	# --- City tier: civic, trade and quarters --------------------------------
	"guild_hall": {
		"texture": ART_DIR + "guild_hall.png", "burnt": ART_DIR + "guild_hall_burnt.png",
		"size": Vector2(96, 96), "footprint": Rect2(-40, -18, 80, 26), "hp": HP_VILLAGE_GRADE},
	"temple": {
		"texture": ART_DIR + "temple.png", "burnt": ART_DIR + "temple_burnt.png",
		"size": Vector2(96, 112), "footprint": Rect2(-40, -20, 80, 28), "hp": HP_VILLAGE_GRADE},
	"courthouse": {
		"texture": ART_DIR + "courthouse.png", "burnt": ART_DIR + "courthouse_burnt.png",
		"size": Vector2(96, 96), "footprint": Rect2(-40, -18, 80, 26), "hp": HP_VILLAGE_GRADE},
	"bathhouse": {
		"texture": ART_DIR + "bathhouse.png", "burnt": ART_DIR + "bathhouse_burnt.png",
		"size": Vector2(88, 80), "footprint": Rect2(-36, -16, 72, 24), "hp": HP_VILLAGE_GRADE},
	"manor_a": {
		"texture": ART_DIR + "manor_a.png", "burnt": ART_DIR + "manor_a_burnt.png",
		"size": Vector2(88, 104), "footprint": Rect2(-36, -18, 72, 26), "hp": HP_VILLAGE_GRADE},
	"manor_b": {
		"texture": ART_DIR + "manor_b.png", "burnt": ART_DIR + "manor_b_burnt.png",
		"size": Vector2(88, 104), "footprint": Rect2(-36, -18, 72, 26), "hp": HP_VILLAGE_GRADE},
	"inn": {
		"texture": ART_DIR + "inn.png", "burnt": ART_DIR + "inn_burnt.png",
		"size": Vector2(88, 96), "footprint": Rect2(-36, -17, 72, 25), "hp": HP_VILLAGE_GRADE},
	"tavern": {
		"texture": ART_DIR + "tavern.png", "burnt": ART_DIR + "tavern_burnt.png",
		"size": Vector2(80, 88), "footprint": Rect2(-32, -16, 64, 24), "hp": HP_VILLAGE_GRADE},
	"bakery": {
		"texture": ART_DIR + "bakery.png", "burnt": ART_DIR + "bakery_burnt.png",
		"size": Vector2(72, 80), "footprint": Rect2(-30, -15, 60, 23), "hp": HP_VILLAGE_GRADE},
	"butcher": {
		"texture": ART_DIR + "butcher.png", "burnt": ART_DIR + "butcher_burnt.png",
		"size": Vector2(72, 80), "footprint": Rect2(-30, -15, 60, 23), "hp": HP_VILLAGE_GRADE},
	"apothecary": {
		"texture": ART_DIR + "apothecary.png", "burnt": ART_DIR + "apothecary_burnt.png",
		"size": Vector2(72, 88), "footprint": Rect2(-30, -16, 60, 24), "hp": HP_VILLAGE_GRADE},
	"tailor": {
		"texture": ART_DIR + "tailor.png", "burnt": ART_DIR + "tailor_burnt.png",
		"size": Vector2(72, 80), "footprint": Rect2(-30, -15, 60, 23), "hp": HP_VILLAGE_GRADE},
	"brewery": {
		"texture": ART_DIR + "brewery.png", "burnt": ART_DIR + "brewery_burnt.png",
		"size": Vector2(80, 88), "footprint": Rect2(-32, -16, 64, 24), "hp": HP_VILLAGE_GRADE},
	"stable": {
		"texture": ART_DIR + "stable.png", "burnt": ART_DIR + "stable_burnt.png",
		"size": Vector2(88, 72), "footprint": Rect2(-36, -14, 72, 22), "hp": HP_VILLAGE_GRADE},
	"warehouse": {
		"texture": ART_DIR + "warehouse.png", "burnt": ART_DIR + "warehouse_burnt.png",
		"size": Vector2(96, 80), "footprint": Rect2(-40, -16, 80, 24), "hp": HP_VILLAGE_GRADE},
	"granary": {
		"texture": ART_DIR + "granary.png", "burnt": ART_DIR + "granary_burnt.png",
		"size": Vector2(72, 96), "footprint": Rect2(-30, -17, 60, 25), "hp": HP_VILLAGE_GRADE},
	"barracks": {
		"texture": ART_DIR + "barracks.png", "burnt": ART_DIR + "barracks_burnt.png",
		"size": Vector2(96, 80), "footprint": Rect2(-40, -16, 80, 24), "hp": HP_FORT_GRADE},
	"watchtower": {
		"texture": ART_DIR + "watchtower.png", "burnt": ART_DIR + "watchtower_burnt.png",
		"size": Vector2(48, 96), "footprint": Rect2(-19, -13, 38, 20), "hp": HP_FORT_GRADE},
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
			{"decor": "decor_plaza_stone", "offset": Vector2(-64, 10), "repeat": Vector2i(3, 1)},
			{"decor": "decor_field", "offset": Vector2(150, 240), "repeat": Vector2i(3, 2)},
			{"decor": "decor_field_young", "offset": Vector2(-330, 240), "repeat": Vector2i(2, 2)},
			# mill lane (north)
			{"building": "windmill", "offset": Vector2(-250, -200)},
			{"building": "chapel_small", "offset": Vector2(-110, -200)},
			{"building": "granary", "offset": Vector2(40, -200)},
			# civic row
			{"building": "house_wood_a", "offset": Vector2(-250, -88)},
			{"building": "town_hall", "offset": Vector2(-100, -88)},
			{"building": "house_wood_b", "offset": Vector2(70, -88)},
			{"building": "farmhouse", "offset": Vector2(210, -88)},
			# plaza row
			{"building": "cottage_thatch", "offset": Vector2(-250, 24)},
			{"building": "house_stone_a", "offset": Vector2(-120, 24)},
			{"building": "well", "offset": Vector2(0, 30)},
			{"building": "market_stall", "offset": Vector2(76, 24)},
			{"building": "bakery", "offset": Vector2(200, 24)},
			# barn yard (south)
			{"building": "barn", "offset": Vector2(-150, 140)},
			{"prop": "prop_town_board", "offset": Vector2(30, -40)},
			{"prop": "prop_lantern_post", "offset": Vector2(-30, -36)},
			{"prop": "prop_lantern_post", "offset": Vector2(120, -40)},
			{"prop": "prop_sign", "offset": Vector2(150, -30)},
			{"prop": "prop_cart", "offset": Vector2(-60, 62)},
			{"prop": "prop_hay", "offset": Vector2(-80, 100)},
			{"prop": "prop_barrel", "offset": Vector2(238, 60)},
			{"prop": "prop_crates", "offset": Vector2(-232, 82)},
			{"prop": "prop_scarecrow", "offset": Vector2(210, 250)},
			{"prop": "prop_scarecrow", "offset": Vector2(-300, 250)},
		],
		"npcs": [
			{"kind": "elder", "name": "Elder Mathilde", "offset": Vector2(14, -52), "steward": true},
			{"kind": "farmer_m", "name": "Hannes", "offset": Vector2(-70, 50), "quest_id": "halmstead_wheat", "trades": true},
			{"kind": "farmer_f", "name": "Greta", "offset": Vector2(110, 60), "quest_id": "halmstead_slimes"},
			{"kind": "baker", "name": "Marta", "offset": Vector2(200, 52), "trades": true},
			{"kind": "child", "name": "Friedel", "offset": Vector2(40, 92)},
			{"kind": "priest", "name": "Father Anselm", "offset": Vector2(-110, -158)},
			{"kind": "herbalist", "name": "Kunigunde", "offset": Vector2(-166, -40), "trades": true},
			{"kind": "militia", "name": "Watchman Ruprecht", "offset": Vector2(100, -40)},
			{"kind": "stablehand", "name": "Vitus", "offset": Vector2(-98, 104)},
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
			{"building": "fort_wall_h", "offset": Vector2(-330, -216)},
			{"building": "fort_wall_h", "offset": Vector2(-298, -216)},
			{"building": "fort_wall_h", "offset": Vector2(-266, -216)},
			{"building": "fort_wall_h", "offset": Vector2(-234, -216)},
			{"building": "fort_wall_h", "offset": Vector2(-202, -216)},
			{"building": "fort_wall_h", "offset": Vector2(-170, -216)},
			{"building": "fort_wall_h", "offset": Vector2(-138, -216)},
			{"building": "fort_wall_h", "offset": Vector2(-106, -216)},
			{"building": "fort_wall_h", "offset": Vector2(330, -216)},
			{"building": "fort_wall_h", "offset": Vector2(298, -216)},
			{"building": "fort_wall_h", "offset": Vector2(266, -216)},
			{"building": "fort_wall_h", "offset": Vector2(234, -216)},
			{"building": "fort_wall_h", "offset": Vector2(202, -216)},
			{"building": "fort_wall_h", "offset": Vector2(170, -216)},
			{"building": "fort_wall_h", "offset": Vector2(138, -216)},
			{"building": "fort_wall_h", "offset": Vector2(106, -216)},
			{"decor": "decor_plaza_stone", "offset": Vector2(-64, 10), "repeat": Vector2i(3, 2)},
			{"decor": "decor_field", "offset": Vector2(-640, 20), "repeat": Vector2i(2, 3)},
			{"decor": "decor_field_young", "offset": Vector2(-660, -180), "repeat": Vector2i(2, 2)},
			# --- curtain wall, keep and gate ---
			{"building": "fort_keep", "offset": Vector2(0, -250)},
			{"wall_run": true, "from": Vector2(-370, -200), "to": Vector2(-370, 180)},
			{"wall_run": true, "from": Vector2(370, -200), "to": Vector2(370, 180)},
			{"wall_run": true, "from": Vector2(-370, -200), "to": Vector2(-96, -200)},
			{"wall_run": true, "from": Vector2(96, -200), "to": Vector2(370, -200)},
			{"wall_run": true, "from": Vector2(-370, 180), "to": Vector2(-80, 180)},
			{"wall_run": true, "from": Vector2(80, 180), "to": Vector2(370, 180)},
			{"building": "fort_gate", "offset": Vector2(0, 196)},
			{"building": "fort_tower", "offset": Vector2(-370, -216)},
			{"building": "fort_tower", "offset": Vector2(370, -216)},
			# --- civic row, facing the plaza ---
			{"building": "guild_hall", "offset": Vector2(-288, -84)},
			{"building": "town_hall", "offset": Vector2(-155, -84)},
			{"building": "temple", "offset": Vector2(0, -84)},
			{"building": "courthouse", "offset": Vector2(155, -84)},
			{"building": "manor_a", "offset": Vector2(292, -84)},
			# --- market street ---
			{"building": "inn", "offset": Vector2(-288, 24)},
			{"building": "bathhouse", "offset": Vector2(-160, 24)},
			{"building": "well", "offset": Vector2(-60, 24)},
			{"building": "market_stall", "offset": Vector2(60, 24)},
			{"building": "bakery", "offset": Vector2(170, 24)},
			{"building": "manor_b", "offset": Vector2(292, 24)},
			# --- gate street ---
			{"building": "tavern", "offset": Vector2(-292, 124)},
			{"building": "brewery", "offset": Vector2(-190, 124)},
			{"building": "house_wood_a", "offset": Vector2(-95, 124)},
			{"building": "tailor", "offset": Vector2(95, 124)},
			{"building": "granary", "offset": Vector2(198, 124)},
			{"building": "stable", "offset": Vector2(294, 124)},
			# --- mill strip, west of the wall ---
			{"building": "windmill", "offset": Vector2(-480, -160)},
			{"building": "barn", "offset": Vector2(-480, -20)},
			{"building": "farmhouse", "offset": Vector2(-480, 120)},
			{"building": "house_wood_c", "offset": Vector2(-480, 250)},
			# --- garrison yard, east of the wall ---
			{"building": "watchtower", "offset": Vector2(470, -190)},
			{"building": "warehouse", "offset": Vector2(480, -60)},
			{"building": "barracks", "offset": Vector2(480, 90)},
			# --- hamlet along the south road ---
			{"building": "cottage_thatch", "offset": Vector2(-180, 310)},
			{"building": "house_stone_a", "offset": Vector2(-60, 310)},
			{"building": "chapel_small", "offset": Vector2(80, 310)},
			{"building": "smithy", "offset": Vector2(210, 310)},
			{"building": "house_wood_b", "offset": Vector2(330, 310)},
			{"prop": "prop_town_board", "offset": Vector2(-30, 70)},
			{"prop": "prop_fountain", "offset": Vector2(0, 84)},
			{"prop": "prop_lantern_post", "offset": Vector2(-100, 60)},
			{"prop": "prop_lantern_post", "offset": Vector2(100, 60)},
			{"prop": "prop_banner_falkenrath", "offset": Vector2(-100, -190)},
			{"prop": "prop_banner_falkenrath", "offset": Vector2(100, -190)},
			{"prop": "prop_crates", "offset": Vector2(-232, 62)},
			{"prop": "prop_barrel", "offset": Vector2(-214, 68)},
			{"prop": "prop_cart", "offset": Vector2(-120, 62)},
			{"prop": "prop_hay", "offset": Vector2(-420, 10)},
			{"prop": "prop_scarecrow", "offset": Vector2(-620, 70)},
			{"prop": "prop_sign", "offset": Vector2(34, 152)},
		],
		"npcs": [
			{"kind": "elder", "name": "Steward Otto", "offset": Vector2(-30, -40), "steward": true},
			{"kind": "farmer_f", "name": "Liesel", "offset": Vector2(80, -30), "quest_id": "muehlbach_delivery", "trades": true},
			{"kind": "farmer_m", "name": "Jörg", "offset": Vector2(-120, -30), "trades": true},
			{"kind": "farmer_f", "name": "Anna", "offset": Vector2(-60, 92)},
			{"kind": "baker", "name": "Margarete", "offset": Vector2(170, 52), "trades": true},
			{"kind": "tailor", "name": "Sabine", "offset": Vector2(95, 94), "trades": true},
			{"kind": "priest", "name": "Father Konrad", "offset": Vector2(0, -50)},
			{"kind": "innkeeper", "name": "Rosalind", "offset": Vector2(-288, 56), "trades": true},
			{"kind": "scholar", "name": "Magister Veit", "offset": Vector2(155, -40)},
			{"kind": "city_guard", "name": "Watch-Sergeant Emmerich", "offset": Vector2(30, 160)},
			{"kind": "court_lady", "name": "Lady Isolde", "offset": Vector2(292, -40)},
			{"kind": "stablehand", "name": "Cord", "offset": Vector2(294, 82)},
			{"kind": "bard", "name": "Lutz", "offset": Vector2(40, 82)},
			{"kind": "child", "name": "Mina", "offset": Vector2(-140, 86)},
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
			{"decor": "decor_road_dirt", "offset": Vector2(-110, -100), "repeat": Vector2i(2, 1)},
			# pit head row
			{"building": "house_wood_b", "offset": Vector2(-350, -160)},
			{"building": "storehouse", "offset": Vector2(-250, -160)},
			{"building": "mine_entrance", "offset": Vector2(-110, -160)},
			{"building": "watchtower", "offset": Vector2(10, -160)},
			# forge row
			{"building": "house_wood_c", "offset": Vector2(-350, -48)},
			{"building": "house_wood_a", "offset": Vector2(-250, -48)},
			{"building": "smithy", "offset": Vector2(-120, -48)},
			{"building": "brewery", "offset": Vector2(0, -48)},
			# lower row
			{"building": "well", "offset": Vector2(-200, 10)},
			{"building": "market_stall", "offset": Vector2(-350, 64)},
			{"building": "cottage_thatch", "offset": Vector2(-250, 64)},
			{"building": "house_stone_a", "offset": Vector2(-130, 64)},
			{"building": "apothecary", "offset": Vector2(-20, 64)},
			{"prop": "prop_town_board", "offset": Vector2(-60, 10)},
			{"prop": "prop_orecart", "offset": Vector2(-110, -118)},
			{"prop": "prop_orecart", "offset": Vector2(-58, -104)},
			{"prop": "prop_lantern_post", "offset": Vector2(-28, -96)},
			{"prop": "prop_forge_anvil", "offset": Vector2(-70, -28)},
			{"prop": "prop_crates", "offset": Vector2(-172, -88)},
			{"prop": "prop_barrel", "offset": Vector2(-188, -82)},
			{"prop": "prop_rubble", "offset": Vector2(40, 20)},
			{"decor": "decor_scorched", "offset": Vector2(60, 30)},
		],
		"npcs": [
			{"kind": "elder", "name": "Elder Gerhard", "offset": Vector2(-170, -10), "steward": true},
			{"kind": "miner_m", "name": "Klaus", "offset": Vector2(-110, -122), "quest_id": "graufels_ore", "trades": true},
			{"kind": "miner_m", "name": "Bertram", "offset": Vector2(-232, -104)},
			{"kind": "apothecary", "name": "Hedda", "offset": Vector2(-20, 20), "trades": true},
			{"kind": "dwarf_smith", "name": "Torvald", "offset": Vector2(-120, -14), "trades": true},
			{"kind": "mercenary", "name": "Sellsword Ruen", "offset": Vector2(12, -112)},
			{"kind": "beggar", "name": "Ash-Lung Otto", "offset": Vector2(-302, 22)},
			{"kind": "child", "name": "Nele", "offset": Vector2(-62, 34)},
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
			{"building": "fort_wall_h", "offset": Vector2(-280, -206)},
			{"building": "fort_wall_h", "offset": Vector2(-248, -206)},
			{"building": "fort_wall_h", "offset": Vector2(-216, -206)},
			{"building": "fort_wall_h", "offset": Vector2(-184, -206)},
			{"building": "fort_wall_h", "offset": Vector2(-152, -206)},
			{"building": "fort_wall_h", "offset": Vector2(-120, -206)},
			{"building": "fort_wall_h", "offset": Vector2(-88, -206)},
			{"building": "fort_wall_h", "offset": Vector2(280, -206)},
			{"building": "fort_wall_h", "offset": Vector2(248, -206)},
			{"building": "fort_wall_h", "offset": Vector2(216, -206)},
			{"building": "fort_wall_h", "offset": Vector2(184, -206)},
			{"building": "fort_wall_h", "offset": Vector2(152, -206)},
			{"building": "fort_wall_h", "offset": Vector2(120, -206)},
			{"building": "fort_wall_h", "offset": Vector2(88, -206)},
			{"decor": "decor_plaza_stone", "offset": Vector2(-64, 44), "repeat": Vector2i(3, 2)},
			{"decor": "decor_scorched", "offset": Vector2(-330, 300)},
			{"decor": "decor_road_dirt", "offset": Vector2(-420, -80), "repeat": Vector2i(2, 1)},
			# --- curtain wall, keep and gate. The east wall stops at local x 320:
			# past that the region's east cliff band begins. ---
			{"building": "fort_keep", "offset": Vector2(0, -240)},
			{"wall_run": true, "from": Vector2(-320, -190), "to": Vector2(-320, 190)},
			{"wall_run": true, "from": Vector2(320, -190), "to": Vector2(320, 190)},
			{"wall_run": true, "from": Vector2(-320, -190), "to": Vector2(-96, -190)},
			{"wall_run": true, "from": Vector2(96, -190), "to": Vector2(320, -190)},
			{"wall_run": true, "from": Vector2(-320, 190), "to": Vector2(-80, 190)},
			{"wall_run": true, "from": Vector2(80, 190), "to": Vector2(312, 190)},
			{"building": "fort_gate", "offset": Vector2(0, 206)},
			{"building": "fort_tower", "offset": Vector2(-320, -206)},
			{"building": "fort_tower", "offset": Vector2(320, -206)},
			# --- civic row ---
			{"building": "guild_hall", "offset": Vector2(-238, -74)},
			{"building": "town_hall", "offset": Vector2(-119, -74)},
			{"building": "temple", "offset": Vector2(0, -74)},
			{"building": "courthouse", "offset": Vector2(119, -74)},
			{"building": "manor_a", "offset": Vector2(238, -74)},
			# --- market street ---
			{"building": "inn", "offset": Vector2(-238, 34)},
			{"building": "bathhouse", "offset": Vector2(-125, 34)},
			{"building": "well", "offset": Vector2(-40, 34)},
			{"building": "market_stall", "offset": Vector2(45, 34)},
			{"building": "butcher", "offset": Vector2(145, 34)},
			{"building": "manor_b", "offset": Vector2(238, 34)},
			# --- gate street ---
			{"building": "tavern", "offset": Vector2(-238, 134)},
			{"building": "brewery", "offset": Vector2(-140, 134)},
			{"building": "apothecary", "offset": Vector2(95, 134)},
			{"building": "storehouse", "offset": Vector2(190, 134)},
			# --- pit head, forge and garrison, west of the wall ---
			{"building": "mine_entrance", "offset": Vector2(-440, -120)},
			{"building": "smithy", "offset": Vector2(-450, 10)},
			{"building": "watchtower", "offset": Vector2(-450, 150)},
			{"building": "barracks", "offset": Vector2(-450, 290)},
			# --- ore yard, north of the wall (the cliffs close in to the east) ---
			{"building": "bakery", "offset": Vector2(130, -300)},
			{"building": "warehouse", "offset": Vector2(250, -300)},
			# --- hamlet south of the east road ---
			{"building": "stable", "offset": Vector2(-330, 380)},
			{"building": "house_stone_a", "offset": Vector2(-200, 380)},
			{"building": "house_wood_a", "offset": Vector2(-80, 380)},
			{"building": "house_wood_b", "offset": Vector2(60, 380)},
			{"building": "house_wood_c", "offset": Vector2(180, 380)},
			{"building": "cottage_thatch", "offset": Vector2(300, 380)},
			{"prop": "prop_town_board", "offset": Vector2(-20, 90)},
			{"prop": "prop_dwarf_statue", "offset": Vector2(-90, 92)},
			{"prop": "prop_forge_anvil", "offset": Vector2(-398, -8)},
			{"prop": "prop_brazier", "offset": Vector2(-40, -30)},
			{"prop": "prop_brazier", "offset": Vector2(40, -30)},
			{"prop": "prop_orecart", "offset": Vector2(-408, -88)},
			{"prop": "prop_orecart", "offset": Vector2(-372, -66)},
			{"prop": "prop_lantern_post", "offset": Vector2(90, 62)},
			{"prop": "prop_lantern_post", "offset": Vector2(-90, 62)},
			{"prop": "prop_crates", "offset": Vector2(224, 70)},
			{"prop": "prop_barrel", "offset": Vector2(240, 76)},
			{"prop": "prop_banner_drachenstein", "offset": Vector2(-90, -186)},
			{"prop": "prop_banner_drachenstein", "offset": Vector2(90, -186)},
		],
		"npcs": [
			{"kind": "elder", "name": "Steward Wilhelmina", "offset": Vector2(-30, -30), "steward": true},
			{"kind": "miner_m", "name": "Falko", "offset": Vector2(-418, -80), "quest_id": "eisenhort_deep", "trades": true},
			{"kind": "dwarf", "name": "Smith Roderick", "offset": Vector2(-450, 42), "trades": true},
			{"kind": "farmer_f", "name": "Elke", "offset": Vector2(45, 68)},
			{"kind": "butcher", "name": "Ulrich", "offset": Vector2(145, 62), "trades": true},
			{"kind": "apothecary", "name": "Ylva", "offset": Vector2(95, 98), "trades": true},
			{"kind": "innkeeper", "name": "Bertha", "offset": Vector2(-238, 66), "trades": true},
			{"kind": "scholar", "name": "Magister Hollen", "offset": Vector2(119, -30)},
			{"kind": "city_guard", "name": "Watch-Sergeant Gunnar", "offset": Vector2(30, 168)},
			{"kind": "squire", "name": "Squire Detlev", "offset": Vector2(-30, 168)},
			{"kind": "archer", "name": "Marksman Ilka", "offset": Vector2(-450, 194)},
			{"kind": "child", "name": "Toby", "offset": Vector2(-102, 96)},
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
			{"building": "house_stone_a", "offset": Vector2(-260, -210)},
			{"building": "chapel_small", "offset": Vector2(-140, -210)},
			{"building": "house_wood_a", "offset": Vector2(-20, -210)},
			{"building": "market_stall", "offset": Vector2(90, -210)},
			# main street
			{"building": "cottage_thatch", "offset": Vector2(-260, -96)},
			{"building": "town_hall", "offset": Vector2(-120, -96)},
			{"building": "tavern", "offset": Vector2(10, -96)},
			{"building": "house_wood_b", "offset": Vector2(110, -96)},
			# quay row
			{"building": "warehouse", "offset": Vector2(-250, 18)},
			{"building": "fishmonger", "offset": Vector2(-110, 18)},
			{"building": "well", "offset": Vector2(-10, 18)},
			{"building": "dock_house", "offset": Vector2(90, 18)},
			{"building": "dock_house", "offset": Vector2(-170, 105)},
			{"building": "lighthouse", "offset": Vector2(230, 60)},
			{"prop": "prop_town_board", "offset": Vector2(-60, -60)},
			{"prop": "prop_lantern_post", "offset": Vector2(-70, -32)},
			{"prop": "prop_lantern_post", "offset": Vector2(60, -30)},
			{"prop": "prop_fishrack", "offset": Vector2(-124, 52)},
			{"prop": "prop_net", "offset": Vector2(58, 52)},
			{"prop": "prop_barrel", "offset": Vector2(-42, 62)},
			{"prop": "prop_crates", "offset": Vector2(126, 46)},
			{"prop": "prop_mooring_pole", "offset": Vector2(-58, 152)},
			{"prop": "prop_mooring_pole", "offset": Vector2(2, 156)},
			{"prop": "boat_row", "offset": Vector2(-100, 168)},
			{"prop": "boat_sail", "offset": Vector2(60, 200)},
		],
		"npcs": [
			{"kind": "elder", "name": "Elder Wiebke", "offset": Vector2(-95, -56), "steward": true},
			{"kind": "fisher_f", "name": "Marta", "offset": Vector2(-90, 46), "quest_id": "nebelhafen_catch", "trades": true},
			{"kind": "fisher_f", "name": "Ilse", "offset": Vector2(90, 50), "quest_id": "nebelhafen_boat"},
			{"kind": "fishwife", "name": "Brigitta", "offset": Vector2(10, 56), "trades": true},
			{"kind": "sailor", "name": "Milo", "offset": Vector2(-30, 136)},
			{"kind": "innkeeper", "name": "Tove", "offset": Vector2(10, -58), "trades": true},
			{"kind": "priest", "name": "Father Ove", "offset": Vector2(-140, -166)},
			{"kind": "child", "name": "Jannik", "offset": Vector2(-166, 62)},
			{"kind": "beggar", "name": "Salt-Hanne", "offset": Vector2(64, -52)},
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
			{"building": "fort_wall_v", "offset": Vector2(-350, -10)},
			{"building": "fort_wall_v", "offset": Vector2(-350, -74)},
			{"building": "fort_wall_v", "offset": Vector2(-350, -138)},
			{"building": "fort_wall_v", "offset": Vector2(350, -10)},
			{"building": "fort_wall_v", "offset": Vector2(350, -74)},
			{"building": "fort_wall_v", "offset": Vector2(350, -138)},
			{"decor": "decor_plaza_stone", "offset": Vector2(-64, 60), "repeat": Vector2i(3, 1)},
			{"decor": "decor_dock_planks", "offset": Vector2(-100, 170), "repeat": Vector2i(4, 1)},
			{"decor": "decor_canal_edge", "offset": Vector2(180, 172), "repeat": Vector2i(2, 1)},
			# --- curtain wall, keep and gate (north approach) ---
			{"building": "fort_keep", "offset": Vector2(0, -300)},
			{"wall_run": true, "from": Vector2(-350, -190), "to": Vector2(-350, 130)},
			{"wall_run": true, "from": Vector2(350, -190), "to": Vector2(350, 130)},
			{"wall_run": true, "from": Vector2(-350, -190), "to": Vector2(-96, -190)},
			{"wall_run": true, "from": Vector2(96, -190), "to": Vector2(350, -190)},
			{"building": "fort_gate", "offset": Vector2(0, -174)},
			{"building": "fort_tower", "offset": Vector2(-350, 130)},
			{"building": "fort_tower", "offset": Vector2(350, 130)},
			# --- civic row ---
			{"building": "guild_hall", "offset": Vector2(-268, -70)},
			{"building": "town_hall", "offset": Vector2(-140, -70)},
			{"building": "courthouse", "offset": Vector2(110, -70)},
			{"building": "temple", "offset": Vector2(240, -70)},
			# --- market street ---
			{"building": "inn", "offset": Vector2(-268, 40)},
			{"building": "bathhouse", "offset": Vector2(-150, 40)},
			{"building": "well", "offset": Vector2(-60, 40)},
			{"building": "market_stall", "offset": Vector2(70, 40)},
			{"building": "fishmonger", "offset": Vector2(170, 40)},
			{"building": "manor_b", "offset": Vector2(270, 40)},
			# --- quay row ---
			{"building": "tavern", "offset": Vector2(-262, 140)},
			{"building": "warehouse", "offset": Vector2(-165, 140)},
			{"building": "dock_house", "offset": Vector2(-66, 140)},
			{"building": "bakery", "offset": Vector2(70, 140)},
			{"building": "apothecary", "offset": Vector2(180, 140)},
			{"building": "storehouse", "offset": Vector2(274, 140)},
			# --- east headland ---
			{"building": "manor_a", "offset": Vector2(450, -60)},
			{"building": "lighthouse", "offset": Vector2(430, 120)},
			# --- garrison, west of the wall ---
			{"building": "stable", "offset": Vector2(-460, -200)},
			{"building": "barracks", "offset": Vector2(-460, -60)},
			{"building": "watchtower", "offset": Vector2(-460, 90)},
			# --- hamlet on the north road ---
			{"building": "house_wood_c", "offset": Vector2(-350, -390)},
			{"building": "house_stone_a", "offset": Vector2(-230, -390)},
			{"building": "house_wood_a", "offset": Vector2(-110, -390)},
			{"building": "house_wood_b", "offset": Vector2(110, -390)},
			{"building": "cottage_thatch", "offset": Vector2(230, -390)},
			{"prop": "prop_town_board", "offset": Vector2(-25, 80)},
			{"prop": "prop_lantern_post", "offset": Vector2(-100, 80)},
			{"prop": "prop_lantern_post", "offset": Vector2(100, 80)},
			{"prop": "prop_banner_drachenstein", "offset": Vector2(-70, -176)},
			{"prop": "prop_banner_drachenstein", "offset": Vector2(70, -176)},
			{"prop": "prop_fishrack", "offset": Vector2(-122, 108)},
			{"prop": "prop_net", "offset": Vector2(128, 110)},
			{"prop": "prop_barrel", "offset": Vector2(-4, 112)},
			{"prop": "prop_crates", "offset": Vector2(230, 112)},
			{"prop": "prop_mooring_pole", "offset": Vector2(-10, 186)},
			{"prop": "prop_mooring_pole", "offset": Vector2(44, 190)},
			{"prop": "boat_sail", "offset": Vector2(-60, 218)},
			{"prop": "boat_row", "offset": Vector2(76, 208)},
		],
		"npcs": [
			{"kind": "elder", "name": "Steward Henrik", "offset": Vector2(-60, 80), "steward": true},
			{"kind": "fisher_f", "name": "Svenja", "offset": Vector2(70, 80), "quest_id": "seewacht_pirates", "trades": true},
			{"kind": "fisher_f", "name": "Karin", "offset": Vector2(-66, 106)},
			{"kind": "farmer_m", "name": "Dietmar", "offset": Vector2(170, 80)},
			{"kind": "sailor", "name": "Ari", "offset": Vector2(20, 166), "trades": true},
			{"kind": "innkeeper", "name": "Runa", "offset": Vector2(-268, 70), "trades": true},
			{"kind": "fishwife", "name": "Grete", "offset": Vector2(-140, 104), "trades": true},
			{"kind": "city_guard", "name": "Watch-Sergeant Torben", "offset": Vector2(30, -130)},
			{"kind": "priest", "name": "Father Lubbert", "offset": Vector2(240, -28)},
			{"kind": "bard", "name": "Wenzel", "offset": Vector2(110, -28)},
			{"kind": "mercenary", "name": "Sellsword Kord", "offset": Vector2(-262, 108)},
			{"kind": "child", "name": "Sonja", "offset": Vector2(-180, 80)},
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
