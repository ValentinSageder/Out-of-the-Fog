extends RefCounted

const CLASS_SHEETS := {
	"berserk": preload("res://art/classes/generated/berserk_sheet_clean.png"),
	"healer": preload("res://art/classes/generated/healer_sheet_clean.png"),
	"mage": preload("res://art/classes/generated/mage_sheet_clean.png"),
	"tank": preload("res://art/classes/generated/tank_sheet_clean.png"),
}

const CELL_SIZE := Vector2i(256, 256)

const DEFAULT_ROWS := {
	"front_idle": 0,
	"side_idle": 1,
	"back_idle": 2,
	"front_walk": 3,
	"side_walk": 4,
	"back_walk": 5,
	"front_attack": 6,
	"side_attack": 7,
	"back_attack": 8,
}

const VISUAL_SCALES := {
	"berserk": 0.30,
	"healer": 0.27,
	"mage": 0.27,
	"tank": 0.26,
}

static func build_sprite_frames(class_id: String) -> SpriteFrames:
	var normalized := class_id.to_lower()
	if not CLASS_SHEETS.has(normalized):
		normalized = "berserk"
	var sheet := CLASS_SHEETS[normalized] as Texture2D
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for animation_name_variant in DEFAULT_ROWS.keys():
		var animation_name := StringName(animation_name_variant)
		frames.add_animation(animation_name)
		var is_attack := String(animation_name).ends_with("_attack")
		var is_walk := String(animation_name).ends_with("_walk")
		frames.set_animation_loop(animation_name, not is_attack)
		frames.set_animation_speed(animation_name, 9.0 if is_attack else (7.0 if is_walk else 3.0))
		var row := int(DEFAULT_ROWS[animation_name_variant])
		for column in range(6):
			var atlas_frame := AtlasTexture.new()
			atlas_frame.atlas = sheet
			atlas_frame.region = Rect2(
				float(column * CELL_SIZE.x),
				float(row * CELL_SIZE.y),
				float(CELL_SIZE.x),
				float(CELL_SIZE.y)
			)
			frames.add_frame(animation_name, atlas_frame)
	return frames

static func get_visual_scale(class_id: String) -> float:
	return float(VISUAL_SCALES.get(class_id.to_lower(), VISUAL_SCALES["berserk"]))
