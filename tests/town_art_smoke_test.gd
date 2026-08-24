extends Node

## Smoke test: every art/Towns/generated file from CONTRACTS section 2 exists
## at its exact pixel size, all 14 character sheets are 288x480, and
## TownSprites.build_frames yields all 10 animations with the right frame
## counts. Strict final gate — any missing/mis-sized file fails the run.
## Run: /Applications/Godot.app/Contents/MacOS/Godot --headless --path . res://tests/town_art_smoke_test.tscn

const TownSprites := preload("res://scripts/town/town_sprites.gd")

const ART_DIR := "res://art/Towns/generated/"

# 2a. Buildings (each also has a _burnt variant at the same size).
const BUILDING_SIZES := {
	"house_wood_a": Vector2i(64, 80), "house_wood_b": Vector2i(64, 80),
	"house_stone_a": Vector2i(64, 88), "town_hall": Vector2i(96, 104),
	"market_stall": Vector2i(48, 48), "well": Vector2i(32, 40),
	"barn": Vector2i(96, 88), "windmill": Vector2i(80, 128),
	"mine_entrance": Vector2i(80, 72), "smithy": Vector2i(80, 80),
	"dock_house": Vector2i(72, 72), "lighthouse": Vector2i(48, 112),
	"fort_keep": Vector2i(128, 136), "fort_gate": Vector2i(96, 80),
	"fort_wall_h": Vector2i(32, 48), "fort_wall_v": Vector2i(32, 64),
	"fort_tower": Vector2i(48, 88),
}

# 2b. Props (incl. windmill blades from 2a) — no burnt variants required.
const PROP_SIZES := {
	"windmill_blades": Vector2i(64, 64),
	"prop_hay": Vector2i(24, 24), "prop_scarecrow": Vector2i(24, 40),
	"prop_cart": Vector2i(40, 32), "prop_orecart": Vector2i(32, 28),
	"prop_lantern_post": Vector2i(16, 40), "prop_crates": Vector2i(24, 24),
	"prop_barrel": Vector2i(16, 24), "prop_fishrack": Vector2i(32, 32),
	"prop_net": Vector2i(32, 24), "prop_sign": Vector2i(16, 32),
	"prop_town_board": Vector2i(32, 40), "prop_banner_falkenrath": Vector2i(16, 40),
	"prop_banner_drachenstein": Vector2i(16, 40), "prop_rubble": Vector2i(32, 24),
	"prop_mooring_pole": Vector2i(8, 32), "prop_gondola": Vector2i(48, 24),
	"boat_row": Vector2i(40, 24), "boat_sail": Vector2i(64, 88),
	"prop_forge_anvil": Vector2i(24, 24), "prop_brazier": Vector2i(16, 28),
	"prop_dwarf_statue": Vector2i(32, 56), "prop_fountain": Vector2i(48, 48),
	"prop_throne": Vector2i(32, 48),
}

# 2c. Ground decor.
const DECOR_SIZES := {
	"decor_field": Vector2i(64, 48), "decor_field_young": Vector2i(64, 48),
	"decor_plaza_stone": Vector2i(64, 64), "decor_dock_planks": Vector2i(64, 32),
	"decor_road_dirt": Vector2i(32, 32), "decor_canal_edge": Vector2i(64, 32),
	"decor_scorched": Vector2i(48, 48), "decor_carpet_red": Vector2i(32, 32),
}

# 2d. Character sheets — all 288x480 (6 cols x 10 rows of 48x48).
const CHAR_SHEETS := [
	"char_farmer_m", "char_farmer_f", "char_miner_m", "char_fisher_f",
	"char_villager_elder", "char_knight", "char_barbarian",
	"char_barbarian_chief", "char_merchant", "char_venetian_noble",
	"char_dwarf", "char_royal_guard", "char_emperor", "char_noble_drachenstein",
]
const CHAR_SHEET_SIZE := Vector2i(288, 480)

# 2e. Expected build_frames output.
const EXPECTED_ANIMATIONS := {
	"front_idle": 6, "side_idle": 6, "back_idle": 6,
	"front_walk": 6, "side_walk": 6, "back_walk": 6,
	"front_attack": 4, "side_attack": 4, "back_attack": 4,
	"death": 3,
}

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	for building_id in BUILDING_SIZES.keys():
		var size: Vector2i = BUILDING_SIZES[building_id]
		_check_png("%s.png" % building_id, size)
		_check_png("%s_burnt.png" % building_id, size)
	for prop_id in PROP_SIZES.keys():
		_check_png("%s.png" % prop_id, PROP_SIZES[prop_id])
	for decor_id in DECOR_SIZES.keys():
		_check_png("%s.png" % decor_id, DECOR_SIZES[decor_id])
	for sheet_name in CHAR_SHEETS:
		_check_png("%s.png" % sheet_name, CHAR_SHEET_SIZE)
	_check_sprite_frames()
	if not _failures.is_empty():
		for failure in _failures:
			printerr("TOWN_ART_SMOKE_TEST_FAIL: %s" % failure)
		get_tree().quit(1)
		return
	print("TOWN_ART_SMOKE_TEST_OK")
	get_tree().quit(0)


func _check_png(file_name: String, expected_size: Vector2i) -> void:
	var path := ART_DIR + file_name
	if not FileAccess.file_exists(path):
		_failures.append("missing file %s" % path)
		return
	var image := Image.new()
	if image.load(path) != OK:
		_failures.append("unreadable PNG %s" % path)
		return
	var actual := Vector2i(image.get_width(), image.get_height())
	if actual != expected_size:
		_failures.append("%s is %s, expected %s" % [file_name, actual, expected_size])


func _check_sprite_frames() -> void:
	for sheet_name in CHAR_SHEETS:
		var frames: SpriteFrames = TownSprites.build_frames(ART_DIR + "%s.png" % sheet_name)
		if frames == null:
			_failures.append("build_frames returned null for %s" % sheet_name)
			continue
		for animation_name in EXPECTED_ANIMATIONS.keys():
			if not frames.has_animation(StringName(animation_name)):
				_failures.append("%s: missing animation %s" % [sheet_name, animation_name])
				continue
			var expected_count := int(EXPECTED_ANIMATIONS[animation_name])
			var actual_count := frames.get_frame_count(StringName(animation_name))
			if actual_count != expected_count:
				_failures.append("%s: animation %s has %d frames, expected %d"
					% [sheet_name, animation_name, actual_count, expected_count])
