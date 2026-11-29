extends Node2D

## Khaz Mordain, the Mountain Hold (DESIGN section 7 / CONTRACTS section 7).
## One scene, four vertically stacked zones carved out of solid rock with the
## cave tileset (same construction as underground.tscn / cave_builder.gd):
##   A. The Great Hall  — pillared dwarven city, King Thorgrim, smith Borin,
##                        market row and the cold Heartfurnace.
##   B/C/D. Deep Roads  — three descending mine levels, gated stairs, magma
##                        valves, enemies that grow nastier with depth, and the
##                        Gorger in the Dark at the very bottom.
## Everything is painted deterministically at runtime in _ready (fixed layout
## tables, no randomness across runs).

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")
const TownRegistry := preload("res://scripts/town/town_registry.gd")
const TownSprites := preload("res://scripts/town/town_sprites.gd")

const SCENE_PATH := "res://scenes/World/khaz_mordain.tscn"
const FARMLANDS_SCENE := "res://scenes/World/farmlands.tscn"
const WORLD_SCENE := "res://scenes/World/World.tscn"
const FARMLANDS_GATE_MARKER := "KhazGateSpawn"

const TOWN_ID := "khaz_mordain"
const QUEST_ID := "cold_anvil"

const TOWN_UI_SCRIPT_PATH := "res://scripts/town/town_ui.gd"
const VILLAGER_SCENE_PATH := "res://scenes/Town/villager_npc.tscn"
const CHIEF_SCENE_PATH := "res://scenes/Town/barbarian_chief.tscn"

const MUSIC_CANDIDATES: Array[String] = [
	"res://music/schmiede_nagel_und_glut.wav",
]
const MUSIC_VOLUME_DB := -15.0

const FIRE_SHEET_PATH := "res://art/Dungeon 1/PNG/fire_animation.png"
const FIRE_CELL := Vector2i(44, 48)

const TILE := 16.0
const GROUND_SRC := 0          # underground_cave atlas: floor rows 0-1
const ROCK_SRC := 2            # rift Ground_rocks atlas: (2,2) = filler rock
const ROCK_TILE := Vector2i(2, 2)

const INTERACTION_DISTANCE := 92.0
const VALVE_SAFE_RADIUS := 300.0
const STAIRS_COOLDOWN := 1.2
const HINT_THROTTLE := 5.0

const SPAWN_TICK := 2.4
const SPAWN_MIN_PLAYER_DISTANCE := 170.0

const DEEP_HORROR_TINT := Color(0.62, 0.44, 0.86, 1.0)
const GORGER_TINT := Color(0.34, 0.24, 0.46, 1.0)
const COLD_FURNACE_TINT := Color(0.52, 0.55, 0.62, 1.0)
const GOLD_TINT := Color(1.0, 0.86, 0.42, 1.0)

# ---------------------------------------------------------------------------
# Deterministic layout tables (cells, 16 px each)
# ---------------------------------------------------------------------------

# Painted bounding box — everything not floor becomes solid rock.
const BOUNDS_MIN := Vector2i(-2, -2)
const BOUNDS_MAX := Vector2i(71, 166)

const HALL_RECTS: Array[Rect2i] = [Rect2i(6, 4, 58, 37)]
# 2x2 rock pillars inside the hall (top-left cells).
const HALL_PILLARS: Array[Vector2i] = [
	Vector2i(16, 12), Vector2i(28, 12), Vector2i(42, 12), Vector2i(54, 12),
	Vector2i(16, 28), Vector2i(28, 28), Vector2i(42, 28), Vector2i(54, 28),
]

const DEEP_B_RECTS: Array[Rect2i] = [
	Rect2i(46, 52, 14, 8),   # entry room (east)
	Rect2i(20, 54, 26, 4),   # long west corridor
	Rect2i(10, 50, 12, 11),  # north-west chamber
	Rect2i(13, 60, 4, 11),   # descending shaft
	Rect2i(10, 70, 17, 9),   # south chamber (valve)
	Rect2i(27, 72, 10, 4),   # east corridor
	Rect2i(36, 69, 10, 10),  # stairs room
]
const DEEP_C_RECTS: Array[Rect2i] = [
	Rect2i(36, 92, 9, 6),    # entry room
	Rect2i(16, 94, 20, 3),   # corridor
	Rect2i(11, 97, 11, 9),   # chamber
	Rect2i(14, 106, 3, 9),   # shaft
	Rect2i(10, 114, 15, 7),  # valve chamber
	Rect2i(25, 116, 13, 3),  # corridor
	Rect2i(38, 113, 8, 8),   # stairs room
]
const DEEP_D_RECTS: Array[Rect2i] = [
	Rect2i(38, 129, 7, 6),   # entry room
	Rect2i(20, 131, 18, 3),  # corridor
	Rect2i(14, 134, 9, 9),   # valve chamber
	Rect2i(16, 143, 3, 8),   # shaft
	Rect2i(12, 150, 11, 6),  # low room
	Rect2i(23, 152, 13, 3),  # corridor east
	Rect2i(36, 145, 17, 15), # Gorger arena
]

# Zone metadata: containment (player.y upper bound), camera limits, darkness.
const ZONES := {
	"hall": {"y_max": 744.0, "limits": Rect2(0, 0, 1120, 700),
		"dark": Color(0.60, 0.56, 0.54, 1.0)},
	"deep_b": {"y_max": 1416.0, "limits": Rect2(0, 800, 1120, 530),
		"dark": Color(0.42, 0.40, 0.44, 1.0)},
	"deep_c": {"y_max": 2008.0, "limits": Rect2(0, 1440, 1120, 550),
		"dark": Color(0.30, 0.29, 0.36, 1.0)},
	"deep_d": {"y_max": 999999.0, "limits": Rect2(0, 2050, 1120, 570),
		"dark": Color(0.21, 0.20, 0.30, 1.0)},
}

# Key world positions (px).
const HALL_GATE_POS := Vector2(560, 648)
const THRONE_POS := Vector2(560, 112)
const THORGRIM_POS := Vector2(500, 152)
const FURNACE_POS := Vector2(560, 336)
const BORIN_POS := Vector2(646, 356)
const STAIRS_A_DOWN := Vector2(1000, 352)
const DEST_B_ARRIVAL := Vector2(840, 900)
const STAIRS_B_UP := Vector2(920, 896)
const DEST_HALL_RETURN := Vector2(944, 352)
const STAIRS_B_DOWN := Vector2(672, 1184)
const DEST_C_ARRIVAL := Vector2(640, 1520)
const STAIRS_C_UP := Vector2(688, 1504)
const DEST_B_RETURN := Vector2(600, 1184)
const STAIRS_C_DOWN := Vector2(672, 1872)
const DEST_D_ARRIVAL := Vector2(656, 2096)
const STAIRS_D_UP := Vector2(688, 2096)
const DEST_C_RETURN := Vector2(616, 1872)
const VALVE_B_POS := Vector2(224, 1184)
const VALVE_C_POS := Vector2(224, 1872)
const VALVE_D_POS := Vector2(288, 2208)
const GORGER_POS := Vector2(704, 2432)
const HAMMER_POS := Vector2(704, 2440)

# Deep-level enemy tables.
const SPAWN_TABLES := {
	"deep_b": {"cap": 6, "level": 6, "scenes": [
		"res://scenes/Enemies/slime1_craftpix.tscn",
		"res://scenes/Enemies/orc1_enemy.tscn"], "tint": Color(1, 1, 1, 1),
		"points": [Vector2(400, 880), Vector2(280, 850), Vector2(230, 1000),
			Vector2(230, 1120), Vector2(350, 1200), Vector2(500, 1190)]},
	"deep_c": {"cap": 7, "level": 9, "scenes": [
		"res://scenes/Enemies/orc2_enemy.tscn",
		"res://scenes/Enemies/orc3_enemy.tscn"], "tint": Color(1, 1, 1, 1),
		"points": [Vector2(500, 1530), Vector2(350, 1520), Vector2(250, 1620),
			Vector2(240, 1750), Vector2(300, 1890), Vector2(450, 1880),
			Vector2(600, 1880)]},
	"deep_d": {"cap": 8, "level": 12, "scenes": [
		"res://scenes/Enemies/orc3_enemy.tscn",
		"res://scenes/Enemies/slime3_craftpix.tscn"], "tint": DEEP_HORROR_TINT,
		"points": [Vector2(500, 2110), Vector2(350, 2110), Vector2(300, 2200),
			Vector2(280, 2320), Vector2(250, 2450), Vector2(350, 2450),
			Vector2(450, 2450), Vector2(560, 2450)]},
}

# --- Bespoke Khaz Mordain structure set (art/Towns/generated/khaz_*.png) ----
# Manifest: tools/townart/manifest_khaz.json — all 50 sprites are placed.
# Two placement modes:
#   * wall structures  -> children of the cliff TileMapLayer, so they draw over
#     the painted rock but UNDER everything ysorted. The player always walks in
#     front of them and they can never block a route: this is how the carved
#     hall street, the processional columns, the great gate and the Deep Road
#     portals are built.
#   * free-standing    -> ysorted sprite + thin base-band StaticBody2D.
const CAPITAL_ART_DIR := "res://art/Towns/generated/"
const CAPITAL_BAND_HEIGHT := 16.0
const CAPITAL_BAND_WIDTH_RATIO := 0.82

const HEARTFURNACE_COLD_ART := "khaz_heartfurnace_cold.png"
const HEARTFURNACE_LIT_ART := "khaz_heartfurnace_lit.png"

## Carved into the hall walls and the Deep Road rock (background, passable).
const HALL_WALL_STRUCTURES := [
	# The head of the hall: King Thorgrim's audience hall and the throne dais.
	["khaz_king_hall.png", Vector2(560, 128)],
	["khaz_throne_dais.png", Vector2(560, 142)],
	# The carved street of hall dwellings along the north wall.
	["khaz_facade_a.png", Vector2(150, 96)],
	["khaz_facade_b.png", Vector2(222, 96)],
	["khaz_facade_c.png", Vector2(298, 96)],
	["khaz_facade_d.png", Vector2(374, 96)],
	["khaz_facade_e.png", Vector2(748, 96)],
	["khaz_facade_f.png", Vector2(818, 96)],
	["khaz_facade_g.png", Vector2(884, 96)],
	["khaz_facade_h.png", Vector2(956, 96)],
	# Columns and arches marking the processional aisle to the throne.
	["khaz_pillar_a.png", Vector2(470, 250)],
	["khaz_pillar_b.png", Vector2(655, 250)],
	["khaz_pillar_c.png", Vector2(470, 420)],
	["khaz_pillar_d.png", Vector2(655, 420)],
	["khaz_arch_a.png", Vector2(470, 578)],
	["khaz_arch_b.png", Vector2(655, 578)],
	# Wall buttresses and the vaulting springing above the street.
	["khaz_buttress.png", Vector2(112, 180)],
	["khaz_buttress.png", Vector2(112, 560)],
	["khaz_buttress.png", Vector2(1008, 180)],
	["khaz_buttress.png", Vector2(1008, 560)],
	["khaz_vault_rib.png", Vector2(190, 22)],
	["khaz_vault_rib.png", Vector2(340, 22)],
	["khaz_vault_rib.png", Vector2(780, 22)],
	["khaz_vault_rib.png", Vector2(930, 22)],
	# The mountain gate at the south entrance — passable, the player walks out.
	["khaz_great_gate.png", Vector2(560, 656)],
	# The grand stair down to the Deep Roads (beside StairsHallToB).
	["khaz_grand_stair.png", Vector2(1000, 340)],
	# Market arcade behind the stall row on the west wall.
	["khaz_market_arcade.png", Vector2(178, 232)],
]

## Free-standing halls and workshops standing on the hall floor (solid).
const HALL_STRUCTURES := [
	# Civic quarter, north-west and north-east of the pillar line.
	["khaz_shrine.png", Vector2(150, 200)],
	["khaz_statue_hall.png", Vector2(355, 200)],
	["khaz_library.png", Vector2(784, 200)],
	# Industrial quarter along the east wall.
	["khaz_forge_a.png", Vector2(720, 250)],
	["khaz_forge_b.png", Vector2(812, 250)],
	["khaz_forge_c.png", Vector2(900, 250)],
	["khaz_smelter.png", Vector2(990, 250)],
	["khaz_forge_d.png", Vector2(720, 560)],
	["khaz_anvil_hall.png", Vector2(820, 560)],
	["khaz_ore_store.png", Vector2(912, 560)],
	["khaz_workshop_a.png", Vector2(988, 560)],
	["khaz_workshop_b.png", Vector2(990, 440)],
	# Civic row along the south wall, either side of the gate aisle.
	["khaz_brewery.png", Vector2(280, 620)],
	["khaz_meadhall.png", Vector2(390, 620)],
	["khaz_barracks.png", Vector2(480, 620)],
	["khaz_bathhouse.png", Vector2(660, 620)],
	["khaz_treasury.png", Vector2(760, 620)],
]

## Free-standing brazier columns lining the aisle (slim solid props).
const HALL_BRAZIER_COLUMNS := [
	Vector2(460, 300), Vector2(668, 300), Vector2(460, 500), Vector2(668, 500),
]

## Deep Road portals, winding heads and rock faces (background, passable).
const DEEP_WALL_STRUCTURES := [
	# Level B — the first descent.
	["khaz_mine_head_a.png", Vector2(780, 840)],
	["khaz_mine_head_b.png", Vector2(200, 830)],
	["khaz_tunnel_mouth_a.png", Vector2(400, 880)],
	["khaz_ore_vein_wall.png", Vector2(180, 900)],
	["khaz_support_frame.png", Vector2(240, 1000)],
	["khaz_support_frame.png", Vector2(240, 1064)],
	["khaz_support_frame.png", Vector2(240, 1128)],
	["khaz_tunnel_mouth_b.png", Vector2(250, 1140)],
	["khaz_ore_vein_wall.png", Vector2(340, 1150)],
	["khaz_tunnel_mouth_c.png", Vector2(640, 1130)],
	# Level C — the deeper workings.
	["khaz_mine_head_c.png", Vector2(620, 1500)],
	["khaz_support_frame.png", Vector2(248, 1740)],
	["khaz_support_frame.png", Vector2(248, 1804)],
	["khaz_ore_vein_wall.png", Vector2(200, 1600)],
	["khaz_ore_vein_wall.png", Vector2(180, 1860)],
	["khaz_cave_in.png", Vector2(330, 1560)],
	# Level D — the dark the Gorger came out of.
	["khaz_support_frame.png", Vector2(280, 2332)],
	["khaz_support_frame.png", Vector2(280, 2396)],
	["khaz_ore_vein_wall.png", Vector2(250, 2180)],
	["khaz_cave_in.png", Vector2(350, 2150)],
	["khaz_cave_in.png", Vector2(240, 2470)],
]

const DWARF_CITIZENS := [
	{"name": "Dagna Kupferzopf", "pos": Vector2(300, 250)},
	{"name": "Rurik Felswart", "pos": Vector2(220, 470)},
	{"name": "Helga Bronzefaust", "pos": Vector2(770, 240)},
	{"name": "Snorri Tiefengraeber", "pos": Vector2(840, 500)},
	{"name": "Katla Goldader", "pos": Vector2(430, 560)},
]

const BORIN_STOCK_BASE := [
	{"id": "medium_heal_potion", "name": "Medium Healing Potion", "buy": 95, "sell": 45},
	{"id": "big_heal_potion", "name": "Big Healing Potion", "buy": 240, "sell": 110},
	{"id": "mana_potion", "name": "Mana Potion", "buy": 38, "sell": 18},
	{"id": "power_tonic", "name": "Power Tonic", "buy": 85, "sell": 40},
]
const BORIN_STOCK_FORGE := [
	{"id": "dungeon_slime_core", "name": "Dungeon Slime Core", "buy": 380, "sell": 190},
	{"id": "bronze_charm", "name": "Bronze Charm", "buy": 420, "sell": 200},
	{"id": "swift_feather", "name": "Swift Feather", "buy": 780, "sell": 380},
]

var _ground_layer: TileMapLayer
var _cliff_layer: TileMapLayer
var _ysort_layer: TileMapLayer
var _player: CharacterBody2D
var _runtime_spawns: Node2D
var _darkness: CanvasModulate
var _light_texture: Texture2D
var _current_zone := "hall"

var _interactives: Array = []       # [{node, callback}]
var _stairs_cooldown_until := 0.0
var _hint_cooldowns: Dictionary = {}
var _transition_busy := false

var _spawn_timer: Timer
var _active_enemies: Dictionary = {}   # zone -> Array[Node2D]
var _spawn_cursor: Dictionary = {}     # zone -> int
var _scene_cursor: Dictionary = {}     # zone -> int

var _furnace_sprite: Sprite2D
var _furnace_light: PointLight2D
var _furnace_fires: Array = []
var _furnace_busy := false
var _gorger: Node2D
var _valve_lights: Dictionary = {}     # "b"/"c"/"d" -> PointLight2D


func _ready() -> void:
	global.transition_scene = false
	global.play_background_music_candidates(MUSIC_CANDIDATES, MUSIC_VOLUME_DB)
	_ground_layer = get_node_or_null("ground") as TileMapLayer
	_cliff_layer = get_node_or_null("cliff") as TileMapLayer
	_ysort_layer = get_node_or_null("ysort") as TileMapLayer
	_player = get_node_or_null("ysort/player") as CharacterBody2D
	_light_texture = _build_light_texture()
	_paint_mountain()
	_build_wall_collision()
	_setup_darkness()
	_ensure_runtime_spawns()
	_build_great_hall()
	_build_deep_roads()
	_setup_stairs_and_gates()
	_setup_player_lantern()
	_apply_pending_spawn_marker()
	_sync_zone_from_player(true)
	_setup_spawn_timer()
	if towns != null:
		towns.mark_visited(TOWN_ID)
	var first_visit := true
	var visited_variant: Variant = global.get("visited_scene_paths")
	if visited_variant is Array:
		first_visit = not (visited_variant as Array).has(SCENE_PATH)
	global.mark_scene_visited(SCENE_PATH)
	if first_visit:
		global.queue_tutorial_text("Khaz Mordain, the Mountain Hold. Braziers burn — but the great forge is silent.")


# ---------------------------------------------------------------------------
# Terrain painting (deterministic — fixed tables, hash-picked floor variants)
# ---------------------------------------------------------------------------

func _floor_cells() -> Dictionary:
	var cells: Dictionary = {}
	for rect_list: Array in [HALL_RECTS, DEEP_B_RECTS, DEEP_C_RECTS, DEEP_D_RECTS]:
		for rect in rect_list:
			var r := rect as Rect2i
			for y in range(r.position.y, r.position.y + r.size.y):
				for x in range(r.position.x, r.position.x + r.size.x):
					cells[Vector2i(x, y)] = true
	for pillar in HALL_PILLARS:
		for dy in range(2):
			for dx in range(2):
				cells.erase(pillar + Vector2i(dx, dy))
	return cells


func _floor_variant(cell: Vector2i) -> Vector2i:
	# Deterministic pseudo-random pick from the cave floor tiles (rows 0-1).
	var h := absi((cell.x * 73856093) ^ (cell.y * 19349663)) % 100
	if h < 70:
		return Vector2i(0, 0)
	elif h < 78:
		return Vector2i(1, 0)
	elif h < 85:
		return Vector2i(3, 0)
	elif h < 92:
		return Vector2i(2, 1)
	elif h < 97:
		return Vector2i(5, 1)
	return Vector2i(4, 1)


func _paint_mountain() -> void:
	if _ground_layer == null or _cliff_layer == null or _ysort_layer == null:
		push_warning("khaz_mordain: missing TileMapLayers, cannot paint")
		return
	_ground_layer.clear()
	_cliff_layer.clear()
	_ysort_layer.clear()
	var floors := _floor_cells()
	for y in range(BOUNDS_MIN.y, BOUNDS_MAX.y + 1):
		for x in range(BOUNDS_MIN.x, BOUNDS_MAX.x + 1):
			var cell := Vector2i(x, y)
			if floors.has(cell):
				_ground_layer.set_cell(cell, GROUND_SRC, _floor_variant(cell))
			else:
				_cliff_layer.set_cell(cell, ROCK_SRC, ROCK_TILE)


## Merged horizontal RectangleShape2D runs on one StaticBody2D, built from
## every rock cell that touches carved floor (cave_builder technique).
func _build_wall_collision() -> void:
	if _cliff_layer == null:
		return
	var floors := _floor_cells()
	var border: Dictionary = {}
	for cell_variant in floors.keys():
		var cell := cell_variant as Vector2i
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var neighbor := cell + Vector2i(dx, dy)
				if not floors.has(neighbor):
					border[neighbor] = true
	var wall_body := StaticBody2D.new()
	wall_body.name = "MountainWallCollision"
	wall_body.collision_layer = PHYSICS_LAYERS.WORLD
	wall_body.collision_mask = PHYSICS_LAYERS.PLAYER | PHYSICS_LAYERS.ACTORS
	add_child(wall_body)
	var rows: Dictionary = {}
	for cell_variant in border.keys():
		var cell := cell_variant as Vector2i
		if not rows.has(cell.y):
			rows[cell.y] = []
		(rows[cell.y] as Array).append(cell.x)
	for y_value in rows.keys():
		var xs: Array = rows[y_value]
		xs.sort()
		var start_x := int(xs[0])
		var previous_x := start_x
		for index in range(1, xs.size() + 1):
			var current_x := int(xs[index]) if index < xs.size() else previous_x + 2
			if current_x == previous_x + 1:
				previous_x = current_x
				continue
			_add_wall_segment(wall_body, start_x, previous_x, int(y_value))
			start_x = current_x
			previous_x = current_x


func _add_wall_segment(body: StaticBody2D, start_x: int, end_x: int, y_value: int) -> void:
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(float(end_x - start_x + 1) * TILE, TILE)
	shape.shape = rectangle
	shape.position = Vector2((float(start_x + end_x + 1) * 0.5) * TILE, (float(y_value) + 0.5) * TILE)
	body.add_child(shape)


# ---------------------------------------------------------------------------
# Darkness + lights
# ---------------------------------------------------------------------------

func _setup_darkness() -> void:
	_darkness = CanvasModulate.new()
	_darkness.name = "MountainDarkness"
	_darkness.color = (ZONES["hall"] as Dictionary).get("dark", Color.WHITE)
	add_child(_darkness)


func _build_light_texture() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	return texture


func _make_light(pos: Vector2, color: Color, energy: float, light_scale: float, parent: Node = null) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = _light_texture
	light.color = color
	light.energy = energy
	light.texture_scale = light_scale
	light.position = pos
	((parent if parent != null else self) as Node).add_child(light)
	return light


func _setup_player_lantern() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _player.get_node_or_null("MinersLantern") != null:
		return
	var lantern := PointLight2D.new()
	lantern.name = "MinersLantern"
	lantern.texture = _light_texture
	lantern.color = Color(1.0, 0.87, 0.66, 1.0)
	lantern.energy = 0.85
	lantern.texture_scale = 1.6
	lantern.position = Vector2(0, -10)
	_player.add_child(lantern)


# ---------------------------------------------------------------------------
# Sprite / prop helpers (all Towns art loaded defensively)
# ---------------------------------------------------------------------------

func _load_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		push_warning("khaz_mordain: missing texture %s" % path)
		return null
	return load(path) as Texture2D


func _add_decor(decor_id: String, pos: Vector2, tint: Color = Color.WHITE, repeat: Vector2i = Vector2i(1, 1)) -> void:
	if _ground_layer == null:
		return
	var texture := _load_texture(TownRegistry.decor_texture_path(decor_id))
	if texture == null:
		return
	var size := texture.get_size()
	for iy in range(repeat.y):
		for ix in range(repeat.x):
			var sprite := Sprite2D.new()
			sprite.texture = texture
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.modulate = tint
			sprite.position = pos + Vector2(size.x * float(ix), size.y * float(iy))
			_ground_layer.add_child(sprite)


## Ysorted prop; optional footprint makes it solid, optional light config
## {color, energy, scale, offset} attaches a PointLight2D.
func _add_prop(prop_id: String, pos: Vector2, tint: Color = Color.WHITE, light: Dictionary = {}) -> Node2D:
	var texture := _load_texture(TownRegistry.prop_texture_path(prop_id))
	if texture == null:
		return null
	var def: Dictionary = TownRegistry.PROP_DEFS.get(prop_id, {})
	var root: Node2D
	var footprint_variant: Variant = def.get("footprint")
	if footprint_variant is Rect2:
		var body := StaticBody2D.new()
		body.collision_layer = PHYSICS_LAYERS.WORLD
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		var footprint := footprint_variant as Rect2
		rect.size = footprint.size
		shape.shape = rect
		shape.position = footprint.position + footprint.size * 0.5
		body.add_child(shape)
		root = body
	else:
		root = Node2D.new()
	root.name = "Prop_%s" % prop_id
	root.position = pos
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate = tint
	sprite.offset = Vector2(0, -texture.get_size().y * 0.5)
	root.add_child(sprite)
	if not light.is_empty():
		_make_light(Vector2(0, float(light.get("offset", -14.0))),
			light.get("color", Color(1.0, 0.72, 0.4, 1.0)) as Color,
			float(light.get("energy", 1.1)), float(light.get("scale", 0.9)), root)
	if _ysort_layer != null:
		_ysort_layer.add_child(root)
	else:
		add_child(root)
	return root


func _add_brazier(pos: Vector2, light_scale: float = 0.9) -> void:
	_add_prop("prop_brazier", pos, Color.WHITE,
		{"color": Color(1.0, 0.68, 0.34, 1.0), "energy": 1.25, "scale": light_scale, "offset": -18.0})


# --- Bespoke capital structures --------------------------------------------

func _capital_texture(file_name: String) -> Texture2D:
	var path := CAPITAL_ART_DIR + file_name
	if not ResourceLoader.exists(path):
		push_warning("khaz_mordain: missing capital sprite %s" % path)
		return null
	var texture := load(path) as Texture2D
	if texture == null:
		push_warning("khaz_mordain: capital sprite %s failed to load" % path)
	return texture


## Thin solid band along the bottom edge of a bespoke sprite (its stone base).
func _capital_band(size: Vector2) -> Rect2:
	var band_width := maxf(8.0, size.x * CAPITAL_BAND_WIDTH_RATIO)
	return Rect2(-band_width * 0.5, -CAPITAL_BAND_HEIGHT, band_width, CAPITAL_BAND_HEIGHT)


## Structure carved into the rock: a bottom-centre anchored sprite parented to
## the cliff layer, so it draws over the painted rock but under every ysorted
## actor. No body — the mountain wall collision already stands where it stands,
## and gates/arches built this way stay walkable.
func _add_wall_structure(file_name: String, feet_pos: Vector2, tint: Color = Color.WHITE) -> Sprite2D:
	var texture := _capital_texture(file_name)
	if texture == null:
		return null
	var parent: Node = _cliff_layer
	if parent == null:
		parent = _ground_layer
	if parent == null:
		parent = self
	var sprite := Sprite2D.new()
	sprite.name = "Carved_%s" % file_name.get_basename()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.position = feet_pos
	sprite.modulate = tint
	parent.add_child(sprite)
	return sprite


## Free-standing bespoke structure on the hall floor: ysorted sprite plus a
## thin base-band StaticBody2D so the player cannot walk through it.
func _add_capital_structure(file_name: String, feet_pos: Vector2, solid: bool = true,
		tint: Color = Color.WHITE, band_override: Rect2 = Rect2()) -> StaticBody2D:
	var texture := _capital_texture(file_name)
	if texture == null:
		return null
	var body := StaticBody2D.new()
	body.name = "Khaz_%s" % file_name.get_basename()
	body.position = feet_pos
	body.collision_layer = PHYSICS_LAYERS.WORLD
	body.collision_mask = 0
	var sprite := Sprite2D.new()
	sprite.name = "sprite"
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.modulate = tint
	body.add_child(sprite)
	if solid:
		var footprint := band_override
		if footprint.size == Vector2.ZERO:
			footprint = _capital_band(Vector2(texture.get_width(), texture.get_height()))
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = footprint.size
		shape.shape = rect
		shape.position = footprint.position + footprint.size * 0.5
		body.add_child(shape)
	if _ysort_layer != null:
		_ysort_layer.add_child(body)
	else:
		add_child(body)
	return body


# ---------------------------------------------------------------------------
# Zone A — The Great Hall
# ---------------------------------------------------------------------------

func _build_great_hall() -> void:
	# Gold-inlaid processional aisle: plaza stone spine + royal carpet.
	_add_decor("decor_plaza_stone", Vector2(528, 96), Color(0.95, 0.9, 0.75, 1.0), Vector2i(1, 9))
	_add_decor("decor_carpet_red", Vector2(544, 128), Color.WHITE, Vector2i(2, 15))
	_add_decor("decor_plaza_stone", Vector2(464, 272), GOLD_TINT, Vector2i(1, 3))
	_add_decor("decor_plaza_stone", Vector2(624, 272), GOLD_TINT, Vector2i(1, 3))
	# Throne dais.
	_add_prop("prop_throne", THRONE_POS, GOLD_TINT)
	_add_prop("prop_banner_drachenstein", Vector2(480, 100), Color(0.9, 0.75, 0.4, 1.0))
	_add_prop("prop_banner_drachenstein", Vector2(640, 100), Color(0.9, 0.75, 0.4, 1.0))
	# Dwarf statues flanking the aisle.
	for statue_pos in [Vector2(480, 208), Vector2(640, 208), Vector2(480, 470), Vector2(640, 470)]:
		_add_prop("prop_dwarf_statue", statue_pos as Vector2, Color(0.95, 0.92, 0.8, 1.0))
	# Braziers with glow on the pillar line.
	for brazier_pos in [Vector2(250, 200), Vector2(250, 460), Vector2(440, 130),
			Vector2(680, 130), Vector2(870, 200), Vector2(870, 460),
			Vector2(440, 590), Vector2(680, 590), Vector2(330, 350), Vector2(790, 350)]:
		_add_brazier(brazier_pos as Vector2, 1.0)
	# Market row along the west wall (BUILDING_DEFS entry -> footprint collision).
	for stall_pos in [Vector2(190, 260), Vector2(190, 340), Vector2(190, 420)]:
		_add_building_sprite("market_stall", stall_pos as Vector2)
	_add_prop("prop_crates", Vector2(150, 480))
	_add_prop("prop_barrel", Vector2(170, 490))
	_add_prop("prop_cart", Vector2(250, 530))
	_add_prop("prop_forge_anvil", Vector2(614, 366))
	# The bespoke carved hold: wall street, columns, gate, halls and forges.
	_build_carved_hall()
	# The cold Heartfurnace.
	_build_heartfurnace()
	# Court and citizens.
	_spawn_custom_npc("dwarf", "King Thorgrim Steinbart", THORGRIM_POS, Callable(self, "_open_thorgrim_dialogue"))
	_spawn_custom_npc("dwarf", "Borin Stahlhammer", BORIN_POS, Callable(self, "_open_borin_dialogue"))
	_spawn_dwarf_citizens()
	_setup_farmlands_gate()


func _add_building_sprite(building_id: String, pos: Vector2, tint: Color = Color.WHITE, sprite_scale: float = 1.0) -> StaticBody2D:
	var texture := _load_texture(TownRegistry.building_texture_path(building_id))
	if texture == null:
		return null
	var def: Dictionary = TownRegistry.BUILDING_DEFS.get(building_id, {})
	var body := StaticBody2D.new()
	body.name = "Building_%s" % building_id
	body.position = pos
	body.collision_layer = PHYSICS_LAYERS.WORLD
	body.collision_mask = 0
	var sprite := Sprite2D.new()
	sprite.name = "sprite"
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate = tint
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.offset = Vector2(0, -texture.get_size().y * 0.5)
	body.add_child(sprite)
	var footprint_variant: Variant = def.get("footprint")
	if footprint_variant is Rect2:
		var footprint := footprint_variant as Rect2
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = footprint.size * sprite_scale
		shape.shape = rect
		shape.position = (footprint.position + footprint.size * 0.5) * sprite_scale
		body.add_child(shape)
	if _ysort_layer != null:
		_ysort_layer.add_child(body)
	else:
		add_child(body)
	return body


## The carved hold itself: the wall street, the processional columns, the great
## gate, the civic halls and the industrial quarter. Placed before the
## Heartfurnace so the furnace ysorts against them normally.
func _build_carved_hall() -> void:
	for entry_variant in HALL_WALL_STRUCTURES:
		var entry := entry_variant as Array
		_add_wall_structure(String(entry[0]), entry[1] as Vector2)
	for entry_variant in HALL_STRUCTURES:
		var entry := entry_variant as Array
		_add_capital_structure(String(entry[0]), entry[1] as Vector2, true)
	# Free-standing brazier columns: slim bases so the aisle stays wide open.
	for column_pos in HALL_BRAZIER_COLUMNS:
		_add_capital_structure("khaz_brazier_great.png", column_pos as Vector2, true,
			Color.WHITE, Rect2(-10.0, -10.0, 20.0, 10.0))


func _build_heartfurnace() -> void:
	# The Heartfurnace has a matched cold/lit pair of sprites (alpha-identical,
	# so relighting is a straight texture swap in _apply_furnace_lit_visuals).
	var cold := _capital_texture(HEARTFURNACE_COLD_ART)
	var body: StaticBody2D = null
	if cold != null:
		body = _add_capital_structure(HEARTFURNACE_COLD_ART, FURNACE_POS, true)
	else:
		body = _add_building_sprite("smithy", FURNACE_POS, Color.WHITE, 1.5)
	if body == null:
		return
	body.name = "Heartfurnace"
	_furnace_sprite = body.get_node_or_null("sprite") as Sprite2D
	_furnace_light = _make_light(Vector2(0, -40), Color(1.0, 0.6, 0.28, 1.0), 0.0, 1.8, body)
	if _quest_flag("forge_relit"):
		_apply_furnace_lit_visuals(true)
	elif _furnace_sprite != null:
		# The bespoke cold sprite is already dead grey; only the placeholder
		# smithy fallback needs the cold tint painted on.
		_furnace_sprite.modulate = Color.WHITE if cold != null else COLD_FURNACE_TINT
	var trigger := _make_trigger_area("HeartfurnaceTrigger", FURNACE_POS + Vector2(0, 26), 40.0)
	trigger.body_entered.connect(_on_furnace_touched)


func _spawn_dwarf_citizens() -> void:
	if not ResourceLoader.exists(VILLAGER_SCENE_PATH):
		push_warning("khaz_mordain: villager_npc.tscn missing, no citizens")
		return
	var scene := load(VILLAGER_SCENE_PATH) as PackedScene
	if scene == null:
		return
	for entry_variant in DWARF_CITIZENS:
		var entry := entry_variant as Dictionary
		var villager := scene.instantiate() as CharacterBody2D
		if villager == null:
			continue
		villager.position = entry.get("pos", Vector2.ZERO)
		if _ysort_layer != null:
			_ysort_layer.add_child(villager)
		else:
			add_child(villager)
		if villager.has_method("configure"):
			villager.call("configure", TOWN_ID, "dwarf", String(entry.get("name", "Dwarf")), "", villager.position)


func _setup_farmlands_gate() -> void:
	var gate := _make_trigger_area("FarmlandsGate", HALL_GATE_POS, 24.0)
	gate.body_entered.connect(_on_farmlands_gate_entered)
	_add_prop("prop_lantern_post", HALL_GATE_POS + Vector2(-48, 0), Color.WHITE,
		{"color": Color(1.0, 0.8, 0.5, 1.0), "energy": 0.9, "scale": 0.8, "offset": -32.0})
	_add_prop("prop_lantern_post", HALL_GATE_POS + Vector2(48, 0), Color.WHITE,
		{"color": Color(1.0, 0.8, 0.5, 1.0), "energy": 0.9, "scale": 0.8, "offset": -32.0})
	_add_prop("prop_sign", HALL_GATE_POS + Vector2(-24, -14))


func _on_farmlands_gate_entered(body: Node2D) -> void:
	if _transition_busy or body == null or body.name != "player":
		return
	_transition_busy = true
	if ResourceLoader.exists(FARMLANDS_SCENE):
		global.queue_scene_spawn_marker(FARMLANDS_SCENE, FARMLANDS_GATE_MARKER)
		global.transition_with_loading(FARMLANDS_SCENE, "Leaving the Mountain Hold")
	else:
		global.transition_with_loading(WORLD_SCENE, "Leaving the Mountain Hold")


# ---------------------------------------------------------------------------
# Zones B/C/D — the Deep Roads
# ---------------------------------------------------------------------------

func _build_deep_roads() -> void:
	# Bespoke winding heads, tunnel portals, pit props and ore faces carved into
	# the Deep Road rock (background sprites — every descent stays walkable).
	for entry_variant in DEEP_WALL_STRUCTURES:
		var entry := entry_variant as Array
		_add_wall_structure(String(entry[0]), entry[1] as Vector2)
	# Level B dressing.
	_add_building_sprite("mine_entrance", Vector2(872, 848))
	_add_prop("prop_orecart", Vector2(300, 890))
	_add_prop("prop_orecart", Vector2(210, 940))
	_add_prop("prop_crates", Vector2(930, 930))
	_add_prop("prop_barrel", Vector2(950, 940))
	_add_brazier(Vector2(820, 870))
	_add_brazier(Vector2(240, 890))
	_add_brazier(Vector2(230, 1150))
	_add_brazier(Vector2(660, 1140))
	_add_decor("decor_scorched", VALVE_B_POS + Vector2(-24, -16))
	# Level C dressing.
	_add_prop("prop_orecart", Vector2(300, 1600))
	_add_prop("prop_crates", Vector2(680, 1540))
	_add_brazier(Vector2(600, 1530))
	_add_brazier(Vector2(250, 1560))
	_add_brazier(Vector2(230, 1840))
	_add_brazier(Vector2(660, 1830))
	_add_decor("decor_scorched", VALVE_C_POS + Vector2(-24, -16))
	# Level D dressing.
	_add_prop("prop_orecart", Vector2(560, 2120))
	_add_prop("prop_rubble", Vector2(340, 2140))
	_add_prop("prop_rubble", Vector2(250, 2480))
	_add_brazier(Vector2(620, 2080))
	_add_brazier(Vector2(320, 2180))
	_add_decor("decor_scorched", VALVE_D_POS + Vector2(-24, -16))
	_add_decor("decor_scorched", GORGER_POS + Vector2(-60, -40))
	_add_decor("decor_scorched", GORGER_POS + Vector2(20, 20))
	# Gorger arena braziers (the fight is lit).
	for arena_brazier in [Vector2(600, 2360), Vector2(816, 2360), Vector2(600, 2520), Vector2(816, 2520)]:
		_add_brazier(arena_brazier as Vector2, 1.15)
	# Magma valves.
	_setup_valve("b", VALVE_B_POS, 1)
	_setup_valve("c", VALVE_C_POS, 2)
	_setup_valve("d", VALVE_D_POS, 3)
	# Boss trigger + hammer restore.
	var arena_trigger := _make_trigger_area("GorgerArenaTrigger", GORGER_POS, 150.0)
	arena_trigger.body_entered.connect(_on_arena_entered)
	if _quest_flag("gorger_defeated") and not _quest_flag("hammer_taken"):
		_spawn_hammer_pickup()


func _make_trigger_area(area_name: String, pos: Vector2, radius: float) -> Area2D:
	var area := Area2D.new()
	area.name = area_name
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = PHYSICS_LAYERS.PLAYER
	area.monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	area.add_child(shape)
	add_child(area)
	return area


# --- Stairs -----------------------------------------------------------------

func _setup_stairs_and_gates() -> void:
	_add_stairs("StairsHallToB", STAIRS_A_DOWN, DEST_B_ARRIVAL, "deep_b",
		Callable(self, "_gate_quest_accepted"),
		"The Deep Roads are sealed by King Thorgrim's order. Speak with the King.")
	_add_stairs("StairsBToHall", STAIRS_B_UP, DEST_HALL_RETURN, "hall", Callable(), "")
	_add_stairs("StairsBToC", STAIRS_B_DOWN, DEST_C_ARRIVAL, "deep_c",
		Callable(self, "_gate_valve_b"),
		"Cold iron bars the descent. The first magma valve must flow again.")
	_add_stairs("StairsCToB", STAIRS_C_UP, DEST_B_RETURN, "deep_b", Callable(), "")
	_add_stairs("StairsCToD", STAIRS_C_DOWN, DEST_D_ARRIVAL, "deep_d",
		Callable(self, "_gate_valve_c"),
		"The lift chains are frozen stiff. Restore the second magma valve first.")
	_add_stairs("StairsDToC", STAIRS_D_UP, DEST_C_RETURN, "deep_c", Callable(), "")
	# Mark stairs visually.
	_add_prop("prop_lantern_post", STAIRS_A_DOWN + Vector2(0, -20), Color.WHITE,
		{"color": Color(0.65, 0.8, 1.0, 1.0), "energy": 0.9, "scale": 0.8, "offset": -32.0})
	_add_prop("prop_lantern_post", STAIRS_B_DOWN + Vector2(0, -20), Color.WHITE,
		{"color": Color(0.65, 0.8, 1.0, 1.0), "energy": 0.9, "scale": 0.8, "offset": -32.0})
	_add_prop("prop_lantern_post", STAIRS_C_DOWN + Vector2(0, -20), Color.WHITE,
		{"color": Color(0.65, 0.8, 1.0, 1.0), "energy": 0.9, "scale": 0.8, "offset": -32.0})


func _add_stairs(stairs_name: String, pos: Vector2, dest: Vector2, dest_zone: String, gate: Callable, locked_text: String) -> void:
	var area := _make_trigger_area(stairs_name, pos, 20.0)
	area.body_entered.connect(_on_stairs_entered.bind(stairs_name, dest, dest_zone, gate, locked_text))


func _on_stairs_entered(body: Node2D, stairs_name: String, dest: Vector2, dest_zone: String, gate: Callable, locked_text: String) -> void:
	if body == null or body.name != "player":
		return
	var now := _now()
	if now < _stairs_cooldown_until:
		return
	if gate.is_valid() and not bool(gate.call()):
		_throttled_hint(stairs_name, locked_text)
		return
	_stairs_cooldown_until = now + STAIRS_COOLDOWN
	if _player != null and is_instance_valid(_player):
		_player.global_position = dest
		_player.set("velocity", Vector2.ZERO)
	_enter_zone(dest_zone)


func _gate_quest_accepted() -> bool:
	return _quest_flag("accepted") or _quest_flag("completed")


func _gate_valve_b() -> bool:
	return _quest_flag("valve_b")


func _gate_valve_c() -> bool:
	return _quest_flag("valve_c")


func _enter_zone(zone: String) -> void:
	if not ZONES.has(zone):
		return
	_current_zone = zone
	var config := ZONES[zone] as Dictionary
	var limits := config.get("limits", Rect2(0, 0, 1120, 700)) as Rect2
	var camera := _find_player_camera()
	if camera != null:
		camera.limit_left = int(limits.position.x)
		camera.limit_top = int(limits.position.y)
		camera.limit_right = int(limits.position.x + limits.size.x)
		camera.limit_bottom = int(limits.position.y + limits.size.y)
		camera.reset_smoothing()
	if _darkness != null:
		var tween := create_tween()
		tween.tween_property(_darkness, "color", config.get("dark", Color.WHITE) as Color, 0.6)


func _find_player_camera() -> Camera2D:
	if _player == null or not is_instance_valid(_player):
		return null
	for child in _player.get_children():
		if child is Camera2D:
			return child as Camera2D
	return null


func _sync_zone_from_player(instant: bool) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var y := _player.global_position.y
	var zone := "deep_d"
	for zone_name in ["hall", "deep_b", "deep_c"]:
		if y < float((ZONES[zone_name] as Dictionary).get("y_max", 0.0)):
			zone = zone_name
			break
	_enter_zone(zone)
	if instant and _darkness != null:
		_darkness.color = (ZONES[zone] as Dictionary).get("dark", Color.WHITE)


func _apply_pending_spawn_marker() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var marker_name := global.consume_scene_spawn_marker(String(scene_file_path))
	if marker_name.is_empty():
		return
	var marker := find_child(marker_name, true, false) as Node2D
	if marker != null:
		_player.global_position = marker.global_position
		_player.set("velocity", Vector2.ZERO)


# --- Magma valves -----------------------------------------------------------

func _setup_valve(valve_key: String, pos: Vector2, ordinal: int) -> void:
	_add_prop("prop_forge_anvil", pos + Vector2(0, -6), Color(0.75, 0.8, 0.95, 1.0))
	var light := _make_light(pos + Vector2(0, -10), Color(1.0, 0.42, 0.16, 1.0), 0.0, 1.3)
	_valve_lights[valve_key] = light
	if _quest_flag("valve_%s" % valve_key):
		light.energy = 1.4
	var area := _make_trigger_area("MagmaValve_%s" % valve_key, pos, 26.0)
	area.body_entered.connect(_on_valve_touched.bind(valve_key, pos, ordinal))


func _on_valve_touched(body: Node2D, valve_key: String, pos: Vector2, ordinal: int) -> void:
	if body == null or body.name != "player":
		return
	var flag := "valve_%s" % valve_key
	if _quest_flag(flag):
		return
	if not _gate_quest_accepted():
		_throttled_hint(flag, "A great valve wheel, seized by frost. It means nothing to you — yet.")
		return
	if _enemies_near(pos, VALVE_SAFE_RADIUS):
		_throttled_hint(flag, "Fog-spawn press too close! Clear them before working the valve.")
		return
	_set_quest_flag(flag, true)
	var light_variant: Variant = _valve_lights.get(valve_key)
	if light_variant is PointLight2D and is_instance_valid(light_variant):
		var tween := create_tween()
		tween.tween_property(light_variant, "energy", 1.4, 1.0)
	var done := _valve_count()
	global.queue_tutorial_text("The magma valve grinds open — molten light seeps back into the channel! (%d/3)" % done)
	if done >= 3:
		global.queue_tutorial_text("All three veins flow again. Only the deepest chamber still breathes cold.")


func _valve_count() -> int:
	var count := 0
	for valve_key in ["valve_b", "valve_c", "valve_d"]:
		if _quest_flag(valve_key):
			count += 1
	return count


func _enemies_near(pos: Vector2, radius: float) -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	var radius_sq := radius * radius
	for node in tree.get_nodes_in_group("damageable_enemy"):
		var enemy := node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue
		if enemy.global_position.distance_squared_to(pos) <= radius_sq:
			return true
	return false


# --- The Gorger in the Dark -------------------------------------------------

func _on_arena_entered(body: Node2D) -> void:
	if body == null or body.name != "player":
		return
	if _quest_flag("gorger_defeated"):
		return
	if _gorger != null and is_instance_valid(_gorger):
		return
	_spawn_gorger()


func _spawn_gorger() -> void:
	if not ResourceLoader.exists(CHIEF_SCENE_PATH):
		push_warning("khaz_mordain: barbarian_chief.tscn missing, Gorger cannot spawn")
		return
	var scene := load(CHIEF_SCENE_PATH) as PackedScene
	if scene == null:
		return
	var boss := scene.instantiate() as Node2D
	if boss == null:
		return
	boss.name = "GorgerInTheDark"
	# Exported chief stats overridden before add_child so _ready applies them.
	boss.set("barbarian_base_health", 5600)
	boss.set("barbarian_base_attack", 90)
	boss.set("barbarian_base_defense", 20)
	boss.set("barbarian_speed", 58.0)
	boss.set("barbarian_xp_reward", 2500)
	boss.set("barbarian_coin_reward", 300)
	boss.position = GORGER_POS
	_ensure_runtime_spawns()
	_runtime_spawns.add_child(boss)
	boss.modulate = GORGER_TINT
	boss.scale = Vector2(1.3, 1.3)
	var label := Label.new()
	label.text = "Gorger in the Dark"
	label.position = Vector2(-70, -58)
	label.size = Vector2(140, 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(0.85, 0.7, 1.0, 1.0))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	boss.add_child(label)
	if boss.has_signal("died"):
		boss.connect("died", _on_gorger_died)
	_gorger = boss
	global.queue_tutorial_text("Something vast uncoils in the dark. The Gorger has your scent!")


func _on_gorger_died(_victim: Node, _killer: Node) -> void:
	_set_quest_flag("gorger_defeated", true)
	_gorger = null
	global.queue_tutorial_text("The Gorger collapses into cold ash. Something gleams in its hoard...")
	_spawn_hammer_pickup()


func _spawn_hammer_pickup() -> void:
	var pickup := _make_trigger_area("HammerOfTheFirstForge", HAMMER_POS, 22.0)
	var texture := _load_texture(TownRegistry.prop_texture_path("prop_forge_anvil"))
	if texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.modulate = GOLD_TINT
		sprite.offset = Vector2(0, -texture.get_size().y * 0.5)
		pickup.add_child(sprite)
	_make_light(Vector2(0, -8), Color(1.0, 0.85, 0.4, 1.0), 1.3, 0.8, pickup)
	pickup.body_entered.connect(_on_hammer_touched.bind(pickup))


func _on_hammer_touched(body: Node2D, pickup: Area2D) -> void:
	if body == null or body.name != "player":
		return
	if _quest_flag("hammer_taken"):
		return
	_set_quest_flag("hammer_taken", true)
	if pickup != null and is_instance_valid(pickup):
		pickup.queue_free()
	global.queue_tutorial_text("You recover the Hammer of the First Forge! Return it to the Heartfurnace.")


# ---------------------------------------------------------------------------
# Heartfurnace interaction + relight cutscene
# ---------------------------------------------------------------------------

func _on_furnace_touched(body: Node2D) -> void:
	if body == null or body.name != "player" or _furnace_busy:
		return
	if _quest_flag("forge_relit"):
		return
	if not _quest_flag("accepted"):
		_throttled_hint("furnace", "The Heartfurnace of Khaz Mordain — cold as a tomb. The King watches it in silence.")
		return
	if not _quest_flag("hammer_taken"):
		if _valve_count() >= 3:
			_throttled_hint("furnace", "The veins flow, but the fire needs the Hammer of the First Forge — taken into the deepest dark.")
		else:
			_throttled_hint("furnace", "No heat answers. The magma valves below must be opened first.")
		return
	_relight_heartfurnace()


func _relight_heartfurnace() -> void:
	_furnace_busy = true
	global.queue_tutorial_text("You set the Hammer of the First Forge upon the anvil...")
	await get_tree().create_timer(1.0).timeout
	_apply_furnace_lit_visuals(false)
	await get_tree().create_timer(1.4).timeout
	global.queue_tutorial_text("The Heartfurnace ROARS back to life! Molten gold light floods the hall!")
	_set_quest_flag("forge_relit", true)
	if towns != null:
		towns.complete_quest(TOWN_ID, QUEST_ID)
		towns.add_reputation(TOWN_ID, 70)
	if _player != null and is_instance_valid(_player):
		if _player.has_method("add_xp"):
			_player.call("add_xp", 3000)
		if _player.has_method("add_coins"):
			_player.call("add_coins", 500)
	global.queue_tutorial_text("The dwarves of Khaz Mordain name you Friend of the Hold. Borin's finest wares are yours to buy.")
	_furnace_busy = false


func _apply_furnace_lit_visuals(instant: bool) -> void:
	if _furnace_sprite != null and is_instance_valid(_furnace_sprite):
		# Drop-in swap of the dead-grey Heartfurnace for the roaring one: the
		# cold and lit sprites are alpha-identical, so only the texture changes.
		var lit := _capital_texture(HEARTFURNACE_LIT_ART)
		if lit != null:
			_furnace_sprite.texture = lit
		if instant:
			_furnace_sprite.modulate = Color(1.0, 0.95, 0.88, 1.0)
		else:
			if lit != null:
				# Kindle the freshly swapped sprite up out of the dark.
				_furnace_sprite.modulate = Color(0.55, 0.55, 0.60, 1.0)
			var tween := create_tween()
			tween.tween_property(_furnace_sprite, "modulate", Color(1.0, 0.95, 0.88, 1.0), 1.2)
	if _furnace_light != null and is_instance_valid(_furnace_light):
		if instant:
			_furnace_light.energy = 1.8
		else:
			var light_tween := create_tween()
			light_tween.tween_property(_furnace_light, "energy", 1.8, 1.6)
	_spawn_furnace_fires()


func _spawn_furnace_fires() -> void:
	if not _furnace_fires.is_empty():
		return
	var frames := _build_fire_frames()
	if frames == null:
		return
	var parent: Node = _furnace_sprite.get_parent() if _furnace_sprite != null else self
	# Sit the flames in the furnace mouth, whatever sprite is carrying it.
	var mouth_y := -46.0
	if _furnace_sprite != null and _furnace_sprite.texture != null:
		mouth_y = -float(_furnace_sprite.texture.get_height()) * 0.42
	for offset in [Vector2(-30, mouth_y + 12.0), Vector2(0, mouth_y), Vector2(30, mouth_y + 12.0)]:
		var fire := AnimatedSprite2D.new()
		fire.sprite_frames = frames
		fire.animation = &"burn"
		fire.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fire.position = offset as Vector2
		fire.scale = Vector2(0.7, 0.7)
		fire.play(&"burn")
		parent.add_child(fire)
		_furnace_fires.append(fire)


func _build_fire_frames() -> SpriteFrames:
	var sheet := _load_texture(FIRE_SHEET_PATH)
	if sheet == null:
		return null
	var frames := SpriteFrames.new()
	frames.add_animation(&"burn")
	frames.set_animation_speed(&"burn", 8.0)
	frames.set_animation_loop(&"burn", true)
	for column in range(4):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(float(column * FIRE_CELL.x), 0.0, float(FIRE_CELL.x), float(FIRE_CELL.y))
		frames.add_frame(&"burn", atlas)
	return frames


# ---------------------------------------------------------------------------
# Custom NPCs (Thorgrim / Borin) — lore-npc interaction pattern
# ---------------------------------------------------------------------------

func _spawn_custom_npc(kind: String, npc_name: String, pos: Vector2, callback: Callable) -> void:
	var npc := StaticBody2D.new()
	npc.name = "NPC_%s" % npc_name.replace(" ", "_")
	npc.position = pos
	npc.collision_layer = PHYSICS_LAYERS.ACTORS
	npc.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 12)
	shape.shape = rect
	shape.position = Vector2(0, -6)
	npc.add_child(shape)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "sprite"
	sprite.position = Vector2(0, -14)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frames: SpriteFrames = TownSprites.build_frames(TownSprites.character_sheet(kind))
	if frames != null:
		sprite.sprite_frames = frames
		if frames.has_animation(&"front_idle"):
			sprite.play(&"front_idle")
	else:
		push_warning("khaz_mordain: missing character sheet for %s" % kind)
	npc.add_child(sprite)
	var label := Label.new()
	label.text = npc_name
	label.position = Vector2(-70, -52)
	label.size = Vector2(140, 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	npc.add_child(label)
	if _ysort_layer != null:
		_ysort_layer.add_child(npc)
	else:
		add_child(npc)
	_interactives.append({"node": npc, "callback": callback})


func _input(event: InputEvent) -> void:
	if event == null or _player == null or not is_instance_valid(_player):
		return
	var ui := _get_town_ui()
	if ui != null and ui.has_method("is_open") and bool(ui.call("is_open")):
		return
	var interact := false
	if event is InputEventKey:
		var key_event := event as InputEventKey
		interact = key_event.pressed and not key_event.echo and key_event.keycode == KEY_E
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		interact = mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT
	if not interact:
		return
	if _player.has_method("_can_accept_world_input") and not bool(_player.call("_can_accept_world_input")):
		return
	var best_callback := Callable()
	var best_distance_sq := INTERACTION_DISTANCE * INTERACTION_DISTANCE
	for entry_variant in _interactives:
		var entry := entry_variant as Dictionary
		var node := entry.get("node") as Node2D
		if node == null or not is_instance_valid(node):
			continue
		var distance_sq := node.global_position.distance_squared_to(_player.global_position)
		if distance_sq <= best_distance_sq:
			best_distance_sq = distance_sq
			best_callback = entry.get("callback") as Callable
	if best_callback.is_valid():
		get_viewport().set_input_as_handled()
		best_callback.call()


# --- Thorgrim dialogue ------------------------------------------------------

func _open_thorgrim_dialogue() -> void:
	var ui := _get_town_ui()
	if ui == null:
		return
	var config: Dictionary
	if _quest_flag("completed") or _quest_flag("forge_relit"):
		config = {
			"speaker": "King Thorgrim Steinbart",
			"subtitle": "King under the Mountain",
			"pages": [
				"The Heartfurnace sings again, and so does my people's courage. You are Friend of the Hold, fog-walker — no dwarf will forget it.",
				"Should the barbarians trouble the mountains' towns, our axes remember their friends.",
			],
		}
	elif _quest_flag("accepted"):
		var progress_line := "Descend by the east stair. Open the three magma valves — the fog-spawn will fight you for every one."
		if _quest_flag("hammer_taken"):
			progress_line = "You carry the Hammer of the First Forge! Set it upon the Heartfurnace anvil and wake the fire!"
		elif _quest_flag("gorger_defeated"):
			progress_line = "The Gorger is slain? Then claim what it stole — the Hammer lies in its hoard."
		elif _valve_count() >= 3:
			progress_line = "The veins flow again — but the deepest chamber holds the beast that severed them, and the Hammer it stole."
		config = {
			"speaker": "King Thorgrim Steinbart",
			"subtitle": "King under the Mountain",
			"pages": [progress_line],
		}
	else:
		config = {
			"speaker": "King Thorgrim Steinbart",
			"subtitle": "King under the Mountain",
			"pages": [
				"A surface-walker, in my hall? Hmph. You find Khaz Mordain in a dark hour, stranger.",
				"When the fog came, its spawn crawled into our Deep Roads and severed the magma veins that feed the Heartfurnace. The great forge — cold. First time in nine hundred years.",
				"They took the Hammer of the First Forge too, down into the deepest dark. Something big nests there now. My warriors call it the Gorger.",
				"Open the three magma valves, slay the beast, bring back the Hammer — and the finest forge in the world burns for YOU. What say you?",
			],
			"options": [
				{"label": "The forge will burn again. (Accept)", "action": Callable(self, "_accept_cold_anvil")},
				{"label": "Not yet, King."},
			],
		}
	ui.call("open_dialogue", self, config)


func _accept_cold_anvil() -> void:
	if towns != null:
		towns.accept_quest(TOWN_ID, QUEST_ID)
	global.queue_tutorial_text("Quest accepted: The Cold Anvil — take the east stair down into the Deep Roads.")


# --- Borin dialogue + shop --------------------------------------------------

func _open_borin_dialogue() -> void:
	var ui := _get_town_ui()
	if ui == null:
		return
	var forge_lit := _quest_flag("forge_relit")
	var pages: Array = []
	if forge_lit:
		pages.append("Hear her roar! With the Heartfurnace awake I can work steel the way my grandsire Stahlhammer taught — aye, the same Stahlhammer who wanders your surface roads swinging lessons at travelers.")
		pages.append("For the one who relit her: my full stock, and forge-price work on your blade.")
	else:
		pages.append("Borin Stahlhammer, master smith — of a cold forge. You may know my kin: old Stahlhammer, the sword tutor who roams the valley. Same family stubbornness, mine just has a colder anvil.")
		pages.append("Until the Heartfurnace burns I can only sell what's already made. Wake her, and you'll see what dwarven steel truly means.")
	var options: Array = [
		{"label": "Show me your wares.", "action": Callable(self, "_open_borin_trade")},
	]
	if forge_lit and _player != null and is_instance_valid(_player) and _player.has_method("open_swordsmaster_trade_menu"):
		options.append({"label": "Forge-price sword upgrades.", "action": Callable(self, "_open_forge_upgrades")})
	ui.call("open_dialogue", self, {
		"speaker": "Borin Stahlhammer",
		"subtitle": "Master Smith of Khaz Mordain",
		"pages": pages,
		"options": options,
	})


func _open_borin_trade() -> void:
	var ui := _get_town_ui()
	if ui == null:
		return
	var forge_lit := _quest_flag("forge_relit")
	var stock: Array = []
	for item in BORIN_STOCK_BASE:
		stock.append((item as Dictionary).duplicate(true))
	if forge_lit:
		for item in BORIN_STOCK_FORGE:
			stock.append((item as Dictionary).duplicate(true))
	ui.call("open_trade", self, {
		"title": "Borin's Forgeworks" + (" — Heartfire Stock" if forge_lit else " (forge cold)"),
		"stock": stock,
		"price_multiplier": 0.85 if forge_lit else 1.0,
		"on_trade": Callable(self, "_on_borin_trade"),
	})


func _on_borin_trade(value: int) -> void:
	if towns != null:
		towns.record_trade(TOWN_ID, value)


func _open_forge_upgrades() -> void:
	if _player != null and is_instance_valid(_player) and _player.has_method("open_swordsmaster_trade_menu"):
		global.queue_tutorial_text("Borin works at forge price: every blade upgrade is 15% cheaper while the Heartfurnace burns.")
		_player.call("open_swordsmaster_trade_menu")


# ---------------------------------------------------------------------------
# Deep Road enemy spawns
# ---------------------------------------------------------------------------

func _ensure_runtime_spawns() -> void:
	if _runtime_spawns != null and is_instance_valid(_runtime_spawns):
		return
	_runtime_spawns = Node2D.new()
	_runtime_spawns.name = "runtime_spawns"
	_runtime_spawns.y_sort_enabled = true
	if _ysort_layer != null:
		_ysort_layer.add_child(_runtime_spawns)
	else:
		add_child(_runtime_spawns)


func _setup_spawn_timer() -> void:
	_spawn_timer = Timer.new()
	_spawn_timer.name = "DeepSpawnTimer"
	_spawn_timer.wait_time = SPAWN_TICK
	_spawn_timer.autostart = true
	_spawn_timer.timeout.connect(_tick_spawns)
	add_child(_spawn_timer)
	for zone in SPAWN_TABLES.keys():
		_active_enemies[zone] = []
		_spawn_cursor[zone] = 0
		_scene_cursor[zone] = 0


func _tick_spawns() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var zone := _current_zone
	if not SPAWN_TABLES.has(zone):
		return
	var table := SPAWN_TABLES[zone] as Dictionary
	var active: Array = _active_enemies.get(zone, [])
	for index in range(active.size() - 1, -1, -1):
		var enemy := active[index] as Node2D
		if enemy == null or not is_instance_valid(enemy):
			active.remove_at(index)
		elif enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			active.remove_at(index)
	_active_enemies[zone] = active
	if active.size() >= int(table.get("cap", 6)):
		return
	var points: Array = table.get("points", [])
	if points.is_empty():
		return
	var cursor := int(_spawn_cursor.get(zone, 0))
	var spawn_pos := Vector2.ZERO
	var found := false
	for attempt in range(points.size()):
		var candidate := points[(cursor + attempt) % points.size()] as Vector2
		if candidate.distance_to(_player.global_position) >= SPAWN_MIN_PLAYER_DISTANCE:
			spawn_pos = candidate
			_spawn_cursor[zone] = (cursor + attempt + 1) % points.size()
			found = true
			break
	if not found:
		return
	var scenes: Array = table.get("scenes", [])
	if scenes.is_empty():
		return
	var scene_index := int(_scene_cursor.get(zone, 0))
	_scene_cursor[zone] = (scene_index + 1) % scenes.size()
	var scene_path := String(scenes[scene_index % scenes.size()])
	if not ResourceLoader.exists(scene_path):
		push_warning("khaz_mordain: missing enemy scene %s" % scene_path)
		return
	var scene := load(scene_path) as PackedScene
	if scene == null:
		return
	var enemy := scene.instantiate() as Node2D
	if enemy == null:
		return
	enemy.position = spawn_pos
	_ensure_runtime_spawns()
	_runtime_spawns.add_child(enemy)
	_configure_deep_enemy(enemy, int(table.get("level", 6)), table.get("tint", Color.WHITE) as Color)
	active.append(enemy)
	_active_enemies[zone] = active


func _configure_deep_enemy(enemy: Node2D, level_value: int, tint: Color) -> void:
	if enemy.has_method("set_fight_ring_visible"):
		enemy.call("set_fight_ring_visible", false)
	enemy.set("level", level_value)
	if enemy.has_method("_recalculate_stats"):
		enemy.call("_recalculate_stats", false)
	var max_hp: Variant = enemy.get("current_max_health")
	if max_hp != null:
		enemy.set("current_health", maxi(1, int(max_hp)))
	if enemy.has_method("_update_healthbar"):
		enemy.call("_update_healthbar", false)
	if tint != Color.WHITE:
		enemy.modulate = tint


# ---------------------------------------------------------------------------
# Quest-state helpers ("cold_anvil" flags persist in towns quests dict)
# ---------------------------------------------------------------------------

func _quest_state() -> Dictionary:
	if towns == null:
		return {}
	return towns.get_quest_state(TOWN_ID, QUEST_ID)


func _quest_flag(flag: String) -> bool:
	return bool(_quest_state().get(flag, false))


func _set_quest_flag(flag: String, value: bool) -> void:
	var state := _quest_state()
	if state.is_empty():
		return
	state[flag] = value
	global.save_to_disk()


func _get_town_ui() -> Object:
	if not ResourceLoader.exists(TOWN_UI_SCRIPT_PATH):
		return null
	var script: Script = load(TOWN_UI_SCRIPT_PATH) as Script
	if script == null:
		return null
	for method in script.get_script_method_list():
		if String(method.get("name", "")) == "get_singleton":
			return script.call("get_singleton", get_tree()) as Object
	return null


func _throttled_hint(key: String, text: String) -> void:
	var now := _now()
	if now < float(_hint_cooldowns.get(key, -1000.0)):
		return
	_hint_cooldowns[key] = now + HINT_THROTTLE
	global.queue_tutorial_text(text)


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0
