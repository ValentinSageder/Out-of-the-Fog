class_name TownBuilder
extends RefCounted

## Constructs a town at its anchor inside a region scene from TownRegistry
## data. Everything is code-built (the codebase convention): flat decor under
## the actors, town_building.tscn instances (Y-sorted, damage-state aware),
## props, villagers, the ruling knight, and the town-board interaction zone.
## Every load is guarded so the builder works headless and without art.

const TownRegistry := preload("res://scripts/town/town_registry.gd")

const BUILDING_SCENE_PATH := "res://scenes/Town/town_building.tscn"
const BUILDING_SCRIPT_PATH := "res://scripts/town/town_building.gd"
const VILLAGER_SCENE_PATH := "res://scenes/Town/villager_npc.tscn"
const VILLAGER_SCRIPT_PATH := "res://scripts/town/villager_npc.gd"
const KNIGHT_SCENE_PATH := "res://scenes/Town/town_knight.tscn"
const KNIGHT_SCRIPT_PATH := "res://scripts/town/town_knight.gd"
const BOARD_ZONE_SCRIPT_PATH := "res://scripts/town/town_board_zone.gd"

static var _fallback: Texture2D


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

	# Flat decor first, in its own non-sorted child drawn behind actors.
	var decor_root := Node2D.new()
	decor_root.name = "Decor"
	decor_root.y_sort_enabled = false
	decor_root.z_index = -5
	root.add_child(decor_root)
	for entry_variant in (def.get("layout", []) as Array):
		var entry := entry_variant as Dictionary
		if entry.has("decor"):
			_place_decor(decor_root, entry)

	# Buildings come from the expanded list (wall runs unrolled) so the array
	# position matches the building index town_manager uses for damage state.
	var building_entries := TownRegistry.buildings_for(town_id)
	for index in range(building_entries.size()):
		_place_building(root, town_id, index, building_entries[index] as Dictionary)

	for entry_variant in (def.get("layout", []) as Array):
		var entry := entry_variant as Dictionary
		if entry.has("prop"):
			_place_prop(root, town_id, entry)

	for npc_variant in (def.get("npcs", []) as Array):
		_place_npc(root, town_id, npc_variant as Dictionary)

	_place_knight(root, town_id, def)
	_apply_damage_states(root, town_id)
	return root


# ---------------------------------------------------------------------------
# Pieces
# ---------------------------------------------------------------------------

static func _place_building(root: Node2D, town_id: String, index: int,
		entry: Dictionary) -> void:
	var building := _instantiate(BUILDING_SCENE_PATH, BUILDING_SCRIPT_PATH)
	if building == null:
		push_warning("TownBuilder: town_building scene/script missing")
		return
	(building as Node2D).position = entry.get("offset", Vector2.ZERO)
	root.add_child(building)
	if building.has_method("setup"):
		building.setup(String(entry.get("building", "")), town_id, index)


static func _place_prop(root: Node2D, town_id: String, entry: Dictionary) -> void:
	var prop_id := String(entry["prop"])
	var prop_def: Dictionary = TownRegistry.PROP_DEFS.get(prop_id, {})
	var size: Vector2 = prop_def.get("size", Vector2(16, 16))
	var offset: Vector2 = entry.get("offset", Vector2.ZERO)

	var sprite := Sprite2D.new()
	sprite.name = "Prop_%s" % prop_id
	sprite.position = offset
	sprite.centered = false
	sprite.offset = Vector2(-size.x / 2.0, -size.y)
	sprite.texture = _load_texture(TownRegistry.prop_texture_path(prop_id))
	root.add_child(sprite)

	if prop_def.has("footprint"):
		var foot: Rect2 = prop_def["footprint"]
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

	if prop_id == "prop_town_board":
		_attach_board_zone(root, town_id, offset)


static func _place_decor(decor_root: Node2D, entry: Dictionary) -> void:
	var decor_id := String(entry["decor"])
	var texture := _load_texture(TownRegistry.decor_texture_path(decor_id))
	var size: Vector2 = (TownRegistry.DECOR_DEFS.get(decor_id, {}) as Dictionary) \
		.get("size", Vector2(32, 32))
	var offset: Vector2 = entry.get("offset", Vector2.ZERO)
	var repeat: Vector2i = entry.get("repeat", Vector2i.ONE)
	for ix in range(maxi(1, repeat.x)):
		for iy in range(maxi(1, repeat.y)):
			var sprite := Sprite2D.new()
			sprite.position = offset + Vector2(ix * size.x, iy * size.y)
			sprite.texture = texture
			decor_root.add_child(sprite)


static func _place_npc(root: Node2D, town_id: String, npc_def: Dictionary) -> void:
	var npc := _instantiate(VILLAGER_SCENE_PATH, VILLAGER_SCRIPT_PATH)
	if npc == null:
		return
	if npc is Node2D:
		(npc as Node2D).position = npc_def.get("offset", Vector2.ZERO)
	root.add_child(npc)
	if not npc.has_method("configure"):
		return
	var home_pos: Variant = null
	if npc is Node2D and npc.is_inside_tree():
		home_pos = (npc as Node2D).global_position
	npc.configure(town_id, String(npc_def.get("kind", "farmer_m")),
		String(npc_def.get("name", "Villager")), String(npc_def.get("quest_id", "")),
		home_pos)


static func _place_knight(root: Node2D, town_id: String, def: Dictionary) -> void:
	var knight_def := def.get("knight", {}) as Dictionary
	if knight_def.is_empty():
		return
	var status := "ruling"
	var towns_node := _towns()
	if towns_node != null and towns_node.has_method("get_knight_status"):
		status = String(towns_node.call("get_knight_status", town_id))
	# "none" means no knight; "defeated" knights stay dead across visits.
	if status == "none" or status == "defeated":
		return
	var knight := _instantiate(KNIGHT_SCENE_PATH, KNIGHT_SCRIPT_PATH)
	if knight == null:
		return
	if knight is Node2D:
		(knight as Node2D).position = _find_keep_offset(def) + Vector2(0, 40)
	root.add_child(knight)
	if knight.has_method("configure"):
		knight.configure(town_id, knight_def)


static func _attach_board_zone(root: Node2D, town_id: String, offset: Vector2) -> void:
	if root.get_node_or_null(^"TownBoardZone") != null:
		return
	if not ResourceLoader.exists(BOARD_ZONE_SCRIPT_PATH):
		return
	var script: GDScript = load(BOARD_ZONE_SCRIPT_PATH)
	if script == null:
		return
	var zone := script.new() as Area2D
	if zone == null:
		return
	zone.name = "TownBoardZone"
	zone.position = offset
	root.add_child(zone)
	if zone.has_method("configure"):
		zone.configure(town_id)


## Kept for callers of the earlier nucleus API; build() already wires the
## board zone, so this only fills the gap when it is somehow missing.
static func attach_town_board(town_root: Node2D, town_id: String) -> void:
	if town_root.get_node_or_null(^"TownBoardZone") != null:
		return
	var def := TownRegistry.get_town(town_id)
	for entry_variant in (def.get("layout", []) as Array):
		var entry := entry_variant as Dictionary
		if String(entry.get("prop", "")) == "prop_town_board":
			_attach_board_zone(town_root, town_id, entry.get("offset", Vector2.ZERO))
			return


## Re-applies the persisted damage state to every building (buildings already
## do this in setup(); this pass covers state written between then and now).
static func _apply_damage_states(root: Node2D, town_id: String) -> void:
	var towns_node := _towns()
	if towns_node == null or not towns_node.has_method("get_building_damage"):
		return
	for child in root.get_children():
		if not child.has_method("apply_damage_state"):
			continue
		var index_variant: Variant = child.get("building_index")
		if not (index_variant is int) or int(index_variant) < 0:
			continue
		var index := int(index_variant)
		child.apply_damage_state(float(towns_node.call("get_building_damage", town_id, index)))


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

static func _find_keep_offset(def: Dictionary) -> Vector2:
	for entry_variant in (def.get("layout", []) as Array):
		var entry := entry_variant as Dictionary
		if String(entry.get("building", "")) == "fort_keep":
			return entry.get("offset", Vector2.ZERO)
	return Vector2.ZERO


## Prefers the packed scene; falls back to a bare script instance so the
## builder stays functional while parts of the town system land incrementally.
static func _instantiate(scene_path: String, script_path: String) -> Node:
	if ResourceLoader.exists(scene_path):
		var packed: PackedScene = load(scene_path)
		if packed != null:
			var instance := packed.instantiate()
			if instance != null:
				return instance
	if ResourceLoader.exists(script_path):
		var script: GDScript = load(script_path)
		if script != null:
			return script.new() as Node
	return null


static func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var texture: Texture2D = load(path)
		if texture != null:
			return texture
	push_warning("TownBuilder: missing texture %s" % path)
	if _fallback == null:
		var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		image.fill(Color(1.0, 0.0, 1.0, 1.0))
		_fallback = ImageTexture.create_from_image(image)
	return _fallback


## Resolves the `towns` autoload without a hard identifier reference so the
## script parses in isolated setups without the autoload registered.
static func _towns() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(^"towns")
