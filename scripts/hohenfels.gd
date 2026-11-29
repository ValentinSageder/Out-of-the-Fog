extends Node2D

## Hohenfels, the Royal City — capital region scene (DESIGN section 8,
## CONTRACTS section 7). Three concentric walled rings painted/built entirely
## at runtime in _ready(), deterministically (no RNG in layout): outer commons,
## middle noble quarter (level >= 8 gate), inner palace ward (questline gate).
## Hosts the six-stage "Adopted Heir" questline staged through the `towns`
## autoload quests dict (persistent by design). No raid director here.

const TownRegistryLib := preload("res://scripts/town/town_registry.gd")
const TownSpritesLib := preload("res://scripts/town/town_sprites.gd")

const SCENE_PATH := "res://scenes/World/hohenfels.tscn"
const FARMLANDS_SCENE_PATH := "res://scenes/World/farmlands.tscn"
const VILLAGER_SCENE_PATH := "res://scenes/Town/villager_npc.tscn"
const KNIGHT_SCENE_PATH := "res://scenes/Town/town_knight.tscn"
const BARBARIAN_SCENE_PATH := "res://scenes/Town/barbarian.tscn"
const TOWN_UI_SCRIPT_PATH := "res://scripts/town/town_ui.gd"

const TOWN_ID := "hohenfels"
const TILE := 16

const CITY_MUSIC: Array[String] = [
	"res://music/song_against_the_fog.wav",
	"res://music/fern_von_hoffnung_weite.wav",
	"res://music/fern_von_hoffnung_erinnerung.wav",
	"res://music/hoffnung_und_freiheit_entfaltung.wav",
]
const COUP_MUSIC: Array[String] = ["res://music/nebelthron_bosskampf.wav"]

# Map extent in tile cells (~140 x 120 tiles).
const MAP_CELL_LEFT := -70
const MAP_CELL_RIGHT := 70
const MAP_CELL_TOP := -60
const MAP_CELL_BOTTOM := 60

# Ring rectangles (px, wall centerlines). Gates sit on the south (bottom) axis.
const OUTER_L := -880.0
const OUTER_R := 880.0
const OUTER_T := -830.0
const OUTER_B := 900.0
const MID_L := -620.0
const MID_R := 620.0
const MID_T := -720.0
const MID_B := 260.0
const INNER_L := -380.0
const INNER_R := 380.0
const INNER_T := -640.0
const INNER_B := -240.0
const GATE_HALF_WIDTH := 64.0
const WALL_STEP := 32.0

const NOBLE_GATE_LEVEL := 8
const HEIR_ENTRY_LEVEL := 12

# Questline stage ids (quests dict on the hohenfels town state).
const Q_WHISPERS := "heir_whispers"
const Q_BLADES := "heir_blades"
const Q_CHARTER := "heir_charter"
const Q_ADOPTION := "heir_adoption"
const Q_COURT := "heir_court"
const Q_CROWN := "heir_crown"
# Boolean flags stored as accepted-only quest entries (persistent, no rewards).
const FLAG_INFORMANTS := ["heir_informant_jost", "heir_informant_hilde", "heir_informant_pieter"]
const FLAG_DECREE := "heir_decree"
const FLAG_CHARTER_TAKEN := "heir_charter_taken"

const MARBLE_TINT := Color(1.08, 1.1, 1.22, 1.0)
const BLUE_TINT := Color(0.72, 0.82, 1.25, 1.0)
const CRIMSON_TINT := Color(1.05, 0.62, 0.55, 1.0)
const LIGHT_CRIMSON_TINT := Color(1.05, 0.78, 0.7, 1.0)
const GOLD_GLOW := Color(1.7, 1.5, 0.9, 1.0)

const DRACHENSTEIN_MANOR_POS := Vector2(440, -20)
const POLL_INTERVAL := 0.5

# Imperial ledger station in the palace ward: the notice board prop plus the
# steward who works it (the crown's tax stream + edicts, DESIGN section 8).
const PALACE_BOARD_POS := Vector2(-212, -292)
const STEWARD_POS := Vector2(-156, -288)
# Fast-travel landing once the player is crowned (marker in hohenfels.tscn).
const PALACE_SPAWN_MARKER := "PalaceSpawn"

# --- Bespoke Hohenfels structure set (art/Towns/generated/hoh_*.png) --------
# Manifest: tools/townart/manifest_hohenfels.json — all 51 sprites are placed.
# The three curtain-wall strips are tileable horizontally at exactly WALL_STEP
# (32 px) wide, so each ring is a repeated run of its own strip with its own
# tower at the corners and gate flanks and its own gatehouse over the opening.
const CAPITAL_ART_DIR := "res://art/Towns/generated/"
const CAPITAL_BAND_HEIGHT := 16.0
const CAPITAL_BAND_WIDTH_RATIO := 0.82

## Per-ring wall kit: [curtain strip, tower, gatehouse].
const RING_ART := {
	"OuterWall": ["hoh_wall_outer.png", "hoh_tower_outer.png", "hoh_gate_outer.png"],
	"MiddleWall": ["hoh_wall_middle.png", "hoh_tower_middle.png", "hoh_gate_middle.png"],
	"InnerWall": ["hoh_wall_inner.png", "hoh_tower_inner.png", "hoh_gate_inner.png"],
}

## Outer ring — the commons. Solid; the north-south road (x -32..32) is clear.
const COMMONS_STRUCTURES := [
	["hoh_commons_house_a.png", Vector2(-520, 400)],
	["hoh_commons_house_b.png", Vector2(-420, 400)],
	["hoh_commons_house_c.png", Vector2(-320, 400)],
	["hoh_commons_house_d.png", Vector2(-520, 700)],
	["hoh_commons_house_e.png", Vector2(-420, 780)],
	["hoh_commons_house_f.png", Vector2(-300, 800)],
	["hoh_commons_shop_a.png", Vector2(300, 380)],
	["hoh_commons_shop_b.png", Vector2(400, 400)],
	["hoh_commons_shop_c.png", Vector2(500, 400)],
	["hoh_commons_inn.png", Vector2(520, 700)],
	["hoh_commons_smithy.png", Vector2(400, 780)],
	["hoh_granary.png", Vector2(300, 800)],
	["hoh_market_hall.png", Vector2(-200, 340)],
	# The two market stalls the stallkeepers stand in front of.
	["hoh_market_stall_a.png", Vector2(-150, 430)],
	["hoh_market_stall_b.png", Vector2(150, 430)],
	# Well set beside the road rather than on it.
	["hoh_commons_well.png", Vector2(-120, 610)],
]

## Middle ring — the noble quarter. The two house seats keep the positions the
## banners and the "Hired Blades" march target were already built around.
const NOBLE_STRUCTURES := [
	["hoh_falkenrath_manor.png", Vector2(-440, -60)],
	["hoh_drachenstein_manor.png", Vector2(440, -60)],
	["hoh_manor_a.png", Vector2(-250, -170)],
	["hoh_manor_b.png", Vector2(250, -170)],
	["hoh_manor_c.png", Vector2(-560, -140)],
	["hoh_manor_d.png", Vector2(560, -140)],
	["hoh_barracks.png", Vector2(-500, -450)],
	["hoh_stable.png", Vector2(-330, -360)],
	["hoh_garden_pavilion.png", Vector2(-140, 130)],
	["hoh_noble_chapel.png", Vector2(150, 130)],
	["hoh_academy.png", Vector2(-300, -280)],
	["hoh_guardhouse.png", Vector2(300, -280)],
]

## Inner ring — the palace ward. Everything sits north of the throne (0, -444)
## and clear of the PalaceForecourt trigger, so the Succession Court still runs.
const PALACE_STRUCTURES := [
	["hoh_palace_center.png", Vector2(0, -500)],
	["hoh_palace_wing_l.png", Vector2(-140, -500)],
	["hoh_palace_wing_r.png", Vector2(140, -500)],
	["hoh_throne_hall.png", Vector2(0, -560)],
	["hoh_cathedral.png", Vector2(-280, -560)],
	["hoh_treasury.png", Vector2(280, -560)],
	["hoh_royal_stable.png", Vector2(-300, -420)],
	["hoh_court_house.png", Vector2(300, -420)],
	["hoh_colonnade_a.png", Vector2(-340, -300)],
	["hoh_colonnade_b.png", Vector2(340, -300)],
	["hoh_fountain_house.png", Vector2(-240, -350)],
	["hoh_royal_monument.png", Vector2(-100, -300)],
]

## Court gates the player walks through — drawn behind the actors, never solid.
const PASSABLE_GATES := [
	["hoh_royal_gate.png", Vector2(0, INNER_B + 22.0)],
	["hoh_noble_gate.png", Vector2(-180, 244)],
	["hoh_noble_gate.png", Vector2(180, 244)],
]

var _ground_layer: TileMapLayer
var _cliff_layer: TileMapLayer
var _ysort_layer: TileMapLayer
var _player: Node2D
var _city_root: Node2D
var _decor_root: Node2D
var _spawn_root: Node2D

var _middle_gate_blocker: StaticBody2D
var _inner_gate_blocker: StaticBody2D
var _middle_gate_open := false
var _palace_banner_sprites: Array[Sprite2D] = []
var _drachenstein_banner_sprites: Array[Sprite2D] = []

var _friedrich: Node = null
var _aldemar: Node = null
var _blades: Array = []
var _blades_wave := 0
var _vault_guards: Array = []
var _traitors: Array = []
var _traitors_spawned := false

var _poll_left := POLL_INTERVAL
var _coup_music_on := false
var _gate_toast_cooldown := 0.0
var _transition_started := false


func _ready() -> void:
	global.transition_scene = false
	global.mark_scene_visited(SCENE_PATH)
	global.play_background_music_candidates(CITY_MUSIC, -12.0)
	_player = get_node_or_null("ground/cliff/ysort/player")
	_setup_layers()
	_paint_terrain()
	_ensure_roots()
	_build_perimeter_collision()
	_build_rings()
	_build_roads_and_plazas()
	_build_commons()
	_build_noble_quarter()
	_build_palace_ward()
	_build_cast()
	_build_interactables()
	_build_transitions()
	_restore_quest_state()
	_apply_pending_spawn_marker()
	var first_visit := false
	if towns != null:
		first_visit = not bool(towns.get_state(TOWN_ID).get("visited", false))
		towns.mark_visited(TOWN_ID)
	if first_visit:
		global.queue_tutorial_text("Hohenfels, the Royal City. Three walls, two houses, one throne.")


func _process(delta: float) -> void:
	_gate_toast_cooldown = maxf(0.0, _gate_toast_cooldown - delta)
	_poll_left -= delta
	if _poll_left > 0.0:
		return
	_poll_left = POLL_INTERVAL
	_poll_blades_defense()
	_poll_succession_court()


# ---------------------------------------------------------------------------
# Terrain painting (deterministic — copied technique from rift_path_2.gd)
# ---------------------------------------------------------------------------

func _setup_layers() -> void:
	_ground_layer = get_node_or_null("ground") as TileMapLayer
	_cliff_layer = get_node_or_null("ground/cliff") as TileMapLayer
	_ysort_layer = get_node_or_null("ground/cliff/ysort") as TileMapLayer


func _paint_terrain() -> void:
	if _ground_layer == null or _cliff_layer == null or _ysort_layer == null:
		push_warning("hohenfels: tile layers missing; terrain not painted")
		return
	var grass_tile := _collect_dominant_tile_data(_ground_layer)
	var cliff_tile := _collect_dominant_tile_data(_cliff_layer)
	_ground_layer.clear()
	_cliff_layer.clear()
	_ysort_layer.clear()
	if grass_tile.is_empty():
		grass_tile = {"source_id": 1, "atlas_coords": Vector2i(0, 0), "alternative_tile": 0}
	for cell_x in range(MAP_CELL_LEFT, MAP_CELL_RIGHT):
		for cell_y in range(MAP_CELL_TOP, MAP_CELL_BOTTOM):
			_paint_cell_data(_ground_layer, Vector2i(cell_x, cell_y), grass_tile)
	if cliff_tile.is_empty():
		return
	# Two-cell-thick cliff frame around the whole map (visual enclosure; the
	# hard collision comes from _build_perimeter_collision).
	for cell_x in range(MAP_CELL_LEFT, MAP_CELL_RIGHT):
		for row in [MAP_CELL_TOP, MAP_CELL_TOP + 1, MAP_CELL_BOTTOM - 2, MAP_CELL_BOTTOM - 1]:
			_paint_cell_data(_cliff_layer, Vector2i(cell_x, row), cliff_tile)
	for cell_y in range(MAP_CELL_TOP, MAP_CELL_BOTTOM):
		for column in [MAP_CELL_LEFT, MAP_CELL_LEFT + 1, MAP_CELL_RIGHT - 2, MAP_CELL_RIGHT - 1]:
			_paint_cell_data(_cliff_layer, Vector2i(column, cell_y), cliff_tile)


func _collect_dominant_tile_data(layer: TileMapLayer) -> Dictionary:
	var counts: Dictionary = {}
	var entries: Dictionary = {}
	for cell in layer.get_used_cells():
		var source_id := layer.get_cell_source_id(cell)
		if source_id < 0:
			continue
		var atlas_coords := layer.get_cell_atlas_coords(cell)
		var alternative_tile := layer.get_cell_alternative_tile(cell)
		var key := "%d|%d|%d|%d" % [source_id, atlas_coords.x, atlas_coords.y, alternative_tile]
		counts[key] = int(counts.get(key, 0)) + 1
		entries[key] = {
			"source_id": source_id,
			"atlas_coords": atlas_coords,
			"alternative_tile": alternative_tile,
		}
	var best_key := ""
	var best_count := -1
	for key_variant in counts.keys():
		var key := String(key_variant)
		if int(counts[key]) > best_count:
			best_key = key
			best_count = int(counts[key])
	return entries.get(best_key, {}) as Dictionary


func _paint_cell_data(layer: TileMapLayer, cell: Vector2i, tile_data: Dictionary) -> void:
	layer.set_cell(
		cell,
		int(tile_data["source_id"]),
		tile_data["atlas_coords"] as Vector2i,
		int(tile_data["alternative_tile"])
	)


func _build_perimeter_collision() -> void:
	var body := StaticBody2D.new()
	body.name = "PerimeterCollision"
	body.collision_layer = CollisionLayers.WORLD
	body.collision_mask = 0
	add_child(body)
	var left := float(MAP_CELL_LEFT * TILE) + 24.0
	var right := float(MAP_CELL_RIGHT * TILE) - 24.0
	var top := float(MAP_CELL_TOP * TILE) + 24.0
	var bottom := float(MAP_CELL_BOTTOM * TILE) - 24.0
	var width := right - left
	var height := bottom - top
	_add_static_rect(body, Vector2((left + right) * 0.5, top), Vector2(width + 64.0, 32.0))
	_add_static_rect(body, Vector2((left + right) * 0.5, bottom), Vector2(width + 64.0, 32.0))
	_add_static_rect(body, Vector2(left, (top + bottom) * 0.5), Vector2(32.0, height + 64.0))
	_add_static_rect(body, Vector2(right, (top + bottom) * 0.5), Vector2(32.0, height + 64.0))


func _add_static_rect(body: StaticBody2D, center: Vector2, size: Vector2) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = center
	body.add_child(shape)


# ---------------------------------------------------------------------------
# City construction helpers
# ---------------------------------------------------------------------------

func _ensure_roots() -> void:
	var parent: Node = _ysort_layer if _ysort_layer != null else self
	_city_root = Node2D.new()
	_city_root.name = "city"
	_city_root.y_sort_enabled = true
	parent.add_child(_city_root)
	_decor_root = Node2D.new()
	_decor_root.name = "decor"
	_decor_root.y_sort_enabled = false
	_decor_root.z_index = -5
	_city_root.add_child(_decor_root)
	_spawn_root = Node2D.new()
	_spawn_root.name = "runtime_spawns"
	_spawn_root.y_sort_enabled = true
	parent.add_child(_spawn_root)


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var texture: Texture2D = load(path)
		if texture != null:
			return texture
	push_warning("hohenfels: missing texture %s" % path)
	return null


## Hand-placed building sprite (bottom-center anchored) with an optional
## StaticBody2D footprint from TownRegistry.BUILDING_DEFS. Buildings here are
## scene-local set dressing (not registry layouts), so no damage bookkeeping.
func _building(building_id: String, pos: Vector2, tint: Color = Color.WHITE,
		sprite_scale: float = 1.0, with_collision: bool = true) -> Sprite2D:
	var def: Dictionary = TownRegistryLib.BUILDING_DEFS.get(building_id, {})
	var size: Vector2 = def.get("size", Vector2(32, 32))
	var sprite := Sprite2D.new()
	sprite.name = "B_%s" % building_id
	sprite.position = pos
	sprite.centered = false
	sprite.offset = Vector2(-size.x / 2.0, -size.y)
	sprite.texture = _load_texture(TownRegistryLib.building_texture_path(building_id))
	sprite.modulate = tint
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	_city_root.add_child(sprite)
	if with_collision and def.has("footprint"):
		var foot: Rect2 = def["footprint"]
		var body := StaticBody2D.new()
		body.name = "body"
		body.collision_layer = CollisionLayers.WORLD
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = foot.size
		shape.shape = rect
		shape.position = foot.position + foot.size / 2.0
		body.add_child(shape)
		sprite.add_child(body)
	return sprite


func _prop(prop_id: String, pos: Vector2, tint: Color = Color.WHITE) -> Sprite2D:
	var def: Dictionary = TownRegistryLib.PROP_DEFS.get(prop_id, {})
	var size: Vector2 = def.get("size", Vector2(16, 16))
	var sprite := Sprite2D.new()
	sprite.name = "P_%s" % prop_id
	sprite.position = pos
	sprite.centered = false
	sprite.offset = Vector2(-size.x / 2.0, -size.y)
	sprite.texture = _load_texture(TownRegistryLib.prop_texture_path(prop_id))
	sprite.modulate = tint
	_city_root.add_child(sprite)
	if def.has("footprint"):
		var foot: Rect2 = def["footprint"]
		var body := StaticBody2D.new()
		body.collision_layer = CollisionLayers.WORLD
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = foot.size
		shape.shape = rect
		shape.position = foot.position + foot.size / 2.0
		body.add_child(shape)
		sprite.add_child(body)
	return sprite


func _capital_texture(file_name: String) -> Texture2D:
	var path := CAPITAL_ART_DIR + file_name
	if not ResourceLoader.exists(path):
		push_warning("hohenfels: missing capital sprite %s" % path)
		return null
	var texture := load(path) as Texture2D
	if texture == null:
		push_warning("hohenfels: capital sprite %s failed to load" % path)
	return texture


## Bespoke Hohenfels structure: bottom-centre anchored sprite in the ysorted
## city root, plus a thin base-band StaticBody2D when `solid`. Wall runs,
## towers and gatehouses are placed non-solid — the rings carry their own
## merged collision bodies and the gate openings must stay walkable.
func _capital_building(file_name: String, pos: Vector2, tint: Color = Color.WHITE,
		solid: bool = true) -> Sprite2D:
	var texture := _capital_texture(file_name)
	if texture == null:
		return null
	var sprite := Sprite2D.new()
	sprite.name = "H_%s" % file_name.get_basename()
	sprite.position = pos
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.texture = texture
	sprite.modulate = tint
	_city_root.add_child(sprite)
	if solid:
		var band_width := maxf(8.0, texture.get_width() * CAPITAL_BAND_WIDTH_RATIO)
		var body := StaticBody2D.new()
		body.name = "body"
		body.collision_layer = CollisionLayers.WORLD
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(band_width, CAPITAL_BAND_HEIGHT)
		shape.shape = rect
		shape.position = Vector2(0, -CAPITAL_BAND_HEIGHT * 0.5)
		body.add_child(shape)
		sprite.add_child(body)
	return sprite


## Gatehouse / court gate: parented to the non-ysorted decor root so the player
## always walks in FRONT of the arch instead of disappearing behind it.
func _capital_gate(file_name: String, pos: Vector2, tint: Color = Color.WHITE) -> Sprite2D:
	var texture := _capital_texture(file_name)
	if texture == null:
		return null
	var sprite := Sprite2D.new()
	sprite.name = "G_%s" % file_name.get_basename()
	sprite.position = pos
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.texture = texture
	sprite.modulate = tint
	_decor_root.add_child(sprite)
	return sprite


func _decor(decor_id: String, pos: Vector2, repeat := Vector2i.ONE, tint: Color = Color.WHITE) -> void:
	var texture := _load_texture(TownRegistryLib.decor_texture_path(decor_id))
	if texture == null:
		return
	var size: Vector2 = (TownRegistryLib.DECOR_DEFS.get(decor_id, {}) as Dictionary).get("size", Vector2(32, 32))
	for ix in range(maxi(1, repeat.x)):
		for iy in range(maxi(1, repeat.y)):
			var sprite := Sprite2D.new()
			sprite.position = pos + Vector2(ix * size.x, iy * size.y)
			sprite.texture = texture
			sprite.modulate = tint
			_decor_root.add_child(sprite)


# ---------------------------------------------------------------------------
# Walls / rings
# ---------------------------------------------------------------------------

func _build_rings() -> void:
	_build_ring("OuterWall", OUTER_L, OUTER_R, OUTER_T, OUTER_B, Color.WHITE)
	_build_ring("MiddleWall", MID_L, MID_R, MID_T, MID_B, Color.WHITE)
	_build_ring("InnerWall", INNER_L, INNER_R, INNER_T, INNER_B, MARBLE_TINT)
	# Gate blockers: middle needs level >= 8, inner needs the adoption stage.
	_middle_gate_blocker = _make_gate_blocker("MiddleGateBlocker", Vector2(0, MID_B))
	_inner_gate_blocker = _make_gate_blocker("InnerGateBlocker", Vector2(0, INNER_B))
	_make_gate_check_area("MiddleGateCheck", Vector2(0, MID_B + 52.0), Callable(self, "_on_middle_gate_check"))
	_make_gate_check_area("InnerGateCheck", Vector2(0, INNER_B + 52.0), Callable(self, "_on_inner_gate_check"))


func _build_ring(ring_name: String, left: float, right: float, top: float, bottom: float, tint: Color) -> void:
	# This ring's own curtain strip, tower and gatehouse (all verified tileable
	# at WALL_STEP); falls back to the shared fort kit if the art is missing.
	var kit: Array = RING_ART.get(ring_name, []) as Array
	var wall_art := String(kit[0]) if kit.size() > 0 else ""
	var tower_art := String(kit[1]) if kit.size() > 1 else ""
	var gate_art := String(kit[2]) if kit.size() > 2 else ""
	var wall_texture := _capital_texture(wall_art) if not wall_art.is_empty() else null
	# Visual wall segments (ysorted sprites, never solid — the merged ring body
	# below is the collision).
	var x := left + WALL_STEP
	while x <= right - WALL_STEP:
		_ring_wall_piece(wall_art, wall_texture, "fort_wall_h", Vector2(x, top + 16.0), tint)
		if x < -GATE_HALF_WIDTH or x > GATE_HALF_WIDTH:
			_ring_wall_piece(wall_art, wall_texture, "fort_wall_h", Vector2(x, bottom + 16.0), tint)
		x += WALL_STEP
	var y := top + WALL_STEP
	while y <= bottom - WALL_STEP:
		_ring_wall_piece(wall_art, wall_texture, "fort_wall_v", Vector2(left, y + 16.0), tint)
		_ring_wall_piece(wall_art, wall_texture, "fort_wall_v", Vector2(right, y + 16.0), tint)
		y += WALL_STEP
	# Corner + gate towers, and the gate house over the south opening.
	for tower_pos in [Vector2(left, top + 20.0), Vector2(right, top + 20.0),
			Vector2(left, bottom + 20.0), Vector2(right, bottom + 20.0),
			Vector2(-GATE_HALF_WIDTH - 28.0, bottom + 18.0),
			Vector2(GATE_HALF_WIDTH + 28.0, bottom + 18.0)]:
		if tower_art.is_empty() or _capital_building(tower_art, tower_pos as Vector2, tint, false) == null:
			_building("fort_tower", tower_pos as Vector2, tint, 1.0, false)
	if gate_art.is_empty() or _capital_gate(gate_art, Vector2(0, bottom + 22.0), tint) == null:
		_building("fort_gate", Vector2(0, bottom + 22.0), tint, 1.0, false)
	# Merged collision strips (one body per ring; gate opening left free).
	var body := StaticBody2D.new()
	body.name = "%sCollision" % ring_name
	body.collision_layer = CollisionLayers.WORLD
	body.collision_mask = 0
	add_child(body)
	var mid_y := (top + bottom) * 0.5
	_add_static_rect(body, Vector2((left + right) * 0.5, top), Vector2(right - left + 16.0, 14.0))
	_add_static_rect(body, Vector2(left, mid_y), Vector2(14.0, bottom - top + 16.0))
	_add_static_rect(body, Vector2(right, mid_y), Vector2(14.0, bottom - top + 16.0))
	var south_left_center := (left + (-GATE_HALF_WIDTH)) * 0.5
	var south_left_width := -GATE_HALF_WIDTH - left
	var south_right_center := (GATE_HALF_WIDTH + right) * 0.5
	_add_static_rect(body, Vector2(south_left_center, bottom), Vector2(south_left_width, 14.0))
	_add_static_rect(body, Vector2(south_right_center, bottom), Vector2(south_left_width, 14.0))


## One 32 px curtain-wall segment. The ring's own strip is repeated when it
## loaded (the texture is fetched once per ring, not once per segment); the
## shared fort_wall pieces are the fallback.
func _ring_wall_piece(wall_art: String, wall_texture: Texture2D, fallback_id: String,
		pos: Vector2, tint: Color) -> void:
	if wall_texture == null:
		_building(fallback_id, pos, tint, 1.0, false)
		return
	var sprite := Sprite2D.new()
	sprite.name = "H_%s" % wall_art.get_basename()
	sprite.position = pos
	sprite.centered = false
	sprite.offset = Vector2(-wall_texture.get_width() * 0.5, -wall_texture.get_height())
	sprite.texture = wall_texture
	sprite.modulate = tint
	_city_root.add_child(sprite)


func _make_gate_blocker(blocker_name: String, pos: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = blocker_name
	body.collision_layer = CollisionLayers.WORLD
	body.collision_mask = 0
	add_child(body)
	_add_static_rect(body, pos, Vector2(GATE_HALF_WIDTH * 2.0 + 8.0, 18.0))
	return body


func _make_gate_check_area(area_name: String, pos: Vector2, handler: Callable) -> void:
	var area := Area2D.new()
	area.name = area_name
	area.collision_layer = 0
	area.collision_mask = CollisionLayers.PLAYER
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(170.0, 46.0)
	shape.shape = rect
	area.add_child(shape)
	area.position = pos
	add_child(area)
	area.body_entered.connect(func(body: Node2D) -> void:
		if body != null and body.is_in_group("player"):
			handler.call())


func _on_middle_gate_check() -> void:
	if _middle_gate_open:
		return
	if _player_level() >= NOBLE_GATE_LEVEL:
		_open_middle_gate()
		global.queue_tutorial_text("Gate guard: \"A name the realm knows. Pass into the Noble Quarter.\"")
		return
	if _player != null and is_instance_valid(_player):
		_player.global_position = Vector2(_player.global_position.x, MID_B + 110.0)
		_player.set("velocity", Vector2.ZERO)
	if _gate_toast_cooldown <= 0.0:
		_gate_toast_cooldown = 3.0
		global.queue_tutorial_text("Gate guard: \"The Noble Quarter is no place for the unproven. Come back stronger.\" (Level %d required)" % NOBLE_GATE_LEVEL)


func _open_middle_gate() -> void:
	_middle_gate_open = true
	if _middle_gate_blocker != null and is_instance_valid(_middle_gate_blocker):
		_middle_gate_blocker.queue_free()
		_middle_gate_blocker = null


func _on_inner_gate_check() -> void:
	if _is_completed(Q_ADOPTION):
		return
	if _gate_toast_cooldown <= 0.0:
		_gate_toast_cooldown = 3.0
		global.queue_tutorial_text("The Palace Ward is sealed. Only members of the great houses may enter.")


func _open_inner_gate() -> void:
	if _inner_gate_blocker != null and is_instance_valid(_inner_gate_blocker):
		_inner_gate_blocker.queue_free()
		_inner_gate_blocker = null


# ---------------------------------------------------------------------------
# Districts
# ---------------------------------------------------------------------------

func _build_roads_and_plazas() -> void:
	# Dirt road: south gate -> middle gate -> inner gate.
	var y := OUTER_B - 16.0
	while y >= MID_B + 16.0:
		_decor("decor_road_dirt", Vector2(-16, y))
		_decor("decor_road_dirt", Vector2(16, y))
		y -= 32.0
	y = MID_B - 16.0
	while y >= INNER_B + 16.0:
		_decor("decor_road_dirt", Vector2(-16, y))
		_decor("decor_road_dirt", Vector2(16, y))
		y -= 32.0
	# Commons market plaza.
	_decor("decor_plaza_stone", Vector2(-160, 410), Vector2i(6, 3))
	# Noble quarter plaza around the fountain.
	_decor("decor_plaza_stone", Vector2(-96, -20), Vector2i(4, 2))
	# Palace ward: marble plaza + the red carpet road to the throne.
	_decor("decor_plaza_stone", Vector2(-128, -460), Vector2i(5, 3), MARBLE_TINT)
	y = INNER_B - 12.0
	while y >= -444.0:
		_decor("decor_carpet_red", Vector2(-16, y))
		_decor("decor_carpet_red", Vector2(16, y))
		y -= 32.0


func _build_commons() -> void:
	# The bespoke commons: houses, shops, market hall, inn, smithy and granary.
	for entry_variant in COMMONS_STRUCTURES:
		var entry := entry_variant as Array
		_capital_building(String(entry[0]), entry[1] as Vector2)
	# Court gates the player walks through (behind the actors, never solid).
	for entry_variant in PASSABLE_GATES:
		var entry := entry_variant as Array
		_capital_gate(String(entry[0]), entry[1] as Vector2)
	_prop("prop_lantern_post", Vector2(-90, 560))
	_prop("prop_lantern_post", Vector2(90, 560))
	_prop("prop_lantern_post", Vector2(-90, 340))
	_prop("prop_lantern_post", Vector2(90, 340))
	_prop("prop_sign", Vector2(44, 660))
	_prop("prop_crates", Vector2(-210, 640))
	_prop("prop_barrel", Vector2(-184, 648))
	_prop("prop_cart", Vector2(230, 590))
	_prop("prop_hay", Vector2(-660, 620))
	_prop("prop_banner_falkenrath", Vector2(-96, 876))
	_prop("prop_banner_drachenstein", Vector2(96, 876))


func _build_noble_quarter() -> void:
	# The bespoke noble quarter: the two house seats, the lesser manors, the
	# barracks (with the charter vault yard), stable, academy, chapel, pavilion
	# and quarter guardhouse.
	for entry_variant in NOBLE_STRUCTURES:
		var entry := entry_variant as Array
		_capital_building(String(entry[0]), entry[1] as Vector2)
	# House banners in front of their seats (ysort in front of the manors).
	_prop("prop_banner_falkenrath", Vector2(-496, -48))
	_prop("prop_banner_falkenrath", Vector2(-384, -48))
	var banner_west := _prop("prop_banner_drachenstein", Vector2(384, -48))
	var banner_east := _prop("prop_banner_drachenstein", Vector2(496, -48))
	_drachenstein_banner_sprites = [banner_west, banner_east]
	# Gardens, fountain.
	_prop("prop_fountain", Vector2(0, 60))
	_decor("decor_field_young", Vector2(-262, 118), Vector2i(2, 2))
	_decor("decor_field_young", Vector2(134, 118), Vector2i(2, 2))
	_prop("prop_lantern_post", Vector2(-70, 160))
	_prop("prop_lantern_post", Vector2(70, 160))
	# Vault yard dressing in front of the barracks.
	_prop("prop_brazier", Vector2(-560, -428))
	_prop("prop_brazier", Vector2(-440, -428))
	_prop("prop_crates", Vector2(-530, -406))


func _build_palace_ward() -> void:
	# The bespoke palace ward: imperial palace and its two wings, throne hall,
	# cathedral, treasury, royal stable, succession court house, colonnades,
	# fountain house and the imperial obelisk.
	for entry_variant in PALACE_STRUCTURES:
		var entry := entry_variant as Array
		_capital_building(String(entry[0]), entry[1] as Vector2)
	var banner_left := _prop("prop_banner_falkenrath", Vector2(-64, -466))
	var banner_right := _prop("prop_banner_falkenrath", Vector2(64, -466))
	_palace_banner_sprites = [banner_left, banner_right]
	_prop("prop_brazier", Vector2(-88, -440))
	_prop("prop_brazier", Vector2(88, -440))
	_prop("prop_fountain", Vector2(-180, -360), MARBLE_TINT)
	_prop("prop_fountain", Vector2(180, -360), MARBLE_TINT)
	_prop("prop_lantern_post", Vector2(-48, -300))
	_prop("prop_lantern_post", Vector2(48, -300))
	_prop("prop_throne", Vector2(0, -450), Color(1.15, 1.1, 0.95, 1.0))
	# The imperial ledger board — the steward beside it opens the town board
	# panel and hands over the crown's collected taxes.
	_prop("prop_town_board", PALACE_BOARD_POS)


# ---------------------------------------------------------------------------
# NPCs
# ---------------------------------------------------------------------------

func _build_cast() -> void:
	# Commons villagers (villager_npc instances, neutral, town_id hohenfels).
	_villager("farmer_m", "Benno", Vector2(-120, 520))
	_villager("farmer_f", "Mari", Vector2(140, 545))
	_villager("miner_m", "Cort", Vector2(-260, 600))
	_villager("fisher_f", "Lena", Vector2(260, 620))
	# Market stall traders.
	var grete := _cast_npc("merchant", "Stallkeeper Grete", Vector2(-150, 452))
	grete.interact = Callable(self, "_talk_trader_grete").bind(grete)
	var odo := _cast_npc("merchant", "Stallkeeper Odo", Vector2(150, 452))
	odo.interact = Callable(self, "_talk_trader_odo").bind(odo)
	# Royal guard patrols at the outer gate.
	var patrol_a := _cast_npc("royal_guard", "Royal Guard", Vector2(-84, 852))
	patrol_a.patrol_points = [Vector2(-84, 852), Vector2(-84, 740)]
	patrol_a.interact = Callable(self, "_talk_outer_guard").bind(patrol_a)
	var patrol_b := _cast_npc("royal_guard", "Royal Guard", Vector2(84, 852))
	patrol_b.patrol_points = [Vector2(84, 740), Vector2(84, 852)]
	patrol_b.interact = Callable(self, "_talk_outer_guard").bind(patrol_b)
	# Commons informants for "Whispers in the Commons".
	var jost := _cast_npc("elder", "Beggar Jost", Vector2(-350, 620))
	jost.interact = Callable(self, "_talk_informant").bind(jost, "heir_informant_jost",
		"They pay in fresh-minted crowns, the chancellor's men. Paid me to forget a wagon that rolled in by night.")
	var hilde := _cast_npc("farmer_f", "Washerwoman Hilde", Vector2(300, 480))
	hilde.interact = Callable(self, "_talk_informant").bind(hilde, "heir_informant_hilde",
		"I wash the palace linens. Ink stains, sir — decree ink, on gloves that never signed an honest paper.")
	var pieter := _cast_npc("miner_m", "Dockhand Pieter", Vector2(-40, 720))
	pieter.interact = Callable(self, "_talk_informant").bind(pieter, "heir_informant_pieter",
		"A smuggler stashed a strongbox behind the old west house by the wall. Falkenrath seal on the lock, I swear it.")
	# Middle gate guards.
	var mid_guard_a := _cast_npc("royal_guard", "Gate Sergeant", Vector2(-72, 302))
	mid_guard_a.interact = Callable(self, "_talk_middle_guard").bind(mid_guard_a)
	var mid_guard_b := _cast_npc("royal_guard", "Royal Guard", Vector2(72, 302))
	mid_guard_b.interact = Callable(self, "_talk_middle_guard").bind(mid_guard_b)
	# House Falkenrath.
	var kunibert := _cast_npc("venetian_noble", "Chancellor Kunibert von Falkenrath", Vector2(-420, 30), CRIMSON_TINT)
	kunibert.interact = Callable(self, "_talk_kunibert").bind(kunibert)
	var wilhelmina := _cast_npc("venetian_noble", "Wilhelmina von Falkenrath", Vector2(-352, 74), LIGHT_CRIMSON_TINT)
	wilhelmina.interact = Callable(self, "_talk_wilhelmina").bind(wilhelmina)
	# House Drachenstein.
	var adelheid := _cast_npc("noble_drachenstein", "Adelheid von Drachenstein", Vector2(440, 36))
	adelheid.interact = Callable(self, "_talk_adelheid").bind(adelheid)
	var isolde := _cast_npc("farmer_f", "Isolde von Drachenstein", Vector2(360, 88), BLUE_TINT)
	isolde.interact = Callable(self, "_talk_isolde").bind(isolde)
	_spawn_friedrich()
	# Inner gate guards.
	var inner_guard_a := _cast_npc("royal_guard", "Palace Guard", Vector2(-72, -198))
	inner_guard_a.interact = Callable(self, "_talk_inner_guard").bind(inner_guard_a)
	var inner_guard_b := _cast_npc("royal_guard", "Palace Guard", Vector2(72, -198))
	inner_guard_b.interact = Callable(self, "_talk_inner_guard").bind(inner_guard_b)
	# Palace steward: the imperial town board + the crown's tax collection.
	var steward := _cast_npc("elder", "Lord Steward Ansgar", STEWARD_POS)
	steward.interact = Callable(self, "_talk_steward").bind(steward)


func _villager(kind: String, display_name: String, pos: Vector2) -> void:
	if not ResourceLoader.exists(VILLAGER_SCENE_PATH):
		push_warning("hohenfels: villager scene missing")
		return
	var packed: PackedScene = load(VILLAGER_SCENE_PATH)
	if packed == null:
		return
	var npc := packed.instantiate()
	if npc == null:
		return
	if npc is Node2D:
		(npc as Node2D).position = pos
	_city_root.add_child(npc)
	if npc.has_method("configure"):
		npc.configure(TOWN_ID, kind, display_name, "", (npc as Node2D).global_position)


func _cast_npc(kind: String, display_name: String, pos: Vector2, tint: Color = Color.WHITE) -> CastNPC:
	var npc := CastNPC.new()
	npc.display_name = display_name
	npc.kind = kind
	npc.tint = tint
	npc.position = pos
	_city_root.add_child(npc)
	return npc


func _spawn_friedrich() -> void:
	if not ResourceLoader.exists(KNIGHT_SCENE_PATH):
		push_warning("hohenfels: town_knight scene missing; Friedrich skipped")
		return
	var packed: PackedScene = load(KNIGHT_SCENE_PATH)
	if packed == null:
		return
	var knight := packed.instantiate()
	if knight == null:
		return
	if knight is Node2D:
		(knight as Node2D).position = Vector2(486, 84)
	_city_root.add_child(knight)
	if knight.has_method("configure"):
		knight.configure(TOWN_ID, {"id": "friedrich", "name": "Marshal Friedrich von Drachenstein", "level": 12})
	# Subordinate mode: patrols the manor and fights raiders at the player's side.
	if knight.has_method("_enter_subordinate"):
		knight.call_deferred("_enter_subordinate", false)
	var sprite := knight.get_node_or_null("sprite") as AnimatedSprite2D
	if sprite != null:
		sprite.modulate = BLUE_TINT
	_friedrich = knight


# ---------------------------------------------------------------------------
# Interactables & transitions
# ---------------------------------------------------------------------------

func _build_interactables() -> void:
	# Smuggler stash (forged decree) behind the west commons house.
	_prop("prop_crates", Vector2(-720, 650))
	var stash := Interactable.new()
	stash.name = "SmugglerStash"
	stash.position = Vector2(-720, 650)
	stash.interact = Callable(self, "_on_stash_interact")
	add_child(stash)
	# Barracks vault (succession charter).
	var vault := Interactable.new()
	vault.name = "BarracksVault"
	vault.position = Vector2(-530, -404)
	vault.interact = Callable(self, "_on_vault_interact")
	add_child(vault)
	# The throne.
	var throne := Interactable.new()
	throne.name = "ThroneSeat"
	throne.position = Vector2(0, -444)
	throne.interact = Callable(self, "_on_throne_interact")
	add_child(throne)
	# Palace forecourt trigger for the Succession Court confrontation.
	var forecourt := Area2D.new()
	forecourt.name = "PalaceForecourt"
	forecourt.collision_layer = 0
	forecourt.collision_mask = CollisionLayers.PLAYER
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(300.0, 120.0)
	shape.shape = rect
	forecourt.add_child(shape)
	forecourt.position = Vector2(0, -400)
	add_child(forecourt)
	forecourt.body_entered.connect(_on_forecourt_entered)


func _build_transitions() -> void:
	var area := Area2D.new()
	area.name = "farmlands_transition_point"
	area.collision_layer = 0
	area.collision_mask = CollisionLayers.PLAYER
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(150.0, 44.0)
	shape.shape = rect
	area.add_child(shape)
	area.position = Vector2(0, OUTER_B + 40.0)
	add_child(area)
	area.body_entered.connect(_on_south_gate_body_entered)


func _on_south_gate_body_entered(body: Node2D) -> void:
	if _transition_started or body == null or not body.is_in_group("player"):
		return
	_transition_started = true
	global.queue_scene_spawn_marker(FARMLANDS_SCENE_PATH, "HohenfelsGateSpawn")
	global.transition_with_loading(FARMLANDS_SCENE_PATH, "The North Road")


func _apply_pending_spawn_marker() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var marker_name := global.consume_scene_spawn_marker(String(scene_file_path))
	if marker_name.is_empty():
		# No queued marker == the player arrived by fast travel. Once crowned the
		# palace is their seat, so warping home lands inside the palace ward
		# (DESIGN section 8: "the palace as a fast-travel home").
		if not _is_completed(Q_CROWN):
			return
		marker_name = PALACE_SPAWN_MARKER
	var marker := find_child(marker_name, true, false) as Node2D
	if marker != null:
		_player.global_position = marker.global_position
		_player.set("velocity", Vector2.ZERO)


# ---------------------------------------------------------------------------
# Quest state helpers (persistent via the towns autoload quests dict)
# ---------------------------------------------------------------------------

func _is_accepted(quest_id: String) -> bool:
	return towns != null and bool(towns.get_quest_state(TOWN_ID, quest_id).get("accepted", false))


func _is_completed(quest_id: String) -> bool:
	return towns != null and bool(towns.get_quest_state(TOWN_ID, quest_id).get("completed", false))


func _set_flag(flag_id: String) -> void:
	if towns != null:
		towns.accept_quest(TOWN_ID, flag_id)


func _informants_done() -> int:
	var count := 0
	for flag_id in FLAG_INFORMANTS:
		if _is_accepted(String(flag_id)):
			count += 1
	return count


## complete_quest pays a default 10 rep for registry-unknown quest ids; the
## +5 top-up lands each stage on the assignment baseline of +15 rep.
func _complete_stage(quest_id: String, coins: int, xp: int) -> void:
	if towns == null:
		return
	towns.complete_quest(TOWN_ID, quest_id)
	towns.add_reputation(TOWN_ID, 5)
	if _player != null and is_instance_valid(_player):
		if coins > 0 and _player.has_method("add_coins"):
			_player.call("add_coins", coins)
		if xp > 0 and _player.has_method("add_xp"):
			_player.call("add_xp", xp)


func _player_level() -> int:
	if _player == null or not is_instance_valid(_player):
		return 1
	var level_variant: Variant = _player.get("level")
	return int(level_variant) if level_variant != null else 1


func _has_ruled_town() -> bool:
	if towns == null:
		return false
	for town_id in TownRegistryLib.town_ids():
		if String(town_id) == TOWN_ID:
			continue
		if towns.get_stance(String(town_id)) == "ruled":
			return true
	return false


func _entry_requirements_met() -> bool:
	return _player_level() >= HEIR_ENTRY_LEVEL and _has_ruled_town()


func _restore_quest_state() -> void:
	if _is_completed(Q_ADOPTION):
		_open_inner_gate()
	if _is_completed(Q_CROWN):
		_swap_palace_banners_to_drachenstein()
	# Vault guards stand as long as the charter quest runs and the charter
	# has not been lifted yet.
	if _is_accepted(Q_CHARTER) and not _is_completed(Q_CHARTER) and not _is_accepted(FLAG_CHARTER_TAKEN):
		_spawn_vault_guards()
	# The coup is refought from the traitor guards if the scene reloads mid-stage.
	if _is_accepted(Q_COURT) and not _is_completed(Q_COURT):
		_spawn_traitor_guards()


# ---------------------------------------------------------------------------
# Dialogue plumbing
# ---------------------------------------------------------------------------

func _ui() -> Object:
	if not ResourceLoader.exists(TOWN_UI_SCRIPT_PATH):
		return null
	var script: Script = load(TOWN_UI_SCRIPT_PATH) as Script
	if script == null:
		return null
	for method in script.get_script_method_list():
		if String(method.get("name", "")) == "get_singleton":
			return script.call("get_singleton", get_tree()) as Object
	return null


func _open_dialogue(source: Node, config: Dictionary) -> void:
	var ui := _ui()
	if ui != null and ui.has_method("open_dialogue"):
		ui.call("open_dialogue", source, config)
		return
	var body := String(config.get("body", ""))
	if body.is_empty():
		var pages: Array = config.get("pages", [])
		if not pages.is_empty():
			body = String(pages[0])
	global.queue_tutorial_text("%s: \"%s\"" % [String(config.get("speaker", "?")), body])


func _open_trade(source: Node, title: String, stock: Array) -> void:
	var ui := _ui()
	if ui != null and ui.has_method("open_trade"):
		ui.call("open_trade", source, {
			"title": title,
			"stock": stock,
			"on_trade": Callable(self, "_on_stall_trade"),
		})
		return
	global.queue_tutorial_text("The stallkeeper shrugs — the market is closed today.")


func _on_stall_trade(value: Variant = 0) -> void:
	if towns != null and (value is int or value is float):
		towns.record_trade(TOWN_ID, int(value))


# ---------------------------------------------------------------------------
# Cast dialogue
# ---------------------------------------------------------------------------

func _talk_trader_grete(npc: Node) -> void:
	_open_trade(npc, "Grete's Provisions", [
		{"id": "wheat", "name": "Wheat", "buy": 5, "sell": 2},
		{"id": "deer_meat", "name": "Deer Meat", "buy": 14, "sell": 6},
		{"id": "cooked_deer", "name": "Cooked Deer", "buy": 32, "sell": 15},
		{"id": "turkey_drumstick", "name": "Turkey Drumstick", "buy": 16, "sell": 7},
	])


func _talk_trader_odo(npc: Node) -> void:
	_open_trade(npc, "Odo's Tinctures", [
		{"id": "small_heal_potion", "name": "Small Healing Potion", "buy": 11, "sell": 5},
		{"id": "medium_heal_potion", "name": "Medium Healing Potion", "buy": 95, "sell": 45},
		{"id": "mana_potion", "name": "Mana Potion", "buy": 26, "sell": 12},
		{"id": "big_heal_potion", "name": "Big Healing Potion", "buy": 260, "sell": 120},
	])


func _talk_outer_guard(npc: Node) -> void:
	var body := "Welcome to Hohenfels, traveler. Keep your blade sheathed in the commons and your coin close at the stalls."
	if _is_completed(Q_CROWN):
		body = "Your Imperial Majesty! The outer watch stands ready."
	_open_dialogue(npc, {"speaker": "Royal Guard", "subtitle": "Outer Gate Watch", "body": body})


func _talk_middle_guard(npc: Node) -> void:
	var body := "The Noble Quarter lies beyond. Prove your name in the world first — the houses do not receive nobodies. (Level %d)" % NOBLE_GATE_LEVEL
	if _is_completed(Q_CROWN):
		body = "Majesty. The quarter is honored."
	elif _middle_gate_open or _player_level() >= NOBLE_GATE_LEVEL:
		body = "Pass freely. The houses are... restless of late. Falkenrath gold moves in the dark."
	_open_dialogue(npc, {"speaker": "Gate Sergeant", "subtitle": "Middle Gate", "body": body})


func _talk_inner_guard(npc: Node) -> void:
	var body := "None enter the Palace Ward but the blood of the two houses. Move along."
	if _is_completed(Q_CROWN):
		body = "Long live Emperor of House Drachenstein! The ward is yours."
	elif _is_completed(Q_ADOPTION):
		body = "An adopted Drachenstein... the law is the law. The gate stands open to you."
	_open_dialogue(npc, {"speaker": "Palace Guard", "subtitle": "Inner Gate", "body": body})


## Palace steward — the imperial rewards desk (DESIGN section 8): the town
## board panel (tax rate, edicts, rebuilds) and the crown's tax stream.
func _talk_steward(npc: Node) -> void:
	var config := {
		"speaker": "Lord Steward Ansgar",
		"subtitle": "Keeper of the Imperial Ledger",
	}
	if towns == null:
		config["body"] = "The imperial ledgers are sealed and the counting house is dark."
		_open_dialogue(npc, config)
		return
	if String(towns.get_stance(TOWN_ID)) != "ruled":
		config["body"] = "I keep the crown's ledger, not the crown's secrets. Bring me an Emperor with a lawful claim and the books are yours to read."
		_open_dialogue(npc, config)
		return
	var treasury := int(towns.get_state(TOWN_ID).get("treasury", 0))
	var options: Array = []
	if treasury > 0:
		options.append({
			"label": "Collect the crown's taxes (%d coins)" % treasury,
			"action": Callable(self, "_collect_imperial_taxes"),
		})
	options.append({
		"label": "Open the imperial ledger",
		"action": Callable(self, "_open_imperial_board"),
	})
	config["body"] = "Majesty. The crown's tax stream stands at %d coins, and the imperial edicts await your seal." % treasury
	config["options"] = options
	config["leave_label"] = "Later"
	_open_dialogue(npc, config)


func _collect_imperial_taxes() -> void:
	if towns == null:
		return
	var collected := int(towns.collect_taxes(TOWN_ID))
	if collected <= 0:
		global.queue_tutorial_text("Steward Ansgar: \"The imperial coffers are empty for now, Majesty. Taxes take days to ripen.\"")
		return
	global.queue_tutorial_text("Steward Ansgar hands over the crown's taxes: +%d coins." % collected)


func _open_imperial_board() -> void:
	var ui := _ui()
	if ui != null and ui.has_method("open_town_board"):
		ui.call("open_town_board", TOWN_ID)
		return
	global.queue_tutorial_text("The imperial ledger cannot be opened right now.")


func _talk_kunibert(npc: Node) -> void:
	var body := "Chancellor Kunibert, at your service — briefly. The succession is a formality; the Falkenrath term will simply... continue. The realm values steady hands."
	if _is_completed(Q_CROWN):
		body = "So the throne has a new occupant. Enjoy the weight of it. House Falkenrath is patient — we measure in decades."
	elif _is_completed(Q_ADOPTION):
		body = "Adopted? A street-sword in Drachenstein blue. Adelheid grows desperate. Do not mistake a name for a claim."
	_open_dialogue(npc, {"speaker": "Kunibert von Falkenrath", "subtitle": "Chancellor of the Realm", "body": body})


func _talk_wilhelmina(npc: Node) -> void:
	var body := "Wilhelmina von Falkenrath. Heir, they say — though father's chancellor does the saying. Do you find this city beautiful? I find it a cage with excellent masonry."
	if _is_completed(Q_CROWN):
		body = "You took the crown my family clutched too hard. Between us? The cage needed opening. Rule better than we did."
	_open_dialogue(npc, {"speaker": "Wilhelmina von Falkenrath", "subtitle": "Heir of House Falkenrath", "body": body})


func _talk_isolde(npc: Node) -> void:
	var body := "You're the wanderer everyone whispers about! Grandmother says the crown is stolen quietly, with paper. I'd rather it were dragons."
	if _is_completed(Q_CROWN):
		body = "You're my house now! Cousin! Wait until the harvest feast — you sit at the head of the table."
	elif _is_completed(Q_ADOPTION):
		body = "Cousin! It's strange to say. Good-strange. Grandmother hasn't smiled like this in years."
	_open_dialogue(npc, {"speaker": "Isolde von Drachenstein", "subtitle": "Youngest of House Drachenstein", "body": body})


func _talk_informant(npc: Node, flag_id: String, secret: String) -> void:
	var speaker := "Commons Folk"
	if npc != null and "display_name" in npc:
		speaker = String(npc.get("display_name"))
	if not _is_accepted(Q_WHISPERS) or _is_completed(Q_WHISPERS):
		_open_dialogue(npc, {"speaker": speaker, "body": "Hard times in the commons, friend. Spare a coin for an honest tongue?"})
		return
	if _is_accepted(flag_id):
		_open_dialogue(npc, {"speaker": speaker, "body": "I've told you all I dare. Take it to the Drachenstein lady before my nerve fails."})
		return
	_open_dialogue(npc, {
		"speaker": speaker,
		"subtitle": "Informant",
		"body": secret,
		"options": [{"label": "Noted. Stay safe.", "action": Callable(self, "_confirm_informant").bind(flag_id)}],
	})


func _confirm_informant(flag_id: String) -> void:
	_set_flag(flag_id)
	var done := _informants_done()
	global.queue_tutorial_text("Whispers gathered: %d / 3 informants." % done)
	if done >= 3 and not _is_accepted(FLAG_DECREE):
		global.queue_tutorial_text("A smuggler's strongbox waits behind the old west house in the commons.")


func _on_stash_interact() -> void:
	if not _is_accepted(Q_WHISPERS) or _is_completed(Q_WHISPERS):
		global.queue_tutorial_text("A battered strongbox. The lock holds firm.")
		return
	if _informants_done() < 3:
		global.queue_tutorial_text("The lock needs a trick. Someone in the commons must know it. (%d / 3 informants)" % _informants_done())
		return
	if _is_accepted(FLAG_DECREE):
		global.queue_tutorial_text("Empty — you already carry the forged decree.")
		return
	_set_flag(FLAG_DECREE)
	global.queue_tutorial_text("You found the forged succession decree! Deliver it to Adelheid von Drachenstein.")


func _on_vault_interact() -> void:
	if not _is_accepted(Q_CHARTER) or _is_completed(Q_CHARTER):
		global.queue_tutorial_text("The barracks vault. Royal property — sealed.")
		return
	if _is_accepted(FLAG_CHARTER_TAKEN):
		global.queue_tutorial_text("The vault stands open and empty. The charter is in your hands.")
		return
	_set_flag(FLAG_CHARTER_TAKEN)
	global.queue_tutorial_text("You recover the Succession Charter! Bring it to Adelheid von Drachenstein.")


# ---------------------------------------------------------------------------
# Adelheid — questline hub
# ---------------------------------------------------------------------------

func _talk_adelheid(npc: Node) -> void:
	var config := {"speaker": "Adelheid von Drachenstein", "subtitle": "Matriarch of House Drachenstein"}
	if _is_completed(Q_CROWN):
		config["body"] = "My Emperor. The realm breathes easier under an honest crown. House Drachenstein stands behind the throne — where it belongs."
		_open_dialogue(npc, config)
		return
	if _is_completed(Q_COURT):
		config["body"] = "Aldemar has yielded and his court is scattered. Only one act remains: sit the throne. Go — Hohenfels waits for its Emperor."
		_open_dialogue(npc, config)
		return
	if _is_accepted(Q_COURT):
		config["body"] = "The coup ends today. Fight through the traitor guard in the Palace Ward and put Aldemar to the question before the palace doors. Friedrich would go in your stead if his oath allowed it."
		_open_dialogue(npc, config)
		return
	if _is_completed(Q_ADOPTION):
		config["body"] = "You wear our name now — and the law hears you. The Succession Court convenes in the Palace Ward, but Kunibert has packed it with bought steel. Break the coup: the traitor guards, then Aldemar himself."
		config["options"] = [{"label": "Begin the Succession Court", "action": Callable(self, "_accept_court")}]
		_open_dialogue(npc, config)
		return
	if _is_completed(Q_CHARTER):
		config["pages"] = [
			"Decree, blades, charter — you have carried this house on your back. There is one door left, and only family may pass it.",
			"By the old law, a matriarch may adopt whom the house owes a blood-debt. Kneel, wanderer. Rise a Drachenstein.",
		]
		config["options"] = [{"label": "Kneel before the matriarch", "action": Callable(self, "_perform_adoption")}]
		_open_dialogue(npc, config)
		return
	if _is_accepted(Q_CHARTER):
		if _is_accepted(FLAG_CHARTER_TAKEN):
			config["body"] = "The charter — unbroken seal and all. With this, the court must hear us. You have my gratitude, and more than that: my trust."
			config["options"] = [{"label": "Hand over the charter", "action": Callable(self, "_finish_charter")}]
		else:
			config["body"] = "The Succession Charter lies in the barracks vault in the west yard, behind Falkenrath halberds. Cut through and bring it home."
		_open_dialogue(npc, config)
		return
	if _is_completed(Q_BLADES):
		config["body"] = "Twice now this house owes you blood. The Falkenraths stole more than time — they stole the Succession Charter itself from our archive and locked it in the barracks vault. Retrieve it."
		config["options"] = [{"label": "Accept: The Succession Charter", "action": Callable(self, "_accept_charter")}]
		_open_dialogue(npc, config)
		return
	if _is_accepted(Q_BLADES):
		config["body"] = "The blades will come for us in the dark — hired men strike at night. Stay near the manor when the sun falls. Friedrich will stand with you."
		_open_dialogue(npc, config)
		return
	if _is_completed(Q_WHISPERS):
		config["body"] = "The forged decree proves the plot, and Kunibert knows we hold it. He will not wait for courts. Hired blades gather already — defend this manor when night comes."
		config["options"] = [{"label": "Accept: Blades in the Night", "action": Callable(self, "_accept_blades")}]
		_open_dialogue(npc, config)
		return
	if _is_accepted(Q_WHISPERS):
		if _is_accepted(FLAG_DECREE):
			config["body"] = "You have it? The forged decree, with the chancellor's own seal-press marks. Give it here — this is the first stone out of the Falkenrath wall."
			config["options"] = [{"label": "Deliver the forged decree", "action": Callable(self, "_finish_whispers")}]
		else:
			config["body"] = "The commons see everything. Three tongues know pieces of the plot — a beggar, a washerwoman, a dockhand. Gather all three, then find the smugglers' stash they speak of. (%d / 3)" % _informants_done()
		_open_dialogue(npc, config)
		return
	if _entry_requirements_met():
		config["pages"] = [
			"You are the landed wanderer — the one towns bend the knee to. Good. I need someone the crown cannot buy.",
			"Emperor Aldemar's ten years are spent, yet House Falkenrath schemes to keep the throne with forged paper. Help me stop them, and I will open doors no sword can.",
		]
		config["options"] = [{"label": "Accept: Whispers in the Commons", "action": Callable(self, "_accept_whispers")}]
		_open_dialogue(npc, config)
		return
	var missing: Array[String] = []
	if _player_level() < HEIR_ENTRY_LEVEL:
		missing.append("a name proven in battle (level %d)" % HEIR_ENTRY_LEVEL)
	if not _has_ruled_town():
		missing.append("land of your own — rule at least one town")
	config["body"] = "A promising stranger, but the game of houses devours the unready. Return when you have %s. Then we will speak of thrones." % " and ".join(missing)
	_open_dialogue(npc, config)


func _accept_whispers() -> void:
	if towns != null:
		towns.accept_quest(TOWN_ID, Q_WHISPERS)
	global.queue_tutorial_text("Quest accepted: Whispers in the Commons — talk to 3 informants in the outer commons.")


func _finish_whispers() -> void:
	if not _is_accepted(FLAG_DECREE):
		return
	_complete_stage(Q_WHISPERS, 200, 400)
	global.queue_tutorial_text("Quest complete: Whispers in the Commons. (+15 reputation)")


func _accept_blades() -> void:
	if towns != null:
		towns.accept_quest(TOWN_ID, Q_BLADES)
	_blades_wave = 0
	global.queue_tutorial_text("Quest accepted: Blades in the Night — guard the Drachenstein manor after nightfall.")


func _accept_charter() -> void:
	if towns != null:
		towns.accept_quest(TOWN_ID, Q_CHARTER)
	_spawn_vault_guards()
	global.queue_tutorial_text("Quest accepted: The Succession Charter — raid the barracks vault in the west yard.")


func _finish_charter() -> void:
	if not _is_accepted(FLAG_CHARTER_TAKEN):
		return
	_complete_stage(Q_CHARTER, 300, 700)
	global.queue_tutorial_text("Quest complete: The Succession Charter. (+15 reputation)")


func _perform_adoption() -> void:
	if towns != null:
		towns.accept_quest(TOWN_ID, Q_ADOPTION)
	_complete_stage(Q_ADOPTION, 0, 500)
	_open_inner_gate()
	_glow_banners()
	global.queue_tutorial_text("The banners of House Drachenstein blaze. You are ADOPTED — a Drachenstein by law.")
	global.queue_tutorial_text("The Inner Gate opens. The Palace Ward — and the Succession Court — await.")
	global.add_social_xp(3)


func _accept_court() -> void:
	if towns != null:
		towns.accept_quest(TOWN_ID, Q_COURT)
	_spawn_traitor_guards()
	global.queue_tutorial_text("Quest accepted: The Succession Court — break the coup in the Palace Ward.")


func _glow_banners() -> void:
	for sprite in _drachenstein_banner_sprites:
		if sprite == null or not is_instance_valid(sprite):
			continue
		var tween := create_tween()
		tween.set_loops(3)
		tween.tween_property(sprite, "modulate", GOLD_GLOW, 0.4)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.4)


func _swap_palace_banners_to_drachenstein() -> void:
	var texture := _load_texture(TownRegistryLib.prop_texture_path("prop_banner_drachenstein"))
	if texture == null:
		return
	for sprite in _palace_banner_sprites:
		if sprite != null and is_instance_valid(sprite):
			sprite.texture = texture


# ---------------------------------------------------------------------------
# Stage 2 — Blades in the Night
# ---------------------------------------------------------------------------

func _is_night() -> bool:
	if global.get_active_night_factor() >= 0.35:
		return true
	var hour := global.get_world_clock_hour()
	return hour >= 21.0 or hour < 4.0


func _poll_blades_defense() -> void:
	if not _is_accepted(Q_BLADES) or _is_completed(Q_BLADES):
		return
	_purge_dead(_blades)
	if _blades_wave == 0:
		if _player == null or not is_instance_valid(_player):
			return
		if _is_night() and _player.global_position.distance_to(DRACHENSTEIN_MANOR_POS) <= 520.0:
			_blades_wave = 1
			_spawn_blade_wave([Vector2(140, 210), Vector2(0, 230), Vector2(-140, 210)])
			global.queue_tutorial_text("Steel glints in the dark — hired blades storm the Noble Quarter!")
		return
	if not _blades.is_empty():
		return
	if _blades_wave == 1:
		_blades_wave = 2
		_spawn_blade_wave([Vector2(600, -300), Vector2(560, -180), Vector2(300, 240)])
		global.queue_tutorial_text("A second wave slips over the garden walls!")
	elif _blades_wave == 2:
		_blades_wave = 3
		_complete_stage(Q_BLADES, 250, 600)
		global.queue_tutorial_text("The manor stands and the hired blades lie broken. (+15 reputation)")
		global.queue_tutorial_text("Marshal Friedrich salutes you: \"Well fought. Mother will hear of this.\"")


func _spawn_blade_wave(positions: Array) -> void:
	for pos_variant in positions:
		var raider := _spawn_hostile("barbarian", pos_variant as Vector2, 520, 34, 8, 160, 25)
		if raider == null:
			continue
		if raider.has_method("set_march_target"):
			raider.call("set_march_target", DRACHENSTEIN_MANOR_POS)
		_blades.append(raider)


# ---------------------------------------------------------------------------
# Stage 3 — vault guards
# ---------------------------------------------------------------------------

func _spawn_vault_guards() -> void:
	_purge_dead(_vault_guards)
	if not _vault_guards.is_empty():
		return
	for pos in [Vector2(-566, -420), Vector2(-436, -420)]:
		var guard := _spawn_hostile("royal_guard", pos, 780, 48, 12, 260, 40)
		if guard != null:
			_vault_guards.append(guard)


# ---------------------------------------------------------------------------
# Stage 5 — The Succession Court
# ---------------------------------------------------------------------------

func _spawn_traitor_guards() -> void:
	if _traitors_spawned:
		return
	_traitors_spawned = true
	for pos in [Vector2(-130, -320), Vector2(130, -320), Vector2(-70, -390), Vector2(70, -390)]:
		var traitor := _spawn_hostile("royal_guard", pos, 950, 58, 14, 340, 60)
		if traitor == null:
			continue
		var sprite: AnimatedSprite2D = null
		if traitor.has_method("_get_anim_sprite"):
			sprite = traitor.call("_get_anim_sprite") as AnimatedSprite2D
		if sprite != null:
			sprite.modulate = Color(1.05, 0.72, 0.68, 1.0)
		_traitors.append(traitor)


func _on_forecourt_entered(body: Node2D) -> void:
	if body == null or not body.is_in_group("player"):
		return
	if not _is_accepted(Q_COURT) or _is_completed(Q_COURT):
		return
	_purge_dead(_traitors)
	if not _traitors.is_empty():
		if _gate_toast_cooldown <= 0.0:
			_gate_toast_cooldown = 4.0
			global.queue_tutorial_text("Traitor guards bar the palace doors — cut them down first!")
		return
	if _aldemar != null and is_instance_valid(_aldemar):
		return
	_confront_aldemar()


func _confront_aldemar() -> void:
	_open_dialogue(self, {
		"speaker": "Aldemar von Falkenrath",
		"subtitle": "Emperor of Hohenfels",
		"pages": [
			"So. The Drachensteins found themselves a sword after all — a landed lord in borrowed blue. My court lies bleeding on my own marble.",
			"Ten years I carried this realm, and ten more I would have carried it. If paper will not keep my crown, then steel must. Draw, Drachenstein.",
		],
		"options": [{"label": "Face the Emperor", "action": Callable(self, "_spawn_aldemar_duel")}],
		"leave_label": "Withdraw",
	})


func _spawn_aldemar_duel() -> void:
	if _aldemar != null and is_instance_valid(_aldemar):
		return
	if not ResourceLoader.exists(KNIGHT_SCENE_PATH):
		push_warning("hohenfels: town_knight scene missing; Aldemar duel skipped")
		_on_aldemar_defeated(null, null)
		return
	var packed: PackedScene = load(KNIGHT_SCENE_PATH)
	if packed == null:
		return
	var boss := packed.instantiate()
	if boss == null:
		return
	if boss is Node2D:
		(boss as Node2D).position = Vector2(0, -430)
	_spawn_root.add_child(boss)
	# Empty town_id: the knight duel logic runs standalone (no town takeover
	# side-effects); the throne — stage 6 — grants the actual rule.
	if boss.has_method("configure"):
		boss.configure("", {"id": "aldemar", "name": "Emperor Aldemar von Falkenrath", "level": 14})
	boss.set("base_max_health", 4700)
	boss.set("health_growth", 100)
	boss.set("base_attack", 81)
	boss.set("attack_growth", 3)
	boss.set("base_defense", 20)
	boss.set("xp_reward", 2200)
	if boss.has_method("_recalculate_stats"):
		boss.call("_recalculate_stats", true)
	boss.set("current_health", boss.get("current_max_health"))
	var sprite := boss.get_node_or_null("sprite") as AnimatedSprite2D
	if sprite != null:
		var frames: SpriteFrames = TownSpritesLib.build_frames(TownSpritesLib.character_sheet("emperor"))
		if frames != null:
			sprite.sprite_frames = frames
			if frames.has_animation(&"front_idle"):
				sprite.play(&"front_idle")
	if boss.has_signal("died"):
		boss.connect("died", Callable(self, "_on_aldemar_defeated"))
	_aldemar = boss
	# Duel-style boss: town_knight duels target ONLY the player.
	if boss.has_method("_start_duel"):
		boss.call_deferred("_start_duel", false)
	global.queue_tutorial_text("Emperor Aldemar draws the sword of state! (Level 14 duel — only you can face him.)")


func _on_aldemar_defeated(_victim: Node = null, _killer: Node = null) -> void:
	if _is_completed(Q_COURT):
		return
	_complete_stage(Q_COURT, 500, 1500)
	global.queue_tutorial_text("Aldemar yields! \"The crown was never mine to keep... take it, if the throne will bear you.\"")
	global.queue_tutorial_text("Quest complete: The Succession Court. Sit the throne before the palace to be crowned.")


func _poll_succession_court() -> void:
	_purge_dead(_traitors)
	var fight_active := false
	if _is_accepted(Q_COURT) and not _is_completed(Q_COURT):
		if not _traitors.is_empty():
			fight_active = true
		elif _aldemar != null and is_instance_valid(_aldemar):
			var boss_state := ""
			if _aldemar.has_method("get_knight_state"):
				boss_state = String(_aldemar.call("get_knight_state"))
			fight_active = boss_state == "duel"
	if fight_active and not _coup_music_on:
		_coup_music_on = true
		if global.has_method("set_encounter_music_candidates"):
			global.set_encounter_music_candidates(COUP_MUSIC, 1.0, -7.5, 8.0)
	elif not fight_active and _coup_music_on:
		_coup_music_on = false
		if global.has_method("clear_encounter_music"):
			global.clear_encounter_music()


# ---------------------------------------------------------------------------
# Stage 6 — Coronation
# ---------------------------------------------------------------------------

func _on_throne_interact() -> void:
	if _is_completed(Q_CROWN):
		var treasury_hint := ""
		if towns != null:
			treasury_hint = " The crown's tax stream flows — Steward Ansgar keeps the ledger west of the throne road."
		global.queue_tutorial_text("You sit the throne of Hohenfels. The realm is quiet.%s" % treasury_hint)
		return
	if not _is_completed(Q_COURT):
		global.queue_tutorial_text("The imperial throne. Falkenrath guards would cut down any pretender who touched it.")
		return
	_open_dialogue(self, {
		"speaker": "The Throne of Hohenfels",
		"subtitle": "Coronation",
		"pages": [
			"The court is broken, the coup undone. Adelheid stands at your right, Friedrich at your left, and little Isolde holds the cushion with the crown.",
			"The Succession Charter is read aloud. By blood-debt and by law, the house of the falcon yields the term to the house of the dragon — to YOU.",
		],
		"options": [{"label": "Take the throne", "action": Callable(self, "_do_coronation")}],
		"leave_label": "Not yet",
	})


func _do_coronation() -> void:
	if towns == null:
		return
	towns.complete_quest(TOWN_ID, Q_CROWN)
	towns.set_ruler_player(TOWN_ID, false)
	_swap_palace_banners_to_drachenstein()
	_glow_banners()
	if _player != null and is_instance_valid(_player) and _player.has_method("add_xp"):
		_player.call("add_xp", 2000)
	global.queue_tutorial_text("The crown settles. ALL HAIL THE EMPEROR OF HOHENFELS!")
	global.queue_tutorial_text("Imperial rule begins: collect the crown's taxes and seal edicts with Lord Steward Ansgar in the palace ward.")
	global.queue_tutorial_text("The palace is your seat now — fast-travel to Hohenfels and you will land inside the palace ward.")
	global.add_social_xp(5)
	if not global.great_fog_defeated:
		global.queue_tutorial_text("Yet the crown turns cold. A scarlet mist coils beneath the throne...")
		_call_finale_after_coronation()

func _call_finale_after_coronation() -> void:
	await get_tree().create_timer(3.2).timeout
	global.transition_with_loading(
		"res://scenes/World/the_royal_throne_room.tscn",
		"The Royal Throne Room",
		0.85,
		0.75
	)


# ---------------------------------------------------------------------------
# Hostile spawning (reuses barbarian.tscn; NEVER configure_raid here)
# ---------------------------------------------------------------------------

func _spawn_hostile(sheet_kind: String, pos: Vector2, hp: int, attack: int,
		defense: int, xp: int, coins: int) -> Node:
	if not ResourceLoader.exists(BARBARIAN_SCENE_PATH):
		push_warning("hohenfels: barbarian scene missing; hostile skipped")
		return null
	var packed: PackedScene = load(BARBARIAN_SCENE_PATH)
	if packed == null:
		return null
	var hostile := packed.instantiate()
	if hostile == null:
		return null
	hostile.set("barbarian_kind", sheet_kind)
	hostile.set("barbarian_base_health", hp)
	hostile.set("barbarian_base_attack", attack)
	hostile.set("barbarian_base_defense", defense)
	hostile.set("barbarian_xp_reward", xp)
	hostile.set("barbarian_coin_reward", coins)
	if hostile is Node2D:
		(hostile as Node2D).position = pos
	_spawn_root.add_child(hostile)
	return hostile


func _purge_dead(pool: Array) -> void:
	for index in range(pool.size() - 1, -1, -1):
		var entry: Variant = pool[index]
		var node := entry as Node
		if node == null or not is_instance_valid(node):
			pool.remove_at(index)
			continue
		if node.has_method("is_alive") and not bool(node.call("is_alive")):
			pool.remove_at(index)


# ---------------------------------------------------------------------------
# Inner classes: lightweight cast NPC + interactable (code-built, lore-npc
# interaction pattern: ~92 px + E / right-click, custom dialogue via town_ui)
# ---------------------------------------------------------------------------

class CastNPC:
	extends CharacterBody2D

	const TownSpritesInner := preload("res://scripts/town/town_sprites.gd")
	const INTERACT_DISTANCE := 92.0
	const PATROL_SPEED := 34.0

	var display_name := "Citizen"
	var kind := "farmer_m"
	var tint := Color.WHITE
	var interact := Callable()
	var patrol_points: Array = []

	var _sprite: AnimatedSprite2D
	var _player_ref: Node2D
	var _facing := Vector2.DOWN
	var _patrol_index := 0
	var _wait_left := 1.5

	func _ready() -> void:
		collision_layer = CollisionLayers.ACTORS
		collision_mask = CollisionLayers.WORLD | CollisionLayers.ACTORS
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		name = "Cast_%s" % display_name.replace(" ", "_")
		_sprite = AnimatedSprite2D.new()
		_sprite.name = "sprite"
		_sprite.position = Vector2(0, -14)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.modulate = tint
		add_child(_sprite)
		var frames: SpriteFrames = TownSpritesInner.build_frames(TownSpritesInner.character_sheet(kind))
		if frames != null:
			_sprite.sprite_frames = frames
			if frames.has_animation(&"front_idle"):
				_sprite.play(&"front_idle")
		else:
			push_warning("hohenfels CastNPC: missing sheet for kind %s" % kind)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(10, 14)
		shape.shape = rect
		shape.position = Vector2(0, -7)
		add_child(shape)
		var label := Label.new()
		label.position = Vector2(-70, -52)
		label.size = Vector2(140, 18)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text = display_name
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		add_child(label)
		call_deferred("_resolve_player")

	func _resolve_player() -> void:
		var tree := get_tree()
		if tree == null:
			return
		var node := tree.get_first_node_in_group("player")
		if node is Node2D:
			_player_ref = node

	func _physics_process(delta: float) -> void:
		if _player_ref == null or not is_instance_valid(_player_ref):
			_resolve_player()
		var player_near := _player_ref != null and is_instance_valid(_player_ref) \
			and global_position.distance_squared_to(_player_ref.global_position) <= INTERACT_DISTANCE * INTERACT_DISTANCE
		if player_near:
			velocity = Vector2.ZERO
			_facing = (_player_ref.global_position - global_position).normalized()
		elif patrol_points.size() >= 2:
			var target: Vector2 = patrol_points[_patrol_index]
			var to_target := target - global_position
			if to_target.length() <= 6.0:
				velocity = Vector2.ZERO
				_wait_left -= delta
				if _wait_left <= 0.0:
					_wait_left = 2.5
					_patrol_index = (_patrol_index + 1) % patrol_points.size()
			else:
				velocity = to_target.normalized() * PATROL_SPEED
		else:
			velocity = Vector2.ZERO
		move_and_slide()
		_update_animation()

	func _update_animation() -> void:
		if _sprite == null or _sprite.sprite_frames == null:
			return
		var moving := velocity.length_squared() > 4.0
		if moving:
			_facing = velocity.normalized()
		var base := "walk" if moving else "idle"
		var animation_name := "front_" + base
		var flip := false
		if absf(_facing.x) >= absf(_facing.y) and _facing.length_squared() > 0.0001:
			animation_name = "side_" + base
			flip = _facing.x < 0.0
		elif _facing.y < 0.0:
			animation_name = "back_" + base
		if not _sprite.sprite_frames.has_animation(StringName(animation_name)):
			return
		_sprite.flip_h = flip
		if _sprite.animation != StringName(animation_name) or not _sprite.is_playing():
			_sprite.play(StringName(animation_name))

	func _input(event: InputEvent) -> void:
		if event == null or not interact.is_valid():
			return
		if get_viewport() != null and get_viewport().is_input_handled():
			return
		if _player_ref == null or not is_instance_valid(_player_ref):
			return
		if global_position.distance_squared_to(_player_ref.global_position) > INTERACT_DISTANCE * INTERACT_DISTANCE:
			return
		if _player_ref.has_method("_can_accept_world_input") and not bool(_player_ref.call("_can_accept_world_input")):
			return
		var pressed := false
		if event is InputEventKey:
			var key_event := event as InputEventKey
			pressed = key_event.pressed and not key_event.echo and key_event.keycode == KEY_E
		elif event is InputEventMouseButton:
			var mouse_event := event as InputEventMouseButton
			pressed = mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT
		if pressed:
			get_viewport().set_input_as_handled()
			interact.call()


class Interactable:
	extends Node2D

	const INTERACT_DISTANCE := 72.0

	var interact := Callable()
	var _player_ref: Node2D

	func _ready() -> void:
		call_deferred("_resolve_player")

	func _resolve_player() -> void:
		var tree := get_tree()
		if tree == null:
			return
		var node := tree.get_first_node_in_group("player")
		if node is Node2D:
			_player_ref = node

	func _input(event: InputEvent) -> void:
		if event == null or not interact.is_valid():
			return
		if get_viewport() != null and get_viewport().is_input_handled():
			return
		if _player_ref == null or not is_instance_valid(_player_ref):
			_resolve_player()
			return
		if global_position.distance_squared_to(_player_ref.global_position) > INTERACT_DISTANCE * INTERACT_DISTANCE:
			return
		if _player_ref.has_method("_can_accept_world_input") and not bool(_player_ref.call("_can_accept_world_input")):
			return
		var pressed := false
		if event is InputEventKey:
			var key_event := event as InputEventKey
			pressed = key_event.pressed and not key_event.echo and key_event.keycode == KEY_E
		elif event is InputEventMouseButton:
			var mouse_event := event as InputEventMouseButton
			pressed = mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT
		if pressed:
			get_viewport().set_input_as_handled()
			interact.call()
