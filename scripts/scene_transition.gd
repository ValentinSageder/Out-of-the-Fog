extends CanvasLayer

@export var fade_duration: float = 0.45
@export var hold_duration: float = 0.08

var _overlay: ColorRect
var _target_scene: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 300
	_overlay = ColorRect.new()
	_overlay.anchor_left = 0.0
	_overlay.anchor_top = 0.0
	_overlay.anchor_right = 1.0
	_overlay.anchor_bottom = 1.0
	_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	add_child(_overlay)

func start(scene_path: String) -> void:
	_target_scene = scene_path
	call_deferred("_run")

func _run() -> void:
	await _fade_to(1.0, fade_duration)
	if hold_duration > 0.0:
		await get_tree().create_timer(hold_duration).timeout
	get_tree().change_scene_to_file(_target_scene)
	await get_tree().process_frame
	await _fade_to(0.0, fade_duration)
	queue_free()

func _fade_to(alpha: float, duration_seconds: float) -> Signal:
	var tween := create_tween()
	tween.tween_property(_overlay, "color", Color(0.0, 0.0, 0.0, alpha), maxf(0.01, duration_seconds))
	return tween.finished
