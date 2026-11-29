extends Control

const ATLAS_COLUMNS := 4
const ATLAS_ROWS := 4
const ATLAS_FRAME_COUNT := ATLAS_COLUMNS * ATLAS_ROWS
const ATLAS_FRAME_SIZE := Vector2(256.0, 256.0)
const LIGHTNING_ANIMATION_SECONDS := 0.92
const MAX_INDIVIDUAL_RAIN_DROPS := 3520
const MAX_RAIN_SPLASHES := 1000
const RAIN_SPLASH_DURATION := 0.56

const RAIN_INDIVIDUAL_TILESET := preload("res://art/weather/generated/rain_individual_tileset.png")
const BIG_LIGHTNING_SHEET := preload("res://art/weather/imported/big_lightning.png")
const FOG_TILESET := preload("res://art/weather/generated/fog_weather_tileset.png")
const BIG_LIGHTNING_FRAME_REGIONS := [
	Rect2(32.0, 0.0, 64.0, 110.0),
	Rect2(150.0, 0.0, 112.0, 128.0),
	Rect2(294.0, 0.0, 92.0, 128.0),
]

var _state: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _time: float = 0.0
var _last_size := Vector2.ZERO
var _lightning_age: float = -1.0
var _lightning_position := Vector2.ZERO
var _lightning_scale: float = 1.0
var _world_strike_flash: float = 0.0
var _rain_drops: Array[Dictionary] = []
var _rain_splashes: Array[Dictionary] = []
var _last_camera_center := Vector2.ZERO
var _last_camera_zoom := Vector2.ONE
var _has_camera_anchor := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.seed = 0x4E4543524F4E
	set_process(true)

func set_weather_state(next_state: Dictionary) -> void:
	_state = next_state.duplicate()

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var viewport_size := size
	if viewport_size.x < 2.0 or viewport_size.y < 2.0:
		viewport_size = get_viewport_rect().size
	if viewport_size != _last_size or _rain_drops.is_empty():
		_last_size = viewport_size
		_rebuild_individual_rain(viewport_size)
	_anchor_rain_to_world(viewport_size)
	_update_individual_rain(delta, viewport_size)
	_update_lightning(delta)
	_world_strike_flash = move_toward(_world_strike_flash, 0.0, delta * 5.8)
	queue_redraw()

func trigger_world_lightning_flash() -> void:
	_world_strike_flash = 1.0
	if _lightning_age < 0.0:
		_lightning_position = Vector2(
			_rng.randf_range(size.x * 0.18, size.x * 0.82),
			_rng.randf_range(size.y * 0.38, size.y * 0.76)
		)
		_lightning_scale = _rng.randf_range(0.62, 0.86)
		_lightning_age = 0.0

func trigger_major_lightning_visual(screen_position: Vector2) -> void:
	_lightning_position = screen_position
	_lightning_scale = _rng.randf_range(1.18, 1.42)
	_lightning_age = 0.0

func _rebuild_individual_rain(viewport_size: Vector2) -> void:
	_rain_drops.clear()
	_rain_splashes.clear()
	_has_camera_anchor = false
	var simulation_rect := _get_rain_simulation_rect(viewport_size)
	for drop_index in range(MAX_INDIVIDUAL_RAIN_DROPS):
		_rain_drops.append(_new_individual_raindrop(viewport_size, _rng.randf_range(simulation_rect.position.y, simulation_rect.end.y)))

func _get_rain_simulation_rect(viewport_size: Vector2) -> Rect2:
	# Rain persists four view-distances above and below the player-facing view.
	return Rect2(-viewport_size * 1.5, viewport_size * 4.0)

func _anchor_rain_to_world(viewport_size: Vector2) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		_has_camera_anchor = false
		return
	var center := camera.get_screen_center_position()
	var zoom := camera.zoom
	if not _has_camera_anchor:
		_last_camera_center = center
		_last_camera_zoom = zoom
		_has_camera_anchor = true
		return
	# Screen-space rain must travel opposite the camera to stay fixed in the world.
	var screen_shift := -(center - _last_camera_center) * zoom
	_last_camera_center = center
	_last_camera_zoom = zoom
	if screen_shift.length_squared() <= 0.0001:
		return
	if screen_shift.length() > viewport_size.length() * 0.75:
		# A warp or scene transition: repopulate instead of dragging old rain across the view.
		_rebuild_individual_rain(viewport_size)
		return
	for drop_index in range(_rain_drops.size()):
		var drop: Dictionary = _rain_drops[drop_index]
		drop["position"] = (drop["position"] as Vector2) + screen_shift
		drop["ground_y"] = float(drop["ground_y"]) + screen_shift.y
		_rain_drops[drop_index] = drop
	for splash_index in range(_rain_splashes.size()):
		var splash: Dictionary = _rain_splashes[splash_index]
		splash["position"] = (splash["position"] as Vector2) + screen_shift
		_rain_splashes[splash_index] = splash

func _new_individual_raindrop(viewport_size: Vector2, start_y: float = -18.0) -> Dictionary:
	var simulation_rect := _get_rain_simulation_rect(viewport_size)
	var ground_y := _rng.randf_range(simulation_rect.position.y + simulation_rect.size.y * 0.38, simulation_rect.end.y)
	if start_y >= ground_y:
		start_y = _rng.randf_range(simulation_rect.position.y - 42.0, ground_y - 8.0)
	return {
		"position": Vector2(_rng.randf_range(simulation_rect.position.x, simulation_rect.end.x), start_y),
		"ground_y": ground_y,
		"speed": _rng.randf_range(50.0, 112.0),
		"alpha": _rng.randf_range(0.42, 0.72),
		"sway": _rng.randf_range(0.8, 2.3),
		"phase": _rng.randf_range(0.0, TAU),
		"frame": _rng.randi_range(0, 7),
		"scale": _rng.randf_range(0.72, 1.14),
	}

func _update_individual_rain(delta: float, viewport_size: Vector2) -> void:
	var rain_intensity := float(_state.get("rain", 0.0))
	if rain_intensity <= 0.01:
		return
	var wind := float(_state.get("wind", 0.0))
	var simulation_rect := _get_rain_simulation_rect(viewport_size)
	var active_drops := clampi(roundi(lerpf(40.0, float(MAX_INDIVIDUAL_RAIN_DROPS), rain_intensity)), 0, MAX_INDIVIDUAL_RAIN_DROPS)
	for drop_index in range(active_drops):
		var drop: Dictionary = _rain_drops[drop_index]
		var position: Vector2 = drop["position"]
		position.y += float(drop["speed"]) * delta
		position.x += (wind * 26.0 + sin(_time * float(drop["sway"]) + float(drop["phase"])) * 1.4) * delta
		if position.y >= float(drop["ground_y"]) or position.x < simulation_rect.position.x - 24.0 or position.x > simulation_rect.end.x + 24.0:
			if position.y >= float(drop["ground_y"]) and _rain_splashes.size() < MAX_RAIN_SPLASHES:
				_rain_splashes.append({
					"position": Vector2(position.x, float(drop["ground_y"])),
					"age": 0.0,
					"scale": _rng.randf_range(0.72, 1.18),
				})
			drop = _new_individual_raindrop(viewport_size, _rng.randf_range(simulation_rect.position.y - 36.0, simulation_rect.position.y - 4.0))
		else:
			drop["position"] = position
		_rain_drops[drop_index] = drop
	for splash_index in range(_rain_splashes.size() - 1, -1, -1):
		var splash: Dictionary = _rain_splashes[splash_index]
		splash["age"] = float(splash["age"]) + delta
		if float(splash["age"]) >= RAIN_SPLASH_DURATION:
			_rain_splashes.remove_at(splash_index)
		else:
			_rain_splashes[splash_index] = splash

func _update_lightning(delta: float) -> void:
	if _lightning_age >= 0.0:
		_lightning_age += delta
		if _lightning_age >= LIGHTNING_ANIMATION_SECONDS:
			_lightning_age = -1.0

func _draw() -> void:
	var viewport_size := _last_size
	if viewport_size.x < 2.0:
		return
	var rain := float(_state.get("rain", 0.0))
	var storm := float(_state.get("storm", 0.0))
	if storm > 0.02:
		draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.055, 0.105, 0.22, storm * 0.20))
	if rain > 0.015:
		_draw_individual_rain(viewport_size, rain, float(_state.get("wind", 0.0)))
	if _lightning_age >= 0.0:
		_draw_lightning_tile(viewport_size)
	if _world_strike_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.60, 0.84, 1.0, _world_strike_flash * 0.40))

func _draw_individual_rain(viewport_size: Vector2, intensity: float, wind: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.16, 0.29, 0.38, intensity * 0.030))
	var visible_rect := Rect2(Vector2(-48.0, -48.0), viewport_size + Vector2(96.0, 96.0))
	var active_drops := clampi(roundi(lerpf(40.0, float(MAX_INDIVIDUAL_RAIN_DROPS), intensity)), 0, MAX_INDIVIDUAL_RAIN_DROPS)
	for drop_index in range(active_drops):
		var drop: Dictionary = _rain_drops[drop_index]
		var position: Vector2 = drop["position"]
		var scale := float(drop["scale"])
		var alpha := float(drop["alpha"]) * clampf(intensity * 1.18, 0.0, 1.0)
		var sprite_size := Vector2(48.0, 48.0) * scale
		var destination := Rect2(position - sprite_size * 0.5 + Vector2(wind * 2.0, 0.0), sprite_size)
		if not visible_rect.intersects(destination):
			continue
		_draw_tileset_frame(RAIN_INDIVIDUAL_TILESET, int(drop["frame"]), destination, Color(0.88, 0.94, 0.96, alpha))
	for splash in _rain_splashes:
		var age := float(splash["age"])
		var splash_frame := 8 + clampi(floori(age / RAIN_SPLASH_DURATION * 8.0), 0, 7)
		var splash_scale := float(splash["scale"])
		var splash_size := Vector2(64.0, 64.0) * splash_scale
		var splash_alpha := clampf((1.0 - age / RAIN_SPLASH_DURATION) * intensity * 0.74, 0.0, 1.0)
		var splash_position: Vector2 = splash["position"]
		var splash_destination := Rect2(splash_position - splash_size * 0.5, splash_size)
		if not visible_rect.intersects(splash_destination):
			continue
		_draw_tileset_frame(
			RAIN_INDIVIDUAL_TILESET,
			splash_frame,
			splash_destination,
			Color(0.86, 0.94, 0.96, splash_alpha)
		)

func _draw_lightning_tile(viewport_size: Vector2) -> void:
	var progress := clampf(_lightning_age / LIGHTNING_ANIMATION_SECONDS, 0.0, 0.999)
	var sequence := [0, 1, 2, 1, 0]
	var sequence_index := clampi(floori(progress * float(sequence.size())), 0, sequence.size() - 1)
	var source: Rect2 = BIG_LIGHTNING_FRAME_REGIONS[int(sequence[sequence_index])]
	var peak := sin(progress * PI)
	if peak > 0.0:
		draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.55, 0.80, 1.0, peak * 0.38))
	var bolt_height := 300.0 * _lightning_scale
	var bolt_size := Vector2(bolt_height * source.size.x / source.size.y, bolt_height)
	# The bottom of the supplied bolt lands at the weather impact point.
	var destination := Rect2(_lightning_position - Vector2(bolt_size.x * 0.5, bolt_size.y), bolt_size)
	draw_texture_rect_region(BIG_LIGHTNING_SHEET, destination, source, Color(1.0, 1.0, 1.0, 0.70 + peak * 0.30), false, true)

func _looping_frame(frames_per_second: float) -> int:
	return floori(_time * frames_per_second) % ATLAS_FRAME_COUNT

func _draw_tileset_frame(texture: Texture2D, frame: int, destination: Rect2, modulate: Color) -> void:
	var safe_frame := posmod(frame, ATLAS_FRAME_COUNT)
	var column := safe_frame % ATLAS_COLUMNS
	var row := floori(float(safe_frame) / float(ATLAS_COLUMNS))
	var source := Rect2(Vector2(float(column), float(row)) * ATLAS_FRAME_SIZE, ATLAS_FRAME_SIZE)
	draw_texture_rect_region(texture, destination, source, modulate, false, true)
