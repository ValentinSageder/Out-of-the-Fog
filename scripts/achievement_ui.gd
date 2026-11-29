extends CanvasLayer

const CATALOG := preload("res://scripts/achievement_catalog.gd")
const MUSHROOM_CATALOG := preload("res://scripts/mushroom_catalog.gd")

var _backdrop: ColorRect
var _list: VBoxContainer
var _count_label: Label
var _toast: PanelContainer
var _toast_icon: TextureRect
var _toast_label: Label
var _toast_timer: Timer
var _game: Node

func _ready() -> void:
	layer = 160
	_game = get_node_or_null("/root/global")
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(root)

	_backdrop = ColorRect.new()
	_backdrop.name = "AchievementsBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.005, 0.012, 0.019, 0.87)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.visible = false
	root.add_child(_backdrop)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.16
	panel.anchor_right = 0.84
	panel.anchor_top = 0.10
	panel.anchor_bottom = 0.90
	panel.add_theme_stylebox_override("panel", _style(Color(0.035, 0.058, 0.066, 0.98), Color(0.46, 0.72, 0.36)))
	_backdrop.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	var heading := HBoxContainer.new()
	content.add_child(heading)
	var title := Label.new()
	title.text = "ACHIEVEMENTS"
	title.add_theme_font_size_override("font_size", 25)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var close_button := Button.new()
	close_button.text = "✕"
	close_button.custom_minimum_size = Vector2(42, 36)
	close_button.pressed.connect(hide_panel)
	heading.add_child(close_button)

	_count_label = Label.new()
	content.add_child(_count_label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	_toast = PanelContainer.new()
	_toast.anchor_left = 0.33
	_toast.anchor_right = 0.67
	_toast.offset_top = 24.0
	_toast.offset_bottom = 96.0
	_toast.add_theme_stylebox_override("panel", _style(Color(0.04, 0.10, 0.08, 0.98), Color(0.77, 0.93, 0.42)))
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	root.add_child(_toast)
	var toast_row := HBoxContainer.new()
	toast_row.add_theme_constant_override("separation", 10)
	_toast.add_child(toast_row)
	_toast_icon = TextureRect.new()
	_toast_icon.custom_minimum_size = Vector2(48, 48)
	_toast_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_toast_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	toast_row.add_child(_toast_icon)
	_toast_label = Label.new()
	_toast_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toast_label.add_theme_font_size_override("font_size", 18)
	toast_row.add_child(_toast_label)
	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.wait_time = 3.5
	_toast_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_toast_timer.timeout.connect(func() -> void: _toast.visible = false)
	add_child(_toast_timer)
	if _game != null:
		_game.connect("achievement_progress_changed", Callable(self, "_refresh"))
		_game.connect("achievement_unlocked", Callable(self, "_on_achievement_unlocked"))
	_refresh()

func show_panel() -> void:
	_refresh()
	_backdrop.visible = true

func hide_panel() -> void:
	_backdrop.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if _backdrop != null and _backdrop.visible and event.is_action_pressed("ui_cancel"):
		hide_panel()
		get_viewport().set_input_as_handled()

func _refresh() -> void:
	if _list == null or _game == null:
		return
	var unlocked_count := 0
	for entry in CATALOG.ENTRIES:
		if bool(_game.call("is_achievement_unlocked", String(entry.get("id", "")))):
			unlocked_count += 1
	_count_label.text = "%d / %d unlocked" % [unlocked_count, CATALOG.ENTRIES.size()]
	for child in _list.get_children():
		child.queue_free()
	for entry in CATALOG.ENTRIES:
		_list.add_child(_make_row(entry))

func _make_row(entry: Dictionary) -> Control:
	var achievement_id := String(entry.get("id", ""))
	var unlocked := bool(_game.call("is_achievement_unlocked", achievement_id))
	var row := PanelContainer.new()
	row.custom_minimum_size = Vector2(0, 78)
	row.add_theme_stylebox_override("panel", _style(Color(0.08, 0.14, 0.11, 0.95) if unlocked else Color(0.07, 0.08, 0.09, 0.92), Color(0.53, 0.78, 0.37) if unlocked else Color(0.24, 0.29, 0.29)))
	var horizontal := HBoxContainer.new()
	horizontal.add_theme_constant_override("separation", 12)
	row.add_child(horizontal)
	var icon := TextureRect.new()
	icon.texture = CATALOG.get_icon(achievement_id)
	icon.custom_minimum_size = Vector2(52, 52)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.modulate = Color.WHITE if unlocked else Color(0.42, 0.46, 0.46)
	horizontal.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	horizontal.add_child(texts)
	var title := Label.new()
	title.text = String(entry.get("title", achievement_id))
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.88, 0.96, 0.75) if unlocked else Color(0.72, 0.76, 0.75))
	texts.add_child(title)
	var description := Label.new()
	description.text = String(entry.get("description_de" if TranslationServer.get_locale().to_lower().begins_with("de") else "description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(description)
	var status := Label.new()
	status.text = "✓" if unlocked else "%d/%d" % [int(_game.call("get_mushroom_achievement_progress")), MUSHROOM_CATALOG.SPECIES.size() * 2] if achievement_id == "surgical_precision" else "—"
	status.add_theme_font_size_override("font_size", 18)
	status.add_theme_color_override("font_color", Color(0.72, 0.95, 0.42) if unlocked else Color(0.68, 0.72, 0.70))
	horizontal.add_child(status)
	return row

func _on_achievement_unlocked(achievement_id: String) -> void:
	var entry := CATALOG.get_entry(achievement_id)
	if entry.is_empty():
		return
	_toast_icon.texture = CATALOG.get_icon(achievement_id)
	_toast_label.text = "Achievement unlocked!\n%s" % String(entry.get("title", achievement_id))
	_toast.visible = true
	_toast_timer.start()

func _style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(12)
	return style
