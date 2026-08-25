extends Node

## Throwaway: assert no WORLD-layer collision shape sits on top of a point the
## player must stand on / reach (spawns, quest triggers, cast, bridge routes).

const WORLD_LAYER := 1 << 0

const CHECKS := {
	"res://scenes/World/velmare.tscn": {
		"DockSpawn": Vector2(0, 352), "Ferry": Vector2(0, 436),
		"PalaceDoor": Vector2(0, -336), "Doge": Vector2(64, -304),
		"Bianca": Vector2(-96, -288), "Councilman": Vector2(176, -224),
		"TownBoard": Vector2(-160, -252), "RegattaPost": Vector2(144, 232),
		"LedgerCrate": Vector2(552, -88), "CaveMouth": Vector2(576, -632),
		"Lucia": Vector2(576, -616), "LumiCampaign": Vector2(-176, -320),
		"LumiDoge": Vector2(-48, -320), "Fosco": Vector2(-560, -568),
		"ElectorGrimani": Vector2(-664, -648), "ElectorLoredan": Vector2(-576, -712),
		"ElectorContarini": Vector2(-496, -624), "StallProv": Vector2(-672, -96),
		"StallGuild": Vector2(-544, -96), "Dockmaster": Vector2(-64, 320),
		"Buoy1": Vector2(720, -48), "Buoy2": Vector2(656, -560),
		"Buoy3": Vector2(-176, -416), "Buoy4": Vector2(-656, -720),
		"Buoy5": Vector2(-736, -48),
		"BridgeGH": Vector2(0, 64), "BridgeMG": Vector2(-384, -128),
		"BridgeGT": Vector2(384, -128), "BridgeEM": Vector2(-576, -384),
		"BridgeTC": Vector2(576, -384),
		"GrandMid": Vector2(0, -160), "HarborMid": Vector2(0, 300),
	},
	"res://scenes/World/khaz_mordain.tscn": {
		"PlayerSpawn": Vector2(560, 600), "HallGate": Vector2(560, 648),
		"Throne": Vector2(560, 112), "Thorgrim_front": Vector2(500, 180),
		"FurnaceTrigger": Vector2(560, 362), "Borin_front": Vector2(646, 390),
		"StairsA": Vector2(1000, 352), "AisleMid": Vector2(560, 450),
		"AisleLow": Vector2(560, 560), "AisleHigh": Vector2(560, 220),
		"MarketRow": Vector2(230, 340), "EastLane": Vector2(660, 350),
		"ValveB": Vector2(224, 1184), "ValveC": Vector2(224, 1872),
		"ValveD": Vector2(288, 2208), "Gorger": Vector2(704, 2432),
		"StairsBUp": Vector2(920, 896), "StairsBDown": Vector2(672, 1184),
		"StairsCDown": Vector2(672, 1872), "StairsDUp": Vector2(688, 2096),
	},
	"res://scenes/World/hohenfels.tscn": {
		"SouthSpawn": Vector2(0, 846), "PalaceSpawn": Vector2(0, -300),
		"RoadOuter": Vector2(0, 600), "RoadMidGate": Vector2(0, 300),
		"RoadNoble": Vector2(0, 100), "RoadInnerApproach": Vector2(0, -200),
		"ThroneSeat": Vector2(0, -444), "Forecourt": Vector2(0, -400),
		"Stash": Vector2(-720, 650), "Vault": Vector2(-530, -404),
		"Steward": Vector2(-156, -288), "Board": Vector2(-212, -292),
		"Grete": Vector2(-150, 452), "Odo": Vector2(150, 452),
		"Adelheid": Vector2(440, 36), "Isolde": Vector2(360, 88),
		"Friedrich": Vector2(486, 84), "Kunibert": Vector2(-420, 30),
		"Wilhelmina": Vector2(-352, 74), "Jost": Vector2(-350, 620),
		"Hilde": Vector2(300, 480), "Pieter": Vector2(-40, 720),
		"ManorTarget": Vector2(440, -20), "Blade1": Vector2(140, 210),
		"Blade2": Vector2(0, 230), "Blade3": Vector2(-140, 210),
		"Blade4": Vector2(600, -300), "Blade5": Vector2(560, -180),
		"VaultGuardA": Vector2(-566, -420), "VaultGuardB": Vector2(-436, -420),
		"TraitorA": Vector2(-130, -320), "TraitorB": Vector2(130, -320),
		"TraitorC": Vector2(-70, -390), "TraitorD": Vector2(70, -390),
	},
}

var _hits := 0

func _ready() -> void:
	await get_tree().process_frame
	var snap: Dictionary = global.town_states.duplicate(true)
	for town_id in ["velmare", "khaz_mordain", "hohenfels"]:
		global.town_states.erase(String(town_id))
	for scene_path in CHECKS.keys():
		await _probe(String(scene_path))
	global.town_states = snap
	print("PROBE_DONE hits=%d" % _hits)
	get_tree().quit(0)

func _probe(scene_path: String) -> void:
	var region := (load(scene_path) as PackedScene).instantiate()
	add_child(region)
	await get_tree().process_frame
	await get_tree().process_frame
	var rects: Array = []
	var stack: Array[Node] = [region]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is StaticBody2D and (int((node as StaticBody2D).collision_layer) & WORLD_LAYER) != 0:
			for child in node.get_children():
				var shape_node := child as CollisionShape2D
				if shape_node == null or not (shape_node.shape is RectangleShape2D):
					continue
				var size: Vector2 = (shape_node.shape as RectangleShape2D).size
				var centre: Vector2 = shape_node.global_position
				rects.append([Rect2(centre - size * 0.5, size), String(node.name)])
		for child in node.get_children():
			stack.append(child)
	var checks: Dictionary = CHECKS[scene_path]
	var blocked: Array[String] = []
	for label in checks.keys():
		var point: Vector2 = checks[label]
		for rect_variant in rects:
			if ((rect_variant as Array)[0] as Rect2).has_point(point):
				blocked.append("%s@%s by %s" % [label, point, (rect_variant as Array)[1]])
				_hits += 1
				break
	print("PROBE %s: world_rects=%d blocked=%d %s"
		% [scene_path.get_file(), rects.size(), blocked.size(), blocked])
	region.queue_free()
	await get_tree().process_frame
