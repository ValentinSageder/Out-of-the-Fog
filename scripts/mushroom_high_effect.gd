extends CanvasLayer

const HIGH_SHADER := preload("res://shaders/mushroom_high.gdshader")
const EFFECT_SECONDS := 4.0

var _remaining := 0.0
var _material: ShaderMaterial

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 2
	_material = ShaderMaterial.new()
	_material.shader = HIGH_SHADER
	var overlay := ColorRect.new()
	overlay.name = "MushroomHighOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.material = _material
	add_child(overlay)
	set_process(false)

func trigger() -> void:
	_remaining = EFFECT_SECONDS
	_material.set_shader_parameter("intensity", 1.0)
	set_process(true)

func _process(delta: float) -> void:
	_remaining = maxf(0.0, _remaining - delta)
	_material.set_shader_parameter("intensity", pow(_remaining / EFFECT_SECONDS, 1.4))
	if _remaining <= 0.0:
		queue_free()
