extends TileMapLayer

## Paint source 0. Runtime sources advance cells to maturity without looping.
@export_range(0.1, 3600.0, 0.1, "or_greater", "suffix:s") var seconds_per_stage: float = 60.0
@export var growth_enabled: bool = true

const STAGE_COUNT := 5
var _cell_ages: Dictionary = {}
var _cell_stages: Dictionary = {}
var _tick_elapsed: float = 0.0
var _growth_ready: bool = false

func _ready() -> void:
	if tile_set == null or not tile_set.has_source(0):
		return
	# Each layer owns its runtime copy; editor palettes stay at stage one.
	tile_set = tile_set.duplicate(true)
	var initial := tile_set.get_source(0) as TileSetAtlasSource
	if initial == null or not initial.texture is AtlasTexture:
		return
	var initial_texture := initial.texture as AtlasTexture
	for stage in range(1, STAGE_COUNT):
		var source := initial.duplicate(true) as TileSetAtlasSource
		var stage_texture := initial_texture.duplicate() as AtlasTexture
		stage_texture.region.position.x = stage * 80
		source.texture = stage_texture
		source.resource_name = "Weizen - Stufe %d" % (stage + 1)
		tile_set.add_source(source, stage)
	_growth_ready = true

func _process(delta: float) -> void:
	if not growth_enabled or not _growth_ready:
		return
	_tick_elapsed += delta
	if _tick_elapsed < minf(1.0, seconds_per_stage):
		return
	advance_growth(_tick_elapsed)
	_tick_elapsed = 0.0

func advance_growth(elapsed: float) -> void:
	if not _growth_ready or elapsed <= 0.0:
		return
	var present: Dictionary = {}
	for cell in get_used_cells():
		var stage := get_cell_source_id(cell)
		if stage < 0 or stage >= STAGE_COUNT:
			continue
		present[cell] = true
		if _cell_stages.get(cell, -1) != stage:
			_cell_ages[cell] = 0.0
		var age := float(_cell_ages.get(cell, 0.0)) + elapsed
		var interval := maxf(0.1, seconds_per_stage)
		var next_stage := mini(STAGE_COUNT - 1, stage + int(age / interval))
		if next_stage != stage:
			set_cell(cell, next_stage, get_cell_atlas_coords(cell), get_cell_alternative_tile(cell))
		_cell_stages[cell] = next_stage
		_cell_ages[cell] = fmod(age, interval) if next_stage < STAGE_COUNT - 1 else 0.0
	for cell in _cell_ages.keys():
		if not present.has(cell):
			_cell_ages.erase(cell)
			_cell_stages.erase(cell)

func restart_growth(cell: Vector2i) -> void:
	if get_cell_source_id(cell) < 0:
		return
	set_cell(cell, 0, get_cell_atlas_coords(cell), get_cell_alternative_tile(cell))
	_cell_ages.erase(cell)
	_cell_stages.erase(cell)
