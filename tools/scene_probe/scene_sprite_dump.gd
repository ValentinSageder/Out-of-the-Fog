extends Node

## Headless art-verification dump: instantiates a scene, lets it build for a few
## frames, then writes every visible Sprite2D / AnimatedSprite2D and every
## TileMapLayer cell with its global geometry, texture region, modulate and
## draw-order keys (z, y-sort group, y key, tree order) to JSON.
## tools/scene_probe/render_dump.py composites the dump back into a PNG.
## Town state and visited scenes are snapshotted and restored around the run
## (same as tests/town_regions_smoke_test.gd), so the real save is left intact.
## Run: Godot --headless --path . res://tools/scene_probe/scene_sprite_dump.tscn -- --scene res://scenes/World/hohenfels.tscn --out /abs/dump.json [--frames 6]

const TOWN_IDS := ["halmstead", "muehlbach", "graufels", "eisenhort", "nebelhafen", "seewacht",
	"velmare", "khaz_mordain", "hohenfels"]
const FLAG_MASK := 0xFFF

var _order := 0


func _ready() -> void:
	await get_tree().process_frame
	var args := _parse_args()
	var scene_path := String(args.get("scene", ""))
	var out_path := String(args.get("out", ""))
	if scene_path.is_empty() or out_path.is_empty() or not ResourceLoader.exists(scene_path):
		printerr("SCENE_DUMP_FAIL: need --scene <existing res:// path> and --out <file>")
		get_tree().quit(1)
		return
	var states: Dictionary = global.town_states.duplicate(true)
	var visited: Array[String] = global.visited_scene_paths.duplicate()
	for town_id in TOWN_IDS:
		global.town_states.erase(String(town_id))
	global.visited_scene_paths.erase(scene_path)

	var scene := (load(scene_path) as PackedScene).instantiate()
	add_child(scene)
	for i in int(args.get("frames", "6")):
		await get_tree().process_frame

	var items: Array = []
	_walk(scene, {"z": 0, "mod": Color.WHITE, "root": -1, "key_y": 0.0, "flatten": -1}, items)
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"scene": scene_path, "items": items}))
	file.close()

	scene.queue_free()
	await get_tree().process_frame
	global.town_states = states
	global.visited_scene_paths = visited
	global.save_to_disk()
	print("SCENE_DUMP_OK %s: %d items" % [scene_path, items.size()])
	get_tree().quit(0)


func _parse_args() -> Dictionary:
	var out := {}
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size() - 1):
		if args[i].begins_with("--"):
			out[args[i].substr(2)] = args[i + 1]
	return out


func _walk(node: Node, ctx: Dictionary, items: Array) -> void:
	if node is CanvasLayer:
		return
	var child_ctx := ctx
	if node is CanvasItem:
		var item := node as CanvasItem
		if not item.visible:
			return
		var index := _order
		_order += 1
		var parent := node.get_parent() as CanvasItem
		var in_sort := parent != null and parent.y_sort_enabled
		var root: int = int(ctx["root"])
		var key_y: float = float(ctx["key_y"])
		if in_sort:
			root = int(ctx["flatten"]) if int(ctx["flatten"]) != -1 else int(parent.get_meta("_dump_index", -1))
			if item is Node2D:
				key_y = (item as Node2D).global_position.y
		var z := (int(ctx["z"]) if item.z_as_relative else 0) + item.z_index
		var mod: Color = ctx["mod"] * item.modulate
		item.set_meta("_dump_index", index)
		var base := {"name": String(node.name), "order": index, "z": z, "root": root, "key_y": key_y,
			"mod": [mod.r, mod.g, mod.b, mod.a]}
		if node is Sprite2D:
			_sprite(node as Sprite2D, base, mod * item.self_modulate, items)
		elif node is AnimatedSprite2D:
			_animated(node as AnimatedSprite2D, base, mod * item.self_modulate, items)
		elif node is TileMapLayer:
			_tiles(node as TileMapLayer, base, mod * item.self_modulate, in_sort, root, items)
		# A y-sorted node inside a y-sort group flattens its children into that group.
		child_ctx = {"z": z, "mod": mod, "root": root, "key_y": key_y,
			"flatten": root if (item.y_sort_enabled and in_sort) else -1}
	for child in node.get_children():
		_walk(child, child_ctx, items)


static func _xform(item: Node2D) -> Array:
	var t := item.get_global_transform()
	return [t.x.x, t.x.y, t.y.x, t.y.y, t.origin.x, t.origin.y]


static func _texture_source(texture: Texture2D, region: Rect2) -> Dictionary:
	if texture is AtlasTexture:
		var atlas := texture as AtlasTexture
		return {"path": atlas.atlas.resource_path, "src": [atlas.region.position.x + region.position.x,
			atlas.region.position.y + region.position.y, region.size.x, region.size.y]}
	return {"path": texture.resource_path, "src": [region.position.x, region.position.y, region.size.x, region.size.y]}


func _sprite(sprite: Sprite2D, base: Dictionary, mod: Color, items: Array) -> void:
	if sprite.texture == null:
		return
	var full := sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, sprite.texture.get_size())
	var cell := full.size / Vector2(sprite.hframes, sprite.vframes)
	var frame_pos := full.position + cell * Vector2(sprite.frame % sprite.hframes, sprite.frame / sprite.hframes)
	var rect := sprite.get_rect()
	var entry := base.duplicate()
	entry.merge(_texture_source(sprite.texture, Rect2(frame_pos, cell)))
	entry.merge({"kind": "sprite", "rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
		"flip": [sprite.flip_h, sprite.flip_v], "xform": _xform(sprite), "mod": [mod.r, mod.g, mod.b, mod.a]}, true)
	items.append(entry)


func _animated(sprite: AnimatedSprite2D, base: Dictionary, mod: Color, items: Array) -> void:
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(sprite.animation):
		return
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if texture == null:
		return
	var size := texture.get_size()
	var pos := sprite.offset - (size / 2.0 if sprite.centered else Vector2.ZERO)
	var entry := base.duplicate()
	entry.merge(_texture_source(texture, Rect2(Vector2.ZERO, size)))
	entry.merge({"kind": "sprite", "rect": [pos.x, pos.y, size.x, size.y], "flip": [sprite.flip_h, sprite.flip_v],
		"xform": _xform(sprite), "mod": [mod.r, mod.g, mod.b, mod.a]}, true)
	items.append(entry)


func _tiles(layer: TileMapLayer, base: Dictionary, mod: Color, in_sort: bool, root: int, items: Array) -> void:
	if layer.tile_set == null:
		return
	var paths: Array = []
	var cells: Array = []
	for coords in layer.get_used_cells():
		var source := layer.tile_set.get_source(layer.get_cell_source_id(coords)) as TileSetAtlasSource
		if source == null or source.texture == null:
			continue
		var atlas := layer.get_cell_atlas_coords(coords)
		var alt := layer.get_cell_alternative_tile(coords)
		var data := source.get_tile_data(atlas, alt & FLAG_MASK)
		var region := source.get_tile_texture_region(atlas, 0)
		var origin := data.texture_origin if data != null else Vector2i.ZERO
		var center := layer.map_to_local(coords)
		var path := source.texture.resource_path
		var path_index := paths.find(path)
		if path_index == -1:
			path_index = paths.size()
			paths.append(path)
		var flags := (alt & ~FLAG_MASK) | (1 if data != null and data.flip_h else 0) | (2 if data != null and data.flip_v else 0)
		cells.append([center.x - region.size.x / 2.0 - origin.x, center.y - region.size.y / 2.0 - origin.y,
			path_index, region.position.x, region.position.y, region.size.x, region.size.y, flags,
			center.y + (data.y_sort_origin if data != null else 0)])
	var entry := base.duplicate()
	entry.merge({"kind": "tiles", "paths": paths, "cells": cells, "xform": _xform(layer),
		"y_sort": layer.y_sort_enabled, "group_for_cells": root if in_sort else int(base["order"]),
		"mod": [mod.r, mod.g, mod.b, mod.a]}, true)
	items.append(entry)
