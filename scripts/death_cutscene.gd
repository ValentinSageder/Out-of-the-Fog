extends CanvasLayer

signal finished

@export var duration: float = 5.0

var _time: float = 0.0
var _backdrop: ColorRect
var _title: Label
var _subtitle: Label
var death_message := "You died, but if your dead, how can you read this!?"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_build_ui()
	_layout_ui()
	var vp := get_viewport()
	if vp != null:
		vp.size_changed.connect(_layout_ui)
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	var t := clampf(_time / maxf(0.01, duration), 0.0, 1.0)
	_animate_ui(t)
	if _time >= duration:
		set_process(false)
		emit_signal("finished")

func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.0, 0.0, 0.0, 1.0)
	add_child(_backdrop)

	_title = Label.new()
	_title.text = "GAME OVER"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 74)
	_title.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(_title)

	_subtitle = Label.new()
	_subtitle.text = death_message
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.add_theme_font_size_override("font_size", 30)
	_subtitle.modulate = Color(0.82, 0.86, 0.95, 0.0)
	add_child(_subtitle)

func _layout_ui() -> void:
	var size := get_viewport().get_visible_rect().size
	_backdrop.position = Vector2.ZERO
	_backdrop.size = size

	_title.anchor_left = 0.0
	_title.anchor_right = 1.0
	_title.anchor_top = 0.0
	_title.anchor_bottom = 0.0
	_title.offset_left = 0
	_title.offset_right = 0
	_title.offset_top = (size.y * 0.5) - 96
	_title.offset_bottom = (size.y * 0.5) - 8

	_subtitle.anchor_left = 0.0
	_subtitle.anchor_right = 1.0
	_subtitle.anchor_top = 0.0
	_subtitle.anchor_bottom = 0.0
	_subtitle.offset_left = 16
	_subtitle.offset_right = -16
	_subtitle.offset_top = (size.y * 0.5) + 12
	_subtitle.offset_bottom = (size.y * 0.5) + 100

func _animate_ui(t: float) -> void:
	# Fast fade-in, slight fade-out at the very end.
	var fade_in := clampf(t / 0.22, 0.0, 1.0)
	var fade_out := 1.0
	if t > 0.88:
		fade_out = clampf((1.0 - t) / 0.12, 0.0, 1.0)
	var a := fade_in * fade_out
	_backdrop.modulate.a = 1.0
	_title.modulate.a = a
	_subtitle.modulate.a = a
