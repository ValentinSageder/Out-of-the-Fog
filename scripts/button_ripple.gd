extends Control

const RIPPLE_DURATION := 0.72
const MAX_RADIUS_SCALE := 1.18

var _ripple_origins: Array[Vector2] = []
var _ripple_ages: Array[float] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)

func trigger_ripple(local_pos: Vector2) -> void:
	_ripple_origins.append(local_pos)
	_ripple_ages.append(0.0)
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	for i in range(_ripple_ages.size() - 1, -1, -1):
		_ripple_ages[i] += delta
		if _ripple_ages[i] >= RIPPLE_DURATION:
			_ripple_ages.remove_at(i)
			_ripple_origins.remove_at(i)
	if _ripple_ages.is_empty():
		set_process(false)
	queue_redraw()

func _draw() -> void:
	if _ripple_ages.is_empty():
		return
	var max_radius := maxf(size.x, size.y) * MAX_RADIUS_SCALE
	for i in range(_ripple_ages.size()):
		var age := _ripple_ages[i]
		var origin := _ripple_origins[i]
		var t := clampf(age / RIPPLE_DURATION, 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - t, 2.2)
		var radius := lerpf(8.0, max_radius, eased)
		var alpha := (1.0 - t)
		var core_alpha := 0.16 * alpha
		draw_circle(origin, maxf(4.0, radius * 0.18), Color(0.66, 0.94, 0.52, core_alpha))
		draw_arc(origin, radius * 0.48, 0.0, TAU, 64, Color(0.48, 0.82, 0.35, 0.14 * alpha), maxf(1.0, 3.0 - (t * 1.8)), true)
		draw_arc(origin, radius * 0.74, 0.0, TAU, 72, Color(0.30, 0.68, 0.22, 0.18 * alpha), maxf(1.0, 4.0 - (t * 2.1)), true)
		draw_arc(origin, radius, 0.0, TAU, 80, Color(0.20, 0.54, 0.15, 0.24 * alpha), maxf(1.0, 5.0 - (t * 2.6)), true)
