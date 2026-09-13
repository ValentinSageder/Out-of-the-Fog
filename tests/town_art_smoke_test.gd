extends Node

## Smoke test: every building texture the registry points at exists at the size
## its BUILDING_DEFS entry declares (intact, burnt, and all window/door states
## for "states" buildings), props and decor exist at their sizes, character
## sheets are 288x480, and
## TownSprites.build_frames yields all 10 animations with the right frame
## counts. Strict final gate — any missing/mis-sized file fails the run.
## Run: /Applications/Godot.app/Contents/MacOS/Godot --headless --path . res://tests/town_art_smoke_test.tscn

const TownSprites := preload("res://scripts/town/town_sprites.gd")
const TownRegistry := preload("res://scripts/town/town_registry.gd")

const ART_DIR := "res://art/Towns/generated/"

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
	_check_buildings()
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


## The registry is the source of truth for building art, so sizes are read from
## it rather than repeated here.
func _check_buildings() -> void:
	for building_id in TownRegistry.BUILDING_DEFS.keys():
		var def: Dictionary = TownRegistry.BUILDING_DEFS[building_id]
		var size := Vector2i(def.get("size", Vector2.ZERO))
		var intact := TownRegistry.building_texture_path(building_id, false)
		_check_path(intact, size)
		var burnt := TownRegistry.building_texture_path(building_id, true)
		if burnt != intact:
			_check_path(burnt, size)
		if bool(def.get("states", false)):
			for state in TownRegistry.STATE_SUFFIXES.keys():
				for door_open in [false, true]:
					_check_path(TownRegistry.building_state_texture_path(building_id, state, door_open), size)


func _check_png(file_name: String, expected_size: Vector2i) -> void:
	_check_path(ART_DIR + file_name, expected_size)


func _check_path(path: String, expected_size: Vector2i) -> void:
	if not FileAccess.file_exists(path):
		_failures.append("missing file %s" % path)
		return
	var image := Image.new()
	if image.load(path) != OK:
		_failures.append("unreadable PNG %s" % path)
		return
	var actual := Vector2i(image.get_width(), image.get_height())
	if actual != expected_size:
		_failures.append("%s is %s, expected %s" % [path, actual, expected_size])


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
