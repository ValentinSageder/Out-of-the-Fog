class_name TownSprites
extends RefCounted

## Builds SpriteFrames from the town character sheets (Mystic Woods layout:
## 288x480, 6 cols x 10 rows of 48x48 cells). Left-facing = flip_h at the
## AnimatedSprite2D level, matching the rest of the game.

const TownRegistry := preload("res://scripts/town/town_registry.gd")

const CELL := 48

const ROW_PLAN := [
	{"name": "front_idle", "row": 0, "frames": 6, "fps": 4.0, "loop": true},
	{"name": "side_idle", "row": 1, "frames": 6, "fps": 4.0, "loop": true},
	{"name": "back_idle", "row": 2, "frames": 6, "fps": 4.0, "loop": true},
	{"name": "front_walk", "row": 3, "frames": 6, "fps": 8.0, "loop": true},
	{"name": "side_walk", "row": 4, "frames": 6, "fps": 8.0, "loop": true},
	{"name": "back_walk", "row": 5, "frames": 6, "fps": 8.0, "loop": true},
	{"name": "front_attack", "row": 6, "frames": 4, "fps": 10.0, "loop": false},
	{"name": "side_attack", "row": 7, "frames": 4, "fps": 10.0, "loop": false},
	{"name": "back_attack", "row": 8, "frames": 4, "fps": 10.0, "loop": false},
	{"name": "death", "row": 9, "frames": 3, "fps": 6.0, "loop": false},
]

static var _cache: Dictionary = {}


static func build_frames(sheet_path: String) -> SpriteFrames:
	if _cache.has(sheet_path):
		return _cache[sheet_path]
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var texture: Texture2D = load(sheet_path) if ResourceLoader.exists(sheet_path) else null
	for entry in ROW_PLAN:
		var anim := StringName(entry["name"])
		frames.add_animation(anim)
		frames.set_animation_speed(anim, float(entry["fps"]))
		frames.set_animation_loop(anim, bool(entry["loop"]))
		if texture == null:
			continue
		for frame in range(int(entry["frames"])):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(frame * CELL, int(entry["row"]) * CELL, CELL, CELL)
			frames.add_frame(anim, atlas)
	_cache[sheet_path] = frames
	return frames


static func build_frames_for_kind(kind: String) -> SpriteFrames:
	return build_frames(TownRegistry.char_sheet_path(kind))


## Picks the animation + flip for a facing direction and motion state.
static func directional_animation(direction: Vector2, moving: bool) -> Dictionary:
	var suffix := "_walk" if moving else "_idle"
	if absf(direction.x) >= absf(direction.y):
		return {"anim": "side" + suffix, "flip": direction.x < 0.0}
	if direction.y < 0.0:
		return {"anim": "back" + suffix, "flip": false}
	return {"anim": "front" + suffix, "flip": false}
