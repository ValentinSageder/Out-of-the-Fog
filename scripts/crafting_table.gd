extends Control

signal close_requested

const RECIPES := preload("res://scripts/crafting_recipes.gd")
const BAIT := preload("res://scripts/fishing_bait.gd")

var _player: Node
var _grid := ["", "", "", "", "", ""]
var _selected_slot := 0
var _selected_ingredient := ""
var _panel: PanelContainer
var _ingredients_list: VBoxContainer
var _recipe_list: VBoxContainer
var _grid_buttons: Array[Button] = []
var _result_button: Button
var _craft_button: Button
var _status: Label
var _selected_label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	get_viewport().size_changed.connect(_resize_panel)
	_resize_panel()
	hide()

func configure(player: Node) -> void:
	_player = player

func open_table(focus_slot: int = 0) -> void:
	_selected_slot = clampi(focus_slot, 0, 5)
	show()
	_refresh()

func get_grid() -> Array:
	return _grid.duplicate()

func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.025, 0.92)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	_panel = PanelContainer.new()
	_panel.name = "CraftingTablePanel"
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_panel.add_theme_stylebox_override("panel", _box(Color(0.17, 0.12, 0.075), Color(0.80, 0.61, 0.31), 4))
	add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 12)
	_panel.add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 9)
	margin.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "CRAFTING TABLE  ·  3 × 2"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.57))
	header.add_child(title)
	var close_button := Button.new()
	close_button.name = "CloseCraftingButton"
	close_button.text = "✕"
	close_button.custom_minimum_size = Vector2(44, 38)
	_style_button(close_button)
	close_button.pressed.connect(func() -> void: close_requested.emit())
	header.add_child(close_button)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)
	var inventory_column := VBoxContainer.new()
	inventory_column.custom_minimum_size = Vector2(210, 0)
	inventory_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(inventory_column)
	inventory_column.add_child(_section_title("ZUTATEN IM INVENTAR"))
	var ingredient_scroll := ScrollContainer.new()
	ingredient_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ingredient_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inventory_column.add_child(ingredient_scroll)
	_ingredients_list = VBoxContainer.new()
	_ingredients_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ingredients_list.add_theme_constant_override("separation", 4)
	ingredient_scroll.add_child(_ingredients_list)
	_selected_label = Label.new()
	_selected_label.text = "Zutat wählen, dann ein Feld antippen"
	_selected_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_selected_label.add_theme_font_size_override("font_size", 11)
	_selected_label.add_theme_color_override("font_color", Color(0.84, 0.78, 0.64))
	inventory_column.add_child(_selected_label)
	var table_column := VBoxContainer.new()
	table_column.custom_minimum_size = Vector2(270, 0)
	table_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_column.add_theme_constant_override("separation", 7)
	body.add_child(table_column)
	table_column.add_child(_section_title("WERKBANK  ·  6 FELDER"))
	var grid := GridContainer.new()
	grid.name = "CraftingGrid3x2"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	table_column.add_child(grid)
	for index in range(6):
		var slot := Button.new()
		slot.name = "CraftSlot%d" % index
		slot.custom_minimum_size = Vector2(76, 68)
		slot.expand_icon = true
		_style_button(slot)
		slot.pressed.connect(_on_slot_pressed.bind(index))
		grid.add_child(slot)
		_grid_buttons.append(slot)
	var output_row := HBoxContainer.new()
	output_row.add_theme_constant_override("separation", 10)
	table_column.add_child(output_row)
	var arrow := Label.new()
	arrow.text = "➜"
	arrow.add_theme_font_size_override("font_size", 23)
	arrow.add_theme_color_override("font_color", Color(1.0, 0.84, 0.47))
	output_row.add_child(arrow)
	_result_button = Button.new()
	_result_button.name = "CraftingResult"
	_result_button.custom_minimum_size = Vector2(210, 54)
	_result_button.disabled = true
	_style_button(_result_button)
	output_row.add_child(_result_button)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", Color(0.94, 0.81, 0.57))
	table_column.add_child(_status)
	_craft_button = Button.new()
	_craft_button.name = "CraftButton"
	_craft_button.text = "HERSTELLEN"
	_craft_button.custom_minimum_size = Vector2(0, 40)
	_style_button(_craft_button)
	_craft_button.pressed.connect(_on_craft_pressed)
	table_column.add_child(_craft_button)
	var recipes_column := VBoxContainer.new()
	recipes_column.custom_minimum_size = Vector2(190, 0)
	recipes_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(recipes_column)
	recipes_column.add_child(_section_title("REZEPTE"))
	var recipe_scroll := ScrollContainer.new()
	recipe_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	recipe_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	recipes_column.add_child(recipe_scroll)
	_recipe_list = VBoxContainer.new()
	_recipe_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recipe_list.add_theme_constant_override("separation", 5)
	recipe_scroll.add_child(_recipe_list)
	var hint := Label.new()
	hint.text = "Tipp: Rezept antippen füllt die sechs Felder. Zutaten werden erst beim Herstellen verbraucht."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(0.77, 0.71, 0.59))
	root.add_child(hint)

func _resize_panel() -> void:
	if _panel == null:
		return
	var viewport_size := get_viewport_rect().size
	var width := minf(840.0, viewport_size.x - 20.0)
	var height := minf(510.0, viewport_size.y - 20.0)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -width * 0.5
	_panel.offset_right = width * 0.5
	_panel.offset_top = -height * 0.5
	_panel.offset_bottom = height * 0.5

func _refresh() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_clear_children(_ingredients_list)
	var available: Array = _player.call("get_crafting_ingredients")
	if available.is_empty():
		var empty := Label.new()
		empty.text = "Fange Fische oder sammle Pilze, um Köder herzustellen."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_ingredients_list.add_child(empty)
	for ingredient in available:
		var entry: Dictionary = ingredient
		var item_id := String(entry["id"])
		var button := Button.new()
		button.text = "%s  ×%d" % [String(entry["name"]), int(entry["count"])]
		button.icon = entry.get("icon") as Texture2D
		button.custom_minimum_size = Vector2(0, 40)
		_style_button(button)
		button.pressed.connect(_select_ingredient.bind(item_id))
		_ingredients_list.add_child(button)
	_clear_children(_recipe_list)
	for recipe in RECIPES.RECIPES:
		var recipe_data: Dictionary = recipe
		var output_id := String(recipe_data["output"])
		var bait := BAIT.get_data(output_id)
		var button := Button.new()
		button.text = "%s  ×%d\n%s" % [String(bait["name"]), int(recipe_data["count"]), _recipe_description(recipe_data)]
		button.icon = BAIT.get_icon(output_id)
		button.tooltip_text = _recipe_description(recipe_data)
		button.custom_minimum_size = Vector2(0, 62)
		_style_button(button)
		button.pressed.connect(_select_recipe.bind(recipe_data))
		_recipe_list.add_child(button)
	for index in range(6):
		var item_id := String(_grid[index])
		var slot := _grid_buttons[index]
		slot.icon = _player.call("_get_custom_inventory_item_icon_texture", item_id) if not item_id.is_empty() else null
		slot.text = "" if not item_id.is_empty() else "+"
		slot.tooltip_text = String(_player.call("_get_inventory_item_template", item_id).get("name", item_id)) if not item_id.is_empty() else "Zutat %d" % (index + 1)
		slot.modulate = Color(1.0, 0.95, 0.70) if index == _selected_slot else Color.WHITE
	_selected_label.text = "Ausgewählt: %s  ·  Feld %d/6" % [String(_player.call("_get_inventory_item_template", _selected_ingredient).get("name", "Zutat wählen")) if not _selected_ingredient.is_empty() else "Zutat wählen", _selected_slot + 1]
	var match_data := RECIPES.find_recipe(_grid)
	if match_data.is_empty():
		_result_button.text = "Kein Rezept"
		_result_button.icon = null
		_status.text = "Platziere Zutaten in den 3 × 2 Feldern oder wähle rechts ein Rezept."
		_craft_button.disabled = true
		return
	var bait := BAIT.get_data(String(match_data["output"]))
	_result_button.text = "%s  ×%d" % [String(bait["name"]), int(match_data["count"])]
	_result_button.icon = BAIT.get_icon(String(match_data["output"]))
	var missing: Array[String] = []
	for ingredient_id in (match_data["ingredients"] as Dictionary).keys():
		var needed := int(match_data["ingredients"][ingredient_id])
		var owned := int(_player.call("_get_inventory_item_count", String(ingredient_id)))
		if owned < needed:
			missing.append("%s %d/%d" % [String(_player.call("_get_inventory_item_template", String(ingredient_id)).get("name", ingredient_id)), owned, needed])
	_craft_button.disabled = not missing.is_empty()
	_status.text = "Bereit: %s" % _recipe_description(match_data) if missing.is_empty() else "Fehlt: %s" % ", ".join(missing)

func _on_slot_pressed(index: int) -> void:
	_selected_slot = index
	if not String(_grid[index]).is_empty():
		_grid[index] = ""
	elif not _selected_ingredient.is_empty():
		var used := 0
		for item_id in _grid:
			if String(item_id) == _selected_ingredient:
				used += 1
		if used < int(_player.call("_get_inventory_item_count", _selected_ingredient)):
			_grid[index] = _selected_ingredient
	_refresh()

func _select_ingredient(item_id: String) -> void:
	_selected_ingredient = item_id
	_refresh()

func _select_recipe(recipe: Dictionary) -> void:
	_grid.fill("")
	var index := 0
	for ingredient_id in (recipe["ingredients"] as Dictionary).keys():
		for _count in range(int(recipe["ingredients"][ingredient_id])):
			if index < 6:
				_grid[index] = String(ingredient_id)
				index += 1
	_selected_slot = mini(index, 5)
	_refresh()

func _on_craft_pressed() -> void:
	if _player != null and bool(_player.call("craft_from_grid", _grid)):
		_grid.fill("")
	_refresh()

func _recipe_description(recipe: Dictionary) -> String:
	var parts: Array[String] = []
	for ingredient_id in (recipe["ingredients"] as Dictionary).keys():
		var template: Dictionary = _player.call("_get_inventory_item_template", String(ingredient_id))
		parts.append("%s ×%d" % [String(template.get("name", ingredient_id)), int(recipe["ingredients"][ingredient_id])])
	return " + ".join(parts)

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _section_title(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.54))
	return label

func _style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _box(Color(0.25, 0.19, 0.12), Color(0.58, 0.43, 0.25), 2))
	button.add_theme_stylebox_override("hover", _box(Color(0.35, 0.27, 0.16), Color(0.93, 0.75, 0.42), 2))
	button.add_theme_stylebox_override("pressed", _box(Color(0.14, 0.12, 0.09), Color(1.0, 0.83, 0.48), 2))
	button.add_theme_stylebox_override("disabled", _box(Color(0.15, 0.14, 0.12), Color(0.37, 0.34, 0.28), 2))
	button.add_theme_color_override("font_color", Color(0.98, 0.92, 0.77))
	button.add_theme_color_override("font_disabled_color", Color(0.61, 0.58, 0.52))
	button.add_theme_font_size_override("font_size", 12)

func _box(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(3)
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style
