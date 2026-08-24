class_name TownBuilder
extends RefCounted

## Constructs a town at its anchor inside a region scene from TownRegistry
## data. Everything is code-built (the codebase convention): decor sprites
## under actors, TownBuilding bodies + props in the Y-sorted layer, NPCs,
## the knight, and the town board interactable.

const TownRegistry := preload("res://scripts/town/town_registry.gd")
const TownBuilding := preload("res://scripts/town/town_building.gd")

# Actor scripts are loaded lazily so the builder stays valid while parts of
# the town system land incrementally.
const VILLAGER_SCRIPT_PATH := "res://scripts/town/villager_npc.gd"
const KNIGHT_SCRIPT_PATH := "res://scripts/town/town_knight.gd"
const BOARD_SCRIPT_PATH := "res://scripts/town/town_board.gd"

const WALL_STEP := 32.0


static func _instantiate_script(path: String) -> Node:
	if not ResourceLoader.exists(path):
		return null
	var script: GDScript = load(path)
	if script == null:
		return null
	return script.new()


## Builds the town and returns its root node (added as child of `parent`).
## `parent` should be the region's Y-sorted layer so buildings/actors sort
## against the player correctly.
static func build(town_id: String, parent: Node2D) -> Node2D:
	var def := TownRegistry.get_town(town_id)
	if def.is_empty():
		push_warning("TownBuilder: unknown town id %s" % town_id)
		return null
	var anchor: Vector2 = def.get("anchor", Vector2.ZERO)

	var root := Node2D.new()
	root.name = "Town_%s" % town_id
	root.position = anchor
	root.y_sort_enabled = true
	root.set_meta("town_id", town_id)
	root.add_to_group("town_root")
	parent.add_child(root)

	# Flat decor lives in its own non-sorted child drawn behind actors.
	var decor_root := Node2D.new()
	decor_root.name = "Decor"
	decor_root.y_sort_enabled = false
	decor_root.z_index = -5
	root.add_child(decor_root)

	var building_index := 0
	for entry_variant in (def.get("layout", []) as Array):
		var entry := entry_variant as Dictionary
		if entry.has("building"):
			_place_building(root, town_id, building_index, entry)
			building_index += 1
		elif entry.has("prop"):
			_place_prop(root, entry)
		elif entry.has("decor"):
			_place_decor(decor_root, entry)
		elif entry.has("wall_run"):
			building_index = _place_wall_run(root, town_id, building_index, entry)

	for npc_variant in (def.get("npcs", []) as Array):
		_place_npc(root, town_id, npc_variant as Dictionary)

	_place_knight(root, town_id, def)
	return root


static func _place_building(root: Node2D, town_id: String, index: int,
		entry: Dictionary) -> void:
	var building := TownBuilding.new()
	building.position = entry.get("offset", Vector2.ZERO)
	root.add_child(building)
	building.configure(town_id, index, String(entry["building"]))


static func _place_wall_run(root: Node2D, town_id: String, start_index: int,
		entry: Dictionary) -> int:
	var from: Vector2 = entry.get("from", Vector2.ZERO)
	var to: Vector2 = entry.get("to", Vector2.ZERO)
	var index := start_index
	var horizontal: bool = absf(to.x - from.x) >= absf(to.y - from.y)
	var segment_id := "fort_wall_h" if horizontal else "fort_wall_v"
	var length := (to - from).length()
	var steps := maxi(1, int(round(length / WALL_STEP)))
	var direction := (to - from).normalized()
	for step in range(steps + 1):
		var wall := TownBuilding.new()
		wall.position = from + direction * WALL_STEP * step
		root.add_child(wall)
		wall.configure(town_id, index, segment_id)
		index += 1
	return index


static func _place_prop(root: Node2D, entry: Dictionary) -> void:
	var prop_id := String(entry["prop"])
	var path := TownRegistry.prop_texture_path(prop_id)
	var size: Vector2 = TownRegistry.PROP_DEFS.get(prop_id, Vector2(16, 16))
	var offset: Vector2 = entry.get("offset", Vector2.ZERO)

	var body := StaticBody2D.new()
	body.name = "Prop_%s" % prop_id
	body.position = offset
	body.collision_layer = CollisionLayers.WORLD
	body.collision_mask = 0
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.offset = Vector2(-size.x / 2.0, -size.y)
	if ResourceLoader.exists(path):
		sprite.texture = load(path)
	body.add_child(sprite)
	# Small props only block a sliver at their base; tiny ones not at all.
	if size.x >= 20:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(maxf(8.0, size.x - 8.0), 8.0)
		shape.shape = rect
		shape.position = Vector2(0, -4)
		body.add_child(shape)
	root.add_child(body)


static func _place_decor(decor_root: Node2D, entry: Dictionary) -> void:
	var decor_id := String(entry["decor"])
	var path := TownRegistry.decor_texture_path(decor_id)
	var size: Vector2 = TownRegistry.DECOR_DEFS.get(decor_id, Vector2(32, 32))
	var offset: Vector2 = entry.get("offset", Vector2.ZERO)
	var repeat: Vector2i = entry.get("repeat", Vector2i.ONE)
	for ix in range(maxi(1, repeat.x)):
		for iy in range(maxi(1, repeat.y)):
			var sprite := Sprite2D.new()
			sprite.centered = false
			sprite.position = offset + Vector2(ix * size.x, iy * size.y)
			if ResourceLoader.exists(path):
				sprite.texture = load(path)
			decor_root.add_child(sprite)


static func _place_npc(root: Node2D, town_id: String, npc_def: Dictionary) -> void:
	var npc := _instantiate_script(VILLAGER_SCRIPT_PATH)
	if npc == null:
		return
	(npc as Node2D).position = npc_def.get("offset", Vector2.ZERO)
	root.add_child(npc)
	if npc.has_method("configure"):
		npc.configure(town_id, npc_def)


static func _place_knight(root: Node2D, town_id: String, def: Dictionary) -> void:
	var knight_def := def.get("knight", {}) as Dictionary
	if knight_def.is_empty():
		return
	if towns.get_knight_status(town_id) == towns.KNIGHT_DEFEATED:
		return
	var knight := _instantiate_script(KNIGHT_SCRIPT_PATH)
	if knight == null:
		return
	(knight as Node2D).position = _find_keep_offset(def) + Vector2(0, 40)
	root.add_child(knight)
	if knight.has_method("configure"):
		knight.configure(town_id, knight_def)


static func _find_keep_offset(def: Dictionary) -> Vector2:
	for entry_variant in (def.get("layout", []) as Array):
		var entry := entry_variant as Dictionary
		if String(entry.get("building", "")) == "fort_keep":
			return entry.get("offset", Vector2.ZERO)
	return Vector2.ZERO


## Attaches the interactable town board (rule/status panel trigger) to the
## town root; call after build(). Kept separate so regions can skip it in
## cutscene-only contexts.
static func attach_town_board(town_root: Node2D, town_id: String) -> void:
	var def := TownRegistry.get_town(town_id)
	for entry_variant in (def.get("layout", []) as Array):
		var entry := entry_variant as Dictionary
		if String(entry.get("prop", "")) == "prop_town_board":
			var board := _instantiate_script(BOARD_SCRIPT_PATH)
			if board == null:
				return
			(board as Node2D).position = (entry.get("offset", Vector2.ZERO) as Vector2) + Vector2(0, 6)
			town_root.add_child(board)
			if board.has_method("configure"):
				board.configure(town_id)
			return
