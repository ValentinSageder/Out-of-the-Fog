extends TileMapLayer

## Paint only source 0. Three aligned 96x128 atlas frames cycle at runtime.
@export_range(0.05, 10.0, 0.05, "or_greater", "suffix:s") var seconds_per_frame: float = 0.4
@export var animation_enabled: bool = true

const FRAME_COUNT := 3
const FRAME_WIDTH := 96
var _elapsed: float = 0.0
var _frame: int = 0
var _animation_ready: bool = false

func _ready() -> void:
	if tile_set == null or not tile_set.has_source(0):
		return
	tile_set = tile_set.duplicate(true)
	var first := tile_set.get_source(0) as TileSetAtlasSource
	if first == null or not first.texture is AtlasTexture:
		return
	for frame in range(1, FRAME_COUNT):
		var source := first.duplicate(true) as TileSetAtlasSource
		var texture := (first.texture as AtlasTexture).duplicate() as AtlasTexture
		texture.region.position.x = frame * FRAME_WIDTH
		source.texture = texture
		source.resource_name = "Wasser - Animationsbild %d" % (frame + 1)
		tile_set.add_source(source, frame)
	_animation_ready = true

func _process(delta: float) -> void:
	if animation_enabled:
		advance_animation(delta)

func advance_animation(elapsed: float) -> void:
	if not _animation_ready or elapsed <= 0.0:
		return
	_elapsed += elapsed
	var interval := maxf(seconds_per_frame, 0.05)
	var steps := int(_elapsed / interval)
	if steps == 0:
		return
	_elapsed = fmod(_elapsed, interval)
	_frame = (_frame + steps) % FRAME_COUNT
	for cell in get_used_cells():
		var source_id := get_cell_source_id(cell)
		if source_id >= 0 and source_id < FRAME_COUNT:
			set_cell(cell, _frame, get_cell_atlas_coords(cell), get_cell_alternative_tile(cell))
