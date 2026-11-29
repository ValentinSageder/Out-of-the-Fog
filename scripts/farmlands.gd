extends Node2D

## Foggy Farmlands region (DESIGN sections 1-5, CONTRACTS section 7).
## The whole region is painted deterministically at runtime in _ready():
## rolling grass, dirt roads linking the six farmland towns and the four
## gates, a south lake/sea strip, and a NE cliff band holding the dwarven
## gate. Towns/NPCs/raids/merchants/wildlife are populated afterwards.

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")
const TownRegistryLib := preload("res://scripts/town/town_registry.gd")
const TownBuilderLib := preload("res://scripts/town/town_builder.gd")
const RIFT_SEA_SHADER := preload("res://shaders/rift_sea.gdshader")
const SLIME_SCENE := preload("res://scenes/enemy.tscn")
const WILDLIFE_SCENE := preload("res://scenes/Wildlife/wildlife_animal.tscn")
const MUSHROOM_FIELD_SCRIPT := preload("res://scripts/mushroom_field.gd")

const SCENE_SELF := "res://scenes/World/farmlands.tscn"
const SCENE_WORLD := "res://scenes/World/World.tscn"
const SCENE_VELMARE := "res://scenes/World/velmare.tscn"
const SCENE_KHAZ_MORDAIN := "res://scenes/World/khaz_mordain.tscn"
const SCENE_HOHENFELS := "res://scenes/World/hohenfels.tscn"
const RAID_DIRECTOR_SCENE_PATH := "res://scenes/Town/raid_director.tscn"
const MERCHANT_SCENE_PATH := "res://scenes/Town/traveling_merchant.tscn"
const VILLAGER_SCENE_PATH := "res://scenes/Town/villager_npc.tscn"
const TOWN_UI_SCRIPT_PATH := "res://scripts/town/town_ui.gd"
const ART_DIR := "res://art/Towns/generated/"
const FIRST_ACT_STORY := preload("res://scripts/farmlands_intro_story.gd")

const MUSIC_PATHS: Array[String] = [
	"res://music/song_against_the_fog.wav",
	"res://music/fern_von_hoffnung_weite.wav",
	"res://music/fern_von_hoffnung_erinnerung.wav",
	"res://music/hoffnung_und_freiheit_entfaltung.wav",
]
const MUSIC_VOLUME_DB := -12.0

const TOWN_IDS := ["halmstead", "muehlbach", "graufels", "eisenhort", "nebelhafen", "seewacht"]

# ---------------------------------------------------------------------------
# Region geometry (tile cells, 16 px each). Roughly 237 x 160 tiles.
# ---------------------------------------------------------------------------
const CELL := 16
const X_MIN := -118
const X_MAX := 118
const Y_MIN := -80
const Y_MAX := 79
const NORTH_GATE_X_FROM := -13
const NORTH_GATE_X_TO := -7
const EAST_GATE_Y_FROM := -4
const EAST_GATE_Y_TO := 4
const NE_BLOB_X_FROM := 72
const NE_ALCOVE_X_FROM := 86
const NE_ALCOVE_X_TO := 90
const NE_ALCOVE_Y_TOP := -64
const COAST_BELT_X_FROM := -40
const COAST_BELT_X_TO := 60
const COAST_BELT_ROW := 64
const COAST_WAVE := [0, 1, 2, 1, 0, -1, -2, -1]

# Shared inline-tileset atlas picks (verified against the baked forrest data).
const GRASS_SOURCE := 1
const GRASS_TILE := Vector2i(0, 0)
const PLAINS_SOURCE := 0
const OBJECTS_SOURCE := 3
const GRASS_VARIATION_TILES: Array[Vector2i] = [Vector2i(4, 4), Vector2i(5, 4), Vector2i(4, 5)]
const TREE_BIG := Vector2i(0, 5)          # 3x4 cells
const TREE_MED := Vector2i(8, 6)          # 2x3 cells
const TREE_BUSH_A := Vector2i(6, 7)       # 2x2 cells
const TREE_BUSH_B := Vector2i(10, 7)      # 2x2 cells

# Roads: consecutive points connect as L-paths (horizontal leg, then vertical).
const ROAD_ROUTES := [
	[Vector2i(118, 0), Vector2i(93, 0), Vector2i(93, -3)],                       # east gate -> eisenhort south gate
	[Vector2i(93, -3), Vector2i(93, 12)],                                         # eisenhort down to the main road
	[Vector2i(93, 12), Vector2i(-91, 12)],                                        # main east-west road
	[Vector2i(-91, 12), Vector2i(-91, 17)],                                       # halmstead spur
	[Vector2i(-38, 12), Vector2i(-38, -15)],                                      # muehlbach spur
	[Vector2i(-38, -15), Vector2i(-10, -15), Vector2i(-10, -80)],                 # north road to the royal gate
	[Vector2i(-22, 12), Vector2i(-22, 48)],                                       # nebelhafen spur
	[Vector2i(-22, 48), Vector2i(-12, 48), Vector2i(-12, 61)],                    # ferry dock approach
	[Vector2i(39, 12), Vector2i(39, 43)],                                         # seewacht spur
	[Vector2i(66, 12), Vector2i(66, -31)],                                        # graufels spur
	[Vector2i(66, -26), Vector2i(88, -26), Vector2i(88, -63)],                    # graufels -> dwarven gate alcove
]

const FERRY_POS := Vector2(-176.0, 1208.0)
const FERRY_INTERACT_DISTANCE := 96.0
const FERRY_REP_REQUIREMENT := 40
const FERRY_CHARTER_COST := 500

const MAX_WILD_SLIMES := 4
const SLIME_SPAWN_INTERVAL := 12.0
const SLIME_MIN_PLAYER_LEVEL := 4
const SLIME_TOWN_CLEARANCE := 500.0

const WILDLIFE_SPAWNS := [
	{"kind": &"deer", "pos": Vector2(-1050.0, -150.0)},
	{"kind": &"deer", "pos": Vector2(-250.0, 480.0)},
	{"kind": &"deer", "pos": Vector2(450.0, 330.0)},
	{"kind": &"deer", "pos": Vector2(1150.0, 308.0)},
	{"kind": &"fox", "pos": Vector2(-750.0, 620.0)},
	{"kind": &"fox", "pos": Vector2(832.0, -728.0)},
	{"kind": &"turkey", "pos": Vector2(-1180.0, 720.0)},
]

var _player: Node2D
var _ground_layer: TileMapLayer
var _cliff_layer: TileMapLayer
var _ysort_layer: TileMapLayer
var _spawn_root: Node2D
var _region_decor: Node2D
var _shoreline_collision: StaticBody2D
var _sea_visual: Polygon2D
var _ferry_root: Node2D
var _ferry_hint: Label
var _slime_timer: Timer
var _spawned_slimes: Array[Node2D] = []
var _land_lookup: Dictionary = {}
var _dock_cells: Dictionary = {}
var _cliff_lookup: Dictionary = {}
var _road_cells: Dictionary = {}
var _town_anchors: Array[Vector2] = []
var _gate_toast_cooldown_until := 0.0
var _transition_started := false
var _spawn_rng := RandomNumberGenerator.new()


func _ready() -> void:
	global.transition_scene = false
	_spawn_rng.randomize()
	_player = get_node_or_null("ground/cliff/ysort/player")
	_ground_layer = get_node_or_null("ground") as TileMapLayer
	_cliff_layer = get_node_or_null("ground/cliff") as TileMapLayer
	_ysort_layer = get_node_or_null("ground/cliff/ysort") as TileMapLayer
	for town_id in TOWN_IDS:
		_town_anchors.append(TownRegistryLib.get_town(String(town_id)).get("anchor", Vector2.ZERO))
	_play_music()
	_paint_region()
	_decorate_gates_and_dock()
	_build_towns()
	_setup_raid_director()
	_setup_merchants()
	_setup_first_act_story()
	_setup_transitions()
	_setup_ferry()
	_ensure_spawn_root()
	_spawn_mushrooms()
	call_deferred("_spawn_initial_wildlife")
	_setup_slime_timer()
	_handle_first_visit()
	call_deferred("_apply_pending_spawn_marker")

func _spawn_mushrooms() -> void:
	if _ground_layer == null or _ysort_layer == null:
		return
	var field := MUSHROOM_FIELD_SCRIPT.new()
	field.configure(_ground_layer, _cliff_layer, _player)
	_ysort_layer.add_child(field)

func _setup_first_act_story() -> void:
	var story := FIRST_ACT_STORY.new()
	story.name = "FirstActStory"
	_ysort_layer.add_child(story)


func _process(_delta: float) -> void:
	if _ferry_hint != null and is_instance_valid(_ferry_hint) \
			and _player != null and is_instance_valid(_player):
		_ferry_hint.visible = _player.global_position.distance_to(FERRY_POS) <= 140.0


# ---------------------------------------------------------------------------
# Deterministic terrain painting
# ---------------------------------------------------------------------------

static func _hash2(x: int, y: int) -> int:
	var n := x * 374761393 + y * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return absi(n % 1000000)


func _coast_row(x: int) -> int:
	if x >= COAST_BELT_X_FROM and x <= COAST_BELT_X_TO:
		return COAST_BELT_ROW
	var index := posmod(x >> 2, COAST_WAVE.size())
	return 62 + int(COAST_WAVE[index])


func _paint_region() -> void:
	if _ground_layer == null or _cliff_layer == null or _ysort_layer == null:
		push_warning("Farmlands: tile layers missing; skipping terrain paint")
		return
	_ground_layer.clear()
	_cliff_layer.clear()
	_ysort_layer.clear()
	_build_land_lookup()
	_build_cliff_lookup()
	_build_road_cells()
	for cell_variant in _land_lookup.keys():
		var cell := cell_variant as Vector2i
		if _dock_cells.has(cell) or _road_cells.has(cell):
			continue
		var h := _hash2(cell.x, cell.y)
		if h % 151 < 8:
			_ground_layer.set_cell(cell, PLAINS_SOURCE,
				GRASS_VARIATION_TILES[h % GRASS_VARIATION_TILES.size()])
		else:
			_ground_layer.set_cell(cell, GRASS_SOURCE, GRASS_TILE)
	for cell_variant in _road_cells.keys():
		var cell := cell_variant as Vector2i
		_ground_layer.set_cell(cell, PLAINS_SOURCE, _road_tile(cell))
	for cell_variant in _cliff_lookup.keys():
		var cell := cell_variant as Vector2i
		_cliff_layer.set_cell(cell, PLAINS_SOURCE, _cliff_tile(cell))
	_scatter_trees()
	_ensure_sea()
	_build_shoreline_collision()


func _build_land_lookup() -> void:
	_land_lookup.clear()
	_dock_cells.clear()
	for x in range(X_MIN, X_MAX + 1):
		var coast := _coast_row(x)
		for y in range(Y_MIN, mini(coast, Y_MAX + 1)):
			_land_lookup[Vector2i(x, y)] = true
	# Walkable dock corridors reaching into the water (planks drawn over sea).
	for x in range(-25, -22):
		for y in range(64, 67):
			var cell := Vector2i(x, y)
			_land_lookup[cell] = true
			_dock_cells[cell] = true
	for x in range(-12, -10):
		for y in range(64, 73):
			var cell := Vector2i(x, y)
			_land_lookup[cell] = true
			_dock_cells[cell] = true


func _build_cliff_lookup() -> void:
	_cliff_lookup.clear()
	for x in range(X_MIN, X_MAX + 1):
		# North band with the royal-gate gap.
		if x < NORTH_GATE_X_FROM or x > NORTH_GATE_X_TO:
			for y in range(Y_MIN, Y_MIN + 4):
				_cliff_lookup[Vector2i(x, y)] = true
	for x in range(X_MIN, X_MIN + 3):
		for y in range(Y_MIN, _coast_row(x)):
			_cliff_lookup[Vector2i(x, y)] = true
	for x in range(X_MAX - 2, X_MAX + 1):
		for y in range(Y_MIN, _coast_row(x)):
			if y >= EAST_GATE_Y_FROM and y <= EAST_GATE_Y_TO:
				continue
			_cliff_lookup[Vector2i(x, y)] = true
	# NE mountain blob holding the dwarven gate, with a carved alcove.
	for x in range(NE_BLOB_X_FROM, X_MAX + 1):
		var bottom := -66 + int(floor(float(x - NE_BLOB_X_FROM) / 2.0))
		for y in range(Y_MIN, bottom + 1):
			if x >= NE_ALCOVE_X_FROM and x <= NE_ALCOVE_X_TO and y >= NE_ALCOVE_Y_TOP:
				continue
			_cliff_lookup[Vector2i(x, y)] = true


func _build_road_cells() -> void:
	_road_cells.clear()
	for route_variant in ROAD_ROUTES:
		var route := route_variant as Array
		for index in range(route.size() - 1):
			_add_road_segment(route[index] as Vector2i, route[index + 1] as Vector2i)


func _add_road_segment(from_cell: Vector2i, to_cell: Vector2i) -> void:
	var x := from_cell.x
	var step_x := signi(to_cell.x - from_cell.x)
	while x != to_cell.x:
		_stamp_road(Vector2i(x, from_cell.y))
		x += step_x
	var y := from_cell.y
	var step_y := signi(to_cell.y - from_cell.y)
	while y != to_cell.y:
		_stamp_road(Vector2i(to_cell.x, y))
		y += step_y
	_stamp_road(to_cell)


func _stamp_road(cell: Vector2i) -> void:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var painted := Vector2i(cell.x + dx, cell.y + dy)
			if _land_lookup.has(painted) and not _cliff_lookup.has(painted) \
					and not _dock_cells.has(painted):
				_road_cells[painted] = true


func _road_tile(cell: Vector2i) -> Vector2i:
	var west := _road_cells.has(cell + Vector2i.LEFT)
	var east := _road_cells.has(cell + Vector2i.RIGHT)
	var north := _road_cells.has(cell + Vector2i.UP)
	var south := _road_cells.has(cell + Vector2i.DOWN)
	var col := 2
	if not west and east:
		col = 1
	elif west and not east:
		col = 3
	var row := 1
	if not north and south:
		row = 0
	elif north and not south:
		row = 2
	return Vector2i(col, row)


func _cliff_tile(cell: Vector2i) -> Vector2i:
	var west := _cliff_lookup.has(cell + Vector2i.LEFT)
	var east := _cliff_lookup.has(cell + Vector2i.RIGHT)
	var north := _cliff_lookup.has(cell + Vector2i.UP)
	var south := _cliff_lookup.has(cell + Vector2i.DOWN)
	var col := 2
	if not west and east:
		col = 1
	elif west and not east:
		col = 3
	var row := 5
	if not north and south:
		row = 4
	elif north and not south:
		row = 6
	return Vector2i(col, row)


func _scatter_trees() -> void:
	for gx in range(X_MIN + 5, X_MAX - 4, 6):
		for gy in range(Y_MIN + 6, 74, 5):
			var h := _hash2(gx, gy)
			if h % 100 < 52:
				continue
			var cell := Vector2i(gx + (h % 3) - 1, gy + ((h / 9) % 3) - 1)
			var kind_roll := (h / 81) % 100
			var atlas := TREE_BIG
			var box := Vector2i(3, 4)
			if kind_roll >= 40 and kind_roll < 70:
				atlas = TREE_MED
				box = Vector2i(2, 3)
			elif kind_roll >= 70 and kind_roll < 85:
				atlas = TREE_BUSH_A
				box = Vector2i(2, 2)
			elif kind_roll >= 85:
				atlas = TREE_BUSH_B
				box = Vector2i(2, 2)
			if not _tree_box_clear(cell, box, h):
				continue
			_ysort_layer.set_cell(cell, OBJECTS_SOURCE, atlas)


func _tree_box_clear(cell: Vector2i, box: Vector2i, h: int) -> bool:
	# Keep gate corridors, the coast band, and the alcove free of trees.
	if cell.x >= 108 or cell.y <= -68:
		return false
	if cell.x >= 80 and cell.x <= 96 and cell.y <= -50:
		return false
	for dx in range(box.x):
		for dy in range(box.y):
			var probe := Vector2i(cell.x + dx, cell.y + dy)
			if not _land_lookup.has(probe) or _cliff_lookup.has(probe) or _dock_cells.has(probe):
				return false
			if probe.y >= _coast_row(probe.x) - 2:
				return false
			for rx in range(-1, 2):
				for ry in range(-1, 2):
					if _road_cells.has(Vector2i(probe.x + rx, probe.y + ry)):
						return false
	var center_px := Vector2(
		(float(cell.x) + float(box.x) * 0.5) * float(CELL),
		(float(cell.y) + float(box.y) * 0.5) * float(CELL)
	)
	for anchor in _town_anchors:
		var distance := center_px.distance_to(anchor)
		if distance < 340.0:
			return false
		if distance < 500.0 and h % 100 < 82:
			return false
	return true


func _ensure_sea() -> void:
	if _sea_visual != null and is_instance_valid(_sea_visual):
		_sea_visual.queue_free()
	_sea_visual = Polygon2D.new()
	_sea_visual.name = "FarmlandsSea"
	_sea_visual.z_index = -20
	var left := float((X_MIN - 14) * CELL)
	var right := float((X_MAX + 15) * CELL)
	var top := float(56 * CELL)
	var bottom := float((Y_MAX + 18) * CELL)
	_sea_visual.polygon = PackedVector2Array([
		Vector2(left, top),
		Vector2(right, top),
		Vector2(right, bottom),
		Vector2(left, bottom),
	])
	_sea_visual.uv = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0),
	])
	var sea_material := ShaderMaterial.new()
	sea_material.shader = RIFT_SEA_SHADER
	sea_material.set_shader_parameter("deep_color", Color(0.05, 0.22, 0.33))
	sea_material.set_shader_parameter("mid_color", Color(0.10, 0.36, 0.47))
	sea_material.set_shader_parameter("cold_color", Color(0.22, 0.50, 0.53))
	_sea_visual.material = sea_material
	_ground_layer.add_child(_sea_visual)


# ---------------------------------------------------------------------------
# Shoreline + perimeter collision (edge runs around every land boundary).
# ---------------------------------------------------------------------------

func _build_shoreline_collision() -> void:
	if _ground_layer == null or _ground_layer.tile_set == null:
		return
	if _shoreline_collision != null and is_instance_valid(_shoreline_collision):
		_shoreline_collision.queue_free()
	_shoreline_collision = StaticBody2D.new()
	_shoreline_collision.name = "FarmlandsShoreCollision"
	_shoreline_collision.collision_layer = PHYSICS_LAYERS.WORLD
	_shoreline_collision.collision_mask = PHYSICS_LAYERS.ACTORS | PHYSICS_LAYERS.PLAYER
	_ground_layer.add_child(_shoreline_collision)
	var horizontal_edges: Dictionary = {}
	var vertical_edges: Dictionary = {}
	for cell_variant in _land_lookup.keys():
		var cell := cell_variant as Vector2i
		if not _land_lookup.has(cell + Vector2i.UP):
			_append_shore_edge(horizontal_edges, cell.y, cell.x)
		if not _land_lookup.has(cell + Vector2i.DOWN):
			_append_shore_edge(horizontal_edges, cell.y + 1, cell.x)
		if not _land_lookup.has(cell + Vector2i.LEFT):
			_append_shore_edge(vertical_edges, cell.x, cell.y)
		if not _land_lookup.has(cell + Vector2i.RIGHT):
			_append_shore_edge(vertical_edges, cell.x + 1, cell.y)
	_create_shore_edge_runs(horizontal_edges, true)
	_create_shore_edge_runs(vertical_edges, false)


func _append_shore_edge(edge_lookup: Dictionary, coordinate: int, value: int) -> void:
	var values: Array = edge_lookup.get(coordinate, [])
	values.append(value)
	edge_lookup[coordinate] = values


func _create_shore_edge_runs(edge_lookup: Dictionary, horizontal: bool) -> void:
	var tile_size := Vector2(_ground_layer.tile_set.tile_size)
	for coordinate_variant in edge_lookup.keys():
		var coordinate := int(coordinate_variant)
		var values: Array = (edge_lookup[coordinate] as Array).duplicate()
		values.sort()
		if values.is_empty():
			continue
		var run_start := int(values[0])
		var run_end := run_start
		for index in range(1, values.size() + 1):
			var closes_run := index >= values.size() or int(values[index]) != run_end + 1
			if closes_run:
				_add_shore_collision_shape(coordinate, run_start, run_end, horizontal, tile_size)
				if index < values.size():
					run_start = int(values[index])
					run_end = run_start
			else:
				run_end = int(values[index])


func _add_shore_collision_shape(coordinate: int, run_start: int, run_end: int, horizontal: bool, tile_size: Vector2) -> void:
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	if horizontal:
		var first_center := _ground_layer.map_to_local(Vector2i(run_start, coordinate))
		var last_center := _ground_layer.map_to_local(Vector2i(run_end, coordinate))
		collision.position = Vector2((first_center.x + last_center.x) * 0.5, first_center.y - (tile_size.y * 0.5))
		shape.size = Vector2(absf(last_center.x - first_center.x) + tile_size.x + 4.0, 6.0)
	else:
		var first_center := _ground_layer.map_to_local(Vector2i(coordinate, run_start))
		var last_center := _ground_layer.map_to_local(Vector2i(coordinate, run_end))
		collision.position = Vector2(first_center.x - (tile_size.x * 0.5), (first_center.y + last_center.y) * 0.5)
		shape.size = Vector2(6.0, absf(last_center.y - first_center.y) + tile_size.y + 4.0)
	collision.shape = shape
	_shoreline_collision.add_child(collision)


# ---------------------------------------------------------------------------
# Gate & dock decoration
# ---------------------------------------------------------------------------

func _decorate_gates_and_dock() -> void:
	if _ysort_layer == null:
		return
	_region_decor = Node2D.new()
	_region_decor.name = "region_decor"
	_region_decor.z_index = -4
	_ysort_layer.add_child(_region_decor)
	# Ferry dock planks reaching into the water.
	for index in range(6):
		_add_decor_sprite("decor_dock_planks", Vector2(-176.0, 1016.0 + float(index) * 32.0))
	# Royal gate to Hohenfels at the north road.
	_add_prop_sprite("fort_gate", Vector2(-160.0, -1214.0))
	_add_prop_sprite("prop_banner_falkenrath", Vector2(-224.0, -1210.0))
	_add_prop_sprite("prop_banner_drachenstein", Vector2(-96.0, -1210.0))
	# Dwarven gate alcove in the NE cliffs.
	_add_prop_sprite("prop_dwarf_statue", Vector2(1416.0, -1002.0))
	_add_prop_sprite("prop_brazier", Vector2(1372.0, -948.0))
	_add_prop_sprite("prop_brazier", Vector2(1460.0, -948.0))
	# Ferry dock furniture.
	_add_prop_sprite("prop_mooring_pole", Vector2(-140.0, 1120.0))
	_add_prop_sprite("prop_mooring_pole", Vector2(-212.0, 1160.0))
	# Return markers for the neighbouring capital scenes. Each location keeps
	# an alias marker matching the name the capital scene actually queues via
	# global.queue_scene_spawn_marker (velmare -> FromVelmareDock,
	# khaz_mordain -> KhazGateSpawn, hohenfels -> HohenfelsGateSpawn).
	_add_marker("FerryDockSpawn", Vector2(-176.0, 1100.0))
	_add_marker("FromVelmareDock", Vector2(-176.0, 1100.0))
	_add_marker("DwarfGateSpawn", Vector2(1416.0, -940.0))
	_add_marker("KhazGateSpawn", Vector2(1416.0, -940.0))
	_add_marker("RoyalGateSpawn", Vector2(-160.0, -1196.0))
	_add_marker("HohenfelsGateSpawn", Vector2(-160.0, -1196.0))


func _add_prop_sprite(prop_name: String, base_position: Vector2) -> void:
	var texture := _load_texture(TownRegistryLib.building_texture_path(prop_name)
		if TownRegistryLib.BUILDING_DEFS.has(prop_name) else TownRegistryLib.prop_texture_path(prop_name))
	if texture == null:
		return
	var sprite := Sprite2D.new()
	sprite.name = "gate_%s_%d" % [prop_name, _ysort_layer.get_child_count()]
	sprite.texture = texture
	sprite.position = base_position
	sprite.offset = Vector2(0.0, -texture.get_height() * 0.5)
	_ysort_layer.add_child(sprite)


func _add_decor_sprite(decor_name: String, center_position: Vector2) -> void:
	var texture := _load_texture(TownRegistryLib.decor_texture_path(decor_name))
	if texture == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = center_position
	_region_decor.add_child(sprite)


func _add_marker(marker_name: String, marker_position: Vector2) -> void:
	var marker := Marker2D.new()
	marker.name = marker_name
	marker.position = marker_position
	_ysort_layer.add_child(marker)


func _load_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		push_warning("Farmlands: missing texture %s" % path)
		return null
	return load(path) as Texture2D


# ---------------------------------------------------------------------------
# Towns, raids, merchants
# ---------------------------------------------------------------------------

func _build_towns() -> void:
	if _ysort_layer == null:
		return
	for town_id in TOWN_IDS:
		var town_root := TownBuilderLib.build(String(town_id), _ysort_layer)
		if town_root == null:
			push_warning("Farmlands: failed to build town %s" % String(town_id))


func _setup_raid_director() -> void:
	var packed := load(RAID_DIRECTOR_SCENE_PATH) as PackedScene
	if packed == null:
		push_warning("Farmlands: raid_director scene missing")
		return
	var director := packed.instantiate()
	if director == null:
		return
	director.name = "raid_director"
	add_child(director)
	if director.has_method("configure"):
		director.configure(TOWN_IDS, [
			Rect2(-1790.0, -300.0, 100.0, 700.0),
			Rect2(-900.0, -1200.0, 1400.0, 90.0),
			Rect2(1620.0, -720.0, 100.0, 620.0),
			Rect2(-1700.0, 560.0, 240.0, 260.0),
		])


func _setup_merchants() -> void:
	var packed := load(MERCHANT_SCENE_PATH) as PackedScene
	if packed == null:
		push_warning("Farmlands: traveling_merchant scene missing")
		return
	var routes := [
		{
			"name": "Merchant Odo",
			"anchors": [_anchor_of("halmstead"), _anchor_of("muehlbach"), _anchor_of("graufels")],
		},
		{
			"name": "Merchant Silke",
			"anchors": [_anchor_of("eisenhort"), _anchor_of("nebelhafen"), _anchor_of("seewacht")],
		},
	]
	for route_variant in routes:
		var route := route_variant as Dictionary
		var merchant := packed.instantiate()
		if merchant == null:
			continue
		var anchors: Array = route.get("anchors", [])
		if merchant is Node2D and not anchors.is_empty():
			(merchant as Node2D).position = anchors[0]
		merchant.set("merchant_name", String(route.get("name", "Merchant")))
		_ysort_layer.add_child(merchant)
		if merchant.has_method("configure"):
			merchant.configure(anchors)


func _anchor_of(town_id: String) -> Vector2:
	return TownRegistryLib.get_town(town_id).get("anchor", Vector2.ZERO)


# ---------------------------------------------------------------------------
# Transitions & gates
# ---------------------------------------------------------------------------

func _setup_transitions() -> void:
	if _ysort_layer == null:
		return
	_make_transition_area("path_1_transition_point", Vector2(1876.0, 8.0), Vector2(56.0, 140.0),
		Callable(self, "_on_east_gate_body_entered"), Callable(self, "_on_gate_body_exited"))
	_make_transition_area("hohenfels_transition_point", Vector2(-160.0, -1248.0), Vector2(96.0, 44.0),
		Callable(self, "_on_north_gate_body_entered"), Callable(self, "_on_gate_body_exited"))
	_make_transition_area("khaz_mordain_transition_point", Vector2(1416.0, -996.0), Vector2(72.0, 40.0),
		Callable(self, "_on_ne_gate_body_entered"), Callable(self, "_on_gate_body_exited"))


func _make_transition_area(area_name: String, center: Vector2, size: Vector2,
		entered: Callable, exited: Callable) -> void:
	var area := Area2D.new()
	area.name = area_name
	area.collision_layer = 0
	area.collision_mask = PHYSICS_LAYERS.PLAYER
	area.monitoring = true
	area.monitorable = true
	area.position = center
	var collision := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	collision.shape = rect
	area.add_child(collision)
	_ysort_layer.add_child(area)
	area.body_entered.connect(entered)
	area.body_exited.connect(exited)


func _is_player_body(body: Node) -> bool:
	if body == null:
		return false
	if String(body.name).to_lower() == "player":
		return true
	return body.is_in_group("player")


func _on_gate_body_exited(body: Node2D) -> void:
	if _is_player_body(body) and not _transition_started:
		global.transition_scene = false


func _on_east_gate_body_entered(body: Node2D) -> void:
	if not _is_player_body(body) or _transition_started:
		return
	_transition_started = true
	global.transition_scene = true
	global.queue_scene_spawn_marker(SCENE_WORLD, "LakeValley")
	global.transition_with_loading(SCENE_WORLD)


func _on_north_gate_body_entered(body: Node2D) -> void:
	if not _is_player_body(body) or _transition_started:
		return
	var story := _ysort_layer.get_node_or_null("FirstActStory")
	if story != null and story.has_method("can_enter_hohenfels") and not bool(story.call("can_enter_hohenfels")):
		_bounce_player(Vector2(0.0, 96.0), "The royal road is too dangerous alone. Relight Halmstead's mine-road and escort Merchant Odo.")
		return
	if not ResourceLoader.exists(SCENE_HOHENFELS):
		_bounce_player(Vector2(0.0, 96.0), "The royal gate stands open, but the road to Hohenfels is not laid yet.")
		return
	_transition_started = true
	global.transition_scene = true
	global.queue_scene_spawn_marker(SCENE_HOHENFELS, "FromFarmlandsSpawn")
	global.transition_with_loading(SCENE_HOHENFELS)


func _on_ne_gate_body_entered(body: Node2D) -> void:
	if not _is_player_body(body) or _transition_started:
		return
	if not _mining_trust_earned():
		_bounce_player(Vector2(0.0, 96.0), "The dwarven gate is sealed - earn the miners' trust")
		return
	if not ResourceLoader.exists(SCENE_KHAZ_MORDAIN):
		_bounce_player(Vector2(0.0, 96.0), "Hammers ring behind the stone, but the gate will not budge yet.")
		return
	_transition_started = true
	global.transition_scene = true
	global.queue_scene_spawn_marker(SCENE_KHAZ_MORDAIN, "FromFarmlandsSpawn")
	global.transition_with_loading(SCENE_KHAZ_MORDAIN)


func _mining_trust_earned() -> bool:
	for town_id in ["graufels", "eisenhort"]:
		var stance := String(towns.get_stance(String(town_id)))
		if stance == "friendly" or stance == "ruled":
			return true
	return false


func _bounce_player(offset: Vector2, message: String) -> void:
	if _player != null and is_instance_valid(_player):
		_player.global_position += offset
		_player.set("velocity", Vector2.ZERO)
	var now := float(Time.get_ticks_msec()) / 1000.0
	if now >= _gate_toast_cooldown_until:
		_gate_toast_cooldown_until = now + 2.5
		global.queue_tutorial_text(message)


# ---------------------------------------------------------------------------
# Velmare ferry (south dock)
# ---------------------------------------------------------------------------

func _setup_ferry() -> void:
	if _ysort_layer == null:
		return
	_ferry_root = Node2D.new()
	_ferry_root.name = "VelmareFerry"
	_ferry_root.position = FERRY_POS
	_ysort_layer.add_child(_ferry_root)
	var texture := _load_texture(TownRegistryLib.prop_texture_path("boat_sail"))
	if texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.offset = Vector2(0.0, -texture.get_height() * 0.5)
		_ferry_root.add_child(sprite)
	_ferry_hint = Label.new()
	_ferry_hint.text = "E - Velmare Ferry"
	_ferry_hint.position = Vector2(-44.0, -104.0)
	_ferry_hint.add_theme_font_size_override("font_size", 10)
	_ferry_hint.modulate = Color(0.93, 0.95, 0.89)
	_ferry_hint.visible = false
	_ferry_root.add_child(_ferry_hint)
	# Dockmaster keeps the wharf.
	var packed := load(VILLAGER_SCENE_PATH) as PackedScene
	if packed == null:
		push_warning("Farmlands: villager scene missing for dockmaster")
		return
	var npc := packed.instantiate()
	if npc == null:
		return
	if npc is Node2D:
		(npc as Node2D).position = Vector2(-176.0, 1000.0)
	_ysort_layer.add_child(npc)
	if npc.has_method("configure"):
		npc.configure("nebelhafen", "fisher_f", "Dockmaster Hedda", "", Vector2(-176.0, 1000.0))


func _input(event: InputEvent) -> void:
	if event == null or _player == null or not is_instance_valid(_player):
		return
	if get_viewport() != null and get_viewport().is_input_handled():
		return
	if _player.global_position.distance_to(FERRY_POS) > FERRY_INTERACT_DISTANCE:
		return
	if _player.has_method("_can_accept_world_input") and not bool(_player.call("_can_accept_world_input")):
		return
	var interact := false
	if event is InputEventKey:
		var key_event := event as InputEventKey
		interact = key_event.pressed and not key_event.echo and key_event.keycode == KEY_E
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		interact = mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT
	if interact:
		_open_ferry_dialogue()
		get_viewport().set_input_as_handled()


func _town_ui() -> CanvasLayer:
	var ui_script := load(TOWN_UI_SCRIPT_PATH)
	if ui_script == null:
		return null
	return ui_script.get_singleton(get_tree())


## True once the Glass Ballot is won and Velmare answers to the player: the
## fleet is theirs, so the crossing is free and ungated (DESIGN section 6).
func _velmare_fleet_free() -> bool:
	if towns == null or not towns.has_method("get_stance"):
		return false
	return String(towns.get_stance("velmare")) == "ruled"


func _open_ferry_dialogue() -> void:
	var ui := _town_ui()
	if ui == null:
		return
	var pages: Array = []
	var options: Array = []
	if _velmare_fleet_free():
		pages.append("Doge's colors on the mast, friend. Velmare's fleet carries its own for free — say the word and we cast off.")
		options.append({"label": "Sail to Velmare (free)", "action": Callable(self, "_sail_to_velmare")})
		ui.open_dialogue(self, {
			"speaker": "Velmare Ferry",
			"subtitle": "Nebelhafen dock",
			"pages": pages,
			"options": options,
			"leave_label": "Stay ashore",
		})
		return
	var reputation := int((towns.get_state("nebelhafen") as Dictionary).get("reputation", 0))
	if reputation >= FERRY_REP_REQUIREMENT:
		pages.append("The tide favors you, friend of Nebelhafen. Velmare's spires wait across the water.")
		options.append({"label": "Sail to Velmare", "action": Callable(self, "_sail_to_velmare")})
	else:
		pages.append("Velmare? The Serene City takes no strangers cheap. Earn Nebelhafen's trust (reputation %d), or pay a %d coin charter." % [FERRY_REP_REQUIREMENT, FERRY_CHARTER_COST])
		options.append({"label": "Charter passage (%d coins)" % FERRY_CHARTER_COST, "action": Callable(self, "_charter_ferry")})
	ui.open_dialogue(self, {
		"speaker": "Velmare Ferry",
		"subtitle": "Nebelhafen dock",
		"pages": pages,
		"options": options,
		"leave_label": "Stay ashore",
	})


func _charter_ferry() -> void:
	if _player == null or not is_instance_valid(_player) or not _player.has_method("spend_coins"):
		return
	if not bool(_player.call("spend_coins", FERRY_CHARTER_COST)):
		global.queue_tutorial_text("You cannot afford the %d coin charter." % FERRY_CHARTER_COST)
		return
	_sail_to_velmare()


func _sail_to_velmare() -> void:
	if _transition_started:
		return
	if not ResourceLoader.exists(SCENE_VELMARE):
		global.queue_tutorial_text("The ferry is not rigged for the crossing yet.")
		return
	_transition_started = true
	global.transition_scene = true
	global.queue_scene_spawn_marker(SCENE_VELMARE, "DockSpawn")
	global.transition_with_loading(SCENE_VELMARE)


# ---------------------------------------------------------------------------
# Wildlife & light slime spawns
# ---------------------------------------------------------------------------

func _ensure_spawn_root() -> void:
	if _ysort_layer == null:
		return
	if _ysort_layer.has_node("runtime_spawns"):
		_spawn_root = _ysort_layer.get_node("runtime_spawns")
	else:
		_spawn_root = Node2D.new()
		_spawn_root.name = "runtime_spawns"
		_ysort_layer.add_child(_spawn_root)


func _spawn_initial_wildlife() -> void:
	if _spawn_root == null or not is_instance_valid(_spawn_root):
		_ensure_spawn_root()
	if _spawn_root == null or WILDLIFE_SCENE == null:
		return
	for entry_variant in WILDLIFE_SPAWNS:
		var entry := entry_variant as Dictionary
		var animal := WILDLIFE_SCENE.instantiate()
		if animal == null or not (animal is Node2D):
			continue
		var animal_node := animal as Node2D
		animal_node.global_position = entry.get("pos", Vector2.ZERO)
		_spawn_root.add_child(animal_node)
		if animal_node.has_method("configure_animal"):
			animal_node.call("configure_animal", entry.get("kind", &"deer"), _player)


func _setup_slime_timer() -> void:
	_slime_timer = Timer.new()
	_slime_timer.one_shot = false
	_slime_timer.wait_time = SLIME_SPAWN_INTERVAL
	add_child(_slime_timer)
	_slime_timer.timeout.connect(_on_slime_timer_timeout)
	_slime_timer.start()


func _on_slime_timer_timeout() -> void:
	var alive: Array[Node2D] = []
	for slime in _spawned_slimes:
		if slime != null and is_instance_valid(slime) and slime.is_inside_tree():
			alive.append(slime)
	_spawned_slimes = alive
	if _spawned_slimes.size() >= MAX_WILD_SLIMES:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("ground/cliff/ysort/player")
		if _player == null:
			return
	if int(_player.get("level")) < SLIME_MIN_PLAYER_LEVEL:
		return
	if _spawn_root == null or not is_instance_valid(_spawn_root):
		_ensure_spawn_root()
	if _spawn_root == null or SLIME_SCENE == null:
		return
	for _attempt in range(24):
		var angle := _spawn_rng.randf_range(0.0, TAU)
		var distance := _spawn_rng.randf_range(320.0, 640.0)
		var candidate := _player.global_position + Vector2.RIGHT.rotated(angle) * distance
		if not _is_wild_spawn_position(candidate):
			continue
		var slime := SLIME_SCENE.instantiate()
		if slime == null or not (slime is Node2D):
			return
		(slime as Node2D).global_position = candidate
		_spawn_root.add_child(slime)
		_spawned_slimes.append(slime as Node2D)
		return


func _is_wild_spawn_position(candidate: Vector2) -> bool:
	var cell := Vector2i(floori(candidate.x / float(CELL)), floori(candidate.y / float(CELL)))
	if not _land_lookup.has(cell):
		return false
	if _cliff_lookup.has(cell) or _dock_cells.has(cell):
		return false
	for anchor in _town_anchors:
		if candidate.distance_to(anchor) < SLIME_TOWN_CLEARANCE:
			return false
	return true


# ---------------------------------------------------------------------------
# Music, first visit, spawn markers
# ---------------------------------------------------------------------------

func _play_music() -> void:
	global.play_background_music_candidates(MUSIC_PATHS, MUSIC_VOLUME_DB)


func _handle_first_visit() -> void:
	var first_visit: bool = not global.visited_scene_paths.has(SCENE_SELF)
	global.mark_scene_visited(SCENE_SELF)
	if first_visit:
		global.queue_tutorial_text("The fog parts over rolling fields - the Foggy Farmlands.")
		global.queue_tutorial_text("Six settlements dot these lands. Trade, run errands and read the town boards - earn a town's trust and it may one day be yours.")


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
