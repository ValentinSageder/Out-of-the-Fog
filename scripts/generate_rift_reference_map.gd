extends SceneTree

class InfluenceBlob:
	var center: Vector2
	var radius: float
	var elevation: float

	func _init(blob_center: Vector2, blob_radius: float, blob_elevation: float) -> void:
		center = blob_center
		radius = blob_radius
		elevation = blob_elevation

class Corridor:
	var start: Vector2
	var finish: Vector2
	var width: float
	var elevation: float

	func _init(corridor_start: Vector2, corridor_finish: Vector2, corridor_width: float, corridor_elevation: float) -> void:
		start = corridor_start
		finish = corridor_finish
		width = corridor_width
		elevation = corridor_elevation

const OUTPUT_HEIGHT_PATH := "res://Game pictures/rift_reference_height.png"
const OUTPUT_PREVIEW_PATH := "res://Game pictures/rift_reference_preview.png"

const MAP_WIDTH := 1024
const MAP_HEIGHT := 768
const MACRO_BLOB_COUNT := 12
const MICRO_BLOB_COUNT := 22
const DEPRESSION_COUNT := 18
const BLUR_PASSES := 1

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var blobs := _build_blobs(rng, Vector2(float(MAP_WIDTH), float(MAP_HEIGHT)))
	var corridors := _build_corridors(blobs, rng)
	var field := _generate_height_field(MAP_WIDTH, MAP_HEIGHT, rng, blobs, corridors)

	for _i in range(BLUR_PASSES):
		field = _blur_field(field, MAP_WIDTH, MAP_HEIGHT)

	field = _normalize_field(field)

	var height_image := _build_height_image(field, MAP_WIDTH, MAP_HEIGHT)
	var preview_image := _build_preview_image(field, MAP_WIDTH, MAP_HEIGHT)

	var save_height_error := _save_image(height_image, OUTPUT_HEIGHT_PATH)
	var save_preview_error := _save_image(preview_image, OUTPUT_PREVIEW_PATH)
	if save_height_error != OK or save_preview_error != OK:
		push_error("Failed to save generated map images. height=%d preview=%d" % [save_height_error, save_preview_error])
		quit(1)
		return

	print("Generated reference images:")
	print(" - ", OUTPUT_HEIGHT_PATH)
	print(" - ", OUTPUT_PREVIEW_PATH)
	quit(0)

func _build_blobs(rng: RandomNumberGenerator, map_size: Vector2) -> Array[InfluenceBlob]:
	var blobs: Array[InfluenceBlob] = []
	var center := map_size * 0.5

	blobs.append(InfluenceBlob.new(
		center + Vector2(rng.randf_range(-40.0, 40.0), rng.randf_range(-36.0, 36.0)),
		rng.randf_range(160.0, 220.0),
		rng.randf_range(0.92, 1.05)
	))

	for index in range(MACRO_BLOB_COUNT):
		var ratio := (float(index) + rng.randf() * 0.6) / float(maxi(MACRO_BLOB_COUNT, 1))
		var angle := ratio * TAU + rng.randf_range(-0.22, 0.22)
		var ring := rng.randf_range(180.0, 420.0)
		var ellipse := Vector2(cos(angle) * ring * rng.randf_range(0.9, 1.15), sin(angle) * ring * rng.randf_range(0.65, 1.05))
		var jitter := Vector2(rng.randf_range(-48.0, 48.0), rng.randf_range(-42.0, 42.0))
		blobs.append(InfluenceBlob.new(
			center + ellipse + jitter,
			rng.randf_range(84.0, 168.0),
			rng.randf_range(0.58, 0.92)
		))

	for _i in range(MICRO_BLOB_COUNT):
		var anchor := blobs[rng.randi_range(0, blobs.size() - 1)]
		var angle := rng.randf_range(0.0, TAU)
		var distance := rng.randf_range(anchor.radius * 0.35, anchor.radius * 0.92)
		var offset := Vector2.RIGHT.rotated(angle) * distance
		blobs.append(InfluenceBlob.new(
			anchor.center + offset,
			rng.randf_range(30.0, 74.0),
			rng.randf_range(0.22, 0.48)
		))

	return blobs

func _build_corridors(blobs: Array[InfluenceBlob], rng: RandomNumberGenerator) -> Array[Corridor]:
	var corridors: Array[Corridor] = []
	if blobs.is_empty():
		return corridors

	for i in range(1, blobs.size()):
		var current := blobs[i]
		var closest_index := 0
		var closest_distance := INF
		for j in range(i):
			var candidate := blobs[j]
			var dist := current.center.distance_to(candidate.center)
			if dist < closest_distance:
				closest_distance = dist
				closest_index = j
		var nearest := blobs[closest_index]
		corridors.append(Corridor.new(
			current.center,
			nearest.center,
			rng.randf_range(30.0, 58.0),
			rng.randf_range(0.34, 0.56)
		))
		if i > 2 and rng.randf() < 0.34:
			var extra := blobs[rng.randi_range(0, i - 1)]
			corridors.append(Corridor.new(
				current.center,
				extra.center,
				rng.randf_range(18.0, 34.0),
				rng.randf_range(0.18, 0.34)
			))
	return corridors

func _generate_height_field(
	width: int,
	height: int,
	rng: RandomNumberGenerator,
	blobs: Array[InfluenceBlob],
	corridors: Array[Corridor]
) -> PackedFloat32Array:
	var field := PackedFloat32Array()
	field.resize(width * height)

	var macro_noise := FastNoiseLite.new()
	macro_noise.seed = int(rng.randi())
	macro_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	macro_noise.frequency = 0.0038
	macro_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	macro_noise.fractal_octaves = 4
	macro_noise.fractal_gain = 0.55
	macro_noise.fractal_lacunarity = 2.0

	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = int(rng.randi())
	detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	detail_noise.frequency = 0.013
	detail_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	detail_noise.fractal_octaves = 3
	detail_noise.fractal_gain = 0.48

	var warp_x := FastNoiseLite.new()
	warp_x.seed = int(rng.randi())
	warp_x.noise_type = FastNoiseLite.TYPE_SIMPLEX
	warp_x.frequency = 0.005

	var warp_y := FastNoiseLite.new()
	warp_y.seed = int(rng.randi())
	warp_y.noise_type = FastNoiseLite.TYPE_SIMPLEX
	warp_y.frequency = 0.005

	var depressions := _build_depressions(rng, width, height)
	for y in range(height):
		for x in range(width):
			var px := float(x)
			var py := float(y)
			var warped := Vector2(
				px + warp_x.get_noise_2d(px, py) * 44.0,
				py + warp_y.get_noise_2d(px + 131.0, py - 71.0) * 44.0
			)
			var blob_height := _sample_blob_height(warped, blobs)
			var corridor_height := _sample_corridor_height(warped, corridors)
			var macro := macro_noise.get_noise_2d(warped.x, warped.y) * 0.18
			var detail := (1.0 - absf(detail_noise.get_noise_2d(warped.x * 1.35, warped.y * 1.35))) * 0.08
			var edge_falloff := _edge_falloff(px, py, width, height)
			var basin := _sample_depressions(warped, depressions)

			var value := maxf(blob_height, corridor_height)
			value += macro
			value += detail * smoothstep(0.18, 0.78, value)
			value -= edge_falloff * 0.52
			value -= basin
			value = clampf(value, 0.0, 1.0)
			value = pow(value, 1.18)

			field[_index(x, y, width)] = value
	return field

func _build_depressions(rng: RandomNumberGenerator, width: int, height: int) -> Array[InfluenceBlob]:
	var depressions: Array[InfluenceBlob] = []
	var center := Vector2(float(width), float(height)) * 0.5
	for _i in range(DEPRESSION_COUNT):
		var angle := rng.randf_range(0.0, TAU)
		var ring := rng.randf_range(120.0, 420.0)
		var position := center + Vector2.RIGHT.rotated(angle) * ring + Vector2(rng.randf_range(-80.0, 80.0), rng.randf_range(-60.0, 60.0))
		depressions.append(InfluenceBlob.new(
			position,
			rng.randf_range(36.0, 96.0),
			rng.randf_range(0.03, 0.10)
		))
	return depressions

func _sample_blob_height(point: Vector2, blobs: Array[InfluenceBlob]) -> float:
	var value := 0.0
	for blob in blobs:
		var normalized := 1.0 - (point.distance_to(blob.center) / maxf(blob.radius, 0.001))
		if normalized <= 0.0:
			continue
		var shaped := _smooth_peak(normalized) * blob.elevation
		value = maxf(value, shaped)
	return value

func _sample_corridor_height(point: Vector2, corridors: Array[Corridor]) -> float:
	var value := 0.0
	for corridor in corridors:
		var dist := _distance_to_segment(point, corridor.start, corridor.finish)
		var normalized := 1.0 - (dist / maxf(corridor.width, 0.001))
		if normalized <= 0.0:
			continue
		var shaped := _smooth_peak(normalized) * corridor.elevation
		value = maxf(value, shaped)
	return value

func _sample_depressions(point: Vector2, depressions: Array[InfluenceBlob]) -> float:
	var value := 0.0
	for depression in depressions:
		var normalized := 1.0 - (point.distance_to(depression.center) / maxf(depression.radius, 0.001))
		if normalized <= 0.0:
			continue
		value += _smooth_peak(normalized) * depression.elevation
	return clampf(value, 0.0, 0.22)

func _edge_falloff(px: float, py: float, width: int, height: int) -> float:
	var nx := (px / float(maxi(width - 1, 1))) * 2.0 - 1.0
	var ny := (py / float(maxi(height - 1, 1))) * 2.0 - 1.0
	var radial := Vector2(nx * 0.92, ny * 1.05).length()
	return smoothstep(0.72, 1.08, radial)

func _distance_to_segment(point: Vector2, start: Vector2, finish: Vector2) -> float:
	var segment := finish - start
	var length_squared := segment.length_squared()
	if length_squared <= 0.0001:
		return point.distance_to(start)
	var t := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	var closest := start + segment * t
	return point.distance_to(closest)

func _smooth_peak(value: float) -> float:
	var t := clampf(value, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _blur_field(field: PackedFloat32Array, width: int, height: int) -> PackedFloat32Array:
	var blurred := PackedFloat32Array()
	blurred.resize(field.size())
	for y in range(height):
		for x in range(width):
			var total := 0.0
			var weight_total := 0.0
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var sx := clampi(x + ox, 0, width - 1)
					var sy := clampi(y + oy, 0, height - 1)
					var weight := 1.0
					if ox == 0 and oy == 0:
						weight = 2.4
					elif ox == 0 or oy == 0:
						weight = 1.4
					total += field[_index(sx, sy, width)] * weight
					weight_total += weight
			blurred[_index(x, y, width)] = total / maxf(weight_total, 0.001)
	return blurred

func _normalize_field(field: PackedFloat32Array) -> PackedFloat32Array:
	var min_value := INF
	var max_value := -INF
	for value in field:
		min_value = minf(min_value, value)
		max_value = maxf(max_value, value)
	var normalized := PackedFloat32Array()
	normalized.resize(field.size())
	var range_value := maxf(max_value - min_value, 0.0001)
	for i in range(field.size()):
		var value := (field[i] - min_value) / range_value
		normalized[i] = clampf(value, 0.0, 1.0)
	return normalized

func _build_height_image(field: PackedFloat32Array, width: int, height: int) -> Image:
	var image := Image.create(width, height, false, Image.FORMAT_RGB8)
	for y in range(height):
		for x in range(width):
			var value := field[_index(x, y, width)]
			var color_value := clampf(pow(value, 0.88), 0.0, 1.0)
			image.set_pixel(x, y, Color(color_value, color_value, color_value, 1.0))
	return image

func _build_preview_image(field: PackedFloat32Array, width: int, height: int) -> Image:
	var image := Image.create(width, height, false, Image.FORMAT_RGB8)
	var light_dir := Vector3(-0.48, 0.72, -0.50).normalized()
	for y in range(height):
		for x in range(width):
			var h_l := _sample_field(field, width, height, x - 1, y)
			var h_r := _sample_field(field, width, height, x + 1, y)
			var h_u := _sample_field(field, width, height, x, y - 1)
			var h_d := _sample_field(field, width, height, x, y + 1)
			var dx := (h_r - h_l) * 8.5
			var dy := (h_d - h_u) * 8.5
			var normal := Vector3(-dx, 1.0, -dy).normalized()
			var shade := clampf(normal.dot(light_dir), 0.0, 1.0)
			var base := field[_index(x, y, width)]
			var ridge := absf(h_r - h_l) + absf(h_d - h_u)
			var ambient := 0.84 - base * 0.34
			var highlight := pow(shade, 1.2) * 0.22
			var contour := clampf(ridge * 3.1, 0.0, 0.34)
			var final_value := clampf(ambient + highlight - contour, 0.0, 1.0)
			image.set_pixel(x, y, Color(final_value, final_value, final_value, 1.0))
	return image

func _sample_field(field: PackedFloat32Array, width: int, height: int, x: int, y: int) -> float:
	var sx := clampi(x, 0, width - 1)
	var sy := clampi(y, 0, height - 1)
	return field[_index(sx, sy, width)]

func _save_image(image: Image, resource_path: String) -> int:
	var absolute_path := ProjectSettings.globalize_path(resource_path)
	var dir_path := absolute_path.get_base_dir()
	var dir_error := DirAccess.make_dir_recursive_absolute(dir_path)
	if dir_error != OK:
		return dir_error
	return image.save_png(absolute_path)

func _index(x: int, y: int, width: int) -> int:
	return y * width + x
