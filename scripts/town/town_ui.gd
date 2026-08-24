extends CanvasLayer

## Shared town UI (CONTRACTS section 6) — one pooled CanvasLayer that renders
## the dialogue / trade / town-board / quest-offer panels for every town actor,
## plus the small Velmare popularity widget. Visual language mirrors
## scripts/lore_npc.gd: bottom-sheet PanelContainer on a dark shade, warm
## off-white text on a dark green-brown panel, gold accents, "[E] ..." primary
## button + "[F] Leave" secondary, tree paused while any panel is open.
##
## Usage from any actor (duck-typed, never via class_name):
##   const TownUi := preload("res://scripts/town/town_ui.gd")
##   var ui := TownUi.get_singleton(get_tree())
##   ui.open_dialogue(self, {"speaker": "Hannes", "body": "...", "options": [
##       {"label": "Trade", "action": _open_my_shop},
##   ]})
##
## Every towns / TownRegistry / TownBuilder reference is resolved at runtime
## (get_node_or_null / ResourceLoader.exists) so this file parses and works in
## isolation even before the autoload or the other town scripts exist.

const SINGLETON_NAME := "TownUI"
const TOWN_UI_SCRIPT_PATH := "res://scripts/town/town_ui.gd"
const TOWN_REGISTRY_PATH := "res://scripts/town/town_registry.gd"
const TOWN_BUILDER_PATH := "res://scripts/town/town_builder.gd"

const TEXT_COLOR := Color(0.93, 0.95, 0.89, 1.0)
const MUTED_COLOR := Color(0.70, 0.74, 0.64, 1.0)
const GOLD_COLOR := Color(1.0, 0.90, 0.62, 1.0)
const GOOD_COLOR := Color(0.55, 0.85, 0.55, 1.0)
const DANGER_COLOR := Color(0.93, 0.47, 0.34, 1.0)
const PANEL_BG_COLOR := Color(0.032, 0.060, 0.038, 0.94)
const PANEL_BORDER_COLOR := Color(0.24, 0.18, 0.075, 0.96)
const SHADE_COLOR := Color(0.01, 0.015, 0.025, 0.78)
const BUTTON_BG_COLOR := Color(0.055, 0.105, 0.062, 0.96)
const BUTTON_BG_HOVER_COLOR := Color(0.085, 0.155, 0.092, 0.98)
const BUTTON_BG_PRESSED_COLOR := Color(0.030, 0.062, 0.038, 0.98)
const BUTTON_BG_DISABLED_COLOR := Color(0.045, 0.070, 0.050, 0.72)
const BAR_BG_COLOR := Color(0.02, 0.045, 0.03, 1.0)

# Used only when the towns autoload does not expose purchase_edict/EDICT_COSTS.
const FALLBACK_EDICT_COSTS := {"festival": 100, "militia": 150, "watchtower": 200}
const FALLBACK_FESTIVAL_REP := 8
const FALLBACK_WALL_STEP := 32.0
const POPULARITY_BAR_WIDTH := 150.0

static var _singleton_instance: CanvasLayer = null

var _shade: ColorRect
var _panel: PanelContainer
var _title_label: Label
var _subtitle_label: Label
var _coins_label: Label
var _scroll: ScrollContainer
var _content: VBoxContainer
var _option_buttons: Array[Button] = []
var _secondary_button: Button

var _popularity_panel: PanelContainer
var _popularity_value_label: Label
var _popularity_fill: ColorRect

var _mode := ""
var _panel_open := false
var _render_serial := 0
var _active_npc: Node = null
var _paused_player: Node = null
var _player_physics_was_processing := true

var _dialogue_config: Dictionary = {}
var _dialogue_page_index := 0

var _trade_config: Dictionary = {}
var _trade_tab := "buy"

var _board_town_id := ""

var _quest_data: Dictionary = {}
var _quest_on_accept := Callable()
var _quest_on_complete := Callable()

var _registry_script: Variant = null
var _registry_checked := false
var _builder_script: Variant = null
var _builder_checked := false


static func get_singleton(tree: SceneTree) -> CanvasLayer:
	if _singleton_instance != null and is_instance_valid(_singleton_instance):
		return _singleton_instance
	if tree == null or tree.root == null:
		return null
	var existing := tree.root.get_node_or_null(NodePath(SINGLETON_NAME))
	if existing != null and existing is CanvasLayer:
		_singleton_instance = existing as CanvasLayer
		return _singleton_instance
	var ui_script := load(TOWN_UI_SCRIPT_PATH) as GDScript
	if ui_script == null:
		return null
	var instance := ui_script.new() as CanvasLayer
	instance.name = SINGLETON_NAME
	_singleton_instance = instance
	# Deferred so grabbing the singleton inside another node's _ready never
	# trips "parent busy setting up children". The instance is fully built in
	# _init, so open_* calls made before it enters the tree still work.
	tree.root.add_child.call_deferred(instance)
	return instance


func _init() -> void:
	layer = 380
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _ready() -> void:
	var viewport := get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_layout_panel):
		viewport.size_changed.connect(_layout_panel)
	_layout_panel()


func _exit_tree() -> void:
	if _panel_open:
		close_active_panel()
	if _singleton_instance == self:
		_singleton_instance = null


func _input(event: InputEvent) -> void:
	if not _panel_open or event == null:
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_E:
		_activate_primary()
		_consume_input()
	elif key.keycode == KEY_F:
		if _secondary_button != null and not _secondary_button.disabled:
			_secondary_button.pressed.emit()
		_consume_input()


# ---------------------------------------------------------------------------
# Public API — panels
# ---------------------------------------------------------------------------

func open_dialogue(npc: Node, config: Dictionary) -> void:
	_active_npc = npc
	_dialogue_config = config
	_dialogue_page_index = 0
	_open_panel()
	_render_dialogue()


func open_trade(npc: Node, config: Dictionary) -> void:
	_active_npc = npc
	_trade_config = config
	_trade_tab = "buy"
	_open_panel()
	_render_trade()


func open_town_board(town_id: String) -> void:
	_board_town_id = town_id
	_open_panel()
	_render_board()


func open_quest_offer(npc: Node, quest: Dictionary, on_accept: Callable, on_complete: Callable) -> void:
	_active_npc = npc
	_quest_data = quest
	_quest_on_accept = on_accept
	_quest_on_complete = on_complete
	_open_panel()
	_render_quest_offer()


func close_active_panel() -> void:
	_render_serial += 1
	if not _panel_open:
		return
	_panel_open = false
	_mode = ""
	if _shade != null:
		_shade.visible = false
	if _panel != null:
		_panel.visible = false
	if _paused_player != null and is_instance_valid(_paused_player):
		_paused_player.set_physics_process(_player_physics_was_processing)
	var tree := _scene_tree()
	if tree != null:
		tree.paused = false
	var player := _find_player()
	if player != null and player.has_method("_refresh_mouse_mode"):
		player.call("_refresh_mouse_mode")
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_paused_player = null
	_active_npc = null


func is_panel_open() -> bool:
	return _panel_open


## Re-render whatever panel is currently open (after external state changes).
func refresh() -> void:
	if not _panel_open:
		return
	match _mode:
		"dialogue":
			_render_dialogue()
		"trade":
			_render_trade()
		"board":
			_render_board()
		"quest":
			_render_quest_offer()


# ---------------------------------------------------------------------------
# Public API — popularity widget
# ---------------------------------------------------------------------------

func show_popularity(value: float) -> void:
	if _popularity_panel == null:
		return
	var amount := clampi(int(round(value)), 0, 100)
	_popularity_value_label.text = "%d / 100" % amount
	_popularity_fill.size = Vector2(maxf(0.0, (POPULARITY_BAR_WIDTH - 2.0) * float(amount) / 100.0), 6.0)
	_popularity_panel.visible = true


func hide_popularity() -> void:
	if _popularity_panel != null:
		_popularity_panel.visible = false


# ---------------------------------------------------------------------------
# Panel open/close plumbing
# ---------------------------------------------------------------------------

func _open_panel() -> void:
	_render_serial += 1
	_layout_panel()
	_shade.visible = true
	_panel.visible = true
	if _panel_open:
		return
	_panel_open = true
	var player := _find_player()
	if player != null:
		_paused_player = player
		_player_physics_was_processing = player.is_physics_processing()
		player.set_physics_process(false)
	var tree := _scene_tree()
	if tree != null:
		tree.paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _activate_primary() -> void:
	for button in _option_buttons:
		if button.visible and not button.disabled:
			button.pressed.emit()
			return


## Runs an option action; if the action neither re-rendered a panel nor closed
## the UI itself, the panel closes afterwards (forgiving default for callers).
func _invoke_option(action: Callable, keep_open: bool = false) -> void:
	var serial := _render_serial
	if not action.is_null() and action.is_valid():
		action.call()
	if not keep_open and serial == _render_serial and _panel_open:
		close_active_panel()


# ---------------------------------------------------------------------------
# Dialogue panel
# ---------------------------------------------------------------------------

func _render_dialogue() -> void:
	_render_serial += 1
	_mode = "dialogue"
	_clear_content()
	_coins_label.visible = false
	_title_label.text = String(_dialogue_config.get("speaker", "???"))
	var pages := _dialogue_pages()
	var subtitle := String(_dialogue_config.get("subtitle", ""))
	if pages.size() > 1:
		var page_note := "Page %d / %d" % [_dialogue_page_index + 1, pages.size()]
		subtitle = page_note if subtitle.is_empty() else "%s  —  %s" % [subtitle, page_note]
	_subtitle_label.text = subtitle
	_subtitle_label.visible = not subtitle.is_empty()
	var body_text := ""
	if _dialogue_page_index >= 0 and _dialogue_page_index < pages.size():
		body_text = String(pages[_dialogue_page_index])
	_content.add_child(_make_label(body_text, 12, TEXT_COLOR, true))
	_reset_option_buttons()
	_set_secondary_label(String(_dialogue_config.get("leave_label", "Leave")))
	if _dialogue_page_index < pages.size() - 1:
		_set_option(0, "Continue", _advance_dialogue_page)
		return
	var options_variant: Variant = _dialogue_config.get("options", [])
	var options: Array = options_variant if options_variant is Array else []
	if options.is_empty():
		_set_option(0, "Farewell", close_active_panel)
		return
	for index in range(mini(3, options.size())):
		var option_variant: Variant = options[index]
		if not (option_variant is Dictionary):
			continue
		var option: Dictionary = option_variant
		var action_variant: Variant = option.get("action", Callable())
		var action: Callable = action_variant if action_variant is Callable else Callable()
		var keep_open := bool(option.get("keep_open", false))
		_set_option(index, String(option.get("label", "...")), func() -> void: _invoke_option(action, keep_open))


func _dialogue_pages() -> Array:
	var pages_variant: Variant = _dialogue_config.get("pages")
	if pages_variant is Array and not (pages_variant as Array).is_empty():
		return pages_variant
	return [String(_dialogue_config.get("body", ""))]


func _advance_dialogue_page() -> void:
	_dialogue_page_index += 1
	_render_dialogue()


# ---------------------------------------------------------------------------
# Trade panel
# ---------------------------------------------------------------------------

func _render_trade() -> void:
	_render_serial += 1
	_mode = "trade"
	_clear_content()
	_title_label.text = String(_trade_config.get("title", "Trade"))
	var stock := _trade_stock()
	var has_buy := false
	var has_sell := false
	for row_variant in stock:
		if not (row_variant is Dictionary):
			continue
		var row: Dictionary = row_variant
		if row.get("buy") != null:
			has_buy = true
		if row.get("sell") != null:
			has_sell = true
	if _trade_tab == "buy" and not has_buy and has_sell:
		_trade_tab = "sell"
	elif _trade_tab == "sell" and not has_sell and has_buy:
		_trade_tab = "buy"
	_subtitle_label.text = "Buying goods" if _trade_tab == "buy" else "Selling goods"
	_subtitle_label.visible = true
	_coins_label.visible = true
	_coins_label.text = "Coins: %d" % _player_coins()

	if has_buy and has_sell:
		var tabs := HBoxContainer.new()
		tabs.add_theme_constant_override("separation", 8)
		_content.add_child(tabs)
		var buy_tab := _make_row_button("Buy goods", func() -> void: _select_trade_tab("buy"))
		buy_tab.disabled = _trade_tab == "buy"
		tabs.add_child(buy_tab)
		var sell_tab := _make_row_button("Sell goods", func() -> void: _select_trade_tab("sell"))
		sell_tab.disabled = _trade_tab == "sell"
		tabs.add_child(sell_tab)

	var player := _find_player()
	var coins := _player_coins()
	var row_count := 0
	for row_variant in stock:
		if not (row_variant is Dictionary):
			continue
		var row: Dictionary = row_variant
		if _trade_tab == "buy":
			if row.get("buy") == null:
				continue
			_add_buy_row(row, coins)
			row_count += 1
		else:
			if row.get("sell") == null:
				continue
			_add_sell_row(row, player)
			row_count += 1
	if row_count == 0:
		_content.add_child(_make_label("Nothing to trade today.", 11, MUTED_COLOR))

	_reset_option_buttons()
	_set_secondary_label("Leave")
	if has_buy and has_sell:
		_set_option(0, "View Sell" if _trade_tab == "buy" else "View Buy", _toggle_trade_tab)
	else:
		_set_option(0, "Done", close_active_panel)


func _trade_stock() -> Array:
	var stock_variant: Variant = _trade_config.get("stock", [])
	return stock_variant if stock_variant is Array else []


func _select_trade_tab(tab: String) -> void:
	_trade_tab = tab
	_render_trade()


func _toggle_trade_tab() -> void:
	_select_trade_tab("sell" if _trade_tab == "buy" else "buy")


func _add_buy_row(row: Dictionary, coins: int) -> void:
	var item_name := _trade_row_name(row)
	var price := _trade_price(row.get("buy", 0), true)
	var row_box := HBoxContainer.new()
	row_box.add_theme_constant_override("separation", 10)
	var name_label := _make_label(item_name, 11, TEXT_COLOR)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_box.add_child(name_label)
	row_box.add_child(_make_label("%d c" % price, 11, GOLD_COLOR))
	var buy_button := _make_row_button("Buy", func() -> void: _perform_buy(row))
	buy_button.disabled = coins < price
	row_box.add_child(buy_button)
	_content.add_child(row_box)


func _add_sell_row(row: Dictionary, player: Node) -> void:
	var item_name := _trade_row_name(row)
	var price := _trade_price(row.get("sell", 0), false)
	var owned := _owned_count(player, String(row.get("id", "")))
	var row_box := HBoxContainer.new()
	row_box.add_theme_constant_override("separation", 10)
	var name_label := _make_label(item_name, 11, TEXT_COLOR)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_box.add_child(name_label)
	row_box.add_child(_make_label("x%d" % owned, 10, MUTED_COLOR))
	row_box.add_child(_make_label("%d c" % price, 11, GOLD_COLOR))
	var sell_button := _make_row_button("Sell", func() -> void: _perform_sell(row))
	sell_button.disabled = owned <= 0
	row_box.add_child(sell_button)
	_content.add_child(row_box)


func _trade_row_name(row: Dictionary) -> String:
	var fallback := String(row.get("id", "goods")).capitalize()
	return String(row.get("name", fallback))


## Social multipliers (and the merchant's own markup) are applied HERE — callers
## pass base prices only (CONTRACTS section 6).
func _trade_price(base_variant: Variant, buying: bool) -> int:
	var base := 0.0
	if base_variant != null:
		base = float(base_variant)
	var mult := float(_trade_config.get("price_multiplier", 1.0))
	var social := global.get_social_trade_discount_multiplier() if buying else global.get_social_sell_bonus_multiplier()
	return maxi(1, int(round(base * mult * social)))


func _perform_buy(row: Dictionary) -> void:
	var player := _find_player()
	var item_name := _trade_row_name(row)
	if player == null or not player.has_method("spend_coins") or not player.has_method("add_inventory_loot"):
		_toast("You cannot carry goods right now.")
		return
	var price := _trade_price(row.get("buy", 0), true)
	if not bool(player.call("spend_coins", price)):
		_toast("Not enough coins — %s costs %d." % [item_name, price])
		_render_trade()
		return
	player.call("add_inventory_loot", String(row.get("id", "")), 1)
	_toast("Bought %s for %d coins." % [item_name, price])
	_notify_trade(price)
	_render_trade()


func _perform_sell(row: Dictionary) -> void:
	var player := _find_player()
	var item_name := _trade_row_name(row)
	if player == null or not player.has_method("add_coins") or not player.has_method("_remove_inventory_loot"):
		_toast("You cannot trade right now.")
		return
	var item_id := String(row.get("id", ""))
	if _owned_count(player, item_id) <= 0:
		_toast("You have no %s to sell." % item_name)
		_render_trade()
		return
	var removed := int(player.call("_remove_inventory_loot", item_id, 1))
	if removed < 1:
		_toast("You have no %s to sell." % item_name)
		_render_trade()
		return
	var price := _trade_price(row.get("sell", 0), false)
	player.call("add_coins", price)
	_toast("Sold %s for %d coins." % [item_name, price])
	_notify_trade(price)
	_render_trade()


func _notify_trade(value: int) -> void:
	var callback_variant: Variant = _trade_config.get("on_trade")
	if callback_variant is Callable:
		var callback: Callable = callback_variant
		if callback.is_valid():
			callback.call(value)


func _owned_count(player: Node, item_id: String) -> int:
	if player == null or item_id.is_empty() or not player.has_method("_get_inventory_item_count"):
		return 0
	return int(player.call("_get_inventory_item_count", item_id))


# ---------------------------------------------------------------------------
# Town board panel
# ---------------------------------------------------------------------------

func _render_board() -> void:
	_render_serial += 1
	_mode = "board"
	_clear_content()
	var towns_node := _towns()
	var def := _town_def(_board_town_id)
	var town_name := String(def.get("name", _board_town_id.capitalize()))
	var town_type := String(def.get("type", "town"))
	var town_size := String(def.get("size", "village"))
	var stance := _board_stance(towns_node)
	var stance_text := _board_stance_text(towns_node, stance)
	_title_label.text = "%s — Town Board" % town_name
	_subtitle_label.text = "%s %s  •  %s" % [town_type.capitalize(), town_size, stance_text]
	_subtitle_label.visible = true
	_coins_label.visible = true
	_coins_label.text = "Coins: %d" % _player_coins()

	var rep := _board_reputation(towns_node)
	var rep_row := HBoxContainer.new()
	rep_row.add_theme_constant_override("separation", 10)
	rep_row.add_child(_make_label("Reputation %d / 100" % rep, 11, TEXT_COLOR))
	rep_row.add_child(_make_progress_bar(float(rep), 100.0, 240.0, 10.0, GOLD_COLOR))
	_content.add_child(rep_row)

	if towns_node == null:
		_content.add_child(_make_label("The town ledger is blank for now — return later.", 11, MUTED_COLOR, true))
	elif stance == "ruled":
		_render_board_ruled(towns_node)
	else:
		_render_board_progress(stance, rep)
		# Rebuilding is also offered when the town is damaged but not ruled
		# (DESIGN section 4: anyone may pay to rebuild ruins at the board).
		_add_rebuild_section(towns_node)

	_reset_option_buttons()
	_set_secondary_label("Leave")
	var treasury := int(_board_state().get("treasury", 0))
	if stance == "ruled" and treasury > 0 and towns_node != null and towns_node.has_method("collect_taxes"):
		_set_option(0, "Collect Taxes (%d)" % treasury, _collect_board_taxes)
	else:
		_set_option(0, "Close", close_active_panel)


func _render_board_ruled(towns_node: Node) -> void:
	var state := _board_state()
	_add_section_header("TAXES")
	var current_rate := String(state.get("tax_rate", "normal"))
	var rate_row := HBoxContainer.new()
	rate_row.add_theme_constant_override("separation", 8)
	rate_row.add_child(_make_label("Tax rate:", 11, TEXT_COLOR))
	for rate_option in ["low", "normal", "high"]:
		var rate_name := String(rate_option)
		var rate_button := _make_row_button(rate_name.capitalize(), func() -> void: _select_tax_rate(rate_name))
		rate_button.disabled = rate_name == current_rate
		rate_row.add_child(rate_button)
	_content.add_child(rate_row)
	if towns_node.has_method("get_tax_per_day"):
		var per_day := int(towns_node.call("get_tax_per_day", _board_town_id))
		_content.add_child(_make_label("Income: about %d coins per day. High taxes drain reputation; low taxes build it." % per_day, 10, MUTED_COLOR, true))
	var treasury := int(state.get("treasury", 0))
	var treasury_row := HBoxContainer.new()
	treasury_row.add_theme_constant_override("separation", 10)
	var treasury_label := _make_label("Treasury: %d coins" % treasury, 11, GOLD_COLOR)
	treasury_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	treasury_row.add_child(treasury_label)
	if treasury > 0 and towns_node.has_method("collect_taxes"):
		treasury_row.add_child(_make_row_button("Collect", _collect_board_taxes))
	_content.add_child(treasury_row)

	_add_rebuild_section(towns_node)

	_add_section_header("EDICTS")
	_add_edict_row(towns_node, "festival", "Hold a Festival", "The town celebrates in your honor (+reputation). Repeatable.")
	_add_edict_row(towns_node, "militia", "Hire Militia", "Stronger defenders stand against raids.")
	_add_edict_row(towns_node, "watchtower", "Build a Watchtower", "Raiding warbands are spotted early.")


func _render_board_progress(stance: String, rep: int) -> void:
	match stance:
		"occupied":
			_content.add_child(_make_label("Barbarians occupy this town! Drive the warband out to liberate it.", 11, DANGER_COLOR, true))
		"razed":
			_content.add_child(_make_label("The town lies in ashes. Rebuilding its homes will bring the people back.", 11, DANGER_COLOR, true))
		"hostile":
			_content.add_child(_make_label("The townsfolk turn their backs on you. Trade and good deeds may soften them.", 11, DANGER_COLOR, true))
	_add_section_header("STANDING")
	_content.add_child(_make_label("Reputation grows through trade, quests and defending the town.", 10, MUTED_COLOR, true))
	_add_progress_hint(rep, 30, "The town tolerates you (hostility ends)")
	_add_progress_hint(rep, 60, "Friendship — better prices and militia aid")
	if _town_has_knight(_board_town_id):
		_add_progress_hint(rep, 75, "The knight will hear an oath challenge")
	else:
		_add_progress_hint(rep, 90, "The elders may offer you rulership")


func _add_progress_hint(rep: int, threshold: int, text: String) -> void:
	var reached := rep >= threshold
	var prefix := "+" if reached else "-"
	var color := GOOD_COLOR if reached else MUTED_COLOR
	_content.add_child(_make_label("%s  %d rep — %s" % [prefix, threshold, text], 11, color, true))


func _add_rebuild_section(towns_node: Node) -> void:
	var damaged := _collect_damaged_buildings(towns_node)
	if damaged.is_empty():
		return
	_add_section_header("REBUILD")
	var cost := _rebuild_cost(towns_node)
	var can_rebuild := towns_node != null and towns_node.has_method("rebuild_building")
	for entry_variant in damaged:
		var entry: Dictionary = entry_variant
		var damage := float(entry.get("damage", 0.0))
		var index := int(entry.get("index", 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var name_color := DANGER_COLOR if damage >= 0.99 else TEXT_COLOR
		var name_label := _make_label("%s — %d%% damaged" % [String(entry.get("name", "Structure")), int(round(damage * 100.0))], 11, name_color)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		row.add_child(_make_label("%d c" % cost, 11, GOLD_COLOR))
		if can_rebuild:
			row.add_child(_make_row_button("Rebuild", func() -> void: _rebuild_board_building(index, cost)))
		_content.add_child(row)


func _add_edict_row(towns_node: Node, edict: String, title: String, description: String) -> void:
	var active := edict != "festival" and _edict_active(towns_node, edict)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_child(_make_label(title, 11, TEXT_COLOR))
	copy.add_child(_make_label(description, 10, MUTED_COLOR, true))
	row.add_child(copy)
	if active:
		row.add_child(_make_label("Active", 11, GOOD_COLOR))
	else:
		var cost := _edict_cost(towns_node, edict)
		row.add_child(_make_row_button("%d c" % cost, func() -> void: _purchase_edict(edict)))
	_content.add_child(row)


func _select_tax_rate(rate: String) -> void:
	var towns_node := _towns()
	if towns_node != null and towns_node.has_method("set_tax_rate"):
		towns_node.call("set_tax_rate", _board_town_id, rate)
	else:
		var state := _board_state()
		if not state.is_empty():
			state["tax_rate"] = rate
	_toast("%s: tax rate set to %s." % [_board_display_name(), rate])
	_render_board()


func _collect_board_taxes() -> void:
	var towns_node := _towns()
	if towns_node == null or not towns_node.has_method("collect_taxes"):
		return
	var amount := int(towns_node.call("collect_taxes", _board_town_id))
	if amount > 0:
		_toast("Collected %d coins in taxes from %s." % [amount, _board_display_name()])
	else:
		_toast("The treasury of %s is empty." % _board_display_name())
	_render_board()


func _rebuild_board_building(index: int, cost: int) -> void:
	var towns_node := _towns()
	if towns_node == null or not towns_node.has_method("rebuild_building"):
		return
	if bool(towns_node.call("rebuild_building", _board_town_id, index)):
		_toast("Rebuilt for %d coins." % cost)
	else:
		_toast("You need %d coins to rebuild that." % cost)
	_render_board()


func _purchase_edict(edict: String) -> void:
	var towns_node := _towns()
	var cost := _edict_cost(towns_node, edict)
	if towns_node != null and towns_node.has_method("purchase_edict"):
		if bool(towns_node.call("purchase_edict", _board_town_id, edict)):
			_toast(_edict_success_text(edict))
		else:
			_toast("Not enough coins (%d needed)." % cost)
		_render_board()
		return
	# Fallback path when the towns autoload lacks purchase_edict.
	var player := _find_player()
	if player == null or not player.has_method("spend_coins") or not bool(player.call("spend_coins", cost)):
		_toast("Not enough coins (%d needed)." % cost)
		_render_board()
		return
	if edict == "festival":
		if towns_node != null and towns_node.has_method("add_reputation"):
			towns_node.call("add_reputation", _board_town_id, FALLBACK_FESTIVAL_REP)
	else:
		_set_town_flag(towns_node, edict)
	_toast(_edict_success_text(edict))
	_render_board()


func _set_town_flag(towns_node: Node, flag: String) -> void:
	if towns_node != null and towns_node.has_method("set_town_flag"):
		towns_node.call("set_town_flag", _board_town_id, flag)
		return
	var state := _board_state()
	if state.is_empty():
		return
	var edicts_variant: Variant = state.get("edicts", {})
	var edicts: Dictionary = edicts_variant if edicts_variant is Dictionary else {}
	edicts[flag] = true
	state["edicts"] = edicts


func _edict_success_text(edict: String) -> String:
	match edict:
		"festival":
			return "%s holds a festival in your honor! (+reputation)" % _board_display_name()
		"militia":
			return "Militia hired — %s now fields stronger defenders." % _board_display_name()
		"watchtower":
			return "Watchtower built — %s will spot raids early." % _board_display_name()
	return "Edict enacted."


func _edict_active(towns_node: Node, edict: String) -> bool:
	if towns_node != null and towns_node.has_method("has_edict"):
		return bool(towns_node.call("has_edict", _board_town_id, edict))
	var state := _board_state()
	var edicts_variant: Variant = state.get("edicts", {})
	if edicts_variant is Dictionary:
		return bool((edicts_variant as Dictionary).get(edict, false))
	return false


func _edict_cost(towns_node: Node, edict: String) -> int:
	if towns_node != null:
		var towns_script := towns_node.get_script() as Script
		if towns_script != null:
			var consts := towns_script.get_script_constant_map()
			var costs_variant: Variant = consts.get("EDICT_COSTS")
			if costs_variant is Dictionary and (costs_variant as Dictionary).has(edict):
				return int((costs_variant as Dictionary)[edict])
	return int(FALLBACK_EDICT_COSTS.get(edict, 100))


func _rebuild_cost(towns_node: Node) -> int:
	if towns_node != null and towns_node.has_method("get_rebuild_cost"):
		return int(towns_node.call("get_rebuild_cost", _board_town_id))
	return 150 if _town_is_city(_board_town_id) else 80


func _collect_damaged_buildings(towns_node: Node) -> Array:
	var out: Array = []
	var state := _board_state()
	var damage_variant: Variant = state.get("building_damage", {})
	var damage: Dictionary = damage_variant if damage_variant is Dictionary else {}
	if damage.is_empty():
		return out
	var name_map := _building_index_map(_board_town_id)
	for key in damage.keys():
		var index := int(String(key))
		var value := 0.0
		if towns_node != null and towns_node.has_method("get_building_damage"):
			value = float(towns_node.call("get_building_damage", _board_town_id, index))
		else:
			value = clampf(float(damage[key]), 0.0, 1.0)
		if value <= 0.004:
			continue
		var building_id := String(name_map.get(index, "structure"))
		var display_name := "Wall section" if building_id.begins_with("fort_wall") else building_id.capitalize()
		out.append({"index": index, "damage": value, "name": display_name})
	out.sort_custom(func(a, b) -> bool: return int(a["index"]) < int(b["index"]))
	return out


## Rebuilds the TownBuilder index -> building id mapping (layout order, wall
## runs expanded segment by segment) so rebuild rows can show real names.
func _building_index_map(town_id: String) -> Dictionary:
	var map := {}
	var def := _town_def(town_id)
	var layout_variant: Variant = def.get("layout", [])
	if not (layout_variant is Array):
		return map
	var wall_step := _wall_step()
	var index := 0
	for entry_variant in (layout_variant as Array):
		if not (entry_variant is Dictionary):
			continue
		var entry: Dictionary = entry_variant
		if entry.has("building"):
			map[index] = String(entry["building"])
			index += 1
		elif entry.has("wall_run"):
			var from: Vector2 = entry.get("from", Vector2.ZERO)
			var to: Vector2 = entry.get("to", Vector2.ZERO)
			var horizontal := absf(to.x - from.x) >= absf(to.y - from.y)
			var segment_id := "fort_wall_h" if horizontal else "fort_wall_v"
			var steps := maxi(1, int(round((to - from).length() / wall_step)))
			for _step in range(steps + 1):
				map[index] = segment_id
				index += 1
	return map


func _board_display_name() -> String:
	return String(_town_def(_board_town_id).get("name", _board_town_id.capitalize()))


func _board_state() -> Dictionary:
	var towns_node := _towns()
	if towns_node != null and towns_node.has_method("get_state"):
		var state_variant: Variant = towns_node.call("get_state", _board_town_id)
		if state_variant is Dictionary:
			return state_variant
	var raw: Variant = global.town_states.get(_board_town_id, {})
	if raw is Dictionary:
		return raw
	return {}


func _board_stance(towns_node: Node) -> String:
	if towns_node != null and towns_node.has_method("get_stance"):
		return String(towns_node.call("get_stance", _board_town_id))
	return String(_board_state().get("stance", "neutral"))


func _board_stance_text(towns_node: Node, stance: String) -> String:
	if towns_node != null and towns_node.has_method("get_display_stance_text"):
		return String(towns_node.call("get_display_stance_text", _board_town_id))
	return stance.capitalize()


func _board_reputation(towns_node: Node) -> int:
	if towns_node != null and towns_node.has_method("get_reputation"):
		return clampi(int(towns_node.call("get_reputation", _board_town_id)), 0, 100)
	return clampi(int(_board_state().get("reputation", 0)), 0, 100)


# ---------------------------------------------------------------------------
# Quest offer panel
# ---------------------------------------------------------------------------

func _render_quest_offer() -> void:
	_render_serial += 1
	_mode = "quest"
	_clear_content()
	_coins_label.visible = false
	var quest_state := String(_quest_data.get("state", "offer"))
	_title_label.text = String(_quest_data.get("title", "A Task"))
	match quest_state:
		"offer":
			_subtitle_label.text = "Quest offer"
		"active_complete":
			_subtitle_label.text = "Quest complete — ready to turn in"
		_:
			_subtitle_label.text = "Quest in progress"
	_subtitle_label.visible = true
	var desc := String(_quest_data.get("desc", _quest_data.get("text", "")))
	if not desc.is_empty():
		_content.add_child(_make_label(desc, 12, TEXT_COLOR, true))
	if _quest_data.has("target"):
		var target := maxi(1, int(_quest_data.get("target", 1)))
		var progress := clampi(int(_quest_data.get("progress", 0)), 0, target)
		var progress_color := GOLD_COLOR if progress >= target else MUTED_COLOR
		_content.add_child(_make_label("Progress: %d / %d" % [progress, target], 11, progress_color))
	var reward_text := _quest_reward_text(_quest_data)
	if not reward_text.is_empty():
		_content.add_child(_make_label(reward_text, 11, GOLD_COLOR, true))
	_reset_option_buttons()
	match quest_state:
		"offer":
			_set_secondary_label("Not now")
			_set_option(0, "Accept", func() -> void: _invoke_option(_quest_on_accept))
		"active_complete":
			_set_secondary_label("Leave")
			_set_option(0, "Turn In", func() -> void: _invoke_option(_quest_on_complete))
		_:
			_set_secondary_label("Leave")
			_set_option(0, "I'll see it done", close_active_panel)


func _quest_reward_text(quest: Dictionary) -> String:
	if quest.has("reward_text"):
		return String(quest["reward_text"])
	var parts: Array[String] = []
	var xp := int(quest.get("reward_xp", quest.get("xp", 0)))
	var coins := int(quest.get("reward_coins", quest.get("coins", 0)))
	var rep := int(quest.get("reward_rep", quest.get("rep", 0)))
	if xp > 0:
		parts.append("%d XP" % xp)
	if coins > 0:
		parts.append("%d coins" % coins)
	if rep > 0:
		parts.append("+%d reputation" % rep)
	if parts.is_empty():
		return ""
	return "Reward: %s" % "  •  ".join(parts)


# ---------------------------------------------------------------------------
# UI construction
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = SHADE_COLOR
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.visible = false
	add_child(_shade)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.visible = false
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = PANEL_BG_COLOR
	panel_style.border_color = PANEL_BORDER_COLOR
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(8)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	panel_style.shadow_size = 10
	_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_panel.add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root.add_child(header)
	var header_copy := VBoxContainer.new()
	header_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_copy)
	_title_label = _make_label("", 14, GOLD_COLOR)
	header_copy.add_child(_title_label)
	_subtitle_label = _make_label("", 10, MUTED_COLOR)
	_subtitle_label.visible = false
	header_copy.add_child(_subtitle_label)
	_coins_label = _make_label("", 12, GOLD_COLOR)
	_coins_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_coins_label.visible = false
	header.add_child(_coins_label)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 2)
	divider.color = PANEL_BORDER_COLOR
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(divider)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.custom_minimum_size = Vector2(0, 170)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.custom_minimum_size = Vector2(560, 0)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 8)
	_scroll.add_child(_content)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	root.add_child(buttons)
	_secondary_button = Button.new()
	_secondary_button.custom_minimum_size = Vector2(120, 34)
	_secondary_button.text = "[F] Leave"
	_apply_button_style(_secondary_button, false)
	_secondary_button.pressed.connect(close_active_panel)
	buttons.add_child(_secondary_button)
	_option_buttons.clear()
	for index in range(3):
		var option := Button.new()
		option.visible = false
		option.custom_minimum_size = Vector2(150, 34)
		_apply_button_style(option, index == 0)
		buttons.add_child(option)
		_option_buttons.append(option)

	_build_popularity_widget()


func _build_popularity_widget() -> void:
	# Added last so it draws above the shade while a panel is open.
	_popularity_panel = PanelContainer.new()
	_popularity_panel.anchor_left = 1.0
	_popularity_panel.anchor_right = 1.0
	_popularity_panel.anchor_top = 0.0
	_popularity_panel.anchor_bottom = 0.0
	_popularity_panel.offset_left = -206.0
	_popularity_panel.offset_right = -10.0
	_popularity_panel.offset_top = 10.0
	_popularity_panel.offset_bottom = 66.0
	_popularity_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popularity_panel.visible = false
	var pop_style := StyleBoxFlat.new()
	pop_style.bg_color = Color(PANEL_BG_COLOR.r, PANEL_BG_COLOR.g, PANEL_BG_COLOR.b, 0.90)
	pop_style.border_color = GOLD_COLOR.darkened(0.45)
	pop_style.set_border_width_all(2)
	pop_style.set_corner_radius_all(6)
	_popularity_panel.add_theme_stylebox_override("panel", pop_style)
	add_child(_popularity_panel)
	var pop_margin := MarginContainer.new()
	pop_margin.add_theme_constant_override("margin_left", 10)
	pop_margin.add_theme_constant_override("margin_right", 10)
	pop_margin.add_theme_constant_override("margin_top", 6)
	pop_margin.add_theme_constant_override("margin_bottom", 6)
	_popularity_panel.add_child(pop_margin)
	var pop_box := VBoxContainer.new()
	pop_box.add_theme_constant_override("separation", 3)
	pop_margin.add_child(pop_box)
	pop_box.add_child(_make_label("VELMARE STANDING", 9, GOLD_COLOR.darkened(0.15)))
	var pop_row := HBoxContainer.new()
	pop_row.add_theme_constant_override("separation", 8)
	pop_box.add_child(pop_row)
	_popularity_value_label = _make_label("0 / 100", 13, GOLD_COLOR)
	pop_row.add_child(_popularity_value_label)
	var bar_holder := Control.new()
	bar_holder.custom_minimum_size = Vector2(POPULARITY_BAR_WIDTH, 8)
	bar_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pop_row.add_child(bar_holder)
	var bar_bg := ColorRect.new()
	bar_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_bg.color = BAR_BG_COLOR
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_holder.add_child(bar_bg)
	_popularity_fill = ColorRect.new()
	_popularity_fill.position = Vector2(1.0, 1.0)
	_popularity_fill.size = Vector2(0.0, 6.0)
	_popularity_fill.color = GOLD_COLOR
	_popularity_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_holder.add_child(_popularity_fill)


func _layout_panel() -> void:
	if _panel == null:
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	var viewport_size := viewport.get_visible_rect().size
	var panel_width := clampf(viewport_size.x * 0.60, 600.0, 820.0)
	var panel_height := clampf(viewport_size.y * 0.58, 360.0, 520.0)
	var bottom_margin := clampf(viewport_size.y * 0.028, 18.0, 34.0)
	_panel.offset_left = -panel_width * 0.5
	_panel.offset_right = panel_width * 0.5
	_panel.offset_top = -panel_height - bottom_margin
	_panel.offset_bottom = -bottom_margin


func _clear_content() -> void:
	if _content == null:
		return
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	if _scroll != null:
		_scroll.scroll_vertical = 0


func _reset_option_buttons() -> void:
	for button in _option_buttons:
		_clear_button_connections(button)
		button.visible = false
		button.disabled = false


func _set_option(index: int, label_text: String, callback: Callable) -> void:
	if index < 0 or index >= _option_buttons.size():
		return
	var button := _option_buttons[index]
	button.text = ("[E] %s" % label_text) if index == 0 else label_text
	button.visible = true
	button.disabled = false
	button.pressed.connect(callback)


func _set_secondary_label(label_text: String) -> void:
	if _secondary_button != null:
		_secondary_button.text = "[F] %s" % label_text


func _clear_button_connections(button: Button) -> void:
	for connection in button.pressed.get_connections():
		button.pressed.disconnect(connection.callable)


func _make_label(text: String, font_size: int, color: Color, autowrap: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if autowrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _make_row_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(86, 26)
	button.add_theme_font_size_override("font_size", 10)
	_apply_button_style(button, false)
	button.pressed.connect(callback)
	return button


func _apply_button_style(button: Button, accent: bool) -> void:
	var font_color := GOLD_COLOR if accent else TEXT_COLOR
	if not button.has_theme_font_size_override("font_size"):
		button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_hover_color", font_color.lightened(0.15))
	button.add_theme_color_override("font_pressed_color", font_color.darkened(0.15))
	button.add_theme_color_override("font_disabled_color", MUTED_COLOR)
	var normal := StyleBoxFlat.new()
	normal.bg_color = BUTTON_BG_COLOR
	normal.border_color = GOLD_COLOR.darkened(0.35) if accent else PANEL_BORDER_COLOR
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	normal.set_content_margin_all(6)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = BUTTON_BG_HOVER_COLOR
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = BUTTON_BG_PRESSED_COLOR
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = BUTTON_BG_DISABLED_COLOR
	disabled.border_color = disabled.border_color.darkened(0.3)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _make_progress_bar(value: float, max_value: float, width: float, height: float, fill_color: Color) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(width, height)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_bg := ColorRect.new()
	bar_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_bg.color = BAR_BG_COLOR
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bar_bg)
	var fill := ColorRect.new()
	fill.position = Vector2(1.0, 1.0)
	var ratio := clampf(value / maxf(0.001, max_value), 0.0, 1.0)
	fill.size = Vector2(maxf(0.0, (width - 2.0) * ratio), height - 2.0)
	fill.color = fill_color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fill)
	return holder


func _add_section_header(text: String) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(spacer)
	_content.add_child(_make_label(text, 10, GOLD_COLOR))
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 1)
	line.color = PANEL_BORDER_COLOR
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(line)


# ---------------------------------------------------------------------------
# Guarded service access (must work in isolation)
# ---------------------------------------------------------------------------

func _consume_input() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


func _scene_tree() -> SceneTree:
	if is_inside_tree():
		return get_tree()
	if _active_npc != null and is_instance_valid(_active_npc) and _active_npc.is_inside_tree():
		return _active_npc.get_tree()
	return Engine.get_main_loop() as SceneTree


func _towns() -> Node:
	var tree := _scene_tree()
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(NodePath("towns"))


func _find_player() -> Node:
	var tree := _scene_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("player")


func _player_coins() -> int:
	var player := _find_player()
	if player != null and player.has_method("get_coins"):
		return int(player.call("get_coins"))
	return int(global.coins)


func _toast(text: String) -> void:
	global.queue_tutorial_text(text)


func _registry() -> Variant:
	if not _registry_checked:
		_registry_checked = true
		if ResourceLoader.exists(TOWN_REGISTRY_PATH):
			_registry_script = load(TOWN_REGISTRY_PATH)
	return _registry_script


func _town_def(town_id: String) -> Dictionary:
	var registry: Variant = _registry()
	if registry != null:
		var def_variant: Variant = registry.get_town(town_id)
		if def_variant is Dictionary:
			return def_variant
	return {}


func _town_is_city(town_id: String) -> bool:
	return String(_town_def(town_id).get("size", "village")) == "city"


func _town_has_knight(town_id: String) -> bool:
	var knight_variant: Variant = _town_def(town_id).get("knight", {})
	if knight_variant is Dictionary:
		return not (knight_variant as Dictionary).is_empty()
	return false


func _wall_step() -> float:
	if not _builder_checked:
		_builder_checked = true
		if ResourceLoader.exists(TOWN_BUILDER_PATH):
			_builder_script = load(TOWN_BUILDER_PATH)
	if _builder_script is Script:
		var consts := (_builder_script as Script).get_script_constant_map()
		return float(consts.get("WALL_STEP", FALLBACK_WALL_STEP))
	return FALLBACK_WALL_STEP
