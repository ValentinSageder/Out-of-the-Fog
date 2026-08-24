extends Node2D

signal finished

const DEPARTURE_DURATION := 0.46
const ARRIVAL_DURATION := 0.84

var _arrival := false
var _elapsed := 0.0
var _rng := RandomNumberGenerator.new()
var _streaks: Array[Dictionary] = []

func begin_departure(anchor: Vector2) -> void:
	_arrival = false
	global_position = anchor
	_build_streaks()
	queue_redraw()

func begin_arrival(anchor: Vector2) -> void:
	_arrival = true
	global_position = anchor
	queue_redraw()

func _ready() -> void:
	z_index = 1000
	_rng.seed = 0x5741544552
	set_process(true)

func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	var duration := ARRIVAL_DURATION if _arrival else DEPARTURE_DURATION
	if _elapsed >= duration:
		finished.emit()
		queue_free()

func _build_streaks() -> void:
	_streaks.clear()
	for index in range(22):
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(4.0, 31.0)
		_streaks.append({
			"start": Vector2(cos(angle) * radius, sin(angle) * radius * 0.45),
			"length": _rng.randf_range(54.0, 138.0),
			"width": _rng.randi_range(2, 4),
			"delay": _rng.randf_range(0.0, 0.13),
		})

func _draw() -> void:
	if _arrival:
		_draw_arrival()
	else:
		_draw_departure()

func _draw_departure() -> void:
	var progress := clampf(_elapsed / DEPARTURE_DURATION, 0.0, 1.0)
	var fade := 1.0 - smoothstep(0.68, 1.0, progress)
	for streak in _streaks:
		var delay := float(streak["delay"])
		var local_progress := clampf((progress - delay) / maxf(0.01, 0.62 - delay), 0.0, 1.0)
		if local_progress <= 0.0:
			continue
		var start := streak["start"] as Vector2
		var length := float(streak["length"])
		var travel := local_progress * 98.0
		var from := start + Vector2(0.0, -travel)
		var to := from + Vector2(0.0, -length * (0.32 + local_progress * 0.68))
		var width := float(streak["width"])
		draw_line(from, to, Color(0.24, 0.78, 1.0, fade * 0.38), width + 3.0, false)
		draw_line(from, to, Color(0.64, 0.94, 1.0, fade), width, false)
	var ring_radius := lerpf(11.0, 48.0, progress)
	draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 18, Color(0.28, 0.82, 1.0, fade * 0.66), 2.0, false)

func _draw_arrival() -> void:
	var progress := clampf(_elapsed / ARRIVAL_DURATION, 0.0, 1.0)
	var impact_at := 0.68
	var drop_progress := clampf(progress / impact_at, 0.0, 1.0)
	if progress < impact_at:
		var y := lerpf(-176.0, 0.0, drop_progress * drop_progress)
		var trail_length := lerpf(10.0, 30.0, drop_progress)
		draw_rect(Rect2(-2.0, y - trail_length, 4.0, trail_length), Color(0.22, 0.68, 1.0, 0.46))
		draw_rect(Rect2(-3.0, y - 5.0, 6.0, 9.0), Color(0.54, 0.90, 1.0, 1.0))
		draw_rect(Rect2(-1.0, y - 7.0, 2.0, 2.0), Color(0.92, 0.99, 1.0, 1.0))
		return
	var splash_progress := clampf((progress - impact_at) / (1.0 - impact_at), 0.0, 1.0)
	var splash_alpha := 1.0 - splash_progress
	var radius := lerpf(8.0, 43.0, splash_progress)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 16, Color(0.52, 0.91, 1.0, splash_alpha), 3.0, false)
	draw_arc(Vector2.ZERO, radius * 0.56, 0.0, TAU, 14, Color(0.22, 0.68, 1.0, splash_alpha * 0.82), 2.0, false)
	for index in range(8):
		var angle := TAU * float(index) / 8.0
		var distance := lerpf(6.0, 34.0, splash_progress)
		var point := Vector2(cos(angle) * distance, sin(angle) * distance * 0.48 - 8.0 * (1.0 - splash_progress))
		draw_rect(Rect2(point - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.68, 0.95, 1.0, splash_alpha))
