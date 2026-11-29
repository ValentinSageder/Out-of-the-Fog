extends Node2D

const SMALL_SHEET := preload("res://art/fishing/hotspot_pixel_loop_32f.png")
const CARYPTIS_SHEET := preload("res://art/fishing/caryptis_pixel_loop_32f.png")
const CARYPTIS_EYE_SHADER := preload("res://shaders/fishing_caryptis_eye.gdshader")
const FLOW_ANIMATION := &"flow"
const FLOW_FRAME_COUNT := 32
const FLOW_COLUMNS := 8
const SMALL_COUNT := 3
const SMALL_RADIUS := 29.0
const SMALL_CURRENT_RADIUS := 50.0
const CARYPTIS_RADIUS := 130.0
const CARYPTIS_CURRENT_RADIUS := 230.0
const CARYPTIS_DEATH_RADIUS := 18.0
const CARYPTIS_BODY_ROTATION_SPEED := TAU / 12.0
const SMALL_STAMINA_DRAIN_PER_SECOND := 9.0
const CARYPTIS_STAMINA_DRAIN_PER_SECOND := 36.0
const SMALL_SPACING := 115.0
const LARGE_SPACING := 340.0
const RESPAWN_SECONDS := 5.0
const RESCAN_SECONDS := 30.0
const FOCUS_RADIUS := 720.0

var _water_layers: Array[TileMapLayer] = []
var _focus: Node2D
var _small_candidates: Array[Vector2] = []
var _large_candidates: Array[Vector2] = []
var _active: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _rescan_elapsed := 0.0
var _respawn_elapsed := 0.0
var _small_frames: SpriteFrames
var _caryptis_frames: SpriteFrames

func _init() -> void:
	_rng.randomize()
	z_index = 2

func configure(water_layers: Array[TileMapLayer], focus: Node2D = null) -> void:
	_water_layers = water_layers
	_focus = focus
	refresh_hotspots()

func refresh_hotspots() -> void:
	_small_candidates.clear()
	_large_candidates.clear()
	for layer in _water_layers:
		if not is_instance_valid(layer):
			continue
		for cell in layer.get_used_cells():
			if not _is_water_cell(layer, cell):
				continue
			var center := layer.to_global(layer.map_to_local(cell))
			if _has_clearance(layer, cell, 4) and not _has_clearance(layer, cell, 16):
				_small_candidates.append(center)
			if _has_clearance(layer, cell, 16):
				_large_candidates.append(center)
	for index in range(_active.size() - 1, -1, -1):
		var spot := _active[index]
		if not _is_any_water_at(spot["position"]) or (_focus != null and is_instance_valid(_focus) and Vector2(spot["position"]).distance_to(_focus.global_position) > FOCUS_RADIUS * 1.5):
			_remove_at(index)
	_refill()

func _is_water_cell(layer: TileMapLayer, cell: Vector2i) -> bool:
	return layer.get_cell_source_id(cell) >= 0 and layer.get_cell_atlas_coords(cell).y >= 0 and layer.get_cell_atlas_coords(cell).y <= 3

func _has_clearance(layer: TileMapLayer, cell: Vector2i, radius: int) -> bool:
	# Sample the full shore-facing perimeter, including diagonals. A single
	# cardinal check could place half of the rendered vortex on land.
	for ring_radius in [radius, maxi(1, radius / 2)]:
		for sample in range(32):
			var angle := TAU * float(sample) / 32.0
			var offset := Vector2i(roundi(cos(angle) * ring_radius), roundi(sin(angle) * ring_radius))
			if not _is_water_cell(layer, cell + offset):
				return false
	return true

func _is_any_water_at(world_position: Vector2) -> bool:
	for layer in _water_layers:
		if is_instance_valid(layer) and _is_water_cell(layer, layer.local_to_map(layer.to_local(world_position))):
			return true
	return false

func _refill() -> void:
	var small_count := 0
	var has_large := false
	for spot in _active:
		if spot["kind"] == "caryptis":
			has_large = true
		else:
			small_count += 1
	while small_count < SMALL_COUNT and _spawn_one("small"):
		small_count += 1
	if not has_large and not _large_candidates.is_empty() and _rng.randf() < 0.10:
		_spawn_one("caryptis")

func _spawn_one(kind: String) -> bool:
	var candidates: Array[Vector2] = _large_candidates if kind == "caryptis" else _small_candidates
	if candidates.is_empty():
		return false
	var pool: Array[Vector2] = []
	if _focus != null and is_instance_valid(_focus):
		for candidate in candidates:
			if candidate.distance_to(_focus.global_position) <= FOCUS_RADIUS:
				pool.append(candidate)
	if pool.is_empty():
		pool = candidates
	for attempt in range(mini(160, pool.size() * 2)):
		var position := pool[_rng.randi_range(0, pool.size() - 1)]
		var separated := true
		for spot in _active:
			var spacing := LARGE_SPACING if kind == "caryptis" or spot["kind"] == "caryptis" else SMALL_SPACING
			if position.distance_to(spot["position"]) < spacing:
				separated = false
				break
		if separated:
			_add_spot(position, kind)
			return true
	return false

func _add_spot(position: Vector2, kind: String) -> void:
	var visual := AnimatedSprite2D.new()
	visual.name = "CaryptisVortex" if kind == "caryptis" else "SmallWaterVortex"
	var frame_size := 128 if kind == "caryptis" else 48
	visual.sprite_frames = _get_flow_frames(kind)
	visual.scale = Vector2.ONE * (4.0 if kind == "caryptis" else 2.0)
	visual.position = to_local(position)
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(visual)
	visual.play(FLOW_ANIMATION)
	visual.frame = _rng.randi_range(0, FLOW_FRAME_COUNT - 1)
	var eye: ColorRect = null
	if kind == "caryptis":
		eye = ColorRect.new()
		eye.name = "CaryptisEye"
		eye.size = Vector2(92.0, 60.0)
		eye.position = to_local(position) - eye.size * 0.5
		eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eye.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var eye_material := ShaderMaterial.new()
		eye_material.shader = CARYPTIS_EYE_SHADER
		eye_material.set_shader_parameter("eye_look", Vector2.ZERO)
		eye_material.set_shader_parameter("blink", 0.0)
		eye.material = eye_material
		add_child(eye)
	_active.append({"position": position, "kind": kind, "remaining": _rng.randf_range(90.0, 125.0) if kind == "caryptis" else _rng.randf_range(75.0, 105.0), "flash": 0.0, "visual": visual, "eye": eye, "eye_look": Vector2.ZERO, "eye_target": Vector2.ZERO, "eye_timer": _rng.randf_range(0.5, 2.0), "blink_timer": _rng.randf_range(1.5, 4.5), "blink_elapsed": -1.0})

func _get_flow_frames(kind: String) -> SpriteFrames:
	if kind == "caryptis" and _caryptis_frames != null:
		return _caryptis_frames
	if kind == "small" and _small_frames != null:
		return _small_frames
	var sheet: Texture2D = CARYPTIS_SHEET if kind == "caryptis" else SMALL_SHEET
	var frame_size := 128 if kind == "caryptis" else 48
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	frames.add_animation(FLOW_ANIMATION)
	frames.set_animation_speed(FLOW_ANIMATION, 16.0)
	frames.set_animation_loop(FLOW_ANIMATION, true)
	for index in range(FLOW_FRAME_COUNT):
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(float(index % FLOW_COLUMNS) * frame_size, float(index / FLOW_COLUMNS) * frame_size, frame_size, frame_size)
		frames.add_frame(FLOW_ANIMATION, frame)
	if kind == "caryptis":
		_caryptis_frames = frames
	else:
		_small_frames = frames
	return frames

func _remove_at(index: int) -> void:
	var visual: AnimatedSprite2D = _active[index]["visual"]
	if is_instance_valid(visual):
		visual.queue_free()
	var eye: ColorRect = _active[index]["eye"]
	if is_instance_valid(eye):
		eye.queue_free()
	_active.remove_at(index)

func _process(delta: float) -> void:
	_rescan_elapsed += delta
	if _rescan_elapsed >= RESCAN_SECONDS:
		_rescan_elapsed = 0.0
		refresh_hotspots()
	for index in range(_active.size() - 1, -1, -1):
		var spot := _active[index]
		spot["remaining"] = float(spot["remaining"]) - delta
		spot["flash"] = maxf(0.0, float(spot["flash"]) - delta)
		if float(spot["remaining"]) <= 0.0:
			_remove_at(index)
			continue
		var visual: AnimatedSprite2D = spot["visual"]
		if is_instance_valid(visual):
			visual.position = to_local(spot["position"])
			if spot["kind"] == "caryptis":
				visual.rotation = wrapf(visual.rotation + CARYPTIS_BODY_ROTATION_SPEED * delta, 0.0, TAU)
			var glow := float(spot["flash"]) / 0.65
			visual.modulate = Color(1.0 + glow * 0.14, 1.0 + glow * 0.16, 1.0 + glow * 0.20, 1.0)
		if spot["kind"] == "caryptis":
			var eye: ColorRect = spot["eye"]
			if is_instance_valid(eye):
				eye.position = to_local(spot["position"]) - eye.size * 0.5
				_animate_eye(spot, delta, eye.material as ShaderMaterial)
	_respawn_elapsed += delta
	if _respawn_elapsed >= RESPAWN_SECONDS:
		_respawn_elapsed = 0.0
		_refill()

func _animate_eye(spot: Dictionary, delta: float, material: ShaderMaterial) -> void:
	spot["eye_timer"] = float(spot["eye_timer"]) - delta
	if float(spot["eye_timer"]) <= 0.0:
		spot["eye_target"] = Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf_range(0.2, 1.0)
		spot["eye_timer"] = _rng.randf_range(0.8, 2.4)
	spot["eye_look"] = Vector2(spot["eye_look"]).move_toward(Vector2(spot["eye_target"]), delta * 1.4)
	material.set_shader_parameter("eye_look", spot["eye_look"])
	if float(spot["blink_elapsed"]) < 0.0:
		spot["blink_timer"] = float(spot["blink_timer"]) - delta
		if float(spot["blink_timer"]) <= 0.0:
			spot["blink_elapsed"] = 0.0
	else:
		spot["blink_elapsed"] = float(spot["blink_elapsed"]) + delta
		if float(spot["blink_elapsed"]) >= 0.24:
			spot["blink_elapsed"] = -1.0
			spot["blink_timer"] = _rng.randf_range(2.0, 5.0)
	var blink := 0.0
	if float(spot["blink_elapsed"]) >= 0.0:
		blink = pow(sin(PI * float(spot["blink_elapsed"]) / 0.24), 2.0)
	material.set_shader_parameter("blink", blink)

func is_hotspot_at(world_position: Vector2) -> bool:
	for spot in _active:
		var radius := CARYPTIS_RADIUS if spot["kind"] == "caryptis" else SMALL_RADIUS
		if world_position.distance_to(spot["position"]) <= radius:
			return true
	return false

func get_fishing_bonus_at(boat_position: Vector2, _bobber_position: Vector2) -> Dictionary:
	for spot in _active:
		if spot["kind"] == "caryptis" and boat_position.distance_to(spot["position"]) < CARYPTIS_CURRENT_RADIUS:
			return {"treasure_bonus": 0.26, "sea_creature_bonus": 0.08, "legendary_multiplier": 2.0, "xp_multiplier": 1.8, "wait_multiplier": 0.8}
	return {}

func get_stamina_drain_at(world_position: Vector2) -> float:
	var drain := 0.0
	for spot in _active:
		var radius := CARYPTIS_CURRENT_RADIUS if spot["kind"] == "caryptis" else SMALL_CURRENT_RADIUS
		if world_position.distance_to(spot["position"]) < radius:
			drain = maxf(drain, CARYPTIS_STAMINA_DRAIN_PER_SECOND if spot["kind"] == "caryptis" else SMALL_STAMINA_DRAIN_PER_SECOND)
	return drain

func apply_whirlpool_current(world_position: Vector2, movement_velocity: Vector2, delta: float) -> Vector2:
	var speed_limit := 165.0
	for spot in _active:
		var toward_center: Vector2 = spot["position"] - world_position
		var distance := toward_center.length()
		var radius := CARYPTIS_CURRENT_RADIUS if spot["kind"] == "caryptis" else SMALL_CURRENT_RADIUS
		if distance >= radius:
			continue
		if spot["kind"] == "caryptis" and distance <= CARYPTIS_DEATH_RADIUS and _focus != null and is_instance_valid(_focus) and _focus.has_method("drown_in_caryptis"):
			_focus.call("drown_in_caryptis")
		var inward := toward_center.normalized() if distance > 0.01 else Vector2.RIGHT
		# Clockwise in screen coordinates, matching both water shaders and bobber.
		var tangent := Vector2(inward.y, -inward.x)
		var closeness := 1.0 - distance / radius
		var strength := pow(closeness, 1.1)
		# The current primarily carries the boat around the eye. The smaller
		# inward component makes a slow spiral, leaving time to fish or steer out.
		var inward_force := 75.0 + 280.0 * pow(closeness, 3.0) if spot["kind"] == "caryptis" else 220.0
		var orbit_force := 620.0 if spot["kind"] == "caryptis" else 590.0
		movement_velocity += (inward * inward_force + tangent * orbit_force) * strength * delta
		speed_limit = minf(speed_limit, 78.0 if spot["kind"] == "caryptis" else 45.0)
	return movement_velocity.limit_length(speed_limit)

func advance_bobber_in_whirlpool(world_position: Vector2, delta: float) -> Vector2:
	for spot in _active:
		var offset: Vector2 = world_position - spot["position"]
		var distance := offset.length()
		var radius := CARYPTIS_CURRENT_RADIUS if spot["kind"] == "caryptis" else SMALL_CURRENT_RADIUS
		if distance >= radius:
			continue
		var closeness := 1.0 - distance / radius
		var inward_speed := (11.0 if spot["kind"] == "caryptis" else 7.0) + 34.0 * closeness * closeness
		var orbit_radius := maxf(3.0, distance - inward_speed * delta)
		var angular_speed := 0.35 + 1.6 * closeness * closeness if spot["kind"] == "caryptis" else 0.8 + 6.5 * closeness * closeness
		var angle := offset.angle() + angular_speed * delta
		return spot["position"] + Vector2.from_angle(angle) * orbit_radius
	return world_position

func highlight_at(world_position: Vector2) -> void:
	for spot in _active:
		var radius := CARYPTIS_RADIUS if spot["kind"] == "caryptis" else SMALL_RADIUS
		if world_position.distance_to(spot["position"]) <= radius:
			spot["flash"] = 0.65
			return

func get_active_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for spot in _active:
		positions.append(spot["position"])
	return positions

func place_hotspot_at(world_position: Vector2, kind: String = "small") -> bool:
	if not _is_any_water_at(world_position) or (kind != "small" and kind != "caryptis"):
		return false
	for index in range(_active.size() - 1, -1, -1):
		if world_position.distance_to(_active[index]["position"]) < (LARGE_SPACING if kind == "caryptis" else SMALL_SPACING):
			_remove_at(index)
	_add_spot(world_position, kind)
	return true
