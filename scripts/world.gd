extends Node2D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const MUSHROOM_FIELD_SCRIPT := preload("res://scripts/mushroom_field.gd")
const GRASS_SLIME_SPAWNER_SCRIPT := preload("res://scripts/grass_slime_spawner.gd")
const BOAT_TRAVEL_SCRIPT := preload("res://scripts/boat_travel.gd")
const LAND_FISHING_ROD_SCRIPT := preload("res://scripts/land_fishing_rod.gd")
const WATER_SHORELINE_SCRIPT := preload("res://scripts/water_shoreline.gd")
const FISHING_HOTSPOTS_SCRIPT := preload("res://scripts/fishing_hotspots.gd")
const FIREFLY_FIELD_SCRIPT := preload("res://scripts/firefly_field.gd")
const MAP_ITEM_FIELD_SCRIPT := preload("res://scripts/map_item_field.gd")
const WORLD_MUSIC: Array[String] = [
	"res://music/nebellicht_das_ferne_versprechen.wav",
	"res://music/song_against_the_fog.wav",
	"res://music/fern_von_hoffnung_weite.wav",
	"res://music/fern_von_hoffnung_erinnerung.wav",
	"res://music/hoffnung_und_freiheit_entfaltung.wav",
]
const SPAWN_POSITION := Vector2(8.0, 36.0)
const LAND_CAMERA_ZOOM := Vector2(2.55, 2.55)
const BOAT_CAMERA_ZOOM := Vector2(1.95, 1.95)
const CAMERA_ZOOM_RESPONSE := 3.8
const WORLD_EDGE := Rect2i(-81, -132, 237, 207)
const GENERATED_GRASS_MARGIN := 112
const GENERATED_POND_COUNT := 16
const GENERATED_POND_RING_SCALE := 0.89
const GENERATED_POND_CLEARANCE := 12

var _world_player: Node2D
var _world_camera: Camera2D
var _generated_grass_layer: TileMapLayer

func _ready() -> void:
	await _generate_world_rim()
	await get_tree().process_frame
	global.play_background_music_candidates(WORLD_MUSIC, -12.0)
	var player := _spawn_player()
	_world_player = player
	_apply_pending_spawn_marker(player)
	await get_tree().process_frame
	_spawn_mushrooms(player)
	_spawn_map_items(player)
	await get_tree().process_frame
	_spawn_grass_slimes(player)
	_spawn_fireflies(player)
	var water_layers := _get_water_layers()
	var hotspots := _setup_fishing_hotspots(water_layers, player)
	_setup_boat_travel(player, water_layers, hotspots)
	_setup_land_fishing_rod(player)
	global.finish_threaded_loading()

func _generate_world_rim() -> void:
	# Expand the existing authored map outward. The original map occupies roughly
	# x=-81..156, y=-132..75 in 16 px cells; generated cells stay beyond it.
	var grass_layer := TileMapLayer.new()
	_generated_grass_layer = grass_layer
	grass_layer.name = "GeneratedGrass"
	grass_layer.z_index = -1
	var grass_set := TileSet.new()
	grass_set.tile_size = Vector2i(16, 16)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = load("res://art/mystic_woods_free_2/sprites/tilesets/grass.png") as Texture2D
	atlas.texture_region_size = Vector2i(16, 16)
	atlas.create_tile(Vector2i.ZERO)
	grass_set.add_source(atlas, 0)
	grass_layer.tile_set = grass_set
	add_child(grass_layer)
	var cells: Array[Vector2i] = []
	var left := WORLD_EDGE.position.x - GENERATED_GRASS_MARGIN
	var top := WORLD_EDGE.position.y - GENERATED_GRASS_MARGIN
	var right := WORLD_EDGE.end.x + GENERATED_GRASS_MARGIN
	var bottom := WORLD_EDGE.end.y + GENERATED_GRASS_MARGIN
	var map_center := Vector2(WORLD_EDGE.get_center())
	var radius_x := float(WORLD_EDGE.size.x) * 0.5 + float(GENERATED_GRASS_MARGIN) * 0.82
	var radius_y := float(WORLD_EDGE.size.y) * 0.5 + float(GENERATED_GRASS_MARGIN) * 0.82
	for y in range(top, bottom):
		for x in range(left, right):
			if _is_generated_grass_cell(Vector2i(x, y), map_center, radius_x, radius_y):
				cells.append(Vector2i(x, y))
	# This AtlasSource has one grass tile and no terrain metadata, so place it directly.
	for cell in cells:
		grass_layer.set_cell(cell, 0, Vector2i.ZERO)
	await get_tree().process_frame
	var water := get_node_or_null("water_better") as TileMapLayer
	if water == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261117
	for center in _build_generated_pond_centers():
		var pond: Array[Vector2i] = []
		var rx := rng.randi_range(5, 8)
		var ry := rng.randi_range(4, 6)
		for y in range(-ry, ry + 1):
			for x in range(-rx, rx + 1):
				# This rounded-square contour is intentional: the 3x3 water atlas has
				# orthogonal edge and corner connectors, not a full set of circular arcs.
				var wobble := 1.0 + 0.02 * sin(float(x + int(center.x)) * 0.42) * cos(float(y - int(center.y)) * 0.39)
				var cell := center + Vector2i(x, y)
				if pow(absf(float(x) / rx), 5.0) + pow(absf(float(y) / ry), 5.0) < wobble and _is_generated_grass_cell(cell, map_center, radius_x, radius_y):
					pond.append(cell)
		# Connect one lake at a time. This keeps terrain resolution work bounded
		# and lets the loading overlay animate between lakes.
		water.set_cells_terrain_connect(pond, 0, 0, false)
		await get_tree().process_frame

func _build_generated_pond_centers() -> Array[Vector2i]:
	var centers: Array[Vector2i] = []
	var map_center := Vector2(WORLD_EDGE.get_center())
	var radius_x := float(WORLD_EDGE.size.x) * 0.5 + float(GENERATED_GRASS_MARGIN) * 0.82
	var radius_y := float(WORLD_EDGE.size.y) * 0.5 + float(GENERATED_GRASS_MARGIN) * 0.82
	for index in range(GENERATED_POND_COUNT):
		var angle := TAU * (float(index) + 0.21) / float(GENERATED_POND_COUNT)
		# Keep each lake safely inside the generated grass shoreline. Slight radial
		# variation avoids a mechanically perfect ring without crowding neighbors.
		var radial_scale := GENERATED_POND_RING_SCALE + 0.018 * sin(float(index) * 2.17)
		var point := map_center + Vector2(cos(angle) * radius_x * radial_scale, sin(angle) * radius_y * radial_scale)
		var nearest_map_point := Vector2(
			clampf(point.x, float(WORLD_EDGE.position.x), float(WORLD_EDGE.end.x)),
			clampf(point.y, float(WORLD_EDGE.position.y), float(WORLD_EDGE.end.y))
		)
		while point.distance_to(nearest_map_point) < GENERATED_POND_CLEARANCE:
			radial_scale += 0.01
			point = map_center + Vector2(cos(angle) * radius_x * radial_scale, sin(angle) * radius_y * radial_scale)
			nearest_map_point = Vector2(
				clampf(point.x, float(WORLD_EDGE.position.x), float(WORLD_EDGE.end.x)),
				clampf(point.y, float(WORLD_EDGE.position.y), float(WORLD_EDGE.end.y))
			)
		centers.append(Vector2i(roundi(point.x), roundi(point.y)))
	return centers

func _is_generated_grass_cell(cell: Vector2i, map_center: Vector2, radius_x: float, radius_y: float) -> bool:
	var outside_authored_map := cell.x < WORLD_EDGE.position.x or cell.x >= WORLD_EDGE.end.x or cell.y < WORLD_EDGE.position.y or cell.y >= WORLD_EDGE.end.y
	if not outside_authored_map:
		return false
	var nx := (float(cell.x) - map_center.x) / radius_x
	var ny := (float(cell.y) - map_center.y) / radius_y
	var edge_noise := 0.055 * sin(float(cell.x) * 0.13) * cos(float(cell.y) * 0.11) + 0.035 * sin(float(cell.y + cell.x) * 0.07)
	return nx * nx + ny * ny < 1.0 + edge_noise

func _setup_land_fishing_rod(player: Node2D) -> void:
	if player == null:
		return
	var rod := LAND_FISHING_ROD_SCRIPT.new() as Node2D
	rod.name = "LandFishingRod"
	rod.z_index = 4
	add_child(rod)
	rod.call("configure", player)
	player.set("_land_fishing_rod", rod)

func _process(delta: float) -> void:
	if _world_camera == null or _world_player == null or not is_instance_valid(_world_player):
		return
	var target := BOAT_CAMERA_ZOOM if _world_player.has_method("is_in_boat") and bool(_world_player.call("is_in_boat")) else LAND_CAMERA_ZOOM
	_world_camera.zoom = _world_camera.zoom.lerp(target, 1.0 - exp(-CAMERA_ZOOM_RESPONSE * delta))

func _get_water_layers() -> Array[TileMapLayer]:
	var water_layers: Array[TileMapLayer] = []
	for name in ["water", "water_better"]:
		var layer := get_node_or_null(name) as TileMapLayer
		if layer != null:
			water_layers.append(layer)
	return water_layers

func _setup_water_shoreline(water_layers: Array[TileMapLayer]) -> void:
	if water_layers.is_empty():
		return
	var shoreline := WATER_SHORELINE_SCRIPT.new() as Node2D
	shoreline.name = "WaterShoreline"
	add_child(shoreline)
	shoreline.call("configure", water_layers)

func _setup_fishing_hotspots(water_layers: Array[TileMapLayer], player: Node2D) -> Node2D:
	if water_layers.is_empty():
		return null
	var hotspots := FISHING_HOTSPOTS_SCRIPT.new() as Node2D
	hotspots.name = "FishingHotspots"
	add_child(hotspots)
	hotspots.call("configure", water_layers, player)
	return hotspots

func _setup_boat_travel(player: Node2D, water_layers: Array[TileMapLayer], hotspots: Node2D) -> void:
	if player == null or water_layers.is_empty():
		return
	var travel := Node2D.new()
	travel.name = "BoatTravel"
	travel.set_script(BOAT_TRAVEL_SCRIPT)
	add_child(travel)
	travel.call("configure", player, water_layers, hotspots)

func _spawn_mushrooms(player: Node2D) -> void:
	var ground := get_node_or_null("ground") as TileMapLayer
	var cliff := get_node_or_null("cliff") as TileMapLayer
	var ysort := get_node_or_null("ysort") as Node2D
	if ground == null or ysort == null:
		return
	var field := MUSHROOM_FIELD_SCRIPT.new()
	field.name = "MushroomField"
	field.configure(ground, cliff, player, _get_water_layers())
	ysort.add_child(field)

func _spawn_map_items(player: Node2D) -> void:
	var cliff := get_node_or_null("cliff") as TileMapLayer
	var ysort := get_node_or_null("ysort") as Node2D
	if ysort == null or _generated_grass_layer == null:
		return
	var field := MAP_ITEM_FIELD_SCRIPT.new() as Node2D
	field.name = "MapItemField"
	field.call("configure", cliff, _get_water_layers(), player, _generated_grass_layer)
	ysort.add_child(field)

func _spawn_grass_slimes(player: Node2D) -> void:
	var ground := get_node_or_null("ground") as TileMapLayer
	var cliff := get_node_or_null("cliff") as TileMapLayer
	var ysort := get_node_or_null("ysort") as Node2D
	if ground == null or ysort == null:
		return
	var spawner := GRASS_SLIME_SPAWNER_SCRIPT.new() as Node2D
	spawner.name = "GrassSlimeSpawner"
	spawner.call("configure", ground, cliff, player, _get_water_layers())
	ysort.add_child(spawner)

func _spawn_fireflies(player: Node2D) -> void:
	var ground := get_node_or_null("ground") as TileMapLayer
	var cliff := get_node_or_null("cliff") as TileMapLayer
	if ground == null:
		return
	var field := FIREFLY_FIELD_SCRIPT.new() as Node2D
	field.name = "FireflyField"
	field.call("configure", ground, cliff, _get_water_layers(), player)
	add_child(field)

func _spawn_player() -> Node2D:
	var ysort := get_node_or_null("ysort") as Node2D
	if ysort == null:
		return null
	var player := PLAYER_SCENE.instantiate() as Node2D
	player.name = "player"
	player.position = SPAWN_POSITION
	ysort.add_child(player)
	var camera := Camera2D.new()
	camera.name = "world_camera"
	camera.zoom = LAND_CAMERA_ZOOM
	player.add_child(camera)
	camera.make_current()
	_world_camera = camera
	return player

func _apply_pending_spawn_marker(player: Node2D) -> void:
	if player == null:
		return
	var marker_name := global.consume_scene_spawn_marker(String(scene_file_path))
	if marker_name.is_empty():
		return
	var marker := find_child(marker_name, true, false) as Node2D
	if marker == null:
		return
	player.global_position = marker.global_position
	player.set("velocity", Vector2.ZERO)
