extends Node2D

var _hint_label: Label

func _ready() -> void:
	global.in_rimuru_trial = true
	if not global.tutorial_rimuru_shown:
		global.tutorial_rimuru_shown = true
		global.queue_tutorial_text("Watch the minimap to read incoming attacks.")
	_setup_hint()

func _setup_hint() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 34
	add_child(layer)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -230
	panel.offset_right = 230
	panel.offset_top = 12
	panel.offset_bottom = 46
	layer.add_child(panel)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.02, 0.05, 0.12, 0.62)
	panel_style.border_color = Color(0.64, 0.70, 0.86, 0.58)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", panel_style)

	_hint_label = Label.new()
	_hint_label.anchor_left = 0.0
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_top = 0.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_left = 8
	_hint_label.offset_right = -8
	_hint_label.offset_top = 2
	_hint_label.offset_bottom = -2
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 15)
	_hint_label.text = "RIMURU TRIAL  |  Defeat 3 phases to unlock FOGGY VALLEY"
	_hint_label.modulate = Color(0.92, 0.95, 1.0, 0.96)
	panel.add_child(_hint_label)
