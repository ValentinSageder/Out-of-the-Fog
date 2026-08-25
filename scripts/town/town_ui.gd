extends CanvasLayer

## Shared town UI singleton (CONTRACTS section 6).
##
## One code-built CanvasLayer (layer 380) that renders every town panel in the
## lore_npc.gd visual language: dialogue, trade (buy/sell), town board / rule
## panel, quest offers, plus the small always-on Velmare popularity widget.
##
## Usage from actor scripts (duck-typed, never via class_name):
##   const TownUI := preload("res://scripts/town/town_ui.gd")
##   var ui := TownUI.get_singleton(get_tree())
##   ui.open_dialogue(self, {"speaker": "Hannes", "body": "...", "options": [...]})
##
## Exactly one panel is visible at a time; the tree is paused while any panel
## is open (panel + shade run with PROCESS_MODE_ALWAYS). E activates the
## primary option, F closes — mirroring lore_npc.gd.
##
## Dialogue option dicts: {"label": String, "action": Callable, "close": bool}.
## "close" defaults to true: the panel closes BEFORE the action runs, so an
## action may immediately open another panel (trade, quest offer, ...).
##
## Every towns/TownRegistry reference is guarded (get_node_or_null / runtime
## load) so this file parses and works in isolation.

const SCRIPT_PATH := "res://scripts/town/town_ui.gd"
const SINGLETON_NAME := "TownUI"
const TOWNS_AUTOLOAD_PATH := "/root/towns"
const TOWN_REGISTRY_PATH := "res://scripts/town/town_registry.gd"

# lore-npc visual language (player.gd TIME_UI_PALETTE day key).
const TEXT_COLOR := Color(0.93, 0.95, 0.89)
const MUTED_COLOR := Color(0.74, 0.76, 0.68)
const GOLD_ACCENT := Color(1.0, 0.90, 0.62)
const PANEL_BG_COLOR := Color(0.032, 0.060, 0.038, 0.94)
const PANEL_BORDER_COLOR := Color(0.24, 0.18, 0.075, 0.96)
const SHADE_COLOR := Color(0.01, 0.015, 0.025, 0.78)
const DANGER_COLOR := Color(0.94, 0.52, 0.42)
const OK_COLOR := Color(0.64, 0.88, 0.56)
const BAR_BG_COLOR := Color(0.045, 0.085, 0.055, 1.0)

const REP_BAR_WIDTH := 240.0
const REP_BAR_HEIGHT := 10.0
const POPULARITY_BAR_WIDTH := 150.0
const POPULARITY_BAR_HEIGHT := 8.0

const PANEL_DIALOGUE := "dialogue"
const PANEL_TRADE := "trade"
const PANEL_BOARD := "board"
const PANEL_QUEST := "quest"

const MAX_DIALOGUE_OPTIONS := 3

# Fallbacks when the towns autoload is missing pieces mid-flight.
const FALLBACK_EDICT_COSTS := {"festival": 100, "militia": 150, "watchtower": 200}
const FALLBACK_FESTIVAL_REP := 8
const FALLBACK_REBUILD_COST_VILLAGE := 80
const FALLBACK_REBUILD_COST_CITY := 150
const FALLBACK_PEACE_OFFERING_COST := 25
const FALLBACK_PEACE_OFFERING_REP := 8
const FALLBACK_RAID_SAVED_REP := 15

# DESIGN section 3: "shops give the ruler an extra discount".
const RULER_BUY_DISCOUNT := 0.9

const EDICT_ROWS := [
	{"id": "festival", "label": "Festival", "effect": "lifts spirits (+reputation)", "repeatable": true},
	{"id": "militia", "label": "Hire Militia", "effect": "stronger raid defenders", "repeatable": false},
	{"id": "watchtower", "label": "Build Watchtower", "effect": "early raid warning", "repeatable": false},
]

var _shade: ColorRect
var _panel: PanelContainer
var _margin: MarginContainer
var _content: VBoxContainer
var _primary_button: Button

var _panel_open := false
var _panel_kind := ""
var _active_npc: Node
var _player: Node
var _player_physics_was_processing := true

var _dialogue_config: Dictionary = {}
var _dialogue_pages: Array = []
var _dialogue_page_index := 0

var _trade_config: Dictionary = {}
var _trade_tab := "buy"

var _board_town_id := ""

var _quest_data: Dictionary = {}
var _quest_on_accept: Callable = Callable()
var _quest_on_complete: Callable = Callable()

var _popularity_panel: PanelContainer
var _popularity_fill: ColorRect
var _popularity_value_label: Label

var _registry_script: GDScript
var _registry_load_attempted := false
var _ui_built := false


# ---------------------------------------------------------------------------
# Singleton access
# ---------------------------------------------------------------------------

static func get_singleton(tree: SceneTree) -> CanvasLayer:
	if tree == null:
		return null
	var root := tree.root
	if root == null:
		return null
	var existing := root.get_node_or_null(NodePath(SINGLETON_NAME))
	if existing is CanvasLayer and existing.has_method("open_dialogue"):
		return existing as CanvasLayer
	var script: GDScript = load(SCRIPT_PATH)
	if script == null:
		return null
	var instance := script.new() as CanvasLayer
	instance.name = SINGLETON_NAME
	root.add_child(instance)
	return instance


func _ready() -> void:
	layer = 380
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_built()


## The skeleton is built lazily so open_* calls are safe even when the
## singleton was created moments ago and _ready has not run yet.
func _ensure_built() -> void:
	if _ui_built:
		return
	_ui_built = true
	_build_panel_skeleton()
	_build_popularity_widget()


func _exit_tree() -> void:
	# Safety: never leave the game paused if the UI is torn down mid-panel.
	if _panel_open:
		close_active()


func _input(event: InputEvent) -> void:
	if not _panel_open or event == null:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo:
			if key.keycode == KEY_E:
				_activate_primary()
				get_viewport().set_input_as_handled()
			elif key.keycode == KEY_F:
				close_active()
				get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _panel_open


func get_open_panel_kind() -> String:
	return _panel_kind if _panel_open else ""


# ---------------------------------------------------------------------------
# (a) Dialogue panel
# ---------------------------------------------------------------------------

## config: {"speaker": String, "subtitle": String (optional),
##          "body": String OR "pages": Array[String],
##          "options": Array of {"label", "action": Callable, "close": bool (default true)},
##          "leave_label": String (optional)}
func open_dialogue(npc: Node, config: Dictionary) -> void:
	_dialogue_config = config
	_dialogue_pages = []
	var pages_variant: Variant = config.get("pages")
	if pages_variant is Array:
		for page in (pages_variant as Array):
			_dialogue_pages.append(String(page))
	if _dialogue_pages.is_empty():
		_dialogue_pages.append(String(config.get("body", "")))
	_dialogue_page_index = 0
	_begin_panel(PANEL_DIALOGUE, npc)
	_render_dialogue()


func _render_dialogue() -> void:
	var content := _reset_content()
	_primary_button = null
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	content.add_child(header)
	var name_box := VBoxContainer.new()
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_box)
	_add_label(name_box, String(_dialogue_config.get("speaker", "Villager")), 14, GOLD_ACCENT)
	var subtitle := String(_dialogue_config.get("subtitle", ""))
	if not subtitle.is_empty():
		_add_label(name_box, subtitle, 10, MUTED_COLOR)
	if _dialogue_pages.size() > 1:
		_add_label(header, "%d / %d" % [_dialogue_page_index + 1, _dialogue_pages.size()], 10, MUTED_COLOR)
	_add_divider(content)

	var scroll := _add_scroll(content)
	var body_box := VBoxContainer.new()
	body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body_box)
	var page_text := ""
	if _dialogue_page_index >= 0 and _dialogue_page_index < _dialogue_pages.size():
		page_text = String(_dialogue_pages[_dialogue_page_index])
	_add_label(body_box, page_text, 12, TEXT_COLOR, true)

	var buttons := _add_button_row(content)
	var last_page := _dialogue_page_index >= _dialogue_pages.size() - 1
	if not last_page:
		_primary_button = _add_button(buttons, "[E] Continue", _on_dialogue_continue_pressed)
		_style_primary(_primary_button)
	else:
		var options := _dialogue_options()
		for option_index in range(options.size()):
			var option: Dictionary = options[option_index]
			var label := String(option.get("label", "..."))
			if option_index == 0:
				label = "[E] %s" % label
			var button := _add_button(buttons, label, _on_dialogue_option_pressed.bind(option))
			if option_index == 0:
				_primary_button = button
				_style_primary(button)
	var leave_button := _add_button(buttons, "[F] %s" % String(_dialogue_config.get("leave_label", "Leave")), close_active)
	if _primary_button == null:
		_primary_button = leave_button


func _dialogue_options() -> Array:
	var out: Array = []
	var options_variant: Variant = _dialogue_config.get("options")
	if options_variant is Array:
		for option in (options_variant as Array):
			if option is Dictionary and (option as Dictionary).has("label"):
				out.append(option)
			if out.size() >= MAX_DIALOGUE_OPTIONS:
				break
	return out


func _on_dialogue_continue_pressed() -> void:
	_dialogue_page_index = mini(_dialogue_page_index + 1, _dialogue_pages.size() - 1)
	_render_dialogue()


func _on_dialogue_option_pressed(option: Dictionary) -> void:
	var action: Variant = option.get("action")
	if bool(option.get("close", true)):
		close_active()
	if action is Callable and (action as Callable).is_valid():
		(action as Callable).call()


# ---------------------------------------------------------------------------
# (b) Trade panel
# ---------------------------------------------------------------------------

## config: {"title": String, "stock": Array of {"id", "name", "buy", "sell"}
##          (a null/missing buy or sell hides that side of the row),
##          "price_multiplier": float (optional merchant markup/discount),
##          "on_trade": Callable(value: int) (optional, called after each deal)}
## Social multipliers are applied HERE on top of the passed base prices.
func open_trade(npc: Node, config: Dictionary) -> void:
	_trade_config = config
	_trade_tab = "buy"
	_begin_panel(PANEL_TRADE, npc)
	_render_trade()


func _render_trade() -> void:
	var content := _reset_content()
	_primary_button = null
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	content.add_child(header)
	var title_text := String(_trade_config.get("title", "Trade"))
	if _ruler_discount() < 1.0:
		title_text += "  (lord's price)"
	var title_label := _add_label(header, title_text, 14, GOLD_ACCENT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_label(header, "Coins: %d" % _player_coins(), 12, TEXT_COLOR)
	_add_divider(content)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	content.add_child(tab_row)
	var buy_active := _trade_tab == "buy"
	var buy_button := _add_button(tab_row, "Buy" if buy_active else "[E] Buy", _on_trade_tab_pressed.bind("buy"))
	var sell_button := _add_button(tab_row, "Sell" if not buy_active else "[E] Sell", _on_trade_tab_pressed.bind("sell"))
	if buy_active:
		buy_button.disabled = true
		buy_button.add_theme_color_override("font_disabled_color", GOLD_ACCENT)
		_primary_button = sell_button
	else:
		sell_button.disabled = true
		sell_button.add_theme_color_override("font_disabled_color", GOLD_ACCENT)
		_primary_button = buy_button
	var hint := _add_label(tab_row, "E switches tabs", 10, MUTED_COLOR)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var scroll := _add_scroll(content)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 4)
	scroll.add_child(rows)
	var listed := 0
	for item_variant in _trade_stock():
		if not (item_variant is Dictionary):
			continue
		var item := item_variant as Dictionary
		if _render_trade_row(rows, item):
			listed += 1
	if listed == 0:
		var empty_text := "Nothing for sale right now." if buy_active else "They are not buying anything today."
		_add_label(rows, empty_text, 11, MUTED_COLOR, true)

	var buttons := _add_button_row(content)
	_add_button(buttons, "[F] Leave", close_active)


func _trade_stock() -> Array:
	var stock_variant: Variant = _trade_config.get("stock")
	return stock_variant as Array if stock_variant is Array else []


func _render_trade_row(rows: VBoxContainer, item: Dictionary) -> bool:
	var buying := _trade_tab == "buy"
	var base_variant: Variant = item.get("buy") if buying else item.get("sell")
	if base_variant == null:
		return false
	var item_id := String(item.get("id", ""))
	var price := _effective_buy_price(int(base_variant)) if buying else _effective_sell_price(int(base_variant))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	rows.add_child(row)
	var name_label := _add_label(row, String(item.get("name", item_id.capitalize())), 11, TEXT_COLOR)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var owned := 0
	if not buying:
		owned = _player_item_count(item_id)
		var owned_label := _add_label(row, "x%d" % owned, 11, MUTED_COLOR)
		owned_label.custom_minimum_size = Vector2(40, 0)
		owned_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var price_label := _add_label(row, "%dc" % price, 11, GOLD_ACCENT)
	price_label.custom_minimum_size = Vector2(64, 0)
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if buying:
		var buy_button := _add_button(row, "Buy", _on_buy_pressed.bind(item), Vector2(64, 26))
		buy_button.disabled = _player_coins() < price
	else:
		var sell_button := _add_button(row, "Sell", _on_sell_pressed.bind(item), Vector2(64, 26))
		sell_button.disabled = owned <= 0
	return true


func _price_multiplier() -> float:
	return maxf(0.05, float(_trade_config.get("price_multiplier", 1.0)))


## An extra cut for the town's lord, on top of the social discount. Needs the
## trade config to carry "town_id" (villagers and merchants both pass it).
func _ruler_discount() -> float:
	var town_id := String(_trade_config.get("town_id", ""))
	if town_id.is_empty():
		return 1.0
	var towns := _get_towns()
	if towns == null or not towns.has_method("get_stance"):
		return 1.0
	return RULER_BUY_DISCOUNT if String(towns.get_stance(town_id)) == "ruled" else 1.0


func _effective_buy_price(base: int) -> int:
	var social := 1.0
	if global.has_method("get_social_trade_discount_multiplier"):
		social = float(global.get_social_trade_discount_multiplier())
	return maxi(1, int(round(float(base) * _price_multiplier() * social * _ruler_discount())))


func _effective_sell_price(base: int) -> int:
	var social := 1.0
	if global.has_method("get_social_sell_bonus_multiplier"):
		social = float(global.get_social_sell_bonus_multiplier())
	return maxi(1, int(round(float(base) * _price_multiplier() * social)))


func _on_trade_tab_pressed(tab: String) -> void:
	_trade_tab = tab
	_render_trade()


func _on_buy_pressed(item: Dictionary) -> void:
	var player := _find_player()
	if player == null or not player.has_method("spend_coins"):
		global.queue_tutorial_text("You cannot trade right now.")
		return
	var base_variant: Variant = item.get("buy")
	if base_variant == null:
		return
	var price := _effective_buy_price(int(base_variant))
	if not bool(player.call("spend_coins", price)):
		global.queue_tutorial_text("Not enough coins.")
		_render_trade()
		return
	if player.has_method("add_inventory_loot"):
		player.call("add_inventory_loot", String(item.get("id", "")), 1)
	_invoke_on_trade(price)
	_render_trade()


func _on_sell_pressed(item: Dictionary) -> void:
	var player := _find_player()
	if player == null or not player.has_method("_remove_inventory_loot"):
		global.queue_tutorial_text("You cannot trade right now.")
		return
	var base_variant: Variant = item.get("sell")
	if base_variant == null:
		return
	var item_id := String(item.get("id", ""))
	var removed := int(player.call("_remove_inventory_loot", item_id, 1))
	if removed < 1:
		_render_trade()
		return
	var price := _effective_sell_price(int(base_variant))
	if player.has_method("add_coins"):
		player.call("add_coins", price)
	_invoke_on_trade(price)
	_render_trade()


func _invoke_on_trade(value: int) -> void:
	var callback: Variant = _trade_config.get("on_trade")
	if callback is Callable and (callback as Callable).is_valid():
		(callback as Callable).call(value)


# ---------------------------------------------------------------------------
# (c) Town board / rule panel
# ---------------------------------------------------------------------------

func open_town_board(town_id: String) -> void:
	_board_town_id = town_id
	_begin_panel(PANEL_BOARD, null)
	_render_town_board()


func _render_town_board() -> void:
	var content := _reset_content()
	_primary_button = null
	var towns := _get_towns()
	var town_id := _board_town_id
	var def := _get_town_def(town_id)
	var town_name := String(def.get("name", town_id.capitalize()))
	var stance := "neutral"
	if towns != null and towns.has_method("get_stance"):
		stance = String(towns.get_stance(town_id))
	var reputation := 0
	if towns != null and towns.has_method("get_reputation"):
		reputation = int(towns.get_reputation(town_id))

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	content.add_child(header)
	var name_box := VBoxContainer.new()
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_box)
	_add_label(name_box, town_name, 14, GOLD_ACCENT)
	var kind_text := _town_kind_text(def)
	if not kind_text.is_empty():
		_add_label(name_box, kind_text, 10, MUTED_COLOR)
	var stance_text := stance.capitalize()
	if towns != null and towns.has_method("get_display_stance_text"):
		stance_text = String(towns.get_display_stance_text(town_id))
	_add_label(header, stance_text, 12, _stance_color(stance))

	var rep_row := HBoxContainer.new()
	rep_row.add_theme_constant_override("separation", 8)
	content.add_child(rep_row)
	_add_label(rep_row, "Reputation", 11, TEXT_COLOR)
	_add_progress_bar(rep_row, float(reputation) / 100.0, REP_BAR_WIDTH, REP_BAR_HEIGHT, GOLD_ACCENT)
	_add_label(rep_row, "%d / 100" % reputation, 11, MUTED_COLOR)
	_add_divider(content)

	var scroll := _add_scroll(content)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	scroll.add_child(rows)

	if towns == null:
		_add_label(rows, "The town ledgers are unreadable right now.", 11, MUTED_COLOR, true)
	elif stance == "ruled":
		_render_board_ruled_sections(rows, towns, town_id)
	else:
		_render_board_rule_offer(rows, towns, town_id, town_name)
		_render_board_progress_hints(rows, def, stance, reputation)
	if towns != null:
		_render_board_rebuild_section(rows, towns, town_id, stance)

	var buttons := _add_button_row(content)
	_add_button(buttons, "[F] Leave", close_active)


func _render_board_ruled_sections(rows: VBoxContainer, towns: Node, town_id: String) -> void:
	var state: Dictionary = towns.get_state(town_id) if towns.has_method("get_state") else {}

	_add_label(rows, "Tax rate", 12, GOLD_ACCENT)
	var current_rate := String(state.get("tax_rate", "normal"))
	var tax_row := HBoxContainer.new()
	tax_row.add_theme_constant_override("separation", 6)
	rows.add_child(tax_row)
	for rate in ["low", "normal", "high"]:
		var rate_button := _add_button(tax_row, String(rate).capitalize(), _on_tax_rate_pressed.bind(String(rate)), Vector2(88, 26))
		if String(rate) == current_rate:
			rate_button.disabled = true
			rate_button.add_theme_color_override("font_disabled_color", GOLD_ACCENT)
	_add_label(rows, "Low taxes slowly win hearts; high taxes fill the coffers but sour them.", 10, MUTED_COLOR, true)

	var treasury := int(state.get("treasury", 0))
	var per_day := 0
	if towns.has_method("get_tax_per_day"):
		per_day = int(towns.get_tax_per_day(town_id))
	var treasury_row := HBoxContainer.new()
	treasury_row.add_theme_constant_override("separation", 8)
	rows.add_child(treasury_row)
	var treasury_label := _add_label(treasury_row, "Treasury: %d coins  (+%d/day)" % [treasury, per_day], 11, TEXT_COLOR)
	treasury_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var collect_button := _add_button(treasury_row, "[E] Collect", _on_collect_taxes_pressed, Vector2(110, 26))
	collect_button.disabled = treasury <= 0
	if not collect_button.disabled:
		_style_primary(collect_button)
		_primary_button = collect_button

	_add_label(rows, "Edicts", 12, GOLD_ACCENT)
	for row_def_variant in EDICT_ROWS:
		var row_def := row_def_variant as Dictionary
		var edict := String(row_def.get("id", ""))
		var edict_row := HBoxContainer.new()
		edict_row.add_theme_constant_override("separation", 8)
		rows.add_child(edict_row)
		var effect_label := _add_label(edict_row, "%s — %s" % [String(row_def.get("label", edict)), String(row_def.get("effect", ""))], 11, TEXT_COLOR)
		effect_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var active := towns.has_method("has_edict") and bool(towns.has_edict(town_id, edict))
		if active and not bool(row_def.get("repeatable", false)):
			var active_button := _add_button(edict_row, "Active", Callable(self, "_noop"), Vector2(130, 26))
			active_button.disabled = true
			active_button.add_theme_color_override("font_disabled_color", OK_COLOR)
		else:
			_add_button(edict_row, "%dc" % _edict_cost(edict), _on_edict_pressed.bind(edict), Vector2(130, 26))


## DESIGN section 3.3: a knightless village at reputation 90+ is offered to the
## player by its elders. The standing offer lives here on the board.
func _render_board_rule_offer(rows: VBoxContainer, towns: Node, town_id: String, town_name: String) -> void:
	if towns == null or not towns.has_method("can_offer_village_rule"):
		return
	if not bool(towns.can_offer_village_rule(town_id)):
		return
	_add_label(rows, "The elders offer you rulership", 12, GOLD_ACCENT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	rows.add_child(row)
	var text := _add_label(row, "%s has no knight to bow to. Say the word and the town is yours to govern." % town_name, 11, TEXT_COLOR, true)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var accept_button := _add_button(row, "[E] Accept", _on_accept_rulership_pressed, Vector2(120, 26))
	_style_primary(accept_button)
	_primary_button = accept_button


func _on_accept_rulership_pressed() -> void:
	var towns := _get_towns()
	if towns == null or not towns.has_method("can_offer_village_rule"):
		return
	if not bool(towns.can_offer_village_rule(_board_town_id)):
		_render_town_board()
		return
	if towns.has_method("set_ruler_player"):
		towns.set_ruler_player(_board_town_id, false)
	_render_town_board()


func _render_board_progress_hints(rows: VBoxContainer, def: Dictionary, stance: String, reputation: int) -> void:
	if stance == "occupied":
		_add_label(rows, "Barbarians hold this town. Drive them out to liberate it!", 11, DANGER_COLOR, true)
	elif stance == "razed":
		_add_label(rows, "Only ash and rubble remain. Pay to rebuild and the town may rise again.", 11, DANGER_COLOR, true)
	elif stance == "hostile":
		_add_label(rows, "They will not trade with you, and they will not talk.", 11, DANGER_COLOR, true)
	_add_label(rows, "Path to renown", 12, GOLD_ACCENT)
	var has_knight := not (def.get("knight", {}) as Dictionary).is_empty()
	var registry_known := not def.is_empty()
	_add_hint_row(rows, reputation, 30, "The town stops treating you as an enemy")
	_add_hint_row(rows, reputation, 60, "Friendship — warmer welcomes and aid in battle")
	if not registry_known or has_knight:
		_add_hint_row(rows, reputation, 75, "The ruling knight may be challenged for an oath of fealty")
	if not registry_known or not has_knight:
		_add_hint_row(rows, reputation, 90, "The elders may offer you rulership of the town")
	if stance == "hostile":
		# Trade and quests are both closed while hostile — only name what
		# actually works from here.
		_add_label(rows, "Two things still reach them: press [E] on a villager to leave a peace offering (%d coins, +%d reputation, repeatable), or drive off a barbarian raid on the town (+%d)." % [
			_towns_constant("PEACE_OFFERING_COST", FALLBACK_PEACE_OFFERING_COST),
			_towns_constant("PEACE_OFFERING_REP", FALLBACK_PEACE_OFFERING_REP),
			_towns_constant("RAID_SAVED_REP_BONUS", FALLBACK_RAID_SAVED_REP),
		], 10, MUTED_COLOR, true)
	else:
		_add_label(rows, "Trade with the townsfolk and finish their quests to raise your reputation.", 10, MUTED_COLOR, true)


func _add_hint_row(rows: VBoxContainer, reputation: int, threshold: int, text: String) -> void:
	var reached := reputation >= threshold
	var marker := "[done]" if reached else "%d rep" % threshold
	_add_label(rows, "  %s — %s" % [marker, text], 11, OK_COLOR if reached else TEXT_COLOR, true)


func _render_board_rebuild_section(rows: VBoxContainer, towns: Node, town_id: String, stance: String) -> void:
	# Rebuilding is offered whenever damage exists (DESIGN section 4: the player
	# can pay to rebuild ruins at the board even before ruling the town).
	if not towns.has_method("get_building_damage"):
		return
	var damaged := _collect_damaged_buildings(towns, town_id)
	if damaged.is_empty():
		return
	_add_label(rows, "Rebuild", 12, GOLD_ACCENT)
	if stance == "occupied":
		_add_label(rows, "The raiders must be driven out before workers dare return.", 10, MUTED_COLOR, true)
	var cost := _rebuild_cost(towns, town_id)
	for entry_variant in damaged:
		var entry := entry_variant as Dictionary
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		rows.add_child(row)
		var damage_percent := int(round(float(entry.get("damage", 0.0)) * 100.0))
		var row_label := _add_label(row, "%s — %d%% damaged" % [String(entry.get("name", "Building")), damage_percent], 11, TEXT_COLOR)
		row_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rebuild_button := _add_button(row, "Rebuild %dc" % cost, _on_rebuild_pressed.bind(int(entry.get("index", 0))), Vector2(130, 26))
		rebuild_button.disabled = stance == "occupied" or not towns.has_method("rebuild_building")


func _collect_damaged_buildings(towns: Node, town_id: String) -> Array:
	var out: Array = []
	var entries := _get_building_entries(town_id)
	if not entries.is_empty():
		for index in range(entries.size()):
			var damage := float(towns.get_building_damage(town_id, index))
			if damage <= 0.001:
				continue
			var entry := entries[index] as Dictionary
			out.append({
				"index": index,
				"damage": damage,
				"name": String(entry.get("building", "building")).capitalize(),
			})
		return out
	# Registry unavailable: fall back to the raw damage bookkeeping in state.
	if not towns.has_method("get_state"):
		return out
	var damage_map: Dictionary = (towns.get_state(town_id) as Dictionary).get("building_damage", {})
	for key in damage_map.keys():
		var damage := clampf(float(damage_map[key]), 0.0, 1.0)
		if damage <= 0.001:
			continue
		out.append({"index": int(String(key)), "damage": damage, "name": "Building %s" % String(key)})
	return out


func _rebuild_cost(towns: Node, town_id: String) -> int:
	if towns != null and towns.has_method("get_rebuild_cost"):
		return int(towns.get_rebuild_cost(town_id))
	var def := _get_town_def(town_id)
	if String(def.get("size", "village")) == "city":
		return FALLBACK_REBUILD_COST_CITY
	return FALLBACK_REBUILD_COST_VILLAGE


func _edict_cost(edict: String) -> int:
	var costs: Variant = _towns_script_constant("EDICT_COSTS")
	if costs is Dictionary and (costs as Dictionary).has(edict):
		return int((costs as Dictionary)[edict])
	return int(FALLBACK_EDICT_COSTS.get(edict, 100))


## Reads a tuning constant off the towns autoload script so the board quotes the
## same numbers the state machine actually uses.
func _towns_constant(constant_name: String, fallback: int) -> int:
	var value: Variant = _towns_script_constant(constant_name)
	if value is int or value is float:
		return int(value)
	return fallback


func _towns_script_constant(constant_name: String) -> Variant:
	var towns := _get_towns()
	if towns == null:
		return null
	var script: Script = towns.get_script()
	if script == null:
		return null
	return script.get_script_constant_map().get(constant_name)


func _on_tax_rate_pressed(rate: String) -> void:
	var towns := _get_towns()
	if towns != null and towns.has_method("set_tax_rate"):
		towns.set_tax_rate(_board_town_id, rate)
	_render_town_board()


func _on_collect_taxes_pressed() -> void:
	var towns := _get_towns()
	if towns == null or not towns.has_method("collect_taxes"):
		return
	var amount := int(towns.collect_taxes(_board_town_id))
	if amount > 0:
		global.queue_tutorial_text("Collected %d coins in taxes from %s." % [amount, _board_town_name()])
	else:
		global.queue_tutorial_text("The treasury of %s is empty." % _board_town_name())
	_render_town_board()


func _on_rebuild_pressed(index: int) -> void:
	var towns := _get_towns()
	if towns != null and towns.has_method("rebuild_building"):
		if bool(towns.rebuild_building(_board_town_id, index)):
			global.queue_tutorial_text("Workers raise fresh timber in %s." % _board_town_name())
		else:
			global.queue_tutorial_text("You need %d coins to rebuild that." % _rebuild_cost(towns, _board_town_id))
	_render_town_board()


func _on_edict_pressed(edict: String) -> void:
	var towns := _get_towns()
	if towns == null:
		return
	var succeeded := false
	if towns.has_method("purchase_edict"):
		succeeded = bool(towns.purchase_edict(_board_town_id, edict))
	else:
		succeeded = _purchase_edict_fallback(towns, edict)
	if succeeded:
		global.queue_tutorial_text(_edict_success_text(edict))
	else:
		global.queue_tutorial_text("You cannot afford that edict right now.")
	_render_town_board()


func _purchase_edict_fallback(towns: Node, edict: String) -> bool:
	var player := _find_player()
	if player == null or not player.has_method("spend_coins"):
		return false
	var cost := int(FALLBACK_EDICT_COSTS.get(edict, 100))
	if not bool(player.call("spend_coins", cost)):
		return false
	if edict == "festival":
		if towns.has_method("add_reputation"):
			towns.add_reputation(_board_town_id, FALLBACK_FESTIVAL_REP)
	elif towns.has_method("set_town_flag"):
		towns.set_town_flag(_board_town_id, edict)
	elif towns.has_method("get_state"):
		var state: Dictionary = towns.get_state(_board_town_id)
		var edicts: Dictionary = state.get("edicts", {})
		edicts[edict] = true
		state["edicts"] = edicts
		global.save_to_disk()
	return true


func _edict_success_text(edict: String) -> String:
	var town_name := _board_town_name()
	match edict:
		"festival":
			return "A festival fills the streets of %s with music and goodwill!" % town_name
		"militia":
			return "Militia mustered — %s will fight harder against raiders." % town_name
		"watchtower":
			return "A watchtower rises — raids on %s will be spotted early." % town_name
	return "The edict takes effect in %s." % town_name


func _board_town_name() -> String:
	return String(_get_town_def(_board_town_id).get("name", _board_town_id.capitalize()))


func _town_kind_text(def: Dictionary) -> String:
	var type_str := String(def.get("type", ""))
	var size_str := String(def.get("size", ""))
	if type_str.is_empty() and size_str.is_empty():
		return ""
	return ("%s %s" % [type_str.capitalize(), size_str.capitalize()]).strip_edges()


func _stance_color(stance: String) -> Color:
	match stance:
		"hostile", "occupied", "razed":
			return DANGER_COLOR
		"friendly":
			return OK_COLOR
		"ruled":
			return GOLD_ACCENT
	return TEXT_COLOR


# ---------------------------------------------------------------------------
# (d) Quest offer panel
# ---------------------------------------------------------------------------

## quest: {"title", "text" (or "desc"), "state": "offer"|"active_incomplete"|"active_complete",
##         rewards via "xp"/"coins"/"rep" (or reward_xp/reward_coins/reward_rep),
##         optional "progress" + "target", optional "speaker"}
func open_quest_offer(npc: Node, quest: Dictionary, on_accept: Callable, on_complete: Callable) -> void:
	_quest_data = quest
	_quest_on_accept = on_accept
	_quest_on_complete = on_complete
	_begin_panel(PANEL_QUEST, npc)
	_render_quest_offer()


func _render_quest_offer() -> void:
	var content := _reset_content()
	_primary_button = null
	var speaker := String(_quest_data.get("speaker", ""))
	if not speaker.is_empty():
		_add_label(content, speaker, 11, MUTED_COLOR)
	_add_label(content, String(_quest_data.get("title", "A Task")), 14, GOLD_ACCENT)
	_add_divider(content)

	var scroll := _add_scroll(content)
	var body_box := VBoxContainer.new()
	body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_box.add_theme_constant_override("separation", 8)
	scroll.add_child(body_box)
	_add_label(body_box, String(_quest_data.get("text", _quest_data.get("desc", ""))), 12, TEXT_COLOR, true)
	var state := String(_quest_data.get("state", "offer"))
	if state == "active_incomplete" and _quest_data.has("progress") and _quest_data.has("target"):
		_add_label(body_box, "Progress: %d / %d" % [int(_quest_data.get("progress", 0)), int(_quest_data.get("target", 1))], 11, MUTED_COLOR)
	var reward_line := _quest_reward_line(_quest_data)
	if not reward_line.is_empty():
		_add_label(body_box, reward_line, 11, GOLD_ACCENT, true)

	var buttons := _add_button_row(content)
	match state:
		"offer":
			_primary_button = _add_button(buttons, "[E] Accept", _on_quest_accept_pressed)
		"active_complete":
			_primary_button = _add_button(buttons, "[E] Turn In", _on_quest_complete_pressed)
		_:
			_primary_button = _add_button(buttons, "[E] I will see it done", close_active)
	_style_primary(_primary_button)
	_add_button(buttons, "[F] Leave", close_active)


func _quest_reward_line(quest: Dictionary) -> String:
	var parts: Array[String] = []
	var xp := int(quest.get("xp", quest.get("reward_xp", 0)))
	var coins := int(quest.get("coins", quest.get("reward_coins", 0)))
	var rep := int(quest.get("rep", quest.get("reward_rep", 0)))
	if xp > 0:
		parts.append("%d XP" % xp)
	if coins > 0:
		parts.append("%d coins" % coins)
	if rep > 0:
		parts.append("+%d reputation" % rep)
	if parts.is_empty():
		return ""
	return "Reward: %s" % " - ".join(parts)


func _on_quest_accept_pressed() -> void:
	var callback := _quest_on_accept
	close_active()
	if callback.is_valid():
		callback.call()


func _on_quest_complete_pressed() -> void:
	var callback := _quest_on_complete
	close_active()
	if callback.is_valid():
		callback.call()


# ---------------------------------------------------------------------------
# (e) Velmare popularity widget
# ---------------------------------------------------------------------------

func show_popularity(value: int) -> void:
	_ensure_built()
	if _popularity_panel == null:
		return
	var clamped := clampi(value, 0, 100)
	_popularity_panel.visible = true
	_popularity_value_label.text = "%d / 100" % clamped
	_popularity_fill.offset_right = POPULARITY_BAR_WIDTH * float(clamped) / 100.0


func hide_popularity() -> void:
	if _popularity_panel != null:
		_popularity_panel.visible = false


func _build_popularity_widget() -> void:
	_popularity_panel = PanelContainer.new()
	_popularity_panel.anchor_left = 1.0
	_popularity_panel.anchor_right = 1.0
	_popularity_panel.offset_left = -196.0
	_popularity_panel.offset_right = -12.0
	_popularity_panel.offset_top = 10.0
	_popularity_panel.offset_bottom = 62.0
	_popularity_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popularity_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(PANEL_BG_COLOR.r, PANEL_BG_COLOR.g, PANEL_BG_COLOR.b, 0.90)
	style.border_color = GOLD_ACCENT.darkened(0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	_popularity_panel.add_theme_stylebox_override("panel", style)
	add_child(_popularity_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popularity_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(box)
	var title := Label.new()
	title.text = "VELMARE STANDING"
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", GOLD_ACCENT)
	box.add_child(title)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(POPULARITY_BAR_WIDTH, POPULARITY_BAR_HEIGHT)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bar)
	var bar_bg := ColorRect.new()
	bar_bg.color = BAR_BG_COLOR
	bar_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(bar_bg)
	_popularity_fill = ColorRect.new()
	_popularity_fill.color = GOLD_ACCENT
	_popularity_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_popularity_fill.offset_right = 0.0
	_popularity_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_popularity_fill)
	_popularity_value_label = Label.new()
	_popularity_value_label.text = "0 / 100"
	_popularity_value_label.add_theme_font_size_override("font_size", 10)
	_popularity_value_label.add_theme_color_override("font_color", TEXT_COLOR)
	box.add_child(_popularity_value_label)


# ---------------------------------------------------------------------------
# Panel lifecycle (open/close, pause handling — mirrors lore_npc.gd)
# ---------------------------------------------------------------------------

func close_active() -> void:
	if not _panel_open:
		return
	_panel_open = false
	_panel_kind = ""
	_primary_button = null
	_active_npc = null
	if _shade != null:
		_shade.visible = false
	if _panel != null:
		_panel.visible = false
	_clear_margin_children()
	var tree := get_tree()
	if tree != null:
		tree.paused = false
	if _player != null and is_instance_valid(_player):
		_player.set_physics_process(_player_physics_was_processing)
	if _player != null and is_instance_valid(_player) and _player.has_method("_refresh_mouse_mode"):
		_player.call("_refresh_mouse_mode")
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _begin_panel(kind: String, npc: Node) -> void:
	_ensure_built()
	_panel_kind = kind
	_active_npc = npc
	_primary_button = null
	if not _panel_open:
		_panel_open = true
		_player = _find_player()
		if _player != null and is_instance_valid(_player):
			_player_physics_was_processing = _player.is_physics_processing()
			_player.set_physics_process(false)
		var tree := get_tree()
		if tree != null:
			tree.paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_layout_panel()
	_shade.visible = true
	_panel.visible = true


func _activate_primary() -> void:
	if _primary_button != null and is_instance_valid(_primary_button) and not _primary_button.disabled:
		_primary_button.pressed.emit()


func _noop() -> void:
	pass


# ---------------------------------------------------------------------------
# UI construction helpers
# ---------------------------------------------------------------------------

func _build_panel_skeleton() -> void:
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
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG_COLOR
	style.border_color = PANEL_BORDER_COLOR
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	style.shadow_size = 10
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	_margin = MarginContainer.new()
	_margin.add_theme_constant_override("margin_left", 22)
	_margin.add_theme_constant_override("margin_right", 22)
	_margin.add_theme_constant_override("margin_top", 16)
	_margin.add_theme_constant_override("margin_bottom", 16)
	_panel.add_child(_margin)


func _layout_panel() -> void:
	if _panel == null or get_viewport() == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var panel_width := clampf(viewport_size.x * 0.62, 540.0, 820.0)
	var panel_height := clampf(viewport_size.y * 0.60, 340.0, 520.0)
	var bottom_margin := clampf(viewport_size.y * 0.028, 18.0, 34.0)
	_panel.offset_left = -panel_width * 0.5
	_panel.offset_right = panel_width * 0.5
	_panel.offset_top = -panel_height - bottom_margin
	_panel.offset_bottom = -bottom_margin


func _reset_content() -> VBoxContainer:
	_clear_margin_children()
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 8)
	_margin.add_child(_content)
	return _content


func _clear_margin_children() -> void:
	if _margin == null:
		return
	for child in _margin.get_children():
		_margin.remove_child(child)
		child.queue_free()
	_content = null


func _add_label(parent: Control, text: String, font_size: int, color: Color, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


func _add_button(parent: Control, text: String, handler: Callable, min_size: Vector2 = Vector2(0, 30)) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size", 11)
	if handler.is_valid():
		button.pressed.connect(handler)
	parent.add_child(button)
	return button


func _style_primary(button: Button) -> void:
	if button == null:
		return
	button.add_theme_color_override("font_color", GOLD_ACCENT)
	button.add_theme_color_override("font_hover_color", GOLD_ACCENT.lightened(0.15))
	button.add_theme_color_override("font_pressed_color", GOLD_ACCENT)


func _add_divider(parent: Control) -> void:
	var line := ColorRect.new()
	line.color = Color(PANEL_BORDER_COLOR.r, PANEL_BORDER_COLOR.g, PANEL_BORDER_COLOR.b, 0.9)
	line.custom_minimum_size = Vector2(0, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


func _add_scroll(parent: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.custom_minimum_size = Vector2(0, 150)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	return scroll


func _add_button_row(parent: Control) -> HBoxContainer:
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	parent.add_child(buttons)
	return buttons


func _add_progress_bar(parent: Control, ratio: float, width: float, height: float, fill_color: Color) -> void:
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(width, height)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	var background := ColorRect.new()
	background.color = BAR_BG_COLOR
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(background)
	var fill := ColorRect.new()
	fill.color = fill_color
	fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	fill.offset_right = width * clampf(ratio, 0.0, 1.0)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(fill)


# ---------------------------------------------------------------------------
# External lookups (all guarded — the file must work in isolation)
# ---------------------------------------------------------------------------

func _get_towns() -> Node:
	return get_node_or_null(TOWNS_AUTOLOAD_PATH)


func _get_registry() -> GDScript:
	if not _registry_load_attempted:
		_registry_load_attempted = true
		if ResourceLoader.exists(TOWN_REGISTRY_PATH):
			var resource := load(TOWN_REGISTRY_PATH)
			if resource is GDScript:
				_registry_script = resource
		if _registry_script == null:
			push_warning("town_ui: town_registry.gd unavailable; using fallbacks.")
	return _registry_script


func _get_town_def(town_id: String) -> Dictionary:
	var registry := _get_registry()
	if registry == null:
		return {}
	var def: Variant = registry.get_town(town_id)
	return def as Dictionary if def is Dictionary else {}


func _get_building_entries(town_id: String) -> Array:
	var registry := _get_registry()
	if registry == null:
		return []
	var entries: Variant = registry.building_entries(town_id)
	return entries as Array if entries is Array else []


func _find_player() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("player")


func _player_coins() -> int:
	var player := _find_player()
	if player != null and player.has_method("get_coins"):
		return int(player.call("get_coins"))
	return int(global.coins)


func _player_item_count(item_id: String) -> int:
	var player := _find_player()
	if player != null and player.has_method("_get_inventory_item_count"):
		return int(player.call("_get_inventory_item_count", item_id))
	return 0
