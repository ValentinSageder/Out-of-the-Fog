extends Node2D

## Velmare, the Serene City — a capital built ON the water (DESIGN section 6,
## CONTRACTS section 7). Fully code-built scene (rift_boss_realm precedent):
## a teal-green sea backdrop (rift_sea shader), six marble island plazas
## connected by marble bridges, the Doge palace, market stalls, gondolas —
## and the five-stage "Glass Ballot" questline that campaigns to make Lumi
## the new Doge. No combat spawns except the staged lagoon-cave smugglers.
## Everything is deterministic: fixed layout tables, no randomness across runs.

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")
const TownRegistry := preload("res://scripts/town/town_registry.gd")
const TownSprites := preload("res://scripts/town/town_sprites.gd")
const TownUI := preload("res://scripts/town/town_ui.gd")

const SCENE_PATH := "res://scenes/World/velmare.tscn"
const SCENE_FARMLANDS := "res://scenes/World/farmlands.tscn"
const FARMLANDS_RETURN_MARKER := "FromVelmareDock"
const VILLAGER_SCENE_PATH := "res://scenes/Town/villager_npc.tscn"
const BARBARIAN_SCENE_PATH := "res://scenes/Town/barbarian.tscn"
const LUMI_SCENE_PATH := "res://scenes/World/Lumi.tscn"
const RIFT_SEA_SHADER_PATH := "res://shaders/rift_sea.gdshader"

const TOWN_ID := "velmare"
const MUSIC_PATHS: Array[String] = [
	"res://music/song_against_the_fog.wav",
	"res://music/fern_von_hoffnung_weite.wav",
	"res://music/fern_von_hoffnung_erinnerung.wav",
	"res://music/hoffnung_und_freiheit_entfaltung.wav",
]
const MUSIC_VOLUME_DB := -12.0

const CELL := 64.0
const INTERACT_KEY := KEY_E

# --- Island plazas (px rects, all multiples of 64) ------------------------
const ISLANDS := {
	"harbor": Rect2(-192, 192, 384, 256),
	"grand": Rect2(-320, -448, 640, 384),
	"market": Rect2(-768, -256, 320, 320),
	"tax": Rect2(448, -256, 320, 320),
	"electors": Rect2(-704, -768, 256, 256),
	"cave": Rect2(448, -768, 256, 256),
}
# Marble bridges between the plazas (also 64-aligned walkable rects).
const BRIDGES := [
	Rect2(-64, -64, 128, 256),    # grand <-> harbor
	Rect2(-448, -192, 128, 128),  # market <-> grand
	Rect2(320, -192, 128, 128),   # grand <-> tax
	Rect2(-640, -512, 128, 256),  # electors <-> market
	Rect2(512, -512, 128, 256),   # tax <-> cave
]

const SEA_RECT := Rect2(-1250, -1150, 2500, 2000)
const SEA_DEEP := Color(0.022, 0.155, 0.130)
const SEA_MID := Color(0.050, 0.320, 0.260)
const SEA_COLD := Color(0.140, 0.430, 0.355)
const SEA_GLINT := Color(0.700, 0.880, 0.780)
const SEA_FALLBACK := Color(0.05, 0.28, 0.24)

const BRIDGE_TINT := Color(1.08, 1.07, 1.12, 1.0)
const CAVE_TINT := Color(0.62, 0.66, 0.74, 1.0)
const BANNER_TINT := Color(0.55, 0.95, 0.85, 1.0)

const DOCK_SPAWN_FALLBACK := Vector2(0, 352)
const PALACE_DOOR_POS := Vector2(0, -336)

# --- Glass Ballot questline ------------------------------------------------
const Q_REGATTA := "vel_regatta"
const Q_LEDGERS := "vel_ledgers"
const Q_ELECTORS := "vel_electors"
const Q_CAVES := "vel_caves"
const Q_FESTIVAL := "vel_festival"

const POP_REGATTA := 20
const POP_LEDGERS := 20
const POP_ELECTORS := 15
const POP_CAVES := 20
const POP_FESTIVAL := 15
const POP_VOTE_THRESHOLD := 90

const BRIBE_COST := 150
const FESTIVAL_COST := 250

# Glass Ballot victory rewards (DESIGN section 6): the merchant fleet cuts its
# prices for the lantern-bearer and the lagoon ferry runs free both ways.
const FLEET_DISCOUNT_MULTIPLIER := 0.85
# Where Lumi campaigns while the ballot is still being fought (beside Bianca on
# the palace plaza); she moves to the palace steps once she is Doge.
const LUMI_CAMPAIGN_POS := Vector2(-176, -320)
const LUMI_DOGE_POS := Vector2(-48, -320)

const RACE_DURATION := 60.0
const RACE_BUOY_POSITIONS := [
	Vector2(720, -48),    # tax isle, south-east corner
	Vector2(656, -560),   # lagoon-cave isle
	Vector2(-176, -416),  # grand plaza, beside the palace
	Vector2(-656, -720),  # electors' isle
	Vector2(-736, -48),   # market isle, finish
]
const RACE_BUOY_RADIUS := 36.0

const NIGHT_START_HOUR := 22.0
const NIGHT_END_HOUR := 6.0
const GUARD_SIGHT_RANGE := 120.0
const GUARD_CLOSE_RANGE := 56.0
const GUARD_SPEED := 44.0
const CAUGHT_GRACE_SECONDS := 4.0

const ELECTOR_IDS := ["grimani", "loredan", "contarini"]

# --- Bespoke Velmare structure set (art/Towns/generated/vel_*.png) ----------
# Manifest: tools/townart/manifest_velmare.json. Every entry below is a distinct
# sprite; the whole 52-piece set is placed. Solid pieces get a thin base-band
# StaticBody2D at their feet; pieces standing out on the lagoon are left
# non-solid because the shore collision already keeps the player off the water,
# and a body out there could only ever fight with the shore edge.
const CAPITAL_ART_DIR := "res://art/Towns/generated/"
const CAPITAL_BAND_HEIGHT := 16.0
const CAPITAL_BAND_WIDTH_RATIO := 0.82

const DOGE_PALACE_ART := "vel_doge_palace.png"

## Structures standing ON the island plazas — solid, placed clear of the bridge
## landings (128 px corridors), the quest interactables and the cast.
const CAPITAL_ISLAND_STRUCTURES := [
	# Grand plaza: the skyline and the arcaded ranges around the great square.
	["vel_basilica.png", Vector2(-240, -436)],
	["vel_campanile.png", Vector2(240, -436)],
	["vel_arcade_a.png", Vector2(-176, -80)],
	["vel_arcade_b.png", Vector2(176, -80)],
	["vel_arcade_c.png", Vector2(-288, -232)],
	["vel_arcade_d.png", Vector2(288, -232)],
	# Market isle: the guild and trade houses of the Rialto.
	["vel_loggia.png", Vector2(-608, 48)],
	["vel_guild_house_a.png", Vector2(-744, -200)],
	["vel_guild_house_b.png", Vector2(-472, -232)],
	["vel_guild_house_c.png", Vector2(-700, 20)],
	["vel_guild_house_d.png", Vector2(-496, 20)],
	["vel_guild_house_e.png", Vector2(-752, -72)],
	# Tax isle: the banco, the courthouse and the spice importer.
	["vel_bank.png", Vector2(700, -240)],
	["vel_courthouse.png", Vector2(500, 20)],
	["vel_spice_house.png", Vector2(700, 20)],
	# Electors' isle: the villas the bought votes live in.
	["vel_villa_a.png", Vector2(-470, -700)],
	["vel_villa_b.png", Vector2(-690, -520)],
	["vel_villa_c.png", Vector2(-470, -540)],
	# Lagoon-cave isle: the tenements stacked over the smugglers' water.
	["vel_tenement_a.png", Vector2(470, -700)],
	["vel_tenement_b.png", Vector2(686, -700)],
]

## Structures rising straight out of the lagoon along the canal edges — the
## waterfront, the palazzo fronts and the canal-house terraces. Decorative:
## unreachable behind the shore collision, so no bodies of their own.
const CAPITAL_WATER_STRUCTURES := [
	# Harbour waterfront.
	["vel_customs_house.png", Vector2(272, 340)],
	["vel_arsenal_gate.png", Vector2(-272, 340)],
	["vel_boathouse.png", Vector2(272, 448)],
	["vel_gondola_dock.png", Vector2(-272, 448)],
	["vel_warehouse_a.png", Vector2(-416, 448)],
	["vel_warehouse_b.png", Vector2(416, 448)],
	["vel_fish_market.png", Vector2(-288, 192)],
	["vel_water_gate.png", Vector2(288, 192)],
	# Grand canal palace fronts (clear of the bridge corridors).
	["vel_palazzo_a.png", Vector2(-384, -240)],
	["vel_palazzo_b.png", Vector2(-384, -400)],
	["vel_palazzo_c.png", Vector2(400, -240)],
	["vel_palazzo_d.png", Vector2(400, -400)],
	["vel_palazzo_e.png", Vector2(-176, -480)],
	["vel_palazzo_f.png", Vector2(176, -480)],
	# Canal-house terraces along the market and tax isles.
	["vel_canal_house_a.png", Vector2(-800, -200)],
	["vel_canal_house_b.png", Vector2(-800, -80)],
	["vel_canal_house_c.png", Vector2(-800, 40)],
	["vel_canal_house_d.png", Vector2(800, -200)],
	["vel_canal_house_e.png", Vector2(800, -80)],
	["vel_canal_house_f.png", Vector2(800, 40)],
	["vel_canal_house_g.png", Vector2(-416, 64)],
	["vel_canal_house_h.png", Vector2(416, 64)],
	# Workshops and halls on the far banks.
	["vel_glassworks.png", Vector2(-744, 144)],
	["vel_mask_shop.png", Vector2(-520, 144)],
	["vel_silk_house.png", Vector2(-416, -240)],
	["vel_council_hall.png", Vector2(-720, -280)],
	["vel_clocktower.png", Vector2(-380, -640)],
]

## The four bridge sprites laid over the walkable bridge routes in BRIDGES, so
## the crossings the player actually uses read as marble spans. Flat sprites
## under the actors — the decks must stay passable.
const CAPITAL_BRIDGE_DECKS := [
	["vel_bridge_grand.png", Vector2(0, 64)],       # grand <-> harbor
	["vel_bridge_arch.png", Vector2(-384, -128)],   # market <-> grand
	["vel_bridge_small.png", Vector2(384, -128)],   # grand <-> tax
	["vel_bridge_covered.png", Vector2(-576, -384)],# electors <-> market
	["vel_bridge_small.png", Vector2(576, -384)],   # tax <-> cave
]

const CAVE_WAVES := [
	[Vector2(528, -608), Vector2(640, -608)],
	[Vector2(512, -672), Vector2(656, -664)],
	[Vector2(544, -720), Vector2(624, -712)],
]
const CAVE_MOUTH_POS := Vector2(576, -656)
const LUCIA_SPAWN_POS := Vector2(576, -616)
const ESCORT_FOLLOW_DISTANCE := 40.0
const ESCORT_SPEED := 88.0

# ---------------------------------------------------------------------------

var _player: Node2D
var _actors: Node2D
var _geometry: Node2D
var _dock_spawn: Vector2 = DOCK_SPAWN_FALLBACK
var _walkable_lookup: Dictionary = {}
var _bridge_lookup: Dictionary = {}
var _cave_lookup: Dictionary = {}

var _interactables: Array[Dictionary] = []
var _hint_root: Node2D
var _hint_label: Label
var _building_counter := 0
var _prop_counter := 0

var _lantern_sprites: Array[Sprite2D] = []
var _gondola_sprites: Array[Sprite2D] = []
var _cave_vignette: Polygon2D

var _ottavio: Node2D
var _lumi_node: Node2D
var _lucia: Node2D
var _lucia_sprite: AnimatedSprite2D
var _escort_active := false

var _guards: Array[Dictionary] = []
var _caught_until := -1000.0

var _race_active := false
var _race_time_left := 0.0
var _race_index := 0
var _race_buoys: Array[Node2D] = []

var _cave_fight_active := false
var _cave_wave_index := 0
var _cave_enemies: Array[Node2D] = []

var _boat_cooldown_until := -1000.0
var _transition_started := false


# ---------------------------------------------------------------------------
# Setup
# ---------------------------------------------------------------------------

func _ready() -> void:
	global.transition_scene = false
	_actors = get_node_or_null("actors") as Node2D
	_player = get_node_or_null("actors/player") as Node2D
	var dock_marker := get_node_or_null("actors/DockSpawn") as Node2D
	if dock_marker != null:
		_dock_spawn = dock_marker.global_position
	var first_visit := not _town_visited()
	if towns != null and towns.has_method("mark_visited"):
		towns.mark_visited(TOWN_ID)
	global.mark_scene_visited(SCENE_PATH)
	global.play_background_music_candidates(MUSIC_PATHS, MUSIC_VOLUME_DB)

	_geometry = Node2D.new()
	_geometry.name = "geometry"
	add_child(_geometry)

	_build_sea()
	_build_walkable_lookup()
	_paint_plazas()
	_build_shore_collision()
	_build_buildings()
	_build_props_and_decor()
	_build_npcs()
	_build_quest_objects()
	_build_hint_widget()
	_apply_persistent_state()
	_apply_pending_spawn_marker()
	# Deferred: the TownUI singleton parents itself to /root, which is busy
	# while this scene is still being added to the tree.
	call_deferred("_refresh_popularity_widget")
	if towns != null and towns.has_signal("reputation_changed"):
		var rep_call := Callable(self, "_on_town_reputation_changed")
		if not towns.reputation_changed.is_connected(rep_call):
			towns.reputation_changed.connect(rep_call)
	if first_visit:
		global.queue_tutorial_text("Velmare, the Serene City — canals, coin and quiet corruption.")
		global.queue_tutorial_text("Find the clerk Bianca on the palace plaza to the north.")


func _exit_tree() -> void:
	# Only talk to an ALREADY existing singleton here — never spawn one while
	# the tree is tearing this scene down.
	var ui := _existing_ui()
	if ui != null and ui.has_method("hide_popularity"):
		ui.hide_popularity()
	if towns != null and towns.has_signal("reputation_changed"):
		var rep_call := Callable(self, "_on_town_reputation_changed")
		if towns.reputation_changed.is_connected(rep_call):
			towns.reputation_changed.disconnect(rep_call)


func _process(delta: float) -> void:
	_update_hint_widget()
	_update_race(delta)
	_update_guards(delta)
	_update_cave_fight()
	_update_escort(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == INTERACT_KEY:
			if _try_interact():
				get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------
# Small shared helpers
# ---------------------------------------------------------------------------

func _ui() -> CanvasLayer:
	return TownUI.get_singleton(get_tree())


func _existing_ui() -> Node:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("TownUI")


func _town_state() -> Dictionary:
	if towns != null and towns.has_method("get_state"):
		return towns.get_state(TOWN_ID)
	return {}


func _town_visited() -> bool:
	return bool(_town_state().get("visited", false))


func _quest_accepted(quest_id: String) -> bool:
	if towns != null and towns.has_method("get_quest_state"):
		return bool(towns.get_quest_state(TOWN_ID, quest_id).get("accepted", false))
	return false


func _quest_completed(quest_id: String) -> bool:
	if towns != null and towns.has_method("get_quest_state"):
		return bool(towns.get_quest_state(TOWN_ID, quest_id).get("completed", false))
	return false


func _accept_stage(quest_id: String, toast: String) -> void:
	if towns != null and towns.has_method("accept_quest"):
		towns.accept_quest(TOWN_ID, quest_id)
	if not toast.is_empty():
		global.queue_tutorial_text(toast)
	# The campaign is live from the first accepted stage onward — Lumi takes
	# the plaza beside Bianca instead of waiting for the victory cutscene.
	if _campaign_running():
		_spawn_lumi_candidate()


func _complete_stage(quest_id: String, popularity: int, toast: String) -> void:
	if towns != null:
		if towns.has_method("complete_quest"):
			towns.complete_quest(TOWN_ID, quest_id)
		if towns.has_method("add_popularity"):
			towns.add_popularity(TOWN_ID, popularity)
	if not toast.is_empty():
		global.queue_tutorial_text(toast)
	_refresh_popularity_widget()


func _popularity() -> int:
	if towns != null and towns.has_method("get_popularity"):
		return int(towns.get_popularity(TOWN_ID))
	return 0


func _is_elected() -> bool:
	return bool(_town_state().get("velmare_lumi_doge", false))


## True once Velmare answers to the player (the Glass Ballot won). Drives the
## fleet discount at the stalls and the free ferry in both directions.
func _fleet_discount_active() -> bool:
	if towns == null or not towns.has_method("get_stance"):
		return false
	return String(towns.get_stance(TOWN_ID)) == "ruled"


func _fleet_price_multiplier(base: float) -> float:
	if not _fleet_discount_active():
		return base
	return base * FLEET_DISCOUNT_MULTIPLIER


## Any Glass Ballot stage started but the ballot not yet won — Lumi campaigns
## in the city she is running for during exactly this window.
func _campaign_running() -> bool:
	if _is_elected():
		return false
	for quest_id in [Q_REGATTA, Q_LEDGERS, Q_ELECTORS, Q_CAVES, Q_FESTIVAL]:
		if _quest_accepted(String(quest_id)):
			return true
	return false


func _bribes() -> Dictionary:
	var state := _town_state()
	if not (state.get("glass_bribes") is Dictionary):
		state["glass_bribes"] = {}
	return state["glass_bribes"]


func _persist_state() -> void:
	global.save_to_disk()


func _is_night() -> bool:
	var hour := float(global.get_world_clock_hour())
	return hour >= NIGHT_START_HOUR or hour < NIGHT_END_HOUR


func _player_coins() -> int:
	if _player != null and is_instance_valid(_player) and _player.has_method("get_coins"):
		return int(_player.call("get_coins"))
	return 0


func _player_spend(amount: int) -> bool:
	if _player != null and is_instance_valid(_player) and _player.has_method("spend_coins"):
		return bool(_player.call("spend_coins", amount))
	return false


func _load_texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		push_warning("velmare: missing texture %s" % path)
		return null
	return load(path) as Texture2D


func _on_town_reputation_changed(town_id: String, _value: int) -> void:
	if town_id == TOWN_ID:
		_refresh_popularity_widget()


func _refresh_popularity_widget() -> void:
	var ui := _ui()
	if ui != null and ui.has_method("show_popularity"):
		ui.show_popularity(_popularity())


func _on_velmare_trade(value: int) -> void:
	if towns != null and towns.has_method("record_trade"):
		towns.record_trade(TOWN_ID, int(value))


func _apply_pending_spawn_marker() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var marker_name := global.consume_scene_spawn_marker(SCENE_PATH)
	if marker_name.is_empty():
		return
	var marker := find_child(marker_name, true, false) as Node2D
	if marker != null:
		_player.global_position = marker.global_position
		_player.set("velocity", Vector2.ZERO)


# ---------------------------------------------------------------------------
# Sea, plazas, bridges, collision
# ---------------------------------------------------------------------------

func _build_sea() -> void:
	var sea := Polygon2D.new()
	sea.name = "VelmareSea"
	sea.z_index = -20
	sea.polygon = PackedVector2Array([
		SEA_RECT.position,
		Vector2(SEA_RECT.end.x, SEA_RECT.position.y),
		SEA_RECT.end,
		Vector2(SEA_RECT.position.x, SEA_RECT.end.y),
	])
	sea.uv = PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
	])
	var shader := load(RIFT_SEA_SHADER_PATH) as Shader if ResourceLoader.exists(RIFT_SEA_SHADER_PATH) else null
	if shader != null:
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("deep_color", SEA_DEEP)
		material.set_shader_parameter("mid_color", SEA_MID)
		material.set_shader_parameter("cold_color", SEA_COLD)
		material.set_shader_parameter("glint_color", SEA_GLINT)
		sea.material = material
	else:
		push_warning("velmare: rift_sea shader missing, flat teal fallback")
		sea.color = SEA_FALLBACK
	add_child(sea)


func _rect_cells(rect: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var start := Vector2i(floori(rect.position.x / CELL), floori(rect.position.y / CELL))
	var counts := Vector2i(int(round(rect.size.x / CELL)), int(round(rect.size.y / CELL)))
	for y in range(start.y, start.y + counts.y):
		for x in range(start.x, start.x + counts.x):
			out.append(Vector2i(x, y))
	return out


func _build_walkable_lookup() -> void:
	_walkable_lookup.clear()
	_bridge_lookup.clear()
	_cave_lookup.clear()
	for island_name in ISLANDS.keys():
		for cell in _rect_cells(ISLANDS[island_name] as Rect2):
			_walkable_lookup[cell] = true
			if String(island_name) == "cave":
				_cave_lookup[cell] = true
	for bridge_variant in BRIDGES:
		for cell in _rect_cells(bridge_variant as Rect2):
			if not _walkable_lookup.has(cell):
				_bridge_lookup[cell] = true
			_walkable_lookup[cell] = true


func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(float(cell.x) * CELL + CELL * 0.5, float(cell.y) * CELL + CELL * 0.5)


func _paint_plazas() -> void:
	var plaza_texture := _load_texture(TownRegistry.decor_texture_path("decor_plaza_stone"))
	var edge_texture := _load_texture(TownRegistry.decor_texture_path("decor_canal_edge"))
	if plaza_texture != null:
		for cell_variant in _walkable_lookup.keys():
			var cell := cell_variant as Vector2i
			var tile := Sprite2D.new()
			tile.texture = plaza_texture
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tile.position = _cell_center(cell)
			tile.z_index = -5
			if _bridge_lookup.has(cell):
				tile.modulate = BRIDGE_TINT
			elif _cave_lookup.has(cell):
				tile.modulate = CAVE_TINT
			_geometry.add_child(tile)
	if edge_texture != null:
		# Marble canal lips along every south-facing edge.
		for cell_variant in _walkable_lookup.keys():
			var cell := cell_variant as Vector2i
			if _walkable_lookup.has(cell + Vector2i.DOWN):
				continue
			var lip := Sprite2D.new()
			lip.texture = edge_texture
			lip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			lip.position = Vector2(_cell_center(cell).x, float(cell.y + 1) * CELL)
			lip.z_index = -4
			_geometry.add_child(lip)


func _build_shore_collision() -> void:
	var body := StaticBody2D.new()
	body.name = "VelmareShoreCollision"
	body.collision_layer = PHYSICS_LAYERS.WORLD
	body.collision_mask = PHYSICS_LAYERS.ACTORS | PHYSICS_LAYERS.PLAYER
	add_child(body)
	var horizontal_edges: Dictionary = {}
	var vertical_edges: Dictionary = {}
	for cell_variant in _walkable_lookup.keys():
		var cell := cell_variant as Vector2i
		if not _walkable_lookup.has(cell + Vector2i.UP):
			_append_shore_edge(horizontal_edges, cell.y, cell.x)
		if not _walkable_lookup.has(cell + Vector2i.DOWN):
			_append_shore_edge(horizontal_edges, cell.y + 1, cell.x)
		if not _walkable_lookup.has(cell + Vector2i.LEFT):
			_append_shore_edge(vertical_edges, cell.x, cell.y)
		if not _walkable_lookup.has(cell + Vector2i.RIGHT):
			_append_shore_edge(vertical_edges, cell.x + 1, cell.y)
	_create_shore_edge_runs(body, horizontal_edges, true)
	_create_shore_edge_runs(body, vertical_edges, false)


func _append_shore_edge(edge_lookup: Dictionary, coordinate: int, value: int) -> void:
	var values: Array = edge_lookup.get(coordinate, [])
	values.append(value)
	edge_lookup[coordinate] = values


func _create_shore_edge_runs(body: StaticBody2D, edge_lookup: Dictionary, horizontal: bool) -> void:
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
				_add_shore_collision_shape(body, coordinate, run_start, run_end, horizontal)
				if index < values.size():
					run_start = int(values[index])
					run_end = run_start
			else:
				run_end = int(values[index])


func _add_shore_collision_shape(body: StaticBody2D, coordinate: int, run_start: int, run_end: int, horizontal: bool) -> void:
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	var span := float(run_end - run_start + 1) * CELL
	if horizontal:
		collision.position = Vector2((float(run_start) + float(run_end) + 1.0) * 0.5 * CELL, float(coordinate) * CELL)
		shape.size = Vector2(span + 4.0, 8.0)
	else:
		collision.position = Vector2(float(coordinate) * CELL, (float(run_start) + float(run_end) + 1.0) * 0.5 * CELL)
		shape.size = Vector2(8.0, span + 4.0)
	collision.shape = shape
	body.add_child(collision)


# ---------------------------------------------------------------------------
# Buildings, props, decor
# ---------------------------------------------------------------------------

## `art_file` (a bespoke vel_*.png from the capital set) overrides the registry
## texture: the sprite then draws at 1:1 with a base-band footprint derived from
## the art. The node keeps its "Bld_<id>_<n>" name either way, so the Doge
## palace stays the landmark the region smoke test looks for.
func _spawn_building(building_id: String, feet_pos: Vector2, scale_factor: float = 1.0,
		tint: Color = Color.WHITE, art_file: String = "") -> Node2D:
	var def: Dictionary = TownRegistry.BUILDING_DEFS.get(building_id, {})
	var root := Node2D.new()
	_building_counter += 1
	root.name = "Bld_%s_%d" % [building_id, _building_counter]
	root.position = feet_pos
	_actors.add_child(root)
	var draw_scale := scale_factor
	var footprint: Rect2 = def.get("footprint", Rect2(-16, -10, 32, 14))
	var texture: Texture2D = null
	if not art_file.is_empty():
		texture = _capital_texture(art_file)
		if texture != null:
			draw_scale = 1.0
			footprint = _capital_band(Vector2(texture.get_width(), texture.get_height()))
	if texture == null:
		texture = _load_texture(String(def.get("texture", "")))
	if texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2.ONE * draw_scale
		var size: Vector2 = Vector2(texture.get_width(), texture.get_height()) \
			if not art_file.is_empty() else def.get("size", Vector2(texture.get_width(), texture.get_height()))
		sprite.position = Vector2(0, -size.y * draw_scale * 0.5)
		sprite.modulate = tint
		root.add_child(sprite)
	var body := StaticBody2D.new()
	body.collision_layer = PHYSICS_LAYERS.WORLD
	body.collision_mask = PHYSICS_LAYERS.ACTORS | PHYSICS_LAYERS.PLAYER
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = footprint.size * draw_scale
	collision.position = (footprint.position + footprint.size * 0.5) * draw_scale
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)
	return root


func _capital_texture(file_name: String) -> Texture2D:
	var path := CAPITAL_ART_DIR + file_name
	if not ResourceLoader.exists(path):
		push_warning("velmare: missing capital sprite %s" % path)
		return null
	var texture := load(path) as Texture2D
	if texture == null:
		push_warning("velmare: capital sprite %s failed to load" % path)
	return texture


## Thin solid band along the bottom edge of a bespoke sprite (its stone base).
func _capital_band(size: Vector2) -> Rect2:
	var band_width := maxf(8.0, size.x * CAPITAL_BAND_WIDTH_RATIO)
	return Rect2(-band_width * 0.5, -CAPITAL_BAND_HEIGHT, band_width, CAPITAL_BAND_HEIGHT)


## One bespoke Velmare structure: bottom-centre anchored sprite in the ysorted
## actor layer, plus a base-band StaticBody2D when `solid`.
func _spawn_capital_structure(file_name: String, feet_pos: Vector2, solid: bool = true,
		tint: Color = Color.WHITE) -> Node2D:
	var texture := _capital_texture(file_name)
	if texture == null:
		return null
	var root := Node2D.new()
	root.name = "Vel_%s" % file_name.get_basename()
	root.position = feet_pos
	_actors.add_child(root)
	var sprite := Sprite2D.new()
	sprite.name = "sprite"
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.modulate = tint
	root.add_child(sprite)
	if solid:
		var footprint := _capital_band(Vector2(texture.get_width(), texture.get_height()))
		var body := StaticBody2D.new()
		body.name = "body"
		body.collision_layer = PHYSICS_LAYERS.WORLD
		body.collision_mask = PHYSICS_LAYERS.ACTORS | PHYSICS_LAYERS.PLAYER
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = footprint.size
		collision.position = footprint.position + footprint.size * 0.5
		collision.shape = shape
		body.add_child(collision)
		root.add_child(body)
	return root


## A bridge deck laid flat over one of the walkable BRIDGES rects: drawn under
## the actors and given no body at all, so the crossing stays passable.
func _spawn_capital_bridge(file_name: String, center_pos: Vector2) -> Sprite2D:
	var texture := _capital_texture(file_name)
	if texture == null:
		return null
	var sprite := Sprite2D.new()
	sprite.name = "Span_%s" % file_name.get_basename()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = center_pos
	sprite.z_index = -2
	_geometry.add_child(sprite)
	return sprite


func _spawn_prop(prop_id: String, feet_pos: Vector2, tint: Color = Color.WHITE) -> Sprite2D:
	var def: Dictionary = TownRegistry.PROP_DEFS.get(prop_id, {})
	var root := Node2D.new()
	_prop_counter += 1
	root.name = "Prop_%s_%d" % [prop_id, _prop_counter]
	root.position = feet_pos
	_actors.add_child(root)
	var sprite: Sprite2D = null
	var texture := _load_texture(String(def.get("texture", "")))
	if texture != null:
		sprite = Sprite2D.new()
		sprite.texture = texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var size: Vector2 = def.get("size", Vector2(texture.get_width(), texture.get_height()))
		sprite.position = Vector2(0, -size.y * 0.5)
		sprite.modulate = tint
		root.add_child(sprite)
	if def.has("footprint"):
		var footprint: Rect2 = def.get("footprint")
		var body := StaticBody2D.new()
		body.collision_layer = PHYSICS_LAYERS.WORLD
		body.collision_mask = PHYSICS_LAYERS.ACTORS | PHYSICS_LAYERS.PLAYER
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = footprint.size
		collision.position = footprint.position + footprint.size * 0.5
		collision.shape = shape
		body.add_child(collision)
		root.add_child(body)
	return sprite


## Flat water/ground decoration (never y-sorted, sits under actors).
func _spawn_flat_sprite(texture_path: String, center_pos: Vector2, z_value: int, tint: Color = Color.WHITE) -> Sprite2D:
	var texture := _load_texture(texture_path)
	if texture == null:
		return null
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = center_pos
	sprite.z_index = z_value
	sprite.modulate = tint
	_geometry.add_child(sprite)
	return sprite


func _build_buildings() -> void:
	# Doge palace on the grandest plaza. Still the first _spawn_building call, so
	# the landmark node keeps its "Bld_town_hall_1" name — only the facade is
	# upgraded to the bespoke palace of the Serene Council.
	_spawn_building("town_hall", Vector2(0, -352), 1.0, Color.WHITE, DOGE_PALACE_ART)
	# Harbor buildings.
	_spawn_building("dock_house", Vector2(128, 288))
	_spawn_building("lighthouse", Vector2(-144, 272))
	# Tax office on the eastern isle.
	_spawn_building("house_stone_a", Vector2(608, -128))
	# Market stalls.
	_spawn_building("market_stall", Vector2(-672, -128))
	_spawn_building("market_stall", Vector2(-544, -128))
	# The lagoon cave mouth (darkened mine entrance).
	_spawn_building("mine_entrance", CAVE_MOUTH_POS, 1.0, Color(0.55, 0.58, 0.70, 1.0))
	_build_capital_structures()


## The bespoke Velmare set: island structures (solid), lagoon-front structures
## (decorative, behind the shore collision) and the bridge decks (passable).
func _build_capital_structures() -> void:
	for entry_variant in CAPITAL_ISLAND_STRUCTURES:
		var entry := entry_variant as Array
		_spawn_capital_structure(String(entry[0]), entry[1] as Vector2, true)
	for entry_variant in CAPITAL_WATER_STRUCTURES:
		var entry := entry_variant as Array
		_spawn_capital_structure(String(entry[0]), entry[1] as Vector2, false)
	for entry_variant in CAPITAL_BRIDGE_DECKS:
		var entry := entry_variant as Array
		_spawn_capital_bridge(String(entry[0]), entry[1] as Vector2)


func _build_props_and_decor() -> void:
	# Palace dressing: teal banners, fountain, red carpet approach.
	_spawn_prop("prop_banner_falkenrath", Vector2(-96, -352), BANNER_TINT)
	_spawn_prop("prop_banner_falkenrath", Vector2(96, -352), BANNER_TINT)
	_spawn_prop("prop_fountain", Vector2(0, -208))
	_spawn_prop("prop_town_board", Vector2(-160, -256))
	var carpet_path := TownRegistry.decor_texture_path("decor_carpet_red")
	for step in range(5):
		_spawn_flat_sprite(carpet_path, Vector2(0, -320 + step * 32), -4)
	# Lantern posts (light up after the Festival of Lanterns).
	for lantern_pos in [
		Vector2(-224, -352), Vector2(224, -352), Vector2(-224, -128), Vector2(224, -128),
		Vector2(-96, 224), Vector2(96, 224), Vector2(-608, -32), Vector2(576, -32),
	]:
		var lantern := _spawn_prop("prop_lantern_post", lantern_pos)
		if lantern != null:
			_lantern_sprites.append(lantern)
	# Harbor flavor: mooring poles, crates, gondolas bobbing in the water.
	for pole_x in [-176, -112, -48, 48, 112, 176]:
		_spawn_prop("prop_mooring_pole", Vector2(pole_x, 444))
	_spawn_prop("prop_crates", Vector2(-96, 296))
	_spawn_prop("prop_barrel", Vector2(-72, 304))
	_spawn_prop("prop_fishrack", Vector2(160, 400))
	_spawn_prop("prop_net", Vector2(48, 424))
	var gondola_path := TownRegistry.prop_texture_path("prop_gondola")
	for gondola_pos in [Vector2(-96, 480), Vector2(96, 486), Vector2(-336, 120), Vector2(848, -96)]:
		var gondola := _spawn_flat_sprite(gondola_path, gondola_pos, -3)
		if gondola != null:
			_gondola_sprites.append(gondola)
	_start_gondola_bob()
	# The return ferry to the Farmlands.
	_spawn_flat_sprite(TownRegistry.prop_texture_path("boat_sail"), Vector2(0, 520), -3)
	# Market flavor.
	_spawn_prop("prop_crates", Vector2(-720, -48))
	_spawn_prop("prop_barrel", Vector2(-488, -64))
	_spawn_prop("prop_cart", Vector2(-608, -216))
	# Tax isle flavor.
	_spawn_prop("prop_brazier", Vector2(512, -160))
	_spawn_prop("prop_brazier", Vector2(704, -160))
	_spawn_prop("prop_sign", Vector2(544, -104))
	# Electors' isle flavor.
	_spawn_prop("prop_brazier", Vector2(-576, -640))
	_spawn_prop("prop_sign", Vector2(-680, -560))
	# Cave isle flavor + darkness vignette.
	_spawn_prop("prop_rubble", Vector2(496, -536))
	_spawn_prop("prop_barrel", Vector2(672, -536))
	_build_cave_vignette()
	# Bridge rails: mooring poles at bridge mouths.
	for rail_pos in [
		Vector2(-72, 184), Vector2(72, 184), Vector2(-72, -72), Vector2(72, -72),
		Vector2(-328, -200), Vector2(-328, -56), Vector2(328, -200), Vector2(328, -56),
		Vector2(-648, -504), Vector2(-504, -504), Vector2(520, -504), Vector2(648, -504),
	]:
		_spawn_prop("prop_mooring_pole", rail_pos)


func _start_gondola_bob() -> void:
	for index in range(_gondola_sprites.size()):
		var gondola := _gondola_sprites[index]
		if gondola == null or not is_instance_valid(gondola):
			continue
		var tween := create_tween()
		tween.set_loops()
		var offset := 2.0 + float(index % 2)
		tween.tween_property(gondola, "position:y", gondola.position.y - offset, 1.6 + 0.3 * float(index % 3))
		tween.tween_property(gondola, "position:y", gondola.position.y, 1.6 + 0.3 * float(index % 3))


func _build_cave_vignette() -> void:
	var rect := (ISLANDS["cave"] as Rect2).grow(24.0)
	_cave_vignette = Polygon2D.new()
	_cave_vignette.name = "CaveVignette"
	_cave_vignette.polygon = PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	_cave_vignette.color = Color(0.01, 0.02, 0.06, 0.5)
	_cave_vignette.z_index = 30
	add_child(_cave_vignette)


# ---------------------------------------------------------------------------
# NPCs
# ---------------------------------------------------------------------------

func _spawn_static_npc(npc_id: String, kind: String, display_name: String, pos: Vector2, prompt: String = "[E] Talk") -> Node2D:
	var root := Node2D.new()
	root.name = "NPC_%s" % npc_id
	root.position = pos
	_actors.add_child(root)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "sprite"
	sprite.position = Vector2(0, -14)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frames: SpriteFrames = TownSprites.build_frames(TownRegistry.char_sheet_path(kind))
	if frames != null:
		sprite.sprite_frames = frames
		if frames.has_animation(&"front_idle"):
			sprite.play(&"front_idle")
	root.add_child(sprite)
	var label := Label.new()
	label.position = Vector2(-60, -52)
	label.size = Vector2(120, 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = display_name
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(label)
	_register_interactable(npc_id, root, 92.0, prompt)
	return root


func _spawn_villager(kind: String, display_name: String, pos: Vector2) -> void:
	if not ResourceLoader.exists(VILLAGER_SCENE_PATH):
		push_warning("velmare: villager_npc.tscn missing, skipping %s" % display_name)
		return
	var scene := load(VILLAGER_SCENE_PATH) as PackedScene
	if scene == null:
		return
	var npc := scene.instantiate()
	if npc == null or not (npc is Node2D):
		return
	_actors.add_child(npc)
	(npc as Node2D).global_position = pos
	if npc.has_method("configure"):
		npc.call("configure", TOWN_ID, {"kind": kind, "name": display_name})


func _build_npcs() -> void:
	_ottavio = _spawn_static_npc("doge", "venetian_noble", "Doge Ottavio", Vector2(64, -304))
	_spawn_static_npc("bianca", "farmer_f", "Clerk Bianca", Vector2(-96, -288))
	_spawn_static_npc("councilman", "venetian_noble", "Councilman Dandolo", Vector2(176, -224))
	_spawn_static_npc("dockmaster", "merchant", "Dockmaster Renzo", Vector2(-64, 320))
	_spawn_static_npc("gondolier_a", "farmer_m", "Gondolier Piero", Vector2(-144, 392))
	_spawn_static_npc("gondolier_b", "farmer_m", "Gondolier Matteo", Vector2(112, 260))
	_spawn_static_npc("stall_provisions", "merchant", "Caterina", Vector2(-672, -96), "[E] Trade")
	_spawn_static_npc("stall_guild", "merchant", "Guildmaster Alvise", Vector2(-544, -96), "[E] Trade")
	_spawn_static_npc("elector_grimani", "venetian_noble", "Elector Grimani", Vector2(-664, -648))
	_spawn_static_npc("elector_loredan", "venetian_noble", "Elector Loredan", Vector2(-576, -712))
	_spawn_static_npc("elector_contarini", "venetian_noble", "Elector Contarini", Vector2(-496, -624))
	_spawn_static_npc("fosco", "venetian_noble", "Elector Fosco", Vector2(-560, -568))
	_spawn_guard("guard_a", Vector2(480, -208), 0)
	_spawn_guard("guard_b", Vector2(720, -16), 2)
	# Wandering citizens (shared villager scene; Velmare stays neutral so they talk).
	_spawn_villager("farmer_f", "Citizen Lucrezia", Vector2(-160, -160))
	_spawn_villager("farmer_m", "Citizen Sandro", Vector2(192, -160))
	_spawn_villager("fisher_f", "Citizen Rosa", Vector2(48, 256))
	_spawn_villager("elder", "Old Tomaso", Vector2(-608, -192))
	if _is_elected():
		_spawn_lumi_doge()
		_position_ottavio_after_election()
	elif _campaign_running():
		_spawn_lumi_candidate()


func _spawn_guard(guard_id: String, pos: Vector2, waypoint_offset: int) -> void:
	var node := _spawn_static_npc(guard_id, "royal_guard", "Palace Guard", pos, "")
	_unregister_interactable(guard_id)
	var waypoints: Array[Vector2] = [
		Vector2(480, -208), Vector2(720, -208), Vector2(720, -16), Vector2(480, -16),
	]
	_guards.append({
		"node": node,
		"sprite": node.get_node_or_null("sprite") as AnimatedSprite2D,
		"waypoints": waypoints,
		"index": waypoint_offset % waypoints.size(),
	})


func _spawn_lumi_doge() -> void:
	if _lumi_node != null and is_instance_valid(_lumi_node):
		# Already on the plaza as a candidate — promote her where she stands.
		_lumi_node.global_position = LUMI_DOGE_POS
		var label := _find_label(_lumi_node)
		if label != null:
			label.text = "Doge Lumi"
			label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62, 1.0))
		return
	_spawn_lumi("Doge Lumi", LUMI_DOGE_POS, Color(1.0, 0.90, 0.62, 1.0))


## Lumi campaigning for the Glass Ballot: same instancing path as the victory
## spawn, parked beside Bianca on the palace plaza with her own line.
func _spawn_lumi_candidate() -> void:
	_spawn_lumi("Lumi — candidate", LUMI_CAMPAIGN_POS, Color(0.78, 0.94, 1.0, 1.0))


func _spawn_lumi(label_text: String, pos: Vector2, label_color: Color) -> void:
	if _lumi_node != null and is_instance_valid(_lumi_node):
		return
	if ResourceLoader.exists(LUMI_SCENE_PATH):
		var scene := load(LUMI_SCENE_PATH) as PackedScene
		if scene != null:
			var lumi := scene.instantiate()
			if lumi is Node2D:
				_lumi_node = lumi as Node2D
				_actors.add_child(_lumi_node)
				_lumi_node.global_position = pos
				# She holds court / stumps for votes instead of following or fighting.
				_lumi_node.set_physics_process(false)
				_lumi_node.set_process(false)
				var label := Label.new()
				label.position = Vector2(-60, -58)
				label.size = Vector2(120, 18)
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				label.text = label_text
				label.add_theme_font_size_override("font_size", 10)
				label.add_theme_color_override("font_color", label_color)
				label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
				_lumi_node.add_child(label)
				_register_interactable("lumi", _lumi_node, 92.0, "[E] Talk")
				return
	# Fallback stand-in if the Lumi scene is unavailable.
	_lumi_node = _spawn_static_npc("lumi", "venetian_noble", label_text, pos)


func _position_ottavio_after_election() -> void:
	if _ottavio != null and is_instance_valid(_ottavio):
		_ottavio.position = Vector2(144, 336)
		var label := _find_label(_ottavio)
		if label != null:
			label.text = "Ottavio (deposed)"


func _find_label(node: Node) -> Label:
	for child in node.get_children():
		if child is Label:
			return child as Label
	return null


# ---------------------------------------------------------------------------
# Quest objects + interactables
# ---------------------------------------------------------------------------

func _build_quest_objects() -> void:
	# Regatta post on the harbor plaza.
	var post := Node2D.new()
	post.name = "RegattaPost"
	post.position = Vector2(144, 232)
	_actors.add_child(post)
	var pole := _load_texture(TownRegistry.prop_texture_path("prop_mooring_pole"))
	if pole != null:
		var pole_sprite := Sprite2D.new()
		pole_sprite.texture = pole
		pole_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pole_sprite.position = Vector2(0, -16)
		post.add_child(pole_sprite)
	var flag := _load_texture(TownRegistry.prop_texture_path("prop_sign"))
	if flag != null:
		var flag_sprite := Sprite2D.new()
		flag_sprite.texture = flag
		flag_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		flag_sprite.position = Vector2(14, -18)
		post.add_child(flag_sprite)
	_register_interactable("race_post", post, 92.0, "[E] Regatta post")

	# Ledger crate beside the tax office.
	var crate := Node2D.new()
	crate.name = "LedgerCrate"
	crate.position = Vector2(552, -88)
	_actors.add_child(crate)
	var crate_texture := _load_texture(TownRegistry.prop_texture_path("prop_crates"))
	if crate_texture != null:
		var crate_sprite := Sprite2D.new()
		crate_sprite.texture = crate_texture
		crate_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		crate_sprite.position = Vector2(0, -12)
		crate.add_child(crate_sprite)
	_register_interactable("ledger_crate", crate, 80.0, "[E] Ledger crate")

	# Cave mouth interaction point.
	var cave_point := Node2D.new()
	cave_point.name = "CaveMouthPoint"
	cave_point.position = CAVE_MOUTH_POS + Vector2(0, 24)
	_actors.add_child(cave_point)
	_register_interactable("cave_mouth", cave_point, 88.0, "[E] Lagoon cave")

	# Town board (rule panel).
	var board_point := Node2D.new()
	board_point.name = "TownBoardPoint"
	board_point.position = Vector2(-160, -252)
	_actors.add_child(board_point)
	_register_interactable("town_board", board_point, 84.0, "[E] Town board")

	# Return ferry to the Farmlands.
	var boat_area := Area2D.new()
	boat_area.name = "FarmlandsFerry"
	boat_area.position = Vector2(0, 436)
	boat_area.collision_layer = 0
	boat_area.collision_mask = PHYSICS_LAYERS.PLAYER
	var boat_shape := CollisionShape2D.new()
	var boat_rect := RectangleShape2D.new()
	boat_rect.size = Vector2(160, 36)
	boat_shape.shape = boat_rect
	boat_area.add_child(boat_shape)
	boat_area.body_entered.connect(_on_ferry_body_entered)
	add_child(boat_area)


func _register_interactable(interact_id: String, node: Node2D, radius: float, prompt: String) -> void:
	_interactables.append({"id": interact_id, "node": node, "radius": radius, "prompt": prompt})


func _unregister_interactable(interact_id: String) -> void:
	for index in range(_interactables.size() - 1, -1, -1):
		if String(_interactables[index].get("id", "")) == interact_id:
			_interactables.remove_at(index)


func _nearest_interactable() -> Dictionary:
	if _player == null or not is_instance_valid(_player):
		return {}
	var best: Dictionary = {}
	var best_distance := INF
	for entry in _interactables:
		var node := entry.get("node") as Node2D
		if node == null or not is_instance_valid(node):
			continue
		var distance := _player.global_position.distance_to(node.global_position)
		if distance <= float(entry.get("radius", 92.0)) and distance < best_distance:
			best_distance = distance
			best = entry
	return best


func _build_hint_widget() -> void:
	_hint_root = Node2D.new()
	_hint_root.name = "InteractHint"
	_hint_root.z_index = 50
	_hint_root.visible = false
	add_child(_hint_root)
	_hint_label = Label.new()
	_hint_label.position = Vector2(-70, -70)
	_hint_label.size = Vector2(140, 16)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 10)
	_hint_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62, 1.0))
	_hint_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_hint_label.add_theme_constant_override("shadow_offset_x", 1)
	_hint_label.add_theme_constant_override("shadow_offset_y", 1)
	_hint_root.add_child(_hint_label)


func _update_hint_widget() -> void:
	if _hint_root == null:
		return
	var entry := _nearest_interactable()
	var prompt := String(entry.get("prompt", "")) if not entry.is_empty() else ""
	if prompt.is_empty():
		_hint_root.visible = false
		return
	var node := entry.get("node") as Node2D
	if node == null or not is_instance_valid(node):
		_hint_root.visible = false
		return
	_hint_root.visible = true
	_hint_root.global_position = node.global_position
	_hint_label.text = prompt


func _try_interact() -> bool:
	var ui := _ui()
	if ui != null and ui.has_method("is_open") and bool(ui.call("is_open")):
		return false
	var entry := _nearest_interactable()
	if entry.is_empty():
		return false
	_interact(String(entry.get("id", "")))
	return true


func _interact(interact_id: String) -> void:
	match interact_id:
		"doge":
			_talk_doge()
		"bianca":
			_talk_bianca()
		"councilman":
			_talk_councilman()
		"dockmaster":
			_talk_dockmaster()
		"gondolier_a":
			_talk_gondolier("Piero", "The lagoon hums tonight. Coins sink, secrets float — that is Velmare.")
		"gondolier_b":
			_talk_gondolier("Matteo", "I row for whoever pays. Lately the Doge pays... with our own taxes, ha!")
		"stall_provisions":
			_open_provisions_trade()
		"stall_guild":
			_open_guild_trade()
		"elector_grimani":
			_talk_elector("grimani", "Elector Grimani")
		"elector_loredan":
			_talk_elector("loredan", "Elector Loredan")
		"elector_contarini":
			_talk_elector("contarini", "Elector Contarini")
		"fosco":
			_talk_fosco()
		"race_post":
			_talk_race_post()
		"ledger_crate":
			_interact_ledger_crate()
		"cave_mouth":
			_interact_cave_mouth()
		"town_board":
			_open_town_board()
		"lumi":
			_talk_lumi()


# ---------------------------------------------------------------------------
# Dialogue content
# ---------------------------------------------------------------------------

func _talk_doge() -> void:
	var ui := _ui()
	if ui == null:
		return
	if _is_elected():
		ui.open_dialogue(self, {
			"speaker": "Ottavio Morosini",
			"subtitle": "Deposed Doge",
			"pages": [
				"So the council sold me for a spirit in a gown. Enjoy your reformed city, fog-walker.",
				"Mark me — coin always finds its way back to the top. Always.",
			],
		})
		return
	ui.open_dialogue(self, {
		"speaker": "Doge Ottavio Morosini",
		"subtitle": "The Serene Council",
		"pages": [
			"Ah, the fog-walker. Welcome to MY Serene City. Spend freely — the canals drink coin faster than water.",
			"Reform? A charming word the poor chew on. The council votes as it is paid to vote, and it is paid very well.",
			"Meddle with my electors and you will find the lagoon is deep, stranger. Deep and quiet.",
		],
	})


func _talk_councilman() -> void:
	var ui := _ui()
	if ui == null:
		return
	if _quest_completed(Q_CAVES):
		ui.open_dialogue(self, {
			"speaker": "Councilman Dandolo",
			"pages": ["You brought my Lucia home from those smugglers. My vote — and my heart — are yours, friend."],
		})
		return
	if _quest_accepted(Q_CAVES):
		ui.open_dialogue(self, {
			"speaker": "Councilman Dandolo",
			"pages": ["My daughter Lucia... smugglers hold her in the lagoon cave, the dark isle north-east. Please hurry."],
		})
		return
	ui.open_dialogue(self, {
		"speaker": "Councilman Dandolo",
		"pages": ["A councilman's smile hides a father's worry. If only someone in this city could still be trusted..."],
	})


func _talk_dockmaster() -> void:
	var ui := _ui()
	if ui == null:
		return
	ui.open_dialogue(self, {
		"speaker": "Dockmaster Renzo",
		"pages": [
			"Every crate on these planks pays the Doge twice: once at the scales, once under them.",
			"The sail-ferry at the south edge runs back to the Farmlands dock whenever you step aboard.",
		],
	})


func _talk_gondolier(speaker: String, line: String) -> void:
	var ui := _ui()
	if ui == null:
		return
	ui.open_dialogue(self, {"speaker": speaker, "subtitle": "Gondolier", "body": line})


func _talk_lumi() -> void:
	var ui := _ui()
	if ui == null:
		return
	if not _is_elected():
		ui.open_dialogue(self, {
			"speaker": "Lumi",
			"subtitle": "Candidate of the Glass Ballot",
			"pages": [
				"Bianca handed me a speech and a crowd, and I have said \"honest ledgers\" so many times the gondoliers say it back to me.",
				"Whatever she sends you to do out there — I'm here holding the plaza. Popularity %d of %d. Go win me a city." % [_popularity(), POP_VOTE_THRESHOLD],
			],
		})
		return
	ui.open_dialogue(self, {
		"speaker": "Doge Lumi",
		"subtitle": "The Serene City, reformed",
		"pages": [
			"Look at this, friend — a whole city of lanterns, and every one of them lit honestly now.",
			"The treasury flows to the docks and the bakeries first. Collect our tribute at the town board whenever you visit!",
		],
	})


func _open_town_board() -> void:
	var ui := _ui()
	if ui != null and ui.has_method("open_town_board"):
		ui.open_town_board(TOWN_ID)


func _open_provisions_trade() -> void:
	var ui := _ui()
	if ui == null:
		return
	ui.open_trade(self, {
		"title": "Rialto Provisions — best sale prices on the lagoon"
			+ (" (fleet discount)" if _fleet_discount_active() else ""),
		"price_multiplier": _fleet_price_multiplier(1.0),
		"stock": [
			{"id": "wheat", "name": "Wheat", "buy": 5, "sell": 3},
			{"id": "deer_meat", "name": "Deer Meat", "buy": 13, "sell": 9},
			{"id": "cooked_deer", "name": "Cooked Deer", "buy": 32, "sell": 20},
			{"id": "fox_pelt", "name": "Fox Pelt", "buy": null, "sell": 14},
			{"id": "turkey_drumstick", "name": "Turkey Drumstick", "buy": 15, "sell": 10},
			{"id": "small_heal_potion", "name": "Small Healing Potion", "buy": 9, "sell": 6},
		],
		"on_trade": Callable(self, "_on_velmare_trade"),
	})


func _open_guild_trade() -> void:
	var ui := _ui()
	if ui == null:
		return
	ui.open_trade(self, {
		"title": "Guild of Glass & Silk — premium imports"
			+ (" (fleet discount)" if _fleet_discount_active() else ""),
		"price_multiplier": _fleet_price_multiplier(0.95),
		"stock": [
			{"id": "big_heal_potion", "name": "Big Healing Potion", "buy": 235, "sell": 110},
			{"id": "medium_heal_potion", "name": "Medium Healing Potion", "buy": 92, "sell": 42},
			{"id": "mana_potion", "name": "Mana Potion", "buy": 38, "sell": 18},
			{"id": "power_tonic", "name": "Power Tonic", "buy": 82, "sell": 40},
			{"id": "bronze_charm", "name": "Bronze Charm", "buy": 460, "sell": 210},
			{"id": "swift_feather", "name": "Swift Feather", "buy": 850, "sell": 400},
			{"id": "dungeon_slime_core", "name": "Dungeon Slime Core", "buy": null, "sell": 240},
		],
		"on_trade": Callable(self, "_on_velmare_trade"),
	})


# ---------------------------------------------------------------------------
# Bianca — campaign hub for "The Glass Ballot"
# ---------------------------------------------------------------------------

func _talk_bianca() -> void:
	var ui := _ui()
	if ui == null:
		return
	if _is_elected():
		ui.open_dialogue(self, {
			"speaker": "Clerk Bianca",
			"subtitle": "First Secretary to Doge Lumi",
			"pages": ["We actually did it. Ledgers open, votes honest, lanterns lit. Velmare owes you everything."],
		})
		return
	if _popularity() >= POP_VOTE_THRESHOLD:
		ui.open_dialogue(self, {
			"speaker": "Clerk Bianca",
			"subtitle": "Reform clerk",
			"pages": [
				"The whole city chants for change. The council cannot delay any longer — the Glass Ballot is ready.",
			],
			"options": [
				{"label": "Convene the council vote", "action": Callable(self, "_run_council_vote")},
			],
		})
		return
	if not _quest_accepted(Q_REGATTA):
		ui.open_quest_offer(self, {
			"speaker": "Clerk Bianca — reform clerk",
			"title": "The Glass Ballot I: The Regatta",
			"text": "Ottavio buys votes; we will win hearts. Take a gondola and win the regatta — touch all five race buoys before the sand runs out. Start at the striped post on the harbor plaza. (+%d popularity)" % POP_REGATTA,
			"state": "offer",
		}, Callable(self, "_accept_regatta"), Callable())
		return
	if not _quest_completed(Q_REGATTA):
		_bianca_progress_line(ui, "The regatta master waits at the striped post on the harbor plaza. Five buoys, one minute — fly!")
		return
	if not _quest_accepted(Q_LEDGERS):
		ui.open_quest_offer(self, {
			"speaker": "Clerk Bianca — reform clerk",
			"title": "The Glass Ballot II: The Grain Ledgers",
			"text": "The Doge skims the grain tax; the proof sleeps in a crate by the tax office on the east isle. Go at night (22:00-6:00), slip past the guards, and open it. If they spot you, you'll be marched back to the docks. (+%d popularity)" % POP_LEDGERS,
			"state": "offer",
		}, Callable(self, "_accept_ledgers"), Callable())
		return
	if not _quest_completed(Q_LEDGERS):
		_bianca_progress_line(ui, "The ledger crate sits by the tax office, east isle. Wait for the deep of night and mind the guards' lantern-light — 120 paces is all they need.")
		return
	if not _quest_accepted(Q_ELECTORS):
		ui.open_quest_offer(self, {
			"speaker": "Clerk Bianca — reform clerk",
			"title": "The Glass Ballot III: The Bought Elector",
			"text": "Three electors on the north-west isle sell their votes for %d coins each. Out-bribe all three with the Doge's own game, then confront Elector Fosco — he will fold. (+%d popularity)" % [BRIBE_COST, POP_ELECTORS],
			"state": "offer",
		}, Callable(self, "_accept_electors"), Callable())
		return
	if not _quest_completed(Q_ELECTORS):
		_bianca_progress_line(ui, "Grimani, Loredan, Contarini — %d coins each on the electors' isle. Then squeeze Fosco." % BRIBE_COST)
		return
	if not _quest_accepted(Q_CAVES):
		ui.open_quest_offer(self, {
			"speaker": "Clerk Bianca — reform clerk",
			"title": "The Glass Ballot IV: The Lagoon Caves",
			"text": "Councilman Dandolo's daughter Lucia was taken by smugglers to the dark cave isle in the north-east. Clear them out and walk her home to the palace plaza — win his vote and every heart in Velmare. (+%d popularity)" % POP_CAVES,
			"state": "offer",
		}, Callable(self, "_accept_caves"), Callable())
		return
	if not _quest_completed(Q_CAVES):
		_bianca_progress_line(ui, "The lagoon cave lies on the shadowed isle, north-east. Bring Lucia back to the palace plaza — she will follow you.")
		return
	if not _quest_completed(Q_FESTIVAL):
		ui.open_dialogue(self, {
			"speaker": "Clerk Bianca",
			"subtitle": "Reform clerk",
			"pages": [
				"One last stroke: the Festival of Lanterns. Fund it — %d coins — and every lantern in Velmare will burn for our cause. (+%d popularity)" % [FESTIVAL_COST, POP_FESTIVAL],
			],
			"options": [
				{"label": "Fund the festival (%dc)" % FESTIVAL_COST, "action": Callable(self, "_fund_festival")},
			],
		})
		return
	_bianca_progress_line(ui, "So close! A little more goodwill — trade with the stalls, help the citizens — and the council must call the vote.")


func _bianca_progress_line(ui: CanvasLayer, line: String) -> void:
	ui.open_dialogue(self, {
		"speaker": "Clerk Bianca",
		"subtitle": "Reform clerk",
		"body": line,
	})


func _accept_regatta() -> void:
	_accept_stage(Q_REGATTA, "Quest accepted: The Regatta. Start at the striped post on the harbor plaza.")


func _accept_ledgers() -> void:
	_accept_stage(Q_LEDGERS, "Quest accepted: The Grain Ledgers. Sneak to the tax office crate between 22:00 and 6:00.")


func _accept_electors() -> void:
	_accept_stage(Q_ELECTORS, "Quest accepted: The Bought Elector. Pay off Grimani, Loredan and Contarini (%dc each)." % BRIBE_COST)


func _accept_caves() -> void:
	_accept_stage(Q_CAVES, "Quest accepted: The Lagoon Caves. Rescue Lucia from the dark isle in the north-east.")


# ---------------------------------------------------------------------------
# Quest 1 — the regatta
# ---------------------------------------------------------------------------

func _talk_race_post() -> void:
	var ui := _ui()
	if ui == null:
		return
	if _quest_completed(Q_REGATTA):
		ui.open_dialogue(self, {
			"speaker": "Regatta Master",
			"body": "Champion of the lagoon! They still sing of your run between the buoys.",
		})
		return
	if not _quest_accepted(Q_REGATTA):
		ui.open_dialogue(self, {
			"speaker": "Regatta Master",
			"body": "The regatta is for registered challengers. Talk to Bianca at the palace plaza if you fancy your chances.",
		})
		return
	if _race_active:
		ui.open_dialogue(self, {
			"speaker": "Regatta Master",
			"body": "You're mid-race! Buoy %d of %d — row, don't chat!" % [_race_index + 1, RACE_BUOY_POSITIONS.size()],
		})
		return
	ui.open_dialogue(self, {
		"speaker": "Regatta Master",
		"pages": [
			"Five buoys ring the city — tax isle, the dark isle, the palace, the electors' isle, then the market. Touch them IN ORDER before %d seconds run out." % int(RACE_DURATION),
		],
		"options": [
			{"label": "Start the regatta!", "action": Callable(self, "_start_race")},
		],
	})


func _start_race() -> void:
	_cleanup_race(false)
	_race_active = true
	_race_time_left = RACE_DURATION
	_race_index = 0
	for index in range(RACE_BUOY_POSITIONS.size()):
		var buoy := _make_race_buoy(index)
		_race_buoys.append(buoy)
	_update_race_buoy_highlights()
	global.queue_tutorial_text("The regatta begins! Buoy 1 of %d — %d seconds!" % [RACE_BUOY_POSITIONS.size(), int(RACE_DURATION)])


func _make_race_buoy(index: int) -> Node2D:
	var buoy := Node2D.new()
	buoy.name = "RaceBuoy%d" % (index + 1)
	buoy.position = RACE_BUOY_POSITIONS[index] as Vector2
	buoy.z_index = 20
	add_child(buoy)
	var texture := _load_texture(TownRegistry.prop_texture_path("prop_barrel"))
	if texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.position = Vector2(0, -10)
		buoy.add_child(sprite)
	var number := Label.new()
	number.position = Vector2(-20, -46)
	number.size = Vector2(40, 16)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.text = str(index + 1)
	number.add_theme_font_size_override("font_size", 12)
	number.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62, 1.0))
	number.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	buoy.add_child(number)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = PHYSICS_LAYERS.PLAYER
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RACE_BUOY_RADIUS
	collision.shape = circle
	area.add_child(collision)
	area.body_entered.connect(_on_race_buoy_entered.bind(index))
	buoy.add_child(area)
	return buoy


func _update_race_buoy_highlights() -> void:
	for index in range(_race_buoys.size()):
		var buoy := _race_buoys[index]
		if buoy == null or not is_instance_valid(buoy):
			continue
		if index == _race_index:
			buoy.modulate = Color(1.0, 0.62, 0.30, 1.0)
		elif index < _race_index:
			buoy.modulate = Color(0.55, 0.85, 0.55, 0.75)
		else:
			buoy.modulate = Color(0.75, 0.78, 0.85, 0.65)


func _on_race_buoy_entered(body: Node2D, index: int) -> void:
	if not _race_active or body == null or body.name != "player":
		return
	if index != _race_index:
		return
	_race_index += 1
	if _race_index >= RACE_BUOY_POSITIONS.size():
		_finish_race()
		return
	_update_race_buoy_highlights()
	global.queue_tutorial_text("Buoy %d of %d! %d seconds left!" % [_race_index, RACE_BUOY_POSITIONS.size(), int(ceil(_race_time_left))])


func _finish_race() -> void:
	_cleanup_race(true)
	_complete_stage(Q_REGATTA, POP_REGATTA,
		"You WIN the regatta! Velmare roars your name. (+%d popularity)" % POP_REGATTA)


func _fail_race() -> void:
	_cleanup_race(true)
	global.queue_tutorial_text("The sand ran out — the regatta is lost. Return to the striped post to race again.")


func _cleanup_race(clear_state: bool) -> void:
	for buoy in _race_buoys:
		if buoy != null and is_instance_valid(buoy):
			buoy.queue_free()
	_race_buoys.clear()
	if clear_state:
		_race_active = false
		_race_time_left = 0.0
		_race_index = 0


func _update_race(delta: float) -> void:
	if not _race_active:
		return
	_race_time_left -= delta
	if _race_time_left <= 0.0:
		_fail_race()


# ---------------------------------------------------------------------------
# Quest 2 — the grain ledgers (night heist)
# ---------------------------------------------------------------------------

func _heist_running() -> bool:
	return _quest_accepted(Q_LEDGERS) and not _quest_completed(Q_LEDGERS) and _is_night()


func _update_guards(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for guard in _guards:
		var node := guard.get("node") as Node2D
		if node == null or not is_instance_valid(node):
			continue
		var waypoints: Array = guard.get("waypoints", [])
		if waypoints.is_empty():
			continue
		var index := int(guard.get("index", 0))
		var target := waypoints[index] as Vector2
		var to_target := target - node.position
		var moving := to_target.length() > 4.0
		if moving:
			var step := to_target.normalized() * GUARD_SPEED * delta
			if step.length() >= to_target.length():
				node.position = target
			else:
				node.position += step
		else:
			guard["index"] = (index + 1) % waypoints.size()
		var sprite := guard.get("sprite") as AnimatedSprite2D
		_apply_direction_anim(sprite, to_target, moving)
		# Sight check while the heist is on.
		if _heist_running() and now >= _caught_until and _player != null and is_instance_valid(_player):
			var to_player := _player.global_position - node.global_position
			var distance := to_player.length()
			var facing := to_target.normalized() if moving else Vector2.DOWN
			var in_cone := distance <= GUARD_SIGHT_RANGE and facing.dot(to_player.normalized()) > 0.0
			if in_cone or distance <= GUARD_CLOSE_RANGE:
				_on_player_caught()


func _on_player_caught() -> void:
	_caught_until = Time.get_ticks_msec() / 1000.0 + CAUGHT_GRACE_SECONDS
	if _player != null and is_instance_valid(_player):
		_player.global_position = _dock_spawn
		_player.set("velocity", Vector2.ZERO)
	global.queue_tutorial_text("A guard's lantern finds you! You're marched back to the docks. Try again — stay out of their sight.")


func _apply_direction_anim(sprite: AnimatedSprite2D, direction: Vector2, moving: bool) -> void:
	if sprite == null or not is_instance_valid(sprite) or sprite.sprite_frames == null:
		return
	var info := TownSprites.directional_animation(direction if direction.length() > 0.01 else Vector2.DOWN, moving)
	var anim := StringName(String(info.get("anim", "front_idle")))
	if sprite.sprite_frames.has_animation(anim):
		if sprite.animation != anim:
			sprite.play(anim)
		sprite.flip_h = bool(info.get("flip", false))


func _interact_ledger_crate() -> void:
	var ui := _ui()
	if _quest_completed(Q_LEDGERS):
		if ui != null:
			ui.open_dialogue(self, {"speaker": "Ledger Crate", "body": "Empty now — the proof of the grain-tax skim is already in Bianca's hands."})
		return
	if not _quest_accepted(Q_LEDGERS):
		if ui != null:
			ui.open_dialogue(self, {"speaker": "Ledger Crate", "body": "A crate of tax ledgers under an official seal. Best not to touch it... without a reason."})
		return
	if not _is_night():
		global.queue_tutorial_text("The clerks still bustle about. Return between 22:00 and 6:00.")
		return
	_complete_stage(Q_LEDGERS, POP_LEDGERS,
		"You lift the grain ledgers! By morning, criers read the Doge's skim on every plaza. (+%d popularity)" % POP_LEDGERS)


# ---------------------------------------------------------------------------
# Quest 3 — the bought elector
# ---------------------------------------------------------------------------

func _talk_elector(elector_id: String, display_name: String) -> void:
	var ui := _ui()
	if ui == null:
		return
	if not _quest_accepted(Q_ELECTORS) or _quest_completed(Q_ELECTORS):
		ui.open_dialogue(self, {
			"speaker": display_name,
			"body": "The Serene Council votes with its conscience, of course. Its very expensive conscience.",
		})
		return
	if bool(_bribes().get(elector_id, false)):
		ui.open_dialogue(self, {
			"speaker": display_name,
			"body": "Our... arrangement stands. My ballot is glass, and you have polished it well.",
		})
		return
	ui.open_dialogue(self, {
		"speaker": display_name,
		"pages": [
			"Reform, hm? A noble cause. Nobility, alas, is priced at %d coins this season." % BRIBE_COST,
		],
		"options": [
			{"label": "Pay %d coins" % BRIBE_COST, "action": Callable(self, "_pay_elector").bind(elector_id, display_name)},
		],
	})


func _pay_elector(elector_id: String, display_name: String) -> void:
	if bool(_bribes().get(elector_id, false)):
		return
	if not _player_spend(BRIBE_COST):
		global.queue_tutorial_text("You need %d coins to sway %s." % [BRIBE_COST, display_name])
		return
	var bribes := _bribes()
	bribes[elector_id] = true
	_persist_state()
	var paid := 0
	for id in ELECTOR_IDS:
		if bool(bribes.get(id, false)):
			paid += 1
	global.queue_tutorial_text("%s pockets the pouch. (%d/%d electors swayed)" % [display_name, paid, ELECTOR_IDS.size()])
	if paid >= ELECTOR_IDS.size():
		global.queue_tutorial_text("All three electors are bought. Now confront Elector Fosco!")


func _all_electors_paid() -> bool:
	var bribes := _bribes()
	for id in ELECTOR_IDS:
		if not bool(bribes.get(id, false)):
			return false
	return true


func _talk_fosco() -> void:
	var ui := _ui()
	if ui == null:
		return
	if _quest_completed(Q_ELECTORS):
		ui.open_dialogue(self, {
			"speaker": "Elector Fosco",
			"body": "I flipped, yes. When the wind turns in Velmare, only fools keep rowing against it.",
		})
		return
	if not _quest_accepted(Q_ELECTORS):
		ui.open_dialogue(self, {
			"speaker": "Elector Fosco",
			"body": "Ottavio's most loyal vote, at your service. Loyalty is such a... liquid asset.",
		})
		return
	if not _all_electors_paid():
		ui.open_dialogue(self, {
			"speaker": "Elector Fosco",
			"body": "Come back when the other three jingle in your pocket. Until then, my ballot belongs to the Doge.",
		})
		return
	ui.open_dialogue(self, {
		"speaker": "Elector Fosco",
		"pages": [
			"Grimani, Loredan AND Contarini? You bought the Doge's own bloc with the Doge's own game...",
			"Very well. I fold. My ballot is yours — tell your clerk the arithmetic of the council just changed.",
		],
		"options": [
			{"label": "Welcome to the winning side", "action": Callable(self, "_complete_electors")},
		],
	})


func _complete_electors() -> void:
	_complete_stage(Q_ELECTORS, POP_ELECTORS,
		"Elector Fosco flips! The Doge's voting bloc crumbles. (+%d popularity)" % POP_ELECTORS)


# ---------------------------------------------------------------------------
# Quest 4 — the lagoon caves
# ---------------------------------------------------------------------------

func _interact_cave_mouth() -> void:
	var ui := _ui()
	if _quest_completed(Q_CAVES):
		if ui != null:
			ui.open_dialogue(self, {"speaker": "Lagoon Cave", "body": "Only dripping water answers now. The smugglers are gone."})
		return
	if not _quest_accepted(Q_CAVES):
		if ui != null:
			ui.open_dialogue(self, {"speaker": "Lagoon Cave", "body": "A cold dark mouth in the rock. Voices echo faintly inside... and someone crying."})
		return
	if _escort_active:
		global.queue_tutorial_text("Lucia is free — walk her to the palace plaza!")
		return
	if _cave_fight_active:
		global.queue_tutorial_text("The smugglers are still on you — finish the fight!")
		return
	_start_cave_wave()


func _start_cave_wave() -> void:
	if _cave_wave_index >= CAVE_WAVES.size():
		_on_cave_cleared()
		return
	if not ResourceLoader.exists(BARBARIAN_SCENE_PATH):
		push_warning("velmare: barbarian.tscn missing — cave fight auto-resolves")
		_cave_wave_index = CAVE_WAVES.size()
		_on_cave_cleared()
		return
	var scene := load(BARBARIAN_SCENE_PATH) as PackedScene
	if scene == null:
		_cave_wave_index = CAVE_WAVES.size()
		_on_cave_cleared()
		return
	_cave_fight_active = true
	var wave: Array = CAVE_WAVES[_cave_wave_index]
	for spawn_variant in wave:
		var enemy := scene.instantiate()
		if enemy == null or not (enemy is Node2D):
			continue
		var enemy_node := enemy as Node2D
		enemy_node.global_position = spawn_variant as Vector2
		enemy_node.modulate = Color(0.80, 0.86, 1.05, 1.0)
		_actors.add_child(enemy_node)
		_cave_enemies.append(enemy_node)
	_cave_wave_index += 1
	global.queue_tutorial_text("Smugglers pour from the cave! (wave %d of %d)" % [_cave_wave_index, CAVE_WAVES.size()])


func _update_cave_fight() -> void:
	if not _cave_fight_active:
		return
	var alive: Array[Node2D] = []
	for enemy in _cave_enemies:
		if enemy == null or not is_instance_valid(enemy) or not enemy.is_inside_tree():
			continue
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue
		alive.append(enemy)
	_cave_enemies = alive
	if not _cave_enemies.is_empty():
		return
	_cave_fight_active = false
	if _cave_wave_index < CAVE_WAVES.size():
		_start_cave_wave()
	else:
		_on_cave_cleared()


func _on_cave_cleared() -> void:
	if _escort_active or _quest_completed(Q_CAVES):
		return
	global.queue_tutorial_text("The last smuggler falls. Lucia stumbles out of the dark — walk her home to the palace plaza.")
	_spawn_lucia()
	_escort_active = true
	if _cave_vignette != null and is_instance_valid(_cave_vignette):
		_cave_vignette.color = Color(0.01, 0.02, 0.06, 0.28)


func _spawn_lucia() -> void:
	if _lucia != null and is_instance_valid(_lucia):
		return
	_lucia = Node2D.new()
	_lucia.name = "NPC_lucia"
	_lucia.position = LUCIA_SPAWN_POS
	_actors.add_child(_lucia)
	_lucia_sprite = AnimatedSprite2D.new()
	_lucia_sprite.position = Vector2(0, -14)
	_lucia_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frames: SpriteFrames = TownSprites.build_frames(TownRegistry.char_sheet_path("farmer_f"))
	if frames != null:
		_lucia_sprite.sprite_frames = frames
		if frames.has_animation(&"front_idle"):
			_lucia_sprite.play(&"front_idle")
	_lucia.add_child(_lucia_sprite)
	var label := Label.new()
	label.position = Vector2(-60, -50)
	label.size = Vector2(120, 16)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = "Lucia"
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_lucia.add_child(label)


func _update_escort(delta: float) -> void:
	if not _escort_active:
		return
	if _lucia == null or not is_instance_valid(_lucia) or _player == null or not is_instance_valid(_player):
		return
	var to_player := _player.global_position - _lucia.global_position
	var distance := to_player.length()
	var moving := distance > ESCORT_FOLLOW_DISTANCE
	if moving:
		_lucia.global_position += to_player.normalized() * minf(ESCORT_SPEED * delta, distance - ESCORT_FOLLOW_DISTANCE + 1.0)
	_apply_direction_anim(_lucia_sprite, to_player, moving)
	if _player.global_position.distance_to(PALACE_DOOR_POS) <= 96.0 and distance <= 120.0:
		_finish_escort()


func _finish_escort() -> void:
	_escort_active = false
	if _lucia != null and is_instance_valid(_lucia):
		_lucia.global_position = Vector2(176, -256)
		_apply_direction_anim(_lucia_sprite, Vector2.DOWN, false)
	_complete_stage(Q_CAVES, POP_CAVES,
		"Lucia falls into her father's arms. All Velmare hears of the rescue. (+%d popularity)" % POP_CAVES)


# ---------------------------------------------------------------------------
# Quest 5 — festival of lanterns
# ---------------------------------------------------------------------------

func _fund_festival() -> void:
	if _quest_completed(Q_FESTIVAL):
		return
	if not _player_spend(FESTIVAL_COST):
		global.queue_tutorial_text("You need %d coins to host the Festival of Lanterns." % FESTIVAL_COST)
		return
	_accept_stage(Q_FESTIVAL, "")
	_complete_stage(Q_FESTIVAL, POP_FESTIVAL,
		"The Festival of Lanterns! Every canal glows and every voice sings your cause. (+%d popularity)" % POP_FESTIVAL)
	_light_lanterns()
	_launch_fireworks()


func _light_lanterns() -> void:
	for lantern in _lantern_sprites:
		if lantern == null or not is_instance_valid(lantern):
			continue
		var tween := create_tween()
		tween.tween_property(lantern, "modulate", Color(1.45, 1.25, 0.85, 1.0), 1.2)
		tween.set_loops()
		tween.tween_property(lantern, "modulate", Color(1.25, 1.10, 0.78, 1.0), 1.4)
		tween.tween_property(lantern, "modulate", Color(1.45, 1.25, 0.85, 1.0), 1.4)


func _launch_fireworks() -> void:
	var colors := [
		Color(1.0, 0.85, 0.45), Color(0.45, 0.95, 0.80), Color(0.95, 0.45, 0.55),
	]
	for index in range(colors.size()):
		var burst := CPUParticles2D.new()
		burst.position = Vector2(-140.0 + 140.0 * float(index), -520.0 - 30.0 * float(index % 2))
		burst.emitting = false
		burst.amount = 90
		burst.lifetime = 1.6
		burst.one_shot = true
		burst.explosiveness = 1.0
		burst.direction = Vector2.UP
		burst.spread = 180.0
		burst.gravity = Vector2(0, 60)
		burst.initial_velocity_min = 60.0
		burst.initial_velocity_max = 170.0
		burst.scale_amount_min = 1.0
		burst.scale_amount_max = 2.4
		burst.color = colors[index]
		burst.z_index = 40
		add_child(burst)
		var timer := get_tree().create_timer(0.45 * float(index))
		timer.timeout.connect(Callable(burst, "set_emitting").bind(true))
		var cleanup := get_tree().create_timer(4.0 + 0.5 * float(index))
		cleanup.timeout.connect(Callable(burst, "queue_free"))


# ---------------------------------------------------------------------------
# The council vote — Lumi becomes Doge
# ---------------------------------------------------------------------------

func _run_council_vote() -> void:
	var ui := _ui()
	if ui == null:
		_perform_election()
		return
	ui.open_dialogue(self, {
		"speaker": "The Serene Council",
		"subtitle": "The Glass Ballot",
		"pages": [
			"The council hall fills. Ottavio glowers from the high seat as glass ballots clink into the urn, one by one.",
			"Grimani. Loredan. Contarini. Fosco. Dandolo... ballot after ballot flashes clear — for reform, for the lantern-bearer.",
			"The tally is read twice, for no one believes it the first time: the lagoon has a new Doge.",
		],
		"options": [
			{"label": "Proclaim Doge Lumi!", "action": Callable(self, "_perform_election")},
		],
	})


func _perform_election() -> void:
	if _is_elected():
		return
	var state := _town_state()
	state["velmare_lumi_doge"] = true
	state["velmare_fleet_discount"] = true
	if towns != null and towns.has_method("set_ruler_player"):
		towns.set_ruler_player(TOWN_ID, false)
	else:
		_persist_state()
	_spawn_lumi_doge()
	_position_ottavio_after_election()
	global.queue_tutorial_text("LUMI IS DOGE OF VELMARE! The city is yours in all but name.")
	global.queue_tutorial_text("Fleet discount secured: the stalls cut their prices, the lagoon ferry sails free both ways, and tribute accrues at the town board.")
	_refresh_popularity_widget()


func _apply_persistent_state() -> void:
	if _quest_completed(Q_FESTIVAL):
		_light_lanterns()


# ---------------------------------------------------------------------------
# Ferry back to the Farmlands
# ---------------------------------------------------------------------------

func _on_ferry_body_entered(body: Node2D) -> void:
	if body == null or body.name != "player":
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _boat_cooldown_until or _transition_started:
		return
	_boat_cooldown_until = now + 1.0
	if global.has_method("is_transition_in_progress") and global.is_transition_in_progress():
		return
	if not ResourceLoader.exists(SCENE_FARMLANDS):
		global.queue_tutorial_text("The ferry cannot sail right now — the Farmlands dock is unreachable.")
		return
	_transition_started = true
	global.queue_scene_spawn_marker(SCENE_FARMLANDS, FARMLANDS_RETURN_MARKER)
	global.transition_scene = true
	global.transition_with_loading(SCENE_FARMLANDS, "Sailing back to the Foggy Farmlands")
