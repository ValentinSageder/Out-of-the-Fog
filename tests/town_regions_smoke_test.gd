extends Node

## Region-scene smoke test (CONTRACTS section 8): instantiates each of the
## four town-expansion region scenes into the tree (each region instances its
## own player from scenes/player.tscn), waits 2 process frames, then asserts
## the expected landmarks exist in the scene tree, frees the region and waits
## a frame before the next one. Runs on a clean town state (snapshot/restore
## of global.town_states + visited scenes around the whole test).
## Run: /Applications/Godot.app/Contents/MacOS/Godot --headless --path . res://tests/town_regions_smoke_test.tscn

const MERCHANT_SCRIPT_PATH := "res://scripts/town/traveling_merchant.gd"

const REGION_SCENES: Array[String] = [
	"res://scenes/World/farmlands.tscn",
	"res://scenes/World/velmare.tscn",
	"res://scenes/World/khaz_mordain.tscn",
	"res://scenes/World/hohenfels.tscn",
]

const FARMLAND_TOWN_IDS := [
	"halmstead", "muehlbach", "graufels", "eisenhort", "nebelhafen", "seewacht",
]
const CAPITAL_TOWN_IDS := ["velmare", "khaz_mordain", "hohenfels"]

var _failed := false
var _town_states_snapshot: Dictionary = {}
var _visited_snapshot: Array[String] = []


func _fail(message: String) -> void:
	_failed = true
	printerr("TOWN_REGIONS_SMOKE_TEST_FAIL: %s" % message)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		_fail(message)
	return condition


func _ready() -> void:
	await get_tree().process_frame
	_town_states_snapshot = global.town_states.duplicate(true)
	_visited_snapshot = global.visited_scene_paths.duplicate()
	# Clean slate so gate blockers / stance-dependent landmarks are deterministic.
	for town_id in FARMLAND_TOWN_IDS + CAPITAL_TOWN_IDS:
		global.town_states.erase(String(town_id))
	for scene_path in REGION_SCENES:
		global.visited_scene_paths.erase(scene_path)

	await _test_region("res://scenes/World/farmlands.tscn", Callable(self, "_assert_farmlands"))
	await _test_region("res://scenes/World/velmare.tscn", Callable(self, "_assert_velmare"))
	await _test_region("res://scenes/World/khaz_mordain.tscn", Callable(self, "_assert_khaz_mordain"))
	await _test_region("res://scenes/World/hohenfels.tscn", Callable(self, "_assert_hohenfels"))

	# Restore the pre-test persistent state.
	global.town_states = _town_states_snapshot
	global.visited_scene_paths = _visited_snapshot
	global.save_to_disk()

	if _failed:
		get_tree().quit(1)
		return
	print("TOWN_REGIONS_SMOKE_TEST_OK")
	get_tree().quit(0)


func _test_region(scene_path: String, assertions: Callable) -> void:
	if not _check(ResourceLoader.exists(scene_path), "missing region scene %s" % scene_path):
		return
	var packed := load(scene_path) as PackedScene
	if not _check(packed != null, "failed to load %s" % scene_path):
		return
	var region := packed.instantiate()
	if not _check(region != null, "failed to instantiate %s" % scene_path):
		return
	add_child(region)
	await get_tree().process_frame
	await get_tree().process_frame
	assertions.call(region, scene_path)
	region.queue_free()
	await get_tree().process_frame


func _find(region: Node, node_name: String) -> Node:
	return region.find_child(node_name, true, false)


func _has(region: Node, node_name: String, scene_path: String) -> bool:
	return _check(_find(region, node_name) != null,
		"%s: missing expected node '%s'" % [scene_path, node_name])


func _count_with_script(root: Node, script_path: String) -> int:
	var count := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		var script: Variant = node.get_script()
		if script is Script and String((script as Script).resource_path) == script_path:
			count += 1
		for child in node.get_children():
			stack.append(child)
	return count


func _assert_farmlands(region: Node, scene_path: String) -> void:
	for town_id in FARMLAND_TOWN_IDS:
		_has(region, "Town_%s" % String(town_id), scene_path)
	_has(region, "raid_director", scene_path)
	_has(region, "FirstActStory", scene_path)
	for lantern_index in range(1, 6):
		_has(region, "MineRoadLantern_%d" % lantern_index, scene_path)
	var merchant_count := _count_with_script(region, MERCHANT_SCRIPT_PATH)
	_check(merchant_count == 2,
		"%s: expected 2 traveling merchants, found %d" % [scene_path, merchant_count])
	# Transition areas to every neighbour.
	_has(region, "path_1_transition_point", scene_path)
	_has(region, "hohenfels_transition_point", scene_path)
	_has(region, "khaz_mordain_transition_point", scene_path)
	_has(region, "VelmareFerry", scene_path)
	# Arrival markers other scenes queue via queue_scene_spawn_marker.
	for marker_name in ["FromValleySpawn", "FerryDockSpawn", "FromVelmareDock",
			"DwarfGateSpawn", "KhazGateSpawn", "RoyalGateSpawn", "HohenfelsGateSpawn"]:
		_has(region, String(marker_name), scene_path)
	# Shoreline collision must exist and carry shapes.
	var shore := _find(region, "FarmlandsShoreCollision")
	if _check(shore != null, "%s: missing FarmlandsShoreCollision" % scene_path):
		_check(shore.get_child_count() > 0, "%s: shoreline collision has no shapes" % scene_path)


func _assert_velmare(region: Node, scene_path: String) -> void:
	_has(region, "DockSpawn", scene_path)
	# Doge palace (first spawned building is the scaled town hall).
	_has(region, "Bld_town_hall_1", scene_path)
	# Popularity-driving cast.
	for npc_name in ["NPC_doge", "NPC_bianca", "NPC_councilman", "NPC_fosco",
			"NPC_elector_grimani", "NPC_elector_loredan", "NPC_elector_contarini"]:
		_has(region, String(npc_name), scene_path)
	_has(region, "FarmlandsFerry", scene_path)
	_has(region, "VelmareShoreCollision", scene_path)
	# The towns autoload must expose the popularity API velmare drives.
	_check(towns != null and towns.has_method("get_popularity")
		and towns.has_method("add_popularity"),
		"%s: towns autoload lacks popularity API" % scene_path)
	if towns != null and towns.has_method("get_popularity"):
		_check(int(towns.get_popularity("velmare")) == 0,
			"%s: fresh velmare popularity should be 0" % scene_path)


func _assert_khaz_mordain(region: Node, scene_path: String) -> void:
	# Painted great hall (ground TileMapLayer must hold the carved floors).
	var ground := _find(region, "ground") as TileMapLayer
	if _check(ground != null, "%s: missing ground TileMapLayer" % scene_path):
		_check(ground.get_used_cells().size() > 1000,
			"%s: ground layer painted only %d cells" % [scene_path, ground.get_used_cells().size()])
	# Hall cast + Heartfurnace.
	_has(region, "NPC_King_Thorgrim_Steinbart", scene_path)
	_has(region, "NPC_Borin_Stahlhammer", scene_path)
	_has(region, "Heartfurnace", scene_path)
	# Three deep levels: their descending stairs + magma valves + boss arena.
	for area_name in ["StairsHallToB", "StairsBToC", "StairsCToD",
			"MagmaValve_b", "MagmaValve_c", "MagmaValve_d", "GorgerArenaTrigger"]:
		_has(region, String(area_name), scene_path)
	_has(region, "FromFarmlandsSpawn", scene_path)
	_has(region, "MountainWallCollision", scene_path)


func _assert_hohenfels(region: Node, scene_path: String) -> void:
	# Three walled rings (merged collision bodies) + their gate blockers.
	for ring_name in ["OuterWallCollision", "MiddleWallCollision", "InnerWallCollision",
			"MiddleGateBlocker", "InnerGateBlocker",
			"MiddleGateCheck", "InnerGateCheck"]:
		_has(region, String(ring_name), scene_path)
	# Cast: Adelheid must stand in the noble quarter; Aldemar is the staged
	# throne duel, so the machinery that spawns him must be present.
	_has(region, "Cast_Adelheid_von_Drachenstein", scene_path)
	_check(region.has_method("_spawn_aldemar_duel") and region.has_method("_confront_aldemar"),
		"%s: Aldemar duel machinery missing on region script" % scene_path)
	_has(region, "ThroneSeat", scene_path)
	_has(region, "PalaceForecourt", scene_path)
	_has(region, "farmlands_transition_point", scene_path)
	_has(region, "FromFarmlandsSpawn", scene_path)
	_has(region, "PerimeterCollision", scene_path)
