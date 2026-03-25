extends "res://scripts/combatant.gd"

const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.2
const SPRINT_SPEED_MULTIPLIER := 1.6
const STAMINA_MAX := 100.0
const STAMINA_DRAIN_PER_SECOND := 32.0
const STAMINA_REGEN_PER_SECOND := 24.0
const STAMINA_REGEN_DELAY := 0.45
const ATTACK_BONUS_DAMAGE := 0
const REGEN_INTERVAL := 1.25
const REGEN_AMOUNT := 3
const REGEN_COMBAT_LOCKOUT := 4.0
const DEATH_CUTSCENE_SCRIPT := preload("res://scripts/death_cutscene.gd")
const TRIAL_POTION_COUNT := 8
const TRIAL_POTION_HEAL_RATIO := 0.35
const PLAYER_XP_GAIN_MULTIPLIER := 0.22
const PLAYER_DAMAGE_VALUE_MULTIPLIER := 0.22
const PROMPT_DISMISS_DELAY := 2.0
const CLASS_HEAL_RADIUS := 280.0
const CLASS_TANK_AURA_RADIUS := 260.0
const LOCK_ABILITY_RADIUS := 540.0
const LOCK_ABILITY_COOLDOWN := 12.0
const SPIN_ATTACK_COOLDOWN := 1.5
const SLIME_ARMY_KILL_REQUIREMENT := 10000
const SLIME_ARMY_LEVEL_MAX_SUMMONS := 30
const SLIME_RING_MAX_SUMMONS := 101
const SLIME_RING_KILL_STEP := 100
const SLIME_RING_REVIVE_CHANCE := 0.33
const SWORD_RARITY_NAMES := ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]
const SWORD_RARITY_ATTACK_BONUSES := [0, 4, 9, 16, 28, 44]
const SWORD_RARITY_UPGRADE_COSTS := [60, 180, 420, 900, 1800]
const SWORDMASTER_HEAL_POTION_COST := 30
const ACCESSORY_BUY_COSTS_BY_RARITY := {
	0: 12000,
	1: 35000,
	2: 90000,
	3: 240000,
	4: 750000,
}
const ACCESSORY_UPGRADE_COSTS := [50, 100, 250, 1000]
const ACCESSORY_RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary", "Mythic", "Special"]
const ACCESSORY_RARITY_MULTIPLIERS := [1.0, 1.7, 2.6, 4.0, 6.0, 9.0]
const ACCESSORY_RARITY_COLORS := {
	0: Color(1.0, 1.0, 1.0, 1.0),
	1: Color(0.28, 0.58, 1.0, 1.0),
	2: Color(0.70, 0.34, 0.94, 1.0),
	3: Color(1.0, 0.90, 0.26, 1.0),
	4: Color(0.0, 0.0, 0.0, 1.0),
	5: Color(0.92, 0.18, 0.18, 1.0),
}
const HIGH_RARITY_LOOT_MIN_TIER := 3
const HIGH_RARITY_COLORS := {
	3: Color(0.18, 0.18, 0.18, 1.0),
	4: Color(0.08, 0.08, 0.08, 1.0),
	5: Color(0.0, 0.0, 0.0, 1.0),
}
const FLOOR_REWARD_GEL_COLOR := Color(0.21, 0.48, 0.20, 1.0)
const FLOOR_REWARD_CORE_COLOR := Color(0.08, 0.20, 0.08, 1.0)
const FLOOR_REWARD_UPGRADER_COLOR := Color(0.02, 0.02, 0.02, 1.0)
const INVENTORY_PAGE_ITEMS: StringName = &"items"
const INVENTORY_PAGE_ACCESSORIES: StringName = &"accessories"
const INVENTORY_PAGE_SHOP: StringName = &"shop"
const INVENTORY_PAGE_SELL: StringName = &"sell"
const INVENTORY_PAGE_RNG: StringName = &"rng"
const WITHER_RUNE_RNG_COST := 250000
const WITHER_SHIELD_BONUS_RATIO := 0.30
const WITHER_EXPLOSION_RADIUS := 180.0
const WITHER_EXPLOSION_DAMAGE_RATIO := 0.03
const WITHER_EXPLOSION_COOLDOWN := 1.2
const WITHER_WARP_DISTANCE := 150.0
const WITHER_WARP_STEP := 24.0
const WITHER_HEAL_PER_ATTACK_BASE_RATIO := 0.03
const WITHER_HEAL_PER_ATTACK_HEALER_RATIO := 0.06
const WITHER_HEAL_REGEN_UPGRADE_RATIO := 0.0001
const WITHER_HEAL_MAX_PER_SECOND_RATIO := 0.40
const INVENTORY_ACCESSORY_SHOP_IDS := [
	"bronze_charm",
	"guardian_ring",
	"reach_charm",
	"slime_charm",
	"gel_ring",
	"ooze_amulet",
	"swift_feather",
	"hunter_lens",
	"war_banner",
	"stone_heart",
	"ember_badge",
]
const WITHER_RUNE_IDS := [
	"wither_shield_rune",
	"wither_explosion_rune",
	"wither_warp_rune",
	"wither_heal_rune",
]
const WITHER_RUNE_SLOT_IDS := {
	"wither_shield_rune": "wither_shield_rune_slot",
	"wither_explosion_rune": "wither_explosion_rune_slot",
	"wither_warp_rune": "wither_warp_rune_slot",
	"wither_heal_rune": "wither_heal_rune_slot",
}
const SPECIAL_SLIME_SUMMON_KINDS := [&"magma_special", &"wind_special", &"poison_special"]
const SWORDMASTER_SELL_VALUES := {
	"heal_potion": 15,
	"power_tonic": 20,
	"bronze_charm": 25,
	"guardian_ring": 25,
	"dungeon_slime_gel": 4,
	"dungeon_slime_core": 24,
	"slime_charm": 24,
	"gel_ring": 28,
	"ooze_amulet": 42,
	"reach_charm": 30,
	"swift_feather": 32,
	"hunter_lens": 36,
	"war_banner": 38,
	"stone_heart": 44,
	"ember_badge": 46,
	"slime_summon_ring": 250,
}
const CLASS_SKILL_COOLDOWN := 8.0
const HEALER_BUFF_DURATION := 20.0
const HEALER_CIRCLE_DURATION := 6.0
const HEALER_CIRCLE_TICK_INTERVAL := 1.0
const MAGE_PROJECTILE_SPEED := 420.0
const MAGE_PROJECTILE_RADIUS := 14.0
const MAGE_PROJECTILE_DAMAGE_MULT := 0.65
const MAGE_YELLOW_CONE_DEGREES := 90.0
const MAGE_YELLOW_CONE_RANGE := 220.0
const MAGE_COLOR_CHANCE := 0.15
const MAGE_SPECIAL_SUMMON_COOLDOWN := 10.0
const MAGE_SPECIAL_SUMMON_LIMIT := 6
const BERSERK_BASE_MULT := 2.5
const PLAYER_MAX_SPEED := 350.0
const START_GATE_SCENE_PATH := "res://scenes/start_gate.tscn"
const ATMOSPHERE_SHADER_PATH := "res://shaders/atmo_night_fog.gdshader"
const MATH_CANVAS_SCRIPT := preload("res://scripts/math_canvas.gd")
@export_range(0.0, 0.9, 0.05) var green_sector_damage_reduction: float = 0.5

var current_dir: String = "down"
var attack_in_progress: bool = false
var attack_window_open: bool = false
var can_dash: bool = true
var is_dashing: bool = false
var dash_velocity: Vector2 = Vector2.ZERO

var _dash_duration_timer: Timer
var _dash_cooldown_timer: Timer
var _attack_cooldown: Timer
var _attack_window_timer: Timer
var _regen_timer: Timer
var _player_hitbox: Area2D
var _player_hitbox_base_circle_radius: float = -1.0
var _player_hitbox_base_rect_size: Vector2 = Vector2.ZERO
var _player_hitbox_base_capsule_radius: float = -1.0
var _player_hitbox_base_capsule_height: float = -1.0
var _attacked_in_swing: Dictionary = {}

var _hud_root: CanvasLayer
var _hud_panel: PanelContainer
var _playtime_panel: PanelContainer
var _playtime_label: Label
var _playtime_accumulator: float = 0.0
var _hp_bar: ProgressBar
var _stamina_bar: ProgressBar
var _hp_label: Label
var _school_mode_hint_label: Label
var _xp_bar: ProgressBar
var _class_skill_button: Button
var _level_label: Label
var _stats_label: Label
var _cooldowns_label: Label
var _feedback_label: Label
var _edge_nav_panel: PanelContainer
var _edge_skill_button: Button
var _edge_slayer_button: Button
var _edge_inventory_button: Button
var _edge_settings_button: Button
var _edge_tutorial_button: Button
var _edge_math_button: Button
var _edge_nav_selected: int = 0
var _chat_has_unread: bool = false
var coins: int = 0
var rebirth_count: int = 0
var high_level_rebirth_count: int = 0

const SKILL_MAX_LEVEL := 20
const CORE_UNLOCK_COST := 10
const SKILL_IDS := ["HEALTH", "ATTACK", "DEFENSE", "SPEED", "CRIT"]
const HYBRID_SKILL_IDS := ["ATTACK_SPEED", "CRIT_DAMAGE", "TRUE_DEFENSE", "STAMINA", "REGENERATION"]
const HYBRID_SKILL_REQUIREMENTS := {
	"ATTACK_SPEED": ["SPEED", "ATTACK"],
	"CRIT_DAMAGE": ["ATTACK", "CRIT"],
	"TRUE_DEFENSE": ["CRIT", "DEFENSE"],
	"STAMINA": ["DEFENSE", "HEALTH"],
	"REGENERATION": ["HEALTH", "SPEED"],
}
const HYBRID_SKILL_STYLES := {
	"ATTACK_SPEED": {"caption": "AS", "color": Color(0.98, 0.76, 0.30, 1.0)},
	"CRIT_DAMAGE": {"caption": "CD", "color": Color(1.0, 0.42, 0.56, 1.0)},
	"TRUE_DEFENSE": {"caption": "TD", "color": Color(0.62, 0.84, 1.0, 1.0)},
	"STAMINA": {"caption": "STA", "color": Color(0.48, 0.96, 0.76, 1.0)},
	"REGENERATION": {"caption": "REG", "color": Color(0.54, 1.0, 0.44, 1.0)},
}
const HYBRID_ATTACK_SPEED_BONUS_PER_LEVEL := 0.06
const HYBRID_CRIT_DAMAGE_BONUS_PER_LEVEL := 0.12
const HYBRID_TRUE_DEFENSE_PER_LEVEL := 2
const HYBRID_STAMINA_BONUS_PER_LEVEL := 14.0
const HYBRID_REGEN_PER_LEVEL := 2
const STARTER_SLIME_RING_GAMERTAGS := [
	"ValiWahlfish",
	"L0R3NZ7228",
	"NevilleLongOttom",
	"Cookieduck",
	"Marlon",
	"That_guy",
]
const VALI_ALL_ACCESSORY_IDS := [
	"bronze_charm",
	"guardian_ring",
	"slime_summon_ring",
	"reach_charm",
	"slime_charm",
	"gel_ring",
	"ooze_amulet",
	"swift_feather",
	"hunter_lens",
	"war_banner",
	"stone_heart",
	"ember_badge",
	"wither_shield_rune",
	"wither_explosion_rune",
	"wither_warp_rune",
	"wither_heal_rune",
]

var skill_xp: int = 0
var health_skill_level: int = 0
var attack_skill_level: int = 0
var defense_skill_level: int = 0
var speed_skill_level: int = 0
var crit_skill_level: int = 0
var current_ferocity: int = 0
var highest_damage_dealt: int = 0
var attack_speed_skill_level: int = 0
var crit_damage_skill_level: int = 0
var true_defense_skill_level: int = 0
var stamina_skill_level: int = 0
var regeneration_skill_level: int = 0
var core_skill_unlocked: bool = false
var speed_ult_unlocked: bool = false
var crit_ult_unlocked: bool = false
var speed_ult_enabled: bool = true
var crit_ult_enabled: bool = true
var current_true_defense: int = 0
var _speed_dash_buffs_expiry: Array[float] = []
var _crit_dash_buffs_expiry: Array[float] = []
var _skill_tree_open: bool = false

var _skill_tree_panel: PanelContainer
var _skill_tree_overlay: ColorRect
var _skill_tree_scroll: ScrollContainer
var _skill_tree_graph: Control
var _skill_tree_margins: MarginContainer
var _center_node_button: Button
var _skill_nodes_by_id: Dictionary = {}
var _skill_lines_by_id: Dictionary = {}
var _hybrid_skill_nodes: Dictionary = {}
var _hybrid_skill_lines: Dictionary = {}
var _core_center: Vector2 = Vector2.ZERO
var _skill_tree_stats_panel: PanelContainer
var _skill_tree_stats_label: Label
var _skill_tree_show_stats: bool = false
var _dragging_tree: bool = false
var _drag_last_mouse: Vector2 = Vector2.ZERO
var _skill_tree_zoom: float = 1.0
var _slayer_menu_open: bool = false
var _slayer_menu_overlay: ColorRect
var _slayer_menu_panel: PanelContainer
var _slayer_menu_title: Label
var _slayer_menu_info: Label
var _slayer_menu_scroll: ScrollContainer
var _slayer_menu_content_root: VBoxContainer
var _slayer_menu_taro_info: Label
var _slayer_menu_slime_info: Label
var _slayer_menu_buttons: Array[Button] = []
var _slime_slayer_menu_buttons: Array[Button] = []
var _inventory_menu_open: bool = false
var _inventory_overlay: ColorRect
var _inventory_panel: PanelContainer
var _inventory_grid: GridContainer
var _inventory_page_buttons: Dictionary = {}
var _inventory_slot_buttons: Array[Button] = []
var _inventory_page: StringName = INVENTORY_PAGE_ITEMS
var _inventory_view_indices: Array[int] = []
var _inventory_shop_item_ids: Array[String] = []
var _inventory_rng_item_ids: Array[String] = []
var _inventory_title: Label
var _inventory_detail_name: Label
var _inventory_detail_type: Label
var _inventory_detail_desc: Label
var _inventory_equip_button: Button
var _inventory_use_button: Button
var _inventory_buy_button: Button
var _inventory_sell_button: Button
var _inventory_sell_stack_button: Button
var _inventory_upgrade_button: Button
var _inventory_selected_index: int = -1
var inventory_items: Array[Dictionary] = []
var equipped_items: Dictionary = {}
var sword_rarity_tier: int = 0
var _inventory_attack_bonus: int = 0
var _inventory_defense_bonus: int = 0
var _inventory_health_bonus: int = 0
var _inventory_speed_bonus: float = 0.0
var _inventory_crit_bonus: float = 0.0
var _inventory_range_bonus: float = 0.0
var _inventory_consumed_attack_bonus: int = 0
var _wither_rng_target_id: String = "wither_shield_rune"
var _wither_rng_progress := {
	"wither_shield_rune": 0,
	"wither_explosion_rune": 0,
	"wither_warp_rune": 0,
	"wither_heal_rune": 0,
}
var _wither_shield_current: int = 0
var _wither_shield_max: int = 0
var _wither_heal_window_started_at: float = -1.0
var _wither_heal_accumulated_this_window: int = 0
var _wither_explosion_cooldown_until: float = -1.0
var _floor_reward_overlay: ColorRect
var _floor_reward_label: Label
var _floor_reward_subtitle: Label
var _floor_reward_roll_active: bool = false
var _floor_reward_rng := RandomNumberGenerator.new()
var _floor_reward_sound_player: AudioStreamPlayer
var _speed_ult_toggle_button: Button
var _crit_ult_toggle_button: Button
var _settings_menu_open: bool = false
var _settings_overlay: ColorRect
var _settings_panel: PanelContainer
var _settings_volume_label: Label
var _settings_volume_slider: HSlider
var _settings_brightness_label: Label
var _settings_brightness_slider: HSlider
var _settings_fullscreen_button: CheckButton
var _settings_dungeon_autoclear_button: CheckButton
var _settings_dungeon_status_label: Label
var _settings_display_status_label: Label
var _settings_rebind_hint_label: Label
var _brightness_overlay: ColorRect
var _brightness_value: float = 50.0
var _math_menu_open: bool = false
var _math_overlay: ColorRect
var _math_panel: PanelContainer
var _math_notes_edit: TextEdit
var _math_expression_input: LineEdit
var _math_result_label: Label
var _math_page_name_input: LineEdit
var _math_page_select: OptionButton
var _math_page_list: ItemList
var _math_canvas: Control
var _math_school_overlay: ColorRect
var _math_school_canvas: Control
var _math_school_open: bool = false
var _math_text_fields_syncing: bool = false
var _math_notes_text: String = ""
var _math_saved_pages: Dictionary = {}
var _math_active_page_name: String = ""
var dungeon_autoclear_enabled: bool = false
var _system_profile_name_input: LineEdit
var _system_profile_class_select: OptionButton
var _system_profile_status: Label
var _swordsmaster_trade_open: bool = false
var _swordsmaster_trade_overlay: ColorRect
var _swordsmaster_trade_panel: PanelContainer
var _swordsmaster_trade_title: Label
var _swordsmaster_trade_info_label: Label
var _swordsmaster_trade_sell_label: Label
var _swordsmaster_trade_upgrade_button: Button
var _swordsmaster_trade_buy_potion_button: Button
var _swordsmaster_trade_sell_button: Button
var _swordsmaster_trade_close_button: Button
var _system_warp_select: OptionButton
var _system_warp_button: Button
var _system_warp_status: Label
var _system_warp_targets: Array[Dictionary] = []
var _controls_rows_root: VBoxContainer
var _controls_action_buttons: Dictionary = {}
var _controls_waiting_action: StringName = &""
var _controls_waiting_button: Button
var _controls_capture_started_at: float = -1.0
var _tutorial_menu_open: bool = false
var _tutorial_overlay: ColorRect
var _tutorial_panel: PanelContainer
var _lobby_chat_layer: CanvasLayer
var _lobby_chat_panel: PanelContainer
var _lobby_chat_log: RichTextLabel
var _lobby_chat_input: LineEdit
var _lobby_chat_close_button: Button
var _lobby_chat_peer_names: Dictionary = {}
var _lobby_chat_focus_locked: bool = false
var _death_cutscene_active: bool = false
var _death_cutscene: CanvasLayer
var _tutorial_prompt_layer: CanvasLayer
var _tutorial_prompt_panel: PanelContainer
var _tutorial_prompt_label: Label
var _tutorial_prompt_active: bool = false
var _tutorial_prompt_can_close: bool = false
var _tutorial_prompt_base_text: String = ""
var _tutorial_prompt_callback: Callable = Callable()
var _tutorial_prompt_delay_timer: Timer
var _respawn_prompt_delay_until: float = -1.0
var _last_combat_timestamp: float = -1000.0
var _rimuru_trial_potions: int = 0
var current_stamina: float = STAMINA_MAX
var _is_sprinting: bool = false
var _stamina_regen_block_until: float = -1.0
var player_class_id: String = "berserk"
var _class_skill_cooldown_until: float = -1.0
var _lock_ability_cooldown_until: float = -1.0
var _spin_attack_cooldown_until: float = -1.0
var _tank_aura_active: bool = false
var _healer_active_buffs: Array[Dictionary] = []
var _healer_circle_active_until: float = -1.0
var _healer_circle_tick_at: float = -1.0
var _healer_external_bonuses := {
	"HEALTH": 0.0,
	"ATTACK": 0.0,
	"DEFENSE": 0.0,
	"SPEED": 0.0,
	"CRIT": 0.0,
}
var _rng_local := RandomNumberGenerator.new()
var _mage_projectiles: Array[Dictionary] = []
var _mage_special_summon_cooldown_until: float = -1.0
var _mage_special_summons: Array[Node2D] = []
var _ui_palette_phase: float = 0.0
var _ui_animated_styles: Array[Dictionary] = []
var _atmo_layer: CanvasLayer
var _atmo_rect: ColorRect
var _atmo_material: ShaderMaterial
var normal_slime_kill_count: int = 0
var slime_army_unlocked: bool = false
var slime_army_cutscene_seen: bool = false
var _friendly_slimes: Array[Node2D] = []
var _slime_army_cooldown_until: float = -1.0
var _slime_army_cutscene_active: bool = false
var _slime_army_cutscene_overlay: ColorRect
var _slime_army_cutscene_blood: Control
var _slime_army_cutscene_label: Label
var _enemy_targets_cache: Array[Node2D] = []
var _enemy_targets_cache_until: float = -1.0
const MAGE_EXTRA_COLOR_SEQUENCE := [
	Color(0.28, 0.96, 0.42, 1.0),
	Color(0.72, 0.38, 1.0, 1.0),
	Color(0.96, 0.26, 0.30, 1.0),
	Color(0.22, 0.92, 0.96, 1.0),
	Color(1.0, 0.60, 0.24, 1.0),
	Color(0.96, 0.96, 1.0, 1.0),
]

const SKILL_TREE_ZOOM_MIN := 0.45
const SKILL_TREE_ZOOM_MAX := 1.8
const SKILL_TREE_ZOOM_STEP := 0.08
const SLAYER_LEVEL_MAX := 5
const SLAYER_COIN_START_COST := 30
const SLIME_SLAYER_TIER_MAX := 6
const SLIME_SLAYER_DUNGEON_SCENE := "res://dungeon_1_etage_x.tscn"
const FRIENDLY_SLIME_SCENE := preload("res://scenes/enemy.tscn")
const FRIENDLY_SLIME_SCRIPT := preload("res://scripts/friendly_slime.gd")
const FLOOR_REWARD_GAMBLE_SOUND := preload("res://music/gamble.mp3")
const SLIME_ARMY_COOLDOWN := 50.0
const STARTER_ATTACK_RADIUS := 36.0
const NORMAL_SLIME_CIRCLE_RADIUS := 82.02438
const MAX_FEROCITY_EXTRA_HITS_PER_ATTACK := 6
const ENEMY_TARGET_CACHE_INTERVAL := 0.08
const EDGE_NAV_COUNT := 6
const REBINDABLE_ACTIONS := [
	&"move_left",
	&"move_right",
	&"move_up",
	&"move_down",
	&"attack",
	&"sprint",
	&"dash",
	&"class_skill",
	&"lock_ability",
	&"spin_attack",
	&"slime_army",
	&"trial_potion",
	&"menu_skill_tree",
	&"menu_slayer",
	&"menu_inventory",
	&"menu_system",
	&"menu_tutorial",
	&"menu_close",
	&"hud_nav_prev",
	&"hud_nav_next",
	&"hud_nav_activate",
	&"skilltree_toggle_stats",
]

func _register_ui_style(
	style: StyleBoxFlat,
	bg_start: Color,
	bg_end: Color,
	border_start: Color,
	border_end: Color
) -> void:
	if style == null:
		return
	_ui_animated_styles.append({
		"style": style,
		"bg_start": bg_start,
		"bg_end": bg_end,
		"border_start": border_start,
		"border_end": border_end,
	})
	style.bg_color = bg_start
	style.border_color = border_start

func _update_ui_palette_motion(delta: float) -> void:
	_ui_palette_phase += delta * 0.45
	var t: float = 0.5 + 0.5 * sin(_ui_palette_phase)
	for entry_variant: Variant in _ui_animated_styles:
		var entry: Dictionary = entry_variant as Dictionary
		var style: StyleBoxFlat = entry.get("style", null) as StyleBoxFlat
		if style == null:
			continue
		var bg_start: Color = entry.get("bg_start", Color(0.10, 0.14, 0.09, 0.92)) as Color
		var bg_end: Color = entry.get("bg_end", Color(0.14, 0.20, 0.12, 0.92)) as Color
		var border_start: Color = entry.get("border_start", Color(0.42, 0.33, 0.22, 0.78)) as Color
		var border_end: Color = entry.get("border_end", Color(0.54, 0.43, 0.28, 0.78)) as Color
		style.bg_color = bg_start.lerp(bg_end, t)
		style.border_color = border_start.lerp(border_end, t)
	if _edge_nav_panel != null and _edge_nav_panel.visible:
		_update_edge_nav_selection()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng_local.randomize()
	_ensure_input_actions()
	if not is_in_group("player"):
		add_to_group("player")
	team_tag = &"player"
	base_max_health = 140
	base_attack = 10
	base_defense = 6
	base_speed = 120.0
	base_crit_chance = 0.12
	health_growth = 20
	attack_growth = 1
	defense_growth = 0
	speed_growth = 0.0
	crit_growth = 0.0
	base_xp_to_next_level = 140
	xp_curve_multiplier = 1.52
	super._ready()
	# Defensive reset for scene transitions/reloads.
	visible = true
	collision_layer = 3
	collision_mask = 1
	safe_margin = 0.12
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = false
	_restore_persistent_state()
	player_class_id = global.class_id
	team_tag = &"player"
	_rimuru_trial_potions = TRIAL_POTION_COUNT if global.in_rimuru_trial else 0
	if current_health <= 0:
		current_health = current_max_health

	if has_node("attack_cooldown"):
		_attack_cooldown = $attack_cooldown
		_attack_cooldown.one_shot = true
		_attack_cooldown.stop()
	else:
		_attack_cooldown = Timer.new()
		_attack_cooldown.one_shot = true
		_attack_cooldown.wait_time = 0.35
		add_child(_attack_cooldown)

	if has_node("deal_attack_timer"):
		_attack_window_timer = $deal_attack_timer
		_attack_window_timer.one_shot = true
		_attack_window_timer.stop()
	else:
		_attack_window_timer = Timer.new()
		_attack_window_timer.one_shot = true
		_attack_window_timer.wait_time = 0.28
		add_child(_attack_window_timer)

	if has_node("regen"):
		_regen_timer = $regen
	else:
		_regen_timer = Timer.new()
		_regen_timer.name = "regen"
		add_child(_regen_timer)
	_regen_timer.one_shot = false
	_regen_timer.wait_time = REGEN_INTERVAL
	var regen_call := Callable(self, "_on_regen_timeout")
	if not _regen_timer.timeout.is_connected(regen_call):
		_regen_timer.timeout.connect(regen_call)
	_regen_timer.start()

	if has_node("player_hitbox"):
		_player_hitbox = $player_hitbox
		# Hitbox must detect enemies on physics layer 2.
		_player_hitbox.collision_mask = 2
		_player_hitbox.monitoring = true
		_player_hitbox.monitorable = true
		_refresh_attack_hitbox_range()

	_dash_duration_timer = Timer.new()
	_dash_duration_timer.one_shot = true
	_dash_duration_timer.wait_time = DASH_DURATION
	add_child(_dash_duration_timer)
	_dash_duration_timer.timeout.connect(_on_dash_duration_timeout)

	_dash_cooldown_timer = Timer.new()
	_dash_cooldown_timer.one_shot = true
	_dash_cooldown_timer.wait_time = DASH_COOLDOWN
	add_child(_dash_cooldown_timer)
	_dash_cooldown_timer.timeout.connect(_on_dash_cooldown_timeout)

	var attack_window_call := Callable(self, "_on_attack_window_timeout")
	if not _attack_window_timer.timeout.is_connected(attack_window_call):
		_attack_window_timer.timeout.connect(attack_window_call)

	var attack_cooldown_call := Callable(self, "_on_attack_cooldown_timeout")
	if not _attack_cooldown.timeout.is_connected(attack_cooldown_call):
		_attack_cooldown.timeout.connect(attack_cooldown_call)

	health_changed.connect(_on_health_changed)
	xp_changed.connect(_on_xp_changed)
	leveled_up.connect(_on_leveled_up)
	damage_taken.connect(_on_damage_taken)
	damage_dealt.connect(_on_damage_dealt)

	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.play("front_idle")
	_setup_atmosphere_overlay()
	var current_scene := get_tree().current_scene
	if current_scene != null:
		global.mark_scene_visited(String(current_scene.scene_file_path))
	_setup_hud()
	_setup_lobby_chat_ui()
	_setup_tutorial_prompt_ui()
	_queue_initial_tutorial_messages()
	_update_hud_stats()
	_update_cooldown_ui()
	if global.pending_respawn_death_prompt:
		global.pending_respawn_death_prompt = false
		_respawn_prompt_delay_until = (Time.get_ticks_msec() / 1000.0) + 0.8
	call_deferred("_consume_queued_tutorial_prompt")

func _setup_lobby_chat_ui() -> void:
	if not multiplayer.has_multiplayer_peer():
		return
	_lobby_chat_layer = CanvasLayer.new()
	_lobby_chat_layer.layer = 320
	add_child(_lobby_chat_layer)

	_lobby_chat_panel = PanelContainer.new()
	_lobby_chat_panel.anchor_left = 0.0
	_lobby_chat_panel.anchor_top = 1.0
	_lobby_chat_panel.anchor_right = 0.0
	_lobby_chat_panel.anchor_bottom = 1.0
	_lobby_chat_panel.offset_left = 10
	_lobby_chat_panel.offset_top = -330
	_lobby_chat_panel.offset_right = 340
	_lobby_chat_panel.offset_bottom = -10
	_lobby_chat_layer.add_child(_lobby_chat_panel)
	_lobby_chat_panel.visible = false

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.90)
	panel_style.border_color = Color(0.52, 0.40, 0.26, 0.76)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_lobby_chat_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.90),
		Color(0.13, 0.19, 0.14, 0.90),
		Color(0.52, 0.40, 0.26, 0.76),
		Color(0.60, 0.47, 0.31, 0.80)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_lobby_chat_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)

	var title := Label.new()
	title.text = "Lobby Chat"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.add_child(title)

	_lobby_chat_close_button = Button.new()
	_lobby_chat_close_button.text = "Close"
	_lobby_chat_close_button.custom_minimum_size = Vector2(72, 0)
	_lobby_chat_close_button.pressed.connect(_on_lobby_chat_close_pressed)
	header.add_child(_lobby_chat_close_button)

	_lobby_chat_log = RichTextLabel.new()
	_lobby_chat_log.bbcode_enabled = false
	_lobby_chat_log.scroll_active = true
	_lobby_chat_log.fit_content = false
	_lobby_chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_lobby_chat_log)

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 6)
	root.add_child(input_row)

	_lobby_chat_input = LineEdit.new()
	_lobby_chat_input.placeholder_text = "Type message..."
	_lobby_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_chat_input.text_submitted.connect(_on_lobby_chat_submit)
	_lobby_chat_input.focus_entered.connect(_on_lobby_chat_focus_entered)
	input_row.add_child(_lobby_chat_input)

	var send_btn := Button.new()
	send_btn.text = "Send"
	send_btn.pressed.connect(_on_lobby_chat_send_pressed)
	input_row.add_child(send_btn)

	_lobby_chat_peer_names[multiplayer.get_unique_id()] = global.gamertag
	multiplayer.peer_connected.connect(_on_lobby_peer_connected)
	multiplayer.peer_disconnected.connect(_on_lobby_peer_disconnected)
	if multiplayer.is_server():
		_append_chat_line("[System] You are hosting this lobby.")
	else:
		_append_chat_line("[System] Connected to lobby.")
		rpc_id(1, "rpc_register_chat_name", global.gamertag)
	_lobby_chat_focus_locked = false
	_chat_has_unread = false
	_update_edge_nav_selection()

func _on_lobby_peer_connected(id: int) -> void:
	_append_chat_line("[System] Peer %d connected." % id)

func _on_lobby_peer_disconnected(id: int) -> void:
	var peer_name := String(_lobby_chat_peer_names.get(id, "Peer %d" % id))
	_lobby_chat_peer_names.erase(id)
	_append_chat_line("[System] %s disconnected." % peer_name)

func _append_chat_line(line: String) -> void:
	if _lobby_chat_log == null:
		return
	if _lobby_chat_log.text.is_empty():
		_lobby_chat_log.text = line
	else:
		_lobby_chat_log.text += "\n" + line
	_lobby_chat_log.scroll_to_line(maxi(0, _lobby_chat_log.get_line_count() - 1))

func _is_lobby_chat_open() -> bool:
	return _lobby_chat_panel != null and is_instance_valid(_lobby_chat_panel) and _lobby_chat_panel.visible

func _open_lobby_chat_panel() -> void:
	if _lobby_chat_panel == null or not is_instance_valid(_lobby_chat_panel):
		return
	_lobby_chat_panel.visible = true
	_chat_has_unread = false
	if _lobby_chat_input != null and is_instance_valid(_lobby_chat_input):
		_lobby_chat_input.grab_focus()
		_lobby_chat_focus_locked = true
	_update_edge_nav_selection()

func _on_lobby_chat_send_pressed() -> void:
	_submit_lobby_chat_from_input()

func _on_lobby_chat_submit(_text: String) -> void:
	_submit_lobby_chat_from_input()

func _submit_lobby_chat_from_input() -> void:
	if _lobby_chat_input == null:
		return
	var message := _lobby_chat_input.text.strip_edges()
	if message.is_empty():
		return
	if message.length() > 220:
		message = message.substr(0, 220)
	_lobby_chat_input.text = ""
	if not multiplayer.has_multiplayer_peer():
		_append_chat_line("%s: %s" % [global.gamertag, message])
		return
	if multiplayer.is_server():
		var sender := global.gamertag if not global.gamertag.is_empty() else "Host"
		rpc("rpc_receive_lobby_chat", sender, message)
	else:
		rpc_id(1, "rpc_submit_lobby_chat", message)

func _on_lobby_chat_close_pressed() -> void:
	_close_lobby_chat_panel()

func _on_lobby_chat_focus_entered() -> void:
	_lobby_chat_focus_locked = true

func _close_lobby_chat_panel() -> void:
	_lobby_chat_focus_locked = false
	if _lobby_chat_input != null and is_instance_valid(_lobby_chat_input):
		_lobby_chat_input.release_focus()
	if _lobby_chat_panel != null and is_instance_valid(_lobby_chat_panel):
		_lobby_chat_panel.visible = false
	_update_edge_nav_selection()

@rpc("any_peer", "reliable")
func rpc_register_chat_name(player_name: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var cleaned := player_name.strip_edges()
	if cleaned.is_empty():
		cleaned = "Peer %d" % sender_id
	_lobby_chat_peer_names[sender_id] = cleaned
	rpc("rpc_receive_lobby_chat", "System", "%s joined the lobby." % cleaned)

@rpc("any_peer", "reliable")
func rpc_submit_lobby_chat(message: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var sender_name := String(_lobby_chat_peer_names.get(sender_id, "Peer %d" % sender_id))
	var cleaned := message.strip_edges()
	if cleaned.is_empty():
		return
	if cleaned.length() > 220:
		cleaned = cleaned.substr(0, 220)
	rpc("rpc_receive_lobby_chat", sender_name, cleaned)

@rpc("authority", "call_local", "reliable")
func rpc_receive_lobby_chat(sender: String, message: String) -> void:
	_append_chat_line("%s: %s" % [sender, message])
	if not _is_lobby_chat_open() and sender != global.gamertag and sender != "System":
		_chat_has_unread = true
		_update_edge_nav_selection()

func _exit_tree() -> void:
	_save_persistent_state()

func _physics_process(delta: float) -> void:
	_update_playtime_counter(delta)
	_update_ui_palette_motion(delta)
	_update_atmosphere_overlay()
	_update_class_timers(delta)
	_update_wither_rune_effects()
	queue_redraw()
	_check_level4_tutorial_unlock()
	if not _tutorial_prompt_active and not _death_cutscene_active:
		_consume_queued_tutorial_prompt()
	if not alive:
		return
	if _has_modal_menu_open() or _lobby_chat_focus_locked:
		velocity = Vector2.ZERO
		return

	_update_ult_buffs()

	_handle_dash_input()
	if is_dashing:
		velocity = dash_velocity
		_is_sprinting = false
	else:
		_handle_player_movement(delta)

	move_and_slide()
	_update_mage_projectiles(delta)

	if attack_window_open:
		_apply_attack_hits()

	_handle_attack_input()
	if attack_window_open:
		# Allow hit registration in the exact frame attack starts.
		_apply_attack_hits()
	_update_cooldown_ui()

func _make_key_event(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	return event

func _make_mouse_button_event(button_index: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	return event

func _get_default_action_events(action: StringName) -> Array[InputEvent]:
	match String(action):
		"move_left":
			return [_make_key_event(KEY_A)]
		"move_right":
			return [_make_key_event(KEY_D)]
		"move_up":
			return [_make_key_event(KEY_W)]
		"move_down":
			return [_make_key_event(KEY_S)]
		"attack":
			return [_make_mouse_button_event(MOUSE_BUTTON_LEFT), _make_key_event(KEY_SPACE)]
		"sprint":
			return [_make_key_event(KEY_CTRL)]
		"dash":
			return [_make_key_event(KEY_SHIFT)]
		"class_skill":
			return [_make_key_event(KEY_H)]
		"lock_ability":
			return [_make_key_event(KEY_L)]
		"spin_attack":
			return [_make_key_event(KEY_F)]
		"slime_army":
			return [_make_key_event(KEY_J)]
		"trial_potion":
			return [_make_key_event(KEY_P)]
		"menu_skill_tree":
			return [_make_key_event(KEY_E)]
		"menu_slayer":
			return [_make_key_event(KEY_U)]
		"menu_inventory":
			return [_make_key_event(KEY_I)]
		"menu_system":
			return [_make_key_event(KEY_O)]
		"menu_tutorial":
			return [_make_key_event(KEY_F1)]
		"menu_close":
			return [_make_key_event(KEY_ESCAPE)]
		"hud_nav_prev":
			return [_make_key_event(KEY_LEFT), _make_key_event(KEY_UP)]
		"hud_nav_next":
			return [_make_key_event(KEY_RIGHT), _make_key_event(KEY_DOWN)]
		"hud_nav_activate":
			return [_make_key_event(KEY_ENTER), _make_key_event(KEY_KP_ENTER)]
		"skilltree_toggle_stats":
			return [_make_key_event(KEY_T)]
		_:
			return []

func _ensure_input_actions() -> void:
	for action in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		if InputMap.action_get_events(action).is_empty():
			var defaults := _get_default_action_events(action)
			for event in defaults:
				InputMap.action_add_event(action, event)

func _handle_player_movement(delta: float) -> void:
	if attack_in_progress:
		velocity = Vector2.ZERO
		_update_stamina_state(delta, false, false)
		return

	var direction := _get_movement_input()
	if direction == Vector2.ZERO:
		velocity = Vector2.ZERO
		_play_anim(0)
		_update_stamina_state(delta, Input.is_action_pressed(&"sprint"), false)
		return

	if abs(direction.x) > abs(direction.y):
		current_dir = "right" if direction.x > 0 else "left"
	else:
		current_dir = "down" if direction.y > 0 else "up"

	var wants_sprint := Input.is_action_pressed(&"sprint")
	_update_stamina_state(delta, wants_sprint, true)
	var sprint_multiplier := SPRINT_SPEED_MULTIPLIER if _is_sprinting else 1.0
	var target_speed := minf(PLAYER_MAX_SPEED, _get_effective_speed() * sprint_multiplier)
	velocity = direction.normalized() * target_speed
	_play_anim(1)

func _update_stamina_state(delta: float, wants_sprint: bool, has_movement: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var stamina_max := _get_effective_stamina_max()
	var can_sprint := wants_sprint and has_movement and not is_dashing and not attack_in_progress and current_stamina > 0.0
	_is_sprinting = can_sprint
	if _is_sprinting:
		current_stamina = maxf(0.0, current_stamina - (STAMINA_DRAIN_PER_SECOND * delta))
		_stamina_regen_block_until = now + STAMINA_REGEN_DELAY
		if current_stamina <= 0.01:
			current_stamina = 0.0
			_is_sprinting = false
	else:
		if now >= _stamina_regen_block_until:
			current_stamina = minf(stamina_max, current_stamina + (STAMINA_REGEN_PER_SECOND * delta))
	_update_stamina_bar()

func _handle_dash_input() -> void:
	if not can_dash or is_dashing or attack_in_progress:
		return
	if not Input.is_action_just_pressed(&"dash"):
		return

	var direction := _get_movement_input()
	if direction == Vector2.ZERO:
		match current_dir:
			"right": direction = Vector2.RIGHT
			"left": direction = Vector2.LEFT
			"up": direction = Vector2.UP
			_:
				direction = Vector2.DOWN

	if _perform_wither_warp(direction):
		_apply_dash_ult_buffs()
		return

	is_dashing = true
	can_dash = false
	dash_velocity = direction.normalized() * minf(PLAYER_MAX_SPEED, _get_effective_speed() * 2.35)
	_dash_duration_timer.start()
	_dash_cooldown_timer.start()
	_apply_dash_ult_buffs()

func _handle_attack_input() -> void:
	if attack_in_progress or is_dashing:
		return
	if not Input.is_action_just_pressed(&"attack"):
		return
	if not _attack_cooldown.is_stopped():
		return

	attack_in_progress = true
	attack_window_open = true
	_attacked_in_swing.clear()
	_play_attack_anim()
	_attack_window_timer.wait_time = _get_effective_attack_window()
	_attack_cooldown.wait_time = _get_effective_attack_cooldown()
	_attack_window_timer.start()
	_attack_cooldown.start()
	_on_primary_attack_started()

func _get_movement_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")

func _setup_atmosphere_overlay() -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	_atmo_layer = CanvasLayer.new()
	_atmo_layer.name = "AtmosphereLayer"
	_atmo_layer.layer = 0

	_atmo_rect = ColorRect.new()
	_atmo_rect.name = "AtmosphereRect"
	_atmo_rect.anchor_left = 0.0
	_atmo_rect.anchor_top = 0.0
	_atmo_rect.anchor_right = 1.0
	_atmo_rect.anchor_bottom = 1.0
	_atmo_rect.offset_left = 0.0
	_atmo_rect.offset_top = 0.0
	_atmo_rect.offset_right = 0.0
	_atmo_rect.offset_bottom = 0.0
	_atmo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atmo_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	_atmo_layer.add_child(_atmo_rect)
	call_deferred("_attach_atmosphere_layer", scene_root)

	var shader := load(ATMOSPHERE_SHADER_PATH) as Shader
	if shader == null:
		return
	_atmo_material = ShaderMaterial.new()
	_atmo_material.shader = shader
	_atmo_rect.material = _atmo_material
	_update_atmosphere_rect_size(get_viewport().get_visible_rect().size)
	_update_atmosphere_overlay()

func _attach_atmosphere_layer(scene_root: Node) -> void:
	if scene_root == null or not is_instance_valid(scene_root):
		return
	if _atmo_layer == null or not is_instance_valid(_atmo_layer):
		return
	if _atmo_layer.get_parent() != null:
		return
	scene_root.add_child(_atmo_layer)

func _update_atmosphere_rect_size(_vp_size: Vector2) -> void:
	if _atmo_rect == null or not is_instance_valid(_atmo_rect):
		return
	_atmo_rect.offset_left = 0.0
	_atmo_rect.offset_top = 0.0
	_atmo_rect.offset_right = 0.0
	_atmo_rect.offset_bottom = 0.0

func _update_atmosphere_overlay() -> void:
	if _atmo_material == null:
		return
	var viewport_node := get_viewport()
	if viewport_node == null:
		return
	var vp_size := viewport_node.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var canvas_pos := viewport_node.get_canvas_transform() * global_position
	var player_uv := Vector2(canvas_pos.x / vp_size.x, canvas_pos.y / vp_size.y)
	player_uv.x = clampf(player_uv.x, -0.3, 1.3)
	player_uv.y = clampf(player_uv.y, -0.3, 1.3)
	_atmo_material.set_shader_parameter("player_screen_uv", player_uv)

func _is_class(class_id_text: String) -> bool:
	return player_class_id == class_id_text

func _is_in_combat_now() -> bool:
	return (Time.get_ticks_msec() / 1000.0) - _last_combat_timestamp < 3.0

func _get_berserk_damage_multiplier() -> float:
	var level_float := float(level)
	var five_bonus: float = 1.0 + (0.10 * floor(level_float / 5.0))
	return BERSERK_BASE_MULT * (1.0 + (0.01 * level_float)) * five_bonus

func _on_primary_attack_started() -> void:
	_trigger_wither_runes_on_attack(_get_facing_direction())
	if _is_class("mage"):
		_spawn_mage_attack_pattern()

func _spawn_mage_attack_pattern() -> void:
	var direction := _get_facing_direction()
	_spawn_mage_projectile(Color(0.32, 0.76, 1.0, 1.0), direction, 1.0, false)
	if level >= 2 and _rng_local.randf() <= MAGE_COLOR_CHANCE:
		_spawn_mage_projectile(Color(1.0, 0.90, 0.24, 1.0), direction, MAGE_PROJECTILE_DAMAGE_MULT, true)
	var extra_count := 0
	if level >= 10:
		extra_count = 1 + int(floor(float(level - 10) / 5.0))
	for i in range(extra_count):
		if _rng_local.randf() > MAGE_COLOR_CHANCE:
			continue
		var color: Color = MAGE_EXTRA_COLOR_SEQUENCE[i % MAGE_EXTRA_COLOR_SEQUENCE.size()]
		_spawn_mage_projectile(color, direction, 1.0, false)

func _spawn_mage_projectile(color: Color, direction: Vector2, damage_mult: float, yellow_cone: bool) -> void:
	var node := Node2D.new()
	node.position = global_position + (direction.normalized() * 20.0)
	var visual := Polygon2D.new()
	visual.polygon = _make_circle_polygon(MAGE_PROJECTILE_RADIUS, 20)
	visual.color = color
	node.add_child(visual)
	get_tree().current_scene.add_child(node)
	_mage_projectiles.append({
		"node": node,
		"dir": direction.normalized(),
		"damage_mult": damage_mult,
		"life": 0.9,
		"yellow_cone": yellow_cone,
		"hit_ids": {},
	})

func _make_circle_polygon(radius_value: float, points_count: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(points_count):
		var a := TAU * float(i) / float(points_count)
		result.append(Vector2(cos(a), sin(a)) * radius_value)
	return result

func _get_facing_direction() -> Vector2:
	match current_dir:
		"left":
			return Vector2.LEFT
		"right":
			return Vector2.RIGHT
		"up":
			return Vector2.UP
		_:
			return Vector2.DOWN

func _iter_enemy_targets() -> Array[Node2D]:
	var now := Time.get_ticks_msec() / 1000.0
	if now >= _enemy_targets_cache_until:
		_refresh_enemy_targets_cache()
		_enemy_targets_cache_until = now + ENEMY_TARGET_CACHE_INTERVAL
	return _enemy_targets_cache

func _refresh_enemy_targets_cache() -> void:
	_enemy_targets_cache.clear()
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if node is Node2D and node.has_method("take_damage"):
			_enemy_targets_cache.append(node as Node2D)
	if not _enemy_targets_cache.is_empty():
		return
	var root := get_tree().current_scene
	if root == null:
		return
	for child in root.get_children():
		_collect_enemy_nodes_recursive(child, _enemy_targets_cache)

func _collect_enemy_nodes_recursive(node: Node, result: Array[Node2D]) -> void:
	if node is Node2D and node.has_method("take_damage") and node.has_method("get_team"):
		var team: Variant = node.get_team()
		if team != &"player" and team != &"neutral":
			result.append(node as Node2D)
	for child in node.get_children():
		_collect_enemy_nodes_recursive(child, result)

func _update_mage_projectiles(delta: float) -> void:
	if _mage_projectiles.is_empty():
		return
	for i in range(_mage_projectiles.size() - 1, -1, -1):
		var proj := _mage_projectiles[i]
		var node := proj["node"] as Node2D
		if node == null or not is_instance_valid(node):
			_mage_projectiles.remove_at(i)
			continue
		proj["life"] = float(proj["life"]) - delta
		node.position += (proj["dir"] as Vector2) * MAGE_PROJECTILE_SPEED * delta
		var hit_target: Node2D = null
		for target in _iter_enemy_targets():
			if target == null or not is_instance_valid(target):
				continue
			if target.global_position.distance_to(node.global_position) <= MAGE_PROJECTILE_RADIUS + 10.0:
				hit_target = target
				break
		if hit_target != null:
			var payload := make_damage_payload(hit_target, 0, 0.0)
			payload["base_damage"] = maxi(1, int(round(float(payload["base_damage"]) * float(proj["damage_mult"]))))
			payload["allow_ferocity"] = false
			_apply_damage_payload_with_ferocity(hit_target, payload)
			if bool(proj["yellow_cone"]):
				_apply_mage_yellow_cone(node.global_position, proj["dir"] as Vector2, payload["base_damage"])
			node.queue_free()
			_mage_projectiles.remove_at(i)
			continue
		if float(proj["life"]) <= 0.0:
			node.queue_free()
			_mage_projectiles.remove_at(i)
			continue
		_mage_projectiles[i] = proj

func _apply_mage_yellow_cone(origin: Vector2, direction: Vector2, base_damage: int) -> void:
	var half_angle := deg_to_rad(MAGE_YELLOW_CONE_DEGREES * 0.5)
	for target in _iter_enemy_targets():
		if target == null or not is_instance_valid(target):
			continue
		var to_target := target.global_position - origin
		if to_target.length() > MAGE_YELLOW_CONE_RANGE:
			continue
		if absf(direction.angle_to(to_target.normalized())) > half_angle:
			continue
		var payload := make_damage_payload(target, 0, 0.0)
		payload["base_damage"] = maxi(1, int(round(float(base_damage) * MAGE_PROJECTILE_DAMAGE_MULT)))
		payload["allow_ferocity"] = false
		_apply_damage_payload_with_ferocity(target, payload)

func _trigger_class_skill() -> void:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		rpc_id(1, "rpc_request_class_skill")
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _class_skill_cooldown_until:
		return
	if _is_class("healer"):
		_apply_healer_skill()
		_class_skill_cooldown_until = now + CLASS_SKILL_COOLDOWN
	elif _is_class("tank"):
		_tank_aura_active = not _tank_aura_active
		_class_skill_cooldown_until = now + 0.5
		queue_redraw()

func _trigger_lock_ability() -> void:
	if _has_modal_menu_open():
		return
	if not _has_lock_ability_unlocked():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _lock_ability_cooldown_until:
		return
	if _apply_lock_ability():
		_lock_ability_cooldown_until = now + LOCK_ABILITY_COOLDOWN
		_update_cooldown_ui()

func _has_lock_ability_unlocked() -> bool:
	return defense_skill_level >= SKILL_MAX_LEVEL

func _node_has_property(node: Object, property_name: String) -> bool:
	for entry in node.get_property_list():
		if String(entry.get("name", "")) == property_name:
			return true
	return false

func _has_modal_menu_open() -> bool:
	return _skill_tree_open or _slayer_menu_open or _inventory_menu_open or _settings_menu_open or _tutorial_menu_open or _math_menu_open or _swordsmaster_trade_open or _slime_army_cutscene_active

func _apply_lock_ability() -> bool:
	var pulled_targets := 0
	for target in _iter_enemy_targets():
		if target == null or not is_instance_valid(target):
			continue
		if target.global_position.distance_to(global_position) > LOCK_ABILITY_RADIUS:
			continue
		if _node_has_property(target, "player"):
			target.set("player", self)
			pulled_targets += 1
		if _node_has_property(target, "player_in_attack_zone"):
			target.set("player_in_attack_zone", false)
	if pulled_targets > 0 and _feedback_label != null:
		_feedback_label.text = "Lock Ability: %d enemies pulled in" % pulled_targets
	return pulled_targets > 0

func _refresh_attack_hitbox_range() -> void:
	if _player_hitbox == null:
		return
	var shape_node := _player_hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null or shape_node.shape == null:
		return
	var range_bonus := _get_capped_attack_range_bonus()
	if shape_node.shape is CircleShape2D:
		var circle := shape_node.shape as CircleShape2D
		if _player_hitbox_base_circle_radius < 0.0:
			_player_hitbox_base_circle_radius = circle.radius
		circle.radius = maxf(8.0, _player_hitbox_base_circle_radius + range_bonus)
	elif shape_node.shape is RectangleShape2D:
		var rectangle := shape_node.shape as RectangleShape2D
		if _player_hitbox_base_rect_size == Vector2.ZERO:
			_player_hitbox_base_rect_size = rectangle.size
		rectangle.size = Vector2(
			maxf(8.0, _player_hitbox_base_rect_size.x + (range_bonus * 2.0)),
			maxf(8.0, _player_hitbox_base_rect_size.y + (range_bonus * 2.0))
		)
	elif shape_node.shape is CapsuleShape2D:
		var capsule := shape_node.shape as CapsuleShape2D
		if _player_hitbox_base_capsule_radius < 0.0:
			_player_hitbox_base_capsule_radius = capsule.radius
			_player_hitbox_base_capsule_height = capsule.height
		capsule.radius = maxf(6.0, _player_hitbox_base_capsule_radius + (range_bonus * 0.5))
		capsule.height = maxf(12.0, _player_hitbox_base_capsule_height + range_bonus)

func _get_player_attack_radius() -> float:
	if _player_hitbox == null:
		return STARTER_ATTACK_RADIUS + _get_capped_attack_range_bonus()
	var shape_node := _player_hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null or shape_node.shape == null:
		return STARTER_ATTACK_RADIUS + _get_capped_attack_range_bonus()
	if shape_node.shape is CircleShape2D:
		return minf((shape_node.shape as CircleShape2D).radius, NORMAL_SLIME_CIRCLE_RADIUS)
	if shape_node.shape is RectangleShape2D:
		return minf(maxf((shape_node.shape as RectangleShape2D).size.x, (shape_node.shape as RectangleShape2D).size.y) * 0.5, NORMAL_SLIME_CIRCLE_RADIUS)
	if shape_node.shape is CapsuleShape2D:
		var capsule := shape_node.shape as CapsuleShape2D
		return minf(capsule.radius + (capsule.height * 0.5), NORMAL_SLIME_CIRCLE_RADIUS)
	return STARTER_ATTACK_RADIUS + _get_capped_attack_range_bonus()

func _get_capped_attack_range_bonus() -> float:
	if not _is_class("berserk"):
		return 0.0
	var max_bonus := NORMAL_SLIME_CIRCLE_RADIUS - STARTER_ATTACK_RADIUS
	return clampf(_inventory_range_bonus, 0.0, max_bonus)

func _get_target_hit_radius(target: Node2D) -> float:
	if target == null:
		return 14.0
	var shape_node := target.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape != null:
		if shape_node.shape is CircleShape2D:
			return (shape_node.shape as CircleShape2D).radius
		if shape_node.shape is RectangleShape2D:
			var rectangle := shape_node.shape as RectangleShape2D
			return maxf(rectangle.size.x, rectangle.size.y) * 0.5
		if shape_node.shape is CapsuleShape2D:
			var capsule := shape_node.shape as CapsuleShape2D
			return capsule.radius + (capsule.height * 0.5)
	var hitbox := target.get_node_or_null("enemy_hitbox") as Area2D
	if hitbox != null:
		var hitbox_shape := hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if hitbox_shape != null and hitbox_shape.shape is CircleShape2D:
			return (hitbox_shape.shape as CircleShape2D).radius
	return 14.0

func _get_spin_attack_radius() -> float:
	var uncapped_radius := (_get_player_attack_radius() * 0.5) + (float(level) * 0.01)
	return minf(uncapped_radius, NORMAL_SLIME_CIRCLE_RADIUS)

func _trigger_spin_attack() -> void:
	if _has_modal_menu_open():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _spin_attack_cooldown_until:
		return
	_spin_attack_cooldown_until = now + SPIN_ATTACK_COOLDOWN
	_play_attack_anim()
	_trigger_wither_runes_on_attack(_get_facing_direction())
	var radius := _get_spin_attack_radius()
	var hits := 0
	for target in _iter_enemy_targets():
		if target == null or not is_instance_valid(target):
			continue
		if not (target is Node2D):
			continue
		var target_node := target as Node2D
		var effective_radius := radius + _get_target_hit_radius(target_node) + 6.0
		if target_node.global_position.distance_to(global_position) > effective_radius:
			continue
		var payload := make_damage_payload(target_node, 0, 0.0)
		payload["allow_ferocity"] = false
		_apply_damage_payload_with_ferocity(target_node, payload)
		hits += 1
	if _feedback_label != null:
		_feedback_label.text = "Spin attack hit %d enemies" % hits if hits > 0 else "Spin attack whiffed"
	_update_cooldown_ui()

@rpc("any_peer", "reliable")
func rpc_request_class_skill() -> void:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return
	_trigger_class_skill()

@rpc("authority", "reliable")
func rpc_spawn_mage_projectile(_origin: Vector2, _direction: Vector2, _color: Color) -> void:
	# Hook for future replicated visuals.
	pass

@rpc("authority", "reliable")
func rpc_apply_heal_aura(_origin: Vector2, _radius: float) -> void:
	# Hook for future replicated visuals/effects.
	pass

@rpc("authority", "reliable")
func rpc_set_tank_aura_active(_active: bool) -> void:
	# Hook for future sync.
	pass

@rpc("authority", "reliable")
func rpc_apply_tank_redirect(_amount: int) -> void:
	# Hook for future sync.
	pass

func _draw() -> void:
	if _is_class("tank") and _tank_aura_active:
		draw_arc(Vector2.ZERO, CLASS_TANK_AURA_RADIUS, 0.0, TAU, 96, Color(0.28, 0.76, 1.0, 0.65), 3.0, true)
	if _is_class("healer") and _healer_circle_active_until > (Time.get_ticks_msec() / 1000.0):
		draw_circle(Vector2.ZERO, CLASS_HEAL_RADIUS, Color(0.18, 0.86, 0.26, 0.16))
		draw_arc(Vector2.ZERO, CLASS_HEAL_RADIUS, 0.0, TAU, 96, Color(0.34, 1.0, 0.44, 0.78), 4.0, true)

func _iter_allied_players() -> Array[Node2D]:
	var players: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("player"):
		if node == null or not is_instance_valid(node):
			continue
		if not (node is Node2D):
			continue
		if not node.has_method("get_team") or node.get_team() != &"player":
			continue
		players.append(node as Node2D)
	return players

func _iter_allied_summons() -> Array[Node2D]:
	var summons: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("friendly_summon"):
		if node == null or not is_instance_valid(node):
			continue
		if not (node is Node2D):
			continue
		if not node.has_method("get_team") or node.get_team() != &"player":
			continue
		summons.append(node as Node2D)
	return summons

func _iter_healer_circle_targets() -> Array[Node2D]:
	var targets: Array[Node2D] = []
	var seen_ids: Dictionary = {}
	for ally in _iter_allied_players():
		var ally_id := ally.get_instance_id()
		if seen_ids.has(ally_id):
			continue
		seen_ids[ally_id] = true
		targets.append(ally)
	for summon in _iter_allied_summons():
		var summon_id := summon.get_instance_id()
		if seen_ids.has(summon_id):
			continue
		seen_ids[summon_id] = true
		targets.append(summon)
	return targets

func _find_active_tank_guardian() -> Node2D:
	for ally in _iter_allied_players():
		if ally == self:
			continue
		if not ally.has_method("is_tank_guard_active"):
			continue
		if not bool(ally.is_tank_guard_active()):
			continue
		if ally.global_position.distance_to(global_position) > CLASS_TANK_AURA_RADIUS:
			continue
		return ally
	return null

func is_tank_guard_active() -> bool:
	return _is_class("tank") and _tank_aura_active and alive

func get_active_tank_shared_damage_reduction() -> float:
	return _get_tank_damage_reduction() if is_tank_guard_active() else 0.0

func _get_tank_damage_reduction() -> float:
	if not _is_class("tank"):
		return 0.0
	return minf(0.50, 0.30 + (floor(float(level) / 20.0) * 0.01))

func _apply_healer_skill() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_healer_circle_active_until = now + HEALER_CIRCLE_DURATION
	_healer_circle_tick_at = now
	_apply_healer_circle_tick(now)
	queue_redraw()

func _get_healer_circle_heal_ratio() -> float:
	return minf(0.25, 0.02 + (floor(float(level) / 20.0) * 0.01))

func _apply_healer_circle_tick(now: float) -> void:
	var heal_ratio := _get_healer_circle_heal_ratio()
	for ally in _iter_healer_circle_targets():
		if ally == null or not is_instance_valid(ally):
			continue
		if ally.global_position.distance_to(global_position) > CLASS_HEAL_RADIUS:
			continue
		if ally.has_method("heal"):
			var ally_max_health := int(ally.get("current_max_health"))
			var heal_amount := maxi(1, int(round(float(ally_max_health) * heal_ratio)))
			ally.heal(heal_amount)
	_healer_circle_tick_at = now + HEALER_CIRCLE_TICK_INTERVAL

func _cleanup_mage_special_summons() -> void:
	for i in range(_mage_special_summons.size() - 1, -1, -1):
		var summon := _mage_special_summons[i]
		if summon == null or not is_instance_valid(summon):
			_mage_special_summons.remove_at(i)

func _try_spawn_mage_special_summon(target: Node2D) -> void:
	if not _is_class("mage"):
		return
	if target == null or not is_instance_valid(target):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _mage_special_summon_cooldown_until:
		return
	_cleanup_mage_special_summons()
	if _mage_special_summons.size() >= MAGE_SPECIAL_SUMMON_LIMIT:
		return
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return
	var slime_instance := FRIENDLY_SLIME_SCENE.instantiate()
	if slime_instance == null or not (slime_instance is Node2D):
		return
	var slime := slime_instance as Node2D
	slime.set_script(FRIENDLY_SLIME_SCRIPT)
	var spawn_direction := (target.global_position - global_position).normalized()
	if spawn_direction.length_squared() <= 0.0001:
		spawn_direction = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
	slime.global_position = global_position + (spawn_direction * 22.0)
	current_scene.add_child(slime)
	if slime.has_method("configure_friendly_slime"):
		slime.configure_friendly_slime(self, level, _mage_special_summons.size(), 1, &"mage_special")
	_mage_special_summons.append(slime)
	_mage_special_summon_cooldown_until = now + MAGE_SPECIAL_SUMMON_COOLDOWN

func _apply_healer_random_buffs() -> void:
	var stage := int(level / 5.0)
	if stage <= 0:
		return
	var stats := ["HEALTH", "ATTACK", "DEFENSE", "SPEED", "CRIT"]
	var buff_count := 1
	if level >= 25:
		buff_count = stats.size()
	var amount := 0.05 + (0.003 * float(level))
	for ally in _iter_allied_players():
		if ally.global_position.distance_to(global_position) > CLASS_HEAL_RADIUS:
			continue
		if not ally.has_method("apply_healer_stat_boost"):
			continue
		var shuffled := stats.duplicate()
		shuffled.shuffle()
		for idx in range(mini(buff_count, shuffled.size())):
			ally.apply_healer_stat_boost(shuffled[idx], amount, HEALER_BUFF_DURATION)

func apply_healer_stat_boost(stat_id: String, amount: float, duration: float) -> void:
	_healer_active_buffs.append({
		"stat_id": stat_id,
		"amount": amount,
		"expires_at": (Time.get_ticks_msec() / 1000.0) + duration,
	})
	_recompute_healer_external_bonuses()

func _recompute_healer_external_bonuses() -> void:
	var old_bonuses := _healer_external_bonuses.duplicate()
	for key in _healer_external_bonuses.keys():
		_healer_external_bonuses[key] = 0.0
	var now := Time.get_ticks_msec() / 1000.0
	_healer_active_buffs = _healer_active_buffs.filter(func(entry: Dictionary): return float(entry.get("expires_at", 0.0)) > now)
	for entry in _healer_active_buffs:
		var stat_id := String(entry.get("stat_id", ""))
		if _healer_external_bonuses.has(stat_id):
			_healer_external_bonuses[stat_id] = float(_healer_external_bonuses[stat_id]) + float(entry.get("amount", 0.0))
	if old_bonuses != _healer_external_bonuses:
		_refresh_skill_derived_stats()

func _update_class_timers(_delta: float) -> void:
	if not _healer_active_buffs.is_empty():
		_recompute_healer_external_bonuses()
	var now := Time.get_ticks_msec() / 1000.0
	if _healer_circle_active_until > now:
		if _healer_circle_tick_at <= now:
			_apply_healer_circle_tick(now)
			queue_redraw()
	elif _healer_circle_active_until >= 0.0:
		_healer_circle_active_until = -1.0
		_healer_circle_tick_at = -1.0
		queue_redraw()

func _apply_attack_hits() -> void:
	if _player_hitbox == null:
		return

	# Body overlap path (primary)
	for body in _player_hitbox.get_overlapping_bodies():
		_try_apply_hit_to_target(body)

	# Area overlap path (fallback for enemy hitboxes where body overlap is unreliable)
	for area in _player_hitbox.get_overlapping_areas():
		if area == null:
			continue
		# Avoid huge accidental range from detection_area overlaps.
		if area.name != "enemy_hitbox":
			continue
		var target_owner := area.get_parent()
		_try_apply_hit_to_target(target_owner)

func _try_apply_hit_to_target(target: Node) -> void:
	if target == null or target == self:
		return
	if not target.has_method("take_damage"):
		return
	if target.has_method("get_team") and target.get_team() == team_tag:
		return

	var target_id := target.get_instance_id()
	if _attacked_in_swing.has(target_id):
		return

	var payload := make_damage_payload(target, ATTACK_BONUS_DAMAGE, 0.0)
	_apply_damage_payload_with_ferocity(target, payload)
	_attacked_in_swing[target_id] = true

func _input(event: InputEvent) -> void:
	if _controls_waiting_action != &"":
		if _handle_controls_rebind_capture(event):
			get_viewport().set_input_as_handled()
		return

	if _tutorial_prompt_active:
		var dismiss := false
		if event is InputEventKey:
			var key_event := event as InputEventKey
			dismiss = key_event.pressed and not key_event.echo
		elif event is InputEventMouseButton:
			var mouse_event := event as InputEventMouseButton
			dismiss = mouse_event.pressed
		if dismiss and _tutorial_prompt_can_close:
			_dismiss_tutorial_prompt()
			get_viewport().set_input_as_handled()
			return

	if _lobby_chat_focus_locked:
		if event.is_action_pressed(&"menu_close"):
			_close_lobby_chat_panel()
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey:
		var global_key_event := event as InputEventKey
		if global_key_event.pressed and not global_key_event.echo and global_key_event.keycode == KEY_M and not _has_modal_menu_open():
			_open_math_menu()
			_open_math_school_mode()
			get_viewport().set_input_as_handled()
			return

	if _math_menu_open:
		if event is InputEventKey:
			var math_menu_key := event as InputEventKey
			if math_menu_key.pressed and not math_menu_key.echo and math_menu_key.keycode == KEY_ESCAPE:
				if _math_school_open:
					_close_math_school_mode()
				else:
					_close_math_menu()
				get_viewport().set_input_as_handled()
				return
		return

	if not _is_pressed_non_echo_input(event):
		return

	if not _has_modal_menu_open():
		if event.is_action_pressed(&"hud_nav_prev"):
			_move_edge_nav_selection(-1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"hud_nav_next"):
			_move_edge_nav_selection(1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"hud_nav_activate"):
			_activate_edge_nav_selection()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed(&"class_skill") and not _has_modal_menu_open():
		_trigger_class_skill()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"lock_ability") and not _has_modal_menu_open():
		_trigger_lock_ability()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"spin_attack") and not _has_modal_menu_open():
		_trigger_spin_attack()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"slime_army") and not _has_modal_menu_open():
		_trigger_slime_army()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"trial_potion") and not _has_modal_menu_open():
		_try_use_trial_potion()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_close"):
		if _swordsmaster_trade_open:
			_close_swordsmaster_trade_menu()
			get_viewport().set_input_as_handled()
			return
		if _tutorial_menu_open:
			_close_tutorial_menu()
			get_viewport().set_input_as_handled()
			return
		if _settings_menu_open:
			_close_settings_menu()
			get_viewport().set_input_as_handled()
			return
		if _inventory_menu_open:
			_close_inventory_menu()
			get_viewport().set_input_as_handled()
			return
		if _slayer_menu_open:
			_close_slayer_menu()
			get_viewport().set_input_as_handled()
			return
		if _skill_tree_open:
			_close_skill_tree()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed(&"menu_skill_tree"):
		if _swordsmaster_trade_open:
			_close_swordsmaster_trade_menu()
		if _settings_menu_open:
			_close_settings_menu()
		if _tutorial_menu_open:
			_close_tutorial_menu()
		if _slayer_menu_open:
			_close_slayer_menu()
			get_viewport().set_input_as_handled()
			return
		if _inventory_menu_open:
			_close_inventory_menu()
			get_viewport().set_input_as_handled()
			return
		if _skill_tree_open:
			_close_skill_tree()
		else:
			_open_skill_tree()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_slayer"):
		if _swordsmaster_trade_open:
			_close_swordsmaster_trade_menu()
		if _settings_menu_open:
			_close_settings_menu()
		if _tutorial_menu_open:
			_close_tutorial_menu()
		if _skill_tree_open:
			_close_skill_tree()
		if _inventory_menu_open:
			_close_inventory_menu()
		if _slayer_menu_open:
			_close_slayer_menu()
		else:
			_open_slayer_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_inventory"):
		if _swordsmaster_trade_open:
			_close_swordsmaster_trade_menu()
		if _settings_menu_open:
			_close_settings_menu()
		if _tutorial_menu_open:
			_close_tutorial_menu()
		if _skill_tree_open:
			_close_skill_tree()
		if _slayer_menu_open:
			_close_slayer_menu()
		if _inventory_menu_open:
			_close_inventory_menu()
		else:
			_open_inventory_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_system"):
		if _swordsmaster_trade_open:
			_close_swordsmaster_trade_menu()
		if _tutorial_menu_open:
			_close_tutorial_menu()
		if _settings_menu_open:
			_close_settings_menu()
		else:
			if _skill_tree_open:
				_close_skill_tree()
			if _slayer_menu_open:
				_close_slayer_menu()
			if _inventory_menu_open:
				_close_inventory_menu()
			_open_settings_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_tutorial"):
		if _swordsmaster_trade_open:
			_close_swordsmaster_trade_menu()
		if _settings_menu_open:
			_close_settings_menu()
		if _tutorial_menu_open:
			_close_tutorial_menu()
		else:
			if _skill_tree_open:
				_close_skill_tree()
			if _slayer_menu_open:
				_close_slayer_menu()
			if _inventory_menu_open:
				_close_inventory_menu()
			_open_tutorial_menu()
		get_viewport().set_input_as_handled()
		return

	if _skill_tree_open and event.is_action_pressed(&"skilltree_toggle_stats"):
		_skill_tree_show_stats = not _skill_tree_show_stats
		_update_skill_tree_ui()
		get_viewport().set_input_as_handled()

func _is_pressed_non_echo_input(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return key_event.pressed and not key_event.echo
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).pressed
	return false

func _play_anim(movement: int) -> void:
	if not has_node("AnimatedSprite2D"):
		return
	var anim: AnimatedSprite2D = $AnimatedSprite2D
	anim.speed_scale = 1.0

	if current_dir == "right":
		anim.flip_h = false
		anim.play("side_walk" if movement == 1 else "side_idle")
	elif current_dir == "left":
		anim.flip_h = true
		anim.play("side_walk" if movement == 1 else "side_idle")
	elif current_dir == "down":
		anim.flip_h = false
		anim.play("front_walk" if movement == 1 else "front_idle")
	else:
		anim.flip_h = false
		anim.play("back_walk" if movement == 1 else "back_idle")

func _play_attack_anim() -> void:
	if not has_node("AnimatedSprite2D"):
		return
	var anim: AnimatedSprite2D = $AnimatedSprite2D
	anim.speed_scale = _get_effective_attack_speed_multiplier()
	if current_dir == "right":
		anim.flip_h = false
		anim.play("side_attack")
	elif current_dir == "left":
		anim.flip_h = true
		anim.play("side_attack")
	elif current_dir == "down":
		anim.play("front_attack")
	else:
		anim.play("back_attack")

func _on_dash_duration_timeout() -> void:
	is_dashing = false
	dash_velocity = Vector2.ZERO

func _on_dash_cooldown_timeout() -> void:
	can_dash = true

func _on_attack_window_timeout() -> void:
	attack_window_open = false
	attack_in_progress = false
	if has_node("AnimatedSprite2D"):
		var anim: AnimatedSprite2D = $AnimatedSprite2D
		anim.speed_scale = 1.0

func _on_attack_cooldown_timeout() -> void:
	# Marker only used for UI readiness. Timer state drives availability.
	pass

func _on_deal_attack_timer_timeout() -> void:
	# Scene compatibility hook; attack window is driven by runtime timer connection.
	pass

func _on_player_hitbox_body_entered(_body: Node2D) -> void:
	# Damage application is handled by attack-window overlap scans.
	pass

func _on_player_hitbox_body_exited(_body: Node2D) -> void:
	pass

func _on_regen_timeout() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var out_of_combat := (now - _last_combat_timestamp) >= REGEN_COMBAT_LOCKOUT
	if alive and out_of_combat and current_health > 0 and current_health < current_max_health:
		heal(_get_effective_regen_amount())

func _on_died(_killer: Node) -> void:
	if await _try_slime_ring_revive():
		return
	if _death_cutscene_active:
		return
	if global.slime_slayer_in_progress or global.slime_slayer_pending_spawn:
		global.fail_slime_slayer_run()
	_death_cutscene_active = true
	if _skill_tree_open:
		_close_skill_tree()
	if _slayer_menu_open:
		_close_slayer_menu()
	if _inventory_menu_open:
		_close_inventory_menu()
	if _settings_menu_open:
		_close_settings_menu()
	if _tutorial_menu_open:
		_close_tutorial_menu()
	if _swordsmaster_trade_open:
		_close_swordsmaster_trade_menu()
	_set_edge_nav_visible(false)
	if has_node("AnimatedSprite2D") and $AnimatedSprite2D.sprite_frames.has_animation("death"):
		$AnimatedSprite2D.play("death")
	velocity = Vector2.ZERO
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	if _player_hitbox != null:
		_player_hitbox.monitoring = false
	visible = false
	_save_persistent_state()
	get_tree().paused = true
	var cutscene := DEATH_CUTSCENE_SCRIPT.new()
	_death_cutscene = cutscene
	if cutscene.has_signal("finished"):
		cutscene.finished.connect(_on_death_cutscene_finished)
	get_tree().root.add_child(cutscene)

func _try_slime_ring_revive() -> bool:
	if not _has_slime_summon_ring_equipped():
		return false
	if _rng.randf() >= SLIME_RING_REVIVE_CHANCE:
		return false
	await _play_slime_army_cutscene()
	alive = true
	current_health = current_max_health
	current_stamina = _get_effective_stamina_max()
	velocity = Vector2.ZERO
	can_take_damage = false
	if _invuln_timer != null:
		_invuln_timer.wait_time = maxf(invulnerability_duration, 1.0)
		_invuln_timer.start()
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", false)
	if _player_hitbox != null:
		_player_hitbox.monitoring = true
	visible = true
	_update_healthbar(false)
	_update_stamina_bar()
	emit_signal("health_changed", current_health, current_max_health)
	_play_anim(0)
	_spawn_slime_army(_get_level_based_slime_army_summon_count())
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "The Slime Summon Ring saved you"
	return true

func _on_death_cutscene_finished() -> void:
	get_tree().paused = false
	if _death_cutscene != null and is_instance_valid(_death_cutscene):
		_death_cutscene.queue_free()
	_death_cutscene = null
	_death_cutscene_active = false
	current_health = current_max_health
	current_stamina = _get_effective_stamina_max()
	_is_sprinting = false
	_update_stamina_bar()
	_last_combat_timestamp = -1000.0
	_save_persistent_state()
	global.pending_respawn_death_prompt = true
	if _is_dungeon_scene_active():
		var floor_value := maxi(1, global.dungeon1_etage_floor)
		global.queue_tutorial_text("Game Over\nFloor %d so far." % floor_value)
	else:
		global.queue_tutorial_text("You died... but somehow you can still read this.")
	_reload_scene_after_death_prompt()

func _is_dungeon_scene_active() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var scene_path := String(scene.scene_file_path).to_lower()
	return scene_path.find("dungeon_1") != -1

func _reload_scene_after_death_prompt() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _update_healthbar(_in_combat: bool) -> void:
	if has_node("healthbar"):
		$healthbar.max_value = current_max_health
		$healthbar.value = current_health
		$healthbar.visible = false

func player() -> void:
	pass

func _setup_hud() -> void:
	_floor_reward_rng.randomize()
	_hud_root = CanvasLayer.new()
	_hud_root.name = "HUD"
	add_child(_hud_root)

	_brightness_overlay = ColorRect.new()
	_brightness_overlay.name = "BrightnessOverlay"
	_brightness_overlay.anchor_left = 0.0
	_brightness_overlay.anchor_top = 0.0
	_brightness_overlay.anchor_right = 1.0
	_brightness_overlay.anchor_bottom = 1.0
	_brightness_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brightness_overlay.visible = false
	_hud_root.add_child(_brightness_overlay)

	_hud_panel = PanelContainer.new()
	_hud_root.add_child(_hud_panel)
	var hud_style := StyleBoxFlat.new()
	hud_style.bg_color = Color(0.07, 0.11, 0.09, 0.86)
	hud_style.border_color = Color(0.67, 0.54, 0.38, 0.78)
	hud_style.set_corner_radius_all(14)
	hud_style.set_border_width_all(2)
	hud_style.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	hud_style.shadow_size = 8
	_hud_panel.add_theme_stylebox_override("panel", hud_style)
	_register_ui_style(
		hud_style,
		Color(0.07, 0.11, 0.09, 0.86),
		Color(0.10, 0.15, 0.12, 0.86),
		Color(0.67, 0.54, 0.38, 0.78),
		Color(0.76, 0.61, 0.43, 0.84)
	)

	var frame := MarginContainer.new()
	frame.add_theme_constant_override("margin_left", 8)
	frame.add_theme_constant_override("margin_right", 8)
	frame.add_theme_constant_override("margin_top", 7)
	frame.add_theme_constant_override("margin_bottom", 7)
	_hud_panel.add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	frame.add_child(vbox)

	_level_label = Label.new()
	_level_label.add_theme_font_size_override("font_size", 12)
	_level_label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
	vbox.add_child(_level_label)

	_hp_bar = ProgressBar.new()
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(142, 8)
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.10, 0.14, 0.11, 0.92)
	hp_bg.set_corner_radius_all(8)
	hp_bg.set_border_width_all(1)
	hp_bg.border_color = Color(0.53, 0.41, 0.28, 0.62)
	_hp_bar.add_theme_stylebox_override("background", hp_bg)
	_register_ui_style(
		hp_bg,
		Color(0.10, 0.14, 0.11, 0.92),
		Color(0.12, 0.17, 0.13, 0.92),
		Color(0.53, 0.41, 0.28, 0.62),
		Color(0.61, 0.47, 0.33, 0.66)
	)
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.31, 0.74, 0.40, 0.96)
	hp_fill.set_corner_radius_all(8)
	_hp_bar.add_theme_stylebox_override("fill", hp_fill)
	_register_ui_style(
		hp_fill,
		Color(0.31, 0.74, 0.40, 0.96),
		Color(0.37, 0.80, 0.45, 0.96),
		Color(0.31, 0.74, 0.40, 0.96),
		Color(0.37, 0.80, 0.45, 0.96)
	)
	vbox.add_child(_hp_bar)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.show_percentage = false
	_stamina_bar.custom_minimum_size = Vector2(142, 8)
	var stamina_bg := StyleBoxFlat.new()
	stamina_bg.bg_color = Color(0.10, 0.14, 0.11, 0.92)
	stamina_bg.set_corner_radius_all(8)
	stamina_bg.set_border_width_all(1)
	stamina_bg.border_color = Color(0.53, 0.41, 0.28, 0.62)
	_stamina_bar.add_theme_stylebox_override("background", stamina_bg)
	_register_ui_style(
		stamina_bg,
		Color(0.10, 0.14, 0.11, 0.92),
		Color(0.12, 0.17, 0.13, 0.92),
		Color(0.53, 0.41, 0.28, 0.62),
		Color(0.61, 0.47, 0.33, 0.66)
	)
	var stamina_fill := StyleBoxFlat.new()
	stamina_fill.bg_color = Color(0.71, 0.57, 0.36, 0.96)
	stamina_fill.set_corner_radius_all(8)
	_stamina_bar.add_theme_stylebox_override("fill", stamina_fill)
	_register_ui_style(
		stamina_fill,
		Color(0.71, 0.57, 0.36, 0.96),
		Color(0.78, 0.62, 0.40, 0.96),
		Color(0.71, 0.57, 0.36, 0.96),
		Color(0.78, 0.62, 0.40, 0.96)
	)
	vbox.add_child(_stamina_bar)

	_class_skill_button = Button.new()
	_class_skill_button.text = "H"
	_class_skill_button.custom_minimum_size = Vector2(142, 26)
	var class_btn_style := StyleBoxFlat.new()
	class_btn_style.bg_color = Color(0.13, 0.20, 0.15, 0.92)
	class_btn_style.border_color = Color(0.56, 0.44, 0.31, 0.78)
	class_btn_style.set_border_width_all(1)
	class_btn_style.set_corner_radius_all(8)
	_class_skill_button.add_theme_stylebox_override("normal", class_btn_style)
	_class_skill_button.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
	_class_skill_button.pressed.connect(_trigger_class_skill)
	vbox.add_child(_class_skill_button)

	_hp_label = Label.new()
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hp_label.add_theme_font_size_override("font_size", 9)
	_hp_label.add_theme_color_override("font_color", Color(0.82, 0.90, 0.82, 0.96))
	vbox.add_child(_hp_label)

	_school_mode_hint_label = Label.new()
	_school_mode_hint_label.text = "Press \"M\" for Fokus Mode"
	_school_mode_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_school_mode_hint_label.add_theme_font_size_override("font_size", 8)
	_school_mode_hint_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96, 0.82))
	vbox.add_child(_school_mode_hint_label)

	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = true
	_xp_bar.custom_minimum_size = Vector2(142, 8)
	_xp_bar.visible = false
	vbox.add_child(_xp_bar)

	_stats_label = Label.new()
	vbox.add_child(_stats_label)

	_cooldowns_label = Label.new()
	vbox.add_child(_cooldowns_label)

	_feedback_label = Label.new()
	_feedback_label.text = "Combat: Ready"
	vbox.add_child(_feedback_label)

	_playtime_panel = PanelContainer.new()
	_hud_root.add_child(_playtime_panel)
	var playtime_style := StyleBoxFlat.new()
	playtime_style.bg_color = Color(0.07, 0.11, 0.09, 0.82)
	playtime_style.border_color = Color(0.67, 0.54, 0.38, 0.72)
	playtime_style.set_corner_radius_all(12)
	playtime_style.set_border_width_all(2)
	playtime_style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	playtime_style.shadow_size = 6
	_playtime_panel.add_theme_stylebox_override("panel", playtime_style)
	_register_ui_style(
		playtime_style,
		Color(0.07, 0.11, 0.09, 0.82),
		Color(0.10, 0.15, 0.12, 0.82),
		Color(0.67, 0.54, 0.38, 0.72),
		Color(0.76, 0.61, 0.43, 0.80)
	)
	_playtime_panel.custom_minimum_size = Vector2(188, 34)

	var playtime_margin := MarginContainer.new()
	playtime_margin.add_theme_constant_override("margin_left", 10)
	playtime_margin.add_theme_constant_override("margin_right", 10)
	playtime_margin.add_theme_constant_override("margin_top", 6)
	playtime_margin.add_theme_constant_override("margin_bottom", 6)
	_playtime_panel.add_child(playtime_margin)

	var playtime_row := HBoxContainer.new()
	playtime_row.alignment = BoxContainer.ALIGNMENT_CENTER
	playtime_row.add_theme_constant_override("separation", 8)
	playtime_margin.add_child(playtime_row)

	_playtime_label = Label.new()
	_playtime_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_playtime_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_playtime_label.add_theme_font_size_override("font_size", 14)
	_playtime_label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
	playtime_row.add_child(_playtime_label)
	_update_playtime_label()

	_floor_reward_sound_player = AudioStreamPlayer.new()
	_floor_reward_sound_player.stream = FLOOR_REWARD_GAMBLE_SOUND
	_floor_reward_sound_player.bus = "Master"
	_floor_reward_sound_player.volume_db = -6.0
	_floor_reward_sound_player.max_polyphony = 2
	add_child(_floor_reward_sound_player)

	_setup_floor_reward_overlay()
	_setup_slime_army_cutscene_overlay()

	if global.in_rimuru_trial:
		_hud_panel.custom_minimum_size = Vector2(158, 56)
		_stats_label.visible = false
		_cooldowns_label.visible = false
		_feedback_label.visible = false
		_level_label.add_theme_font_size_override("font_size", 12)
		_hp_bar.custom_minimum_size = Vector2(142, 8)
		_stamina_bar.custom_minimum_size = Vector2(142, 8)
		_xp_bar.custom_minimum_size = Vector2(142, 8)
	else:
		_hud_panel.custom_minimum_size = Vector2(158, 56)
		_stats_label.visible = false
		_cooldowns_label.visible = false
		_feedback_label.visible = false
		_level_label.add_theme_font_size_override("font_size", 12)
		_hp_bar.custom_minimum_size = Vector2(142, 8)
		_stamina_bar.custom_minimum_size = Vector2(142, 8)
		_xp_bar.custom_minimum_size = Vector2(142, 8)

	var viewport := get_viewport()
	if viewport != null:
		var resize_call := Callable(self, "_on_viewport_resized")
		if not viewport.size_changed.is_connected(resize_call):
			viewport.size_changed.connect(resize_call)
	_on_viewport_resized()

	_setup_skill_tree_ui()
	_setup_slayer_menu_ui()
	_setup_inventory_defaults()
	_setup_inventory_ui()
	_setup_settings_menu_ui()
	_setup_tutorial_menu_ui()
	_setup_math_menu_ui()
	_setup_edge_nav_icons()

	_on_health_changed(current_health, current_max_health)
	_on_xp_changed(current_xp, xp_to_next_level, level)
	_update_skill_tree_ui()
	_update_slayer_menu_ui()
	_update_inventory_ui()
	_update_stamina_bar()
	_update_class_skill_button_text()
	_on_viewport_resized()

func _setup_floor_reward_overlay() -> void:
	if _hud_root == null:
		return
	_floor_reward_overlay = ColorRect.new()
	_floor_reward_overlay.visible = false
	_floor_reward_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_floor_reward_overlay.anchor_left = 0.0
	_floor_reward_overlay.anchor_top = 0.0
	_floor_reward_overlay.anchor_right = 1.0
	_floor_reward_overlay.anchor_bottom = 1.0
	_floor_reward_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_floor_reward_overlay)

	var reward_center := CenterContainer.new()
	reward_center.anchor_left = 0.0
	reward_center.anchor_top = 0.0
	reward_center.anchor_right = 1.0
	reward_center.anchor_bottom = 1.0
	_floor_reward_overlay.add_child(reward_center)

	var reward_box := VBoxContainer.new()
	reward_box.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_box.add_theme_constant_override("separation", 10)
	reward_center.add_child(reward_box)

	_floor_reward_subtitle = Label.new()
	_floor_reward_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_floor_reward_subtitle.add_theme_font_size_override("font_size", 22)
	_floor_reward_subtitle.add_theme_color_override("font_color", Color(0.97, 0.92, 0.74, 0.96))
	_floor_reward_subtitle.text = "FLOOR CLEAR REWARD"
	reward_box.add_child(_floor_reward_subtitle)

	_floor_reward_label = Label.new()
	_floor_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_floor_reward_label.add_theme_font_size_override("font_size", 42)
	_floor_reward_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	_floor_reward_label.text = ""
	reward_box.add_child(_floor_reward_label)

func _setup_slime_army_cutscene_overlay() -> void:
	if _hud_root == null:
		return
	_slime_army_cutscene_overlay = ColorRect.new()
	_slime_army_cutscene_overlay.visible = false
	_slime_army_cutscene_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_slime_army_cutscene_overlay.anchor_left = 0.0
	_slime_army_cutscene_overlay.anchor_top = 0.0
	_slime_army_cutscene_overlay.anchor_right = 1.0
	_slime_army_cutscene_overlay.anchor_bottom = 1.0
	_slime_army_cutscene_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_slime_army_cutscene_overlay)

	var root := Control.new()
	root.anchor_left = 0.0
	root.anchor_top = 0.0
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	_slime_army_cutscene_overlay.add_child(root)

	_slime_army_cutscene_blood = Control.new()
	_slime_army_cutscene_blood.anchor_left = 0.0
	_slime_army_cutscene_blood.anchor_top = 0.0
	_slime_army_cutscene_blood.anchor_right = 1.0
	_slime_army_cutscene_blood.anchor_bottom = 1.0
	root.add_child(_slime_army_cutscene_blood)

	for setup in [
		{"size": Vector2(240, 130), "pos": Vector2(140, 94), "rot": -0.34, "color": Color(0.08, 0.42, 0.92, 0.94), "highlight": true, "delay": 0.00},
		{"size": Vector2(188, 110), "pos": Vector2(880, 72), "rot": 0.46, "color": Color(0.06, 0.28, 0.76, 0.90), "highlight": false, "delay": 0.04},
		{"size": Vector2(220, 128), "pos": Vector2(476, 302), "rot": 0.18, "color": Color(0.10, 0.58, 1.00, 0.92), "highlight": true, "delay": 0.08},
		{"size": Vector2(190, 108), "pos": Vector2(1040, 392), "rot": -0.78, "color": Color(0.03, 0.22, 0.68, 0.88), "highlight": false, "delay": 0.12},
		{"size": Vector2(176, 94), "pos": Vector2(232, 488), "rot": 0.92, "color": Color(0.05, 0.34, 0.82, 0.90), "highlight": false, "delay": 0.15},
		{"size": Vector2(146, 86), "pos": Vector2(620, 152), "rot": -0.08, "color": Color(0.18, 0.68, 1.00, 0.86), "highlight": true, "delay": 0.18},
	]:
		_create_cutscene_blood_blob(
			_slime_army_cutscene_blood,
			setup["size"] as Vector2,
			setup["pos"] as Vector2,
			setup["color"] as Color,
			float(setup["rot"]),
			bool(setup["highlight"]),
			float(setup["delay"])
		)

	for drop in [
		{"size": Vector2(54, 76), "pos": Vector2(332, 608), "rot": 0.10, "color": Color(0.10, 0.52, 0.98, 0.92), "delay": 0.20},
		{"size": Vector2(34, 48), "pos": Vector2(790, 628), "rot": -0.14, "color": Color(0.05, 0.34, 0.86, 0.88), "delay": 0.24},
		{"size": Vector2(24, 34), "pos": Vector2(1020, 560), "rot": 0.22, "color": Color(0.18, 0.70, 1.00, 0.82), "delay": 0.28},
		{"size": Vector2(20, 28), "pos": Vector2(186, 236), "rot": -0.22, "color": Color(0.04, 0.24, 0.74, 0.80), "delay": 0.16},
		{"size": Vector2(16, 22), "pos": Vector2(1128, 218), "rot": 0.32, "color": Color(0.14, 0.62, 1.00, 0.78), "delay": 0.22},
	]:
		_create_cutscene_blood_blob(
			_slime_army_cutscene_blood,
			drop["size"] as Vector2,
			drop["pos"] as Vector2,
			drop["color"] as Color,
			float(drop["rot"]),
			false,
			float(drop["delay"])
		)

	_slime_army_cutscene_label = Label.new()
	_slime_army_cutscene_label.anchor_left = 0.0
	_slime_army_cutscene_label.anchor_top = 0.5
	_slime_army_cutscene_label.anchor_right = 1.0
	_slime_army_cutscene_label.anchor_bottom = 0.5
	_slime_army_cutscene_label.offset_top = 62
	_slime_army_cutscene_label.offset_bottom = 122
	_slime_army_cutscene_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slime_army_cutscene_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_slime_army_cutscene_label.add_theme_font_size_override("font_size", 28)
	_slime_army_cutscene_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	_slime_army_cutscene_label.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_slime_army_cutscene_label.text = ""
	root.add_child(_slime_army_cutscene_label)

func _create_cutscene_blood_blob(parent: Control, size: Vector2, position_value: Vector2, color_value: Color, rotation_value: float, with_highlight: bool, spread_delay: float) -> void:
	var blob := Panel.new()
	blob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blob.position = position_value
	blob.size = size
	blob.rotation = rotation_value
	blob.set_meta("target_position", position_value)
	blob.set_meta("spread_delay", spread_delay)
	var blob_style := StyleBoxFlat.new()
	blob_style.bg_color = color_value
	blob_style.set_corner_radius_all(int(round(minf(size.x, size.y) * 0.48)))
	blob.add_theme_stylebox_override("panel", blob_style)
	parent.add_child(blob)
	if not with_highlight:
		return
	var highlight := Panel.new()
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	highlight.position = Vector2(size.x * 0.16, size.y * 0.12)
	highlight.size = Vector2(size.x * 0.32, size.y * 0.20)
	highlight.rotation = -0.18
	var highlight_style := StyleBoxFlat.new()
	highlight_style.bg_color = Color(0.88, 0.96, 1.0, 0.22)
	highlight_style.set_corner_radius_all(int(round(minf(highlight.size.x, highlight.size.y) * 0.48)))
	highlight.add_theme_stylebox_override("panel", highlight_style)
	blob.add_child(highlight)

func _play_slime_army_cutscene() -> void:
	if _slime_army_cutscene_active:
		return
	if _slime_army_cutscene_overlay == null or _slime_army_cutscene_blood == null or _slime_army_cutscene_label == null:
		return
	_slime_army_cutscene_active = true
	_slime_army_cutscene_overlay.visible = true
	_slime_army_cutscene_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_slime_army_cutscene_overlay.position = Vector2.ZERO
	_slime_army_cutscene_blood.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_slime_army_cutscene_label.text = ""
	_slime_army_cutscene_label.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_slime_army_cutscene_label.scale = Vector2.ONE

	var viewport_size := get_viewport_rect().size
	var screen_center := (viewport_size * 0.5) - (_slime_army_cutscene_blood.position)
	for blob in _slime_army_cutscene_blood.get_children():
		if not (blob is Control):
			continue
		var blob_control := blob as Control
		var target_position := blob_control.get_meta("target_position", blob_control.position) as Vector2
		blob_control.position = screen_center - (blob_control.size * 0.5)
		blob_control.scale = Vector2(0.16, 0.16)
		blob_control.modulate = Color(1.0, 1.0, 1.0, 0.0)
		var spread_tween := create_tween()
		var delay := float(blob_control.get_meta("spread_delay", 0.0))
		spread_tween.tween_property(blob_control, "position", target_position, 0.38).set_delay(delay)
		spread_tween.parallel().tween_property(blob_control, "scale", Vector2.ONE, 0.32).from(Vector2(0.16, 0.16)).set_delay(delay)
		spread_tween.parallel().tween_property(blob_control, "modulate:a", 1.0, 0.16).from(0.0).set_delay(delay)

	var open_tween := create_tween()
	open_tween.tween_property(_slime_army_cutscene_overlay, "color:a", 0.96, 0.28)
	open_tween.parallel().tween_property(_slime_army_cutscene_blood, "modulate:a", 1.0, 0.20).from(0.0)
	await open_tween.finished

	for line in ["Oh enemy, become my ally", "I...", "... am", "going to..."]:
		_slime_army_cutscene_label.text = line
		var show_tween := create_tween()
		show_tween.tween_property(_slime_army_cutscene_label, "modulate:a", 1.0, 0.10).from(0.0)
		show_tween.parallel().tween_property(_slime_army_cutscene_label, "scale", Vector2(1.05, 1.05), 0.10).from(Vector2(0.92, 0.92))
		await show_tween.finished
		await get_tree().create_timer(0.34).timeout
		var hide_tween := create_tween()
		hide_tween.tween_property(_slime_army_cutscene_label, "modulate:a", 0.0, 0.12)
		await hide_tween.finished

	_slime_army_cutscene_label.text = "WIN"
	_slime_army_cutscene_label.add_theme_font_size_override("font_size", 58)
	var win_tween := create_tween()
	win_tween.tween_property(_slime_army_cutscene_label, "modulate:a", 1.0, 0.08).from(0.0)
	win_tween.parallel().tween_property(_slime_army_cutscene_label, "scale", Vector2(1.28, 1.28), 0.12).from(Vector2(0.72, 0.72))
	await win_tween.finished
	for shake_offset in [
		Vector2(-16, 8),
		Vector2(14, -10),
		Vector2(-10, -6),
		Vector2(8, 10),
		Vector2(-4, 4),
	]:
		_slime_army_cutscene_overlay.position = shake_offset
		await get_tree().create_timer(0.028).timeout
	_slime_army_cutscene_overlay.position = Vector2.ZERO
	await get_tree().create_timer(0.26).timeout
	var win_hide_tween := create_tween()
	win_hide_tween.tween_property(_slime_army_cutscene_label, "modulate:a", 0.0, 0.12)
	await win_hide_tween.finished
	_slime_army_cutscene_label.add_theme_font_size_override("font_size", 28)
	_slime_army_cutscene_label.scale = Vector2.ONE

	var close_tween := create_tween()
	close_tween.tween_property(_slime_army_cutscene_overlay, "color:a", 0.0, 0.20)
	close_tween.parallel().tween_property(_slime_army_cutscene_blood, "modulate:a", 0.0, 0.20)
	await close_tween.finished
	_slime_army_cutscene_overlay.visible = false
	_slime_army_cutscene_overlay.position = Vector2.ZERO
	_slime_army_cutscene_active = false
	slime_army_cutscene_seen = true
	_save_persistent_state()

func _setup_edge_nav_icons() -> void:
	if _hud_root == null:
		return
	_edge_nav_panel = PanelContainer.new()
	_edge_nav_panel.name = "EdgeNav"
	_hud_root.add_child(_edge_nav_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.07, 0.11, 0.09, 0.86)
	panel_style.border_color = Color(0.66, 0.53, 0.38, 0.82)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(16)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
	panel_style.shadow_size = 10
	_edge_nav_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.07, 0.11, 0.09, 0.86),
		Color(0.10, 0.15, 0.12, 0.86),
		Color(0.66, 0.53, 0.38, 0.82),
		Color(0.76, 0.62, 0.44, 0.86)
	)
	_edge_nav_panel.custom_minimum_size = Vector2(452, 40)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 7)
	margin.add_theme_constant_override("margin_right", 7)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	_edge_nav_panel.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 5)
	margin.add_child(hbox)

	_edge_skill_button = Button.new()
	_edge_skill_button.text = "Skill Tree"
	_edge_skill_button.custom_minimum_size = Vector2(46, 24)
	_edge_skill_button.pressed.connect(_on_edge_skill_pressed)
	hbox.add_child(_edge_skill_button)

	_edge_slayer_button = Button.new()
	_edge_slayer_button.text = "Slayer"
	_edge_slayer_button.custom_minimum_size = Vector2(40, 24)
	_edge_slayer_button.pressed.connect(_on_edge_slayer_pressed)
	hbox.add_child(_edge_slayer_button)

	_edge_inventory_button = Button.new()
	_edge_inventory_button.text = "Inventory"
	_edge_inventory_button.custom_minimum_size = Vector2(72, 24)
	_edge_inventory_button.pressed.connect(_on_edge_inventory_pressed)
	hbox.add_child(_edge_inventory_button)

	_edge_settings_button = Button.new()
	_edge_settings_button.text = "System"
	_edge_settings_button.custom_minimum_size = Vector2(64, 24)
	_edge_settings_button.pressed.connect(_on_edge_settings_pressed)
	hbox.add_child(_edge_settings_button)

	_edge_tutorial_button = Button.new()
	_edge_tutorial_button.text = "Tutorial"
	_edge_tutorial_button.custom_minimum_size = Vector2(68, 24)
	_edge_tutorial_button.pressed.connect(_on_edge_tutorial_pressed)
	hbox.add_child(_edge_tutorial_button)

	_edge_math_button = Button.new()
	_edge_math_button.text = "Math"
	_edge_math_button.custom_minimum_size = Vector2(58, 24)
	_edge_math_button.pressed.connect(_on_edge_math_pressed)
	hbox.add_child(_edge_math_button)

	_update_edge_nav_selection()
	_on_viewport_resized()

func _set_edge_nav_visible(visible_state: bool) -> void:
	if _edge_nav_panel != null:
		_edge_nav_panel.visible = visible_state

func _on_edge_skill_pressed() -> void:
	if _has_modal_menu_open():
		return
	_edge_nav_selected = 0
	_update_edge_nav_selection()
	_open_skill_tree()

func _on_edge_slayer_pressed() -> void:
	if _has_modal_menu_open():
		return
	_edge_nav_selected = 1
	_update_edge_nav_selection()
	_open_slayer_menu()

func _on_edge_inventory_pressed() -> void:
	if _has_modal_menu_open():
		return
	_edge_nav_selected = 2
	_update_edge_nav_selection()
	_open_inventory_menu()

func _on_edge_settings_pressed() -> void:
	if _has_modal_menu_open():
		return
	_edge_nav_selected = 3
	_update_edge_nav_selection()
	_open_settings_menu()

func _on_edge_tutorial_pressed() -> void:
	if _has_modal_menu_open():
		return
	_edge_nav_selected = 4
	_update_edge_nav_selection()
	_open_tutorial_menu()

func _on_edge_chat_pressed() -> void:
	return

func _on_edge_math_pressed() -> void:
	if _has_modal_menu_open():
		return
	_edge_nav_selected = 5
	_update_edge_nav_selection()
	_open_math_menu()

func _move_edge_nav_selection(step: int) -> void:
	if _edge_nav_panel == null or not _edge_nav_panel.visible:
		return
	_edge_nav_selected = wrapi(_edge_nav_selected + step, 0, EDGE_NAV_COUNT)
	_update_edge_nav_selection()

func _activate_edge_nav_selection() -> void:
	if _edge_nav_selected == 0:
		_on_edge_skill_pressed()
	elif _edge_nav_selected == 1:
		_on_edge_slayer_pressed()
	elif _edge_nav_selected == 2:
		_on_edge_inventory_pressed()
	elif _edge_nav_selected == 3:
		_on_edge_settings_pressed()
	elif _edge_nav_selected == 4:
		_on_edge_tutorial_pressed()
	else:
		_on_edge_math_pressed()

func _update_edge_nav_selection() -> void:
	if _edge_skill_button == null or _edge_slayer_button == null or _edge_inventory_button == null or _edge_settings_button == null or _edge_tutorial_button == null or _edge_math_button == null:
		return
	var active_style := StyleBoxFlat.new()
	var pulse := 0.5 + 0.5 * sin(_ui_palette_phase * 1.35)
	active_style.bg_color = Color(0.26, 0.58, 0.36, 0.96).lerp(Color(0.32, 0.64, 0.42, 0.96), pulse)
	active_style.border_color = Color(0.84, 0.70, 0.50, 0.96).lerp(Color(0.92, 0.79, 0.56, 0.96), pulse)
	active_style.set_border_width_all(1)
	active_style.set_corner_radius_all(11)
	active_style.shadow_color = Color(0.0, 0.0, 0.0, 0.22)
	active_style.shadow_size = 3
	var idle_style := StyleBoxFlat.new()
	idle_style.bg_color = Color(0.11, 0.17, 0.12, 0.93).lerp(Color(0.13, 0.20, 0.14, 0.93), pulse)
	idle_style.border_color = Color(0.56, 0.44, 0.30, 0.74).lerp(Color(0.64, 0.50, 0.35, 0.74), pulse)
	idle_style.set_border_width_all(1)
	idle_style.set_corner_radius_all(11)
	_edge_skill_button.add_theme_stylebox_override("normal", active_style if _edge_nav_selected == 0 else idle_style)
	_edge_slayer_button.add_theme_stylebox_override("normal", active_style if _edge_nav_selected == 1 else idle_style)
	_edge_inventory_button.add_theme_stylebox_override("normal", active_style if _edge_nav_selected == 2 else idle_style)
	_edge_settings_button.add_theme_stylebox_override("normal", active_style if _edge_nav_selected == 3 else idle_style)
	_edge_tutorial_button.add_theme_stylebox_override("normal", active_style if _edge_nav_selected == 4 else idle_style)
	_edge_math_button.add_theme_stylebox_override("normal", active_style if _edge_nav_selected == 5 else idle_style)
	_edge_skill_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))
	_edge_slayer_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))
	_edge_inventory_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))
	_edge_settings_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))
	_edge_tutorial_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))
	_edge_math_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))

func _on_viewport_resized() -> void:
	if _hud_panel == null:
		return
	var vp_size := get_viewport().get_visible_rect().size
	_update_atmosphere_rect_size(vp_size)
	if global.in_rimuru_trial:
		_hud_panel.position = Vector2(16, vp_size.y - _hud_panel.custom_minimum_size.y - 16)
	else:
		_hud_panel.position = Vector2(12, 12)
	if _playtime_panel != null:
		var playtime_y := _hud_panel.position.y
		_playtime_panel.position = Vector2(
			(vp_size.x - _playtime_panel.custom_minimum_size.x) * 0.5,
			playtime_y
		)
	if _edge_nav_panel != null:
		var right_margin := 12.0
		var top_margin := 12.0
		_edge_nav_panel.position = Vector2(vp_size.x - _edge_nav_panel.custom_minimum_size.x - right_margin, top_margin)
	_layout_overlay_panels(vp_size)

func _layout_overlay_panels(vp_size: Vector2) -> void:
	if _skill_tree_margins != null:
		var horizontal_margin := int(clampf(vp_size.x * 0.02, 12.0, 32.0))
		var vertical_margin := int(clampf(vp_size.y * 0.02, 10.0, 24.0))
		_skill_tree_margins.add_theme_constant_override("margin_left", horizontal_margin)
		_skill_tree_margins.add_theme_constant_override("margin_right", horizontal_margin)
		_skill_tree_margins.add_theme_constant_override("margin_top", vertical_margin)
		_skill_tree_margins.add_theme_constant_override("margin_bottom", vertical_margin)

	if _slayer_menu_panel != null:
		var slayer_width := clampf(vp_size.x * 0.46, 360.0, 460.0)
		var slayer_height := clampf(vp_size.y * 0.72, 360.0, 520.0)
		_slayer_menu_panel.offset_left = -0.5 * slayer_width
		_slayer_menu_panel.offset_right = 0.5 * slayer_width
		_slayer_menu_panel.offset_top = -0.5 * slayer_height
		_slayer_menu_panel.offset_bottom = 0.5 * slayer_height

	if _inventory_panel != null:
		var inventory_width := clampf(vp_size.x * 0.74, 600.0, 760.0)
		var inventory_height := clampf(vp_size.y * 0.76, 400.0, 520.0)
		_inventory_panel.offset_left = -0.5 * inventory_width
		_inventory_panel.offset_right = 0.5 * inventory_width
		_inventory_panel.offset_top = -0.5 * inventory_height
		_inventory_panel.offset_bottom = 0.5 * inventory_height

	if _settings_panel != null:
		var settings_width := clampf(vp_size.x * 0.50, 460.0, 640.0)
		var settings_height := clampf(vp_size.y * 0.66, 420.0, 600.0)
		_settings_panel.offset_left = -0.5 * settings_width
		_settings_panel.offset_right = 0.5 * settings_width
		_settings_panel.offset_top = -0.5 * settings_height
		_settings_panel.offset_bottom = 0.5 * settings_height

	if _tutorial_panel != null:
		var tutorial_panel_width := clampf(vp_size.x * 0.64, 560.0, 860.0)
		var tutorial_panel_height := clampf(vp_size.y * 0.72, 360.0, 620.0)
		_tutorial_panel.offset_left = -0.5 * tutorial_panel_width
		_tutorial_panel.offset_right = 0.5 * tutorial_panel_width
		_tutorial_panel.offset_top = -0.5 * tutorial_panel_height
		_tutorial_panel.offset_bottom = 0.5 * tutorial_panel_height

	if _tutorial_prompt_panel != null:
		var tutorial_width := clampf(vp_size.x * 0.40, 380.0, 560.0)
		var bottom_margin := clampf(vp_size.y * 0.04, 18.0, 42.0)
		var panel_height := clampf(vp_size.y * 0.125, 86.0, 116.0)
		_tutorial_prompt_panel.offset_left = -0.5 * tutorial_width
		_tutorial_prompt_panel.offset_right = 0.5 * tutorial_width
		_tutorial_prompt_panel.offset_bottom = -bottom_margin
		_tutorial_prompt_panel.offset_top = _tutorial_prompt_panel.offset_bottom - panel_height

func _on_health_changed(current_value: int, max_value: int) -> void:
	if _hp_bar == null:
		return
	_hp_bar.max_value = max_value
	_hp_bar.value = current_value
	_hp_bar.tooltip_text = "HP"
	if _hp_label != null:
		_hp_label.text = "HP %d / %d" % [current_value, max_value]

func _update_stamina_bar() -> void:
	if _stamina_bar == null:
		return
	_stamina_bar.max_value = _get_effective_stamina_max()
	_stamina_bar.value = current_stamina
	_stamina_bar.tooltip_text = "Stamina"

func _update_level_label() -> void:
	if _level_label == null:
		return
	var tag_text := global.gamertag.strip_edges()
	if tag_text.is_empty():
		_level_label.text = "LEVEL %d   |   SKILL XP %d" % [level, skill_xp]
	else:
		_level_label.text = "%s   |   LEVEL %d   |   SKILL XP %d" % [tag_text, level, skill_xp]
	_level_label.add_theme_color_override("font_color", Color(0.92, 0.20, 0.20, 1.0) if global.special_gamertag_unlocked else Color(0.93, 0.95, 0.89, 1.0))

func _on_xp_changed(current_value: int, required_value: int, level_value: int) -> void:
	if _xp_bar == null or _level_label == null:
		return
	_xp_bar.max_value = required_value
	_xp_bar.value = current_value
	_update_level_label()
	_update_hud_stats()

func _on_leveled_up(level_value: int) -> void:
	var previous_ferocity := current_ferocity
	_refresh_skill_derived_stats()
	if current_ferocity > previous_ferocity:
		_feedback_label.text = "Level Up! Now Level %d | Ferocity +%d%%" % [level_value, current_ferocity - previous_ferocity]
	else:
		_feedback_label.text = "Level Up! Now Level %d" % level_value
	_check_level4_tutorial_unlock()

func _on_damage_taken(_attacker: Node, amount: int, is_crit: bool) -> void:
	_last_combat_timestamp = Time.get_ticks_msec() / 1000.0
	_feedback_label.text = "Took %d%s" % [amount, " (CRIT)" if is_crit else ""]

func _on_damage_dealt(_target: Node, amount: int, is_crit: bool) -> void:
	_last_combat_timestamp = Time.get_ticks_msec() / 1000.0
	if amount > highest_damage_dealt:
		highest_damage_dealt = amount
	if _feedback_label != null:
		_feedback_label.text = "Hit %d%s" % [amount, " (CRIT)" if is_crit else ""]
	if _target is Node2D:
		_try_spawn_mage_special_summon(_target as Node2D)

func _update_hud_stats() -> void:
	if _stats_label == null:
		return
	_stats_label.text = "ATK %d  FER %d%%  DEF %d  TDEF %d  SPD %.0f  CRIT %.0f%%" % [
		current_attack,
		current_ferocity,
		current_defense,
		current_true_defense,
		_get_effective_speed(),
		_get_effective_crit_chance() * 100.0
	]

func _update_cooldown_ui() -> void:
	if _cooldowns_label == null:
		return
	var attack_ready := _attack_cooldown != null and _attack_cooldown.is_stopped() and not attack_in_progress
	var dash_ready := can_dash and not is_dashing
	var sprint_state := "Active" if _is_sprinting else "Ready"
	var now := Time.get_ticks_msec() / 1000.0
	var text := "Attack: %s | Dash: %s | Sprint: %s" % [
		"Ready" if attack_ready else "Cooldown",
		"Ready" if dash_ready else "Cooldown",
		sprint_state
	]
	text += " | Skill: %s" % _get_action_bindings_text(&"class_skill")
	if _has_lock_ability_unlocked():
		text += " | Lock: %s" % ("Ready" if now >= _lock_ability_cooldown_until else "Cooldown")
	text += " | Spin: %s" % ("Ready" if now >= _spin_attack_cooldown_until else "Cooldown")
	if slime_army_unlocked:
		var slime_ready := "Ready" if now >= _slime_army_cooldown_until else "%ds" % maxi(1, int(ceil(_slime_army_cooldown_until - now)))
		text += " | Slime Army: %s %s" % [_get_action_bindings_text(&"slime_army"), slime_ready]
	text += " | Potion: %s" % _get_action_bindings_text(&"trial_potion")
	text += " | STA: %d%%" % int(round((current_stamina / maxf(1.0, _get_effective_stamina_max())) * 100.0))
	if global.in_rimuru_trial:
		text += " | Potions: %d" % _rimuru_trial_potions
	_cooldowns_label.text = text

func _try_use_trial_potion() -> void:
	if not global.in_rimuru_trial:
		return
	if _death_cutscene_active or not alive or _has_modal_menu_open():
		return
	if _rimuru_trial_potions <= 0:
		return
	if current_health >= current_max_health:
		return
	var heal_amount := maxi(1, int(round(float(current_max_health) * TRIAL_POTION_HEAL_RATIO)))
	heal(heal_amount)
	_rimuru_trial_potions -= 1
	_update_cooldown_ui()

func get_coins() -> int:
	return coins

func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	coins += amount
	global.coins = coins
	_update_slayer_menu_ui()
	_update_swordsmaster_trade_ui()
	_save_persistent_state()

func spend_coins(amount: int) -> bool:
	if amount <= 0:
		return true
	if coins < amount:
		return false
	coins -= amount
	global.coins = coins
	_update_slayer_menu_ui()
	_update_swordsmaster_trade_ui()
	_save_persistent_state()
	return true

func _setup_slayer_menu_ui() -> void:
	if _hud_root == null:
		return
	_slayer_menu_overlay = ColorRect.new()
	_slayer_menu_overlay.visible = false
	_slayer_menu_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_slayer_menu_overlay.anchor_left = 0.0
	_slayer_menu_overlay.anchor_top = 0.0
	_slayer_menu_overlay.anchor_right = 1.0
	_slayer_menu_overlay.anchor_bottom = 1.0
	_slayer_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_slayer_menu_overlay)

	_slayer_menu_panel = PanelContainer.new()
	_slayer_menu_panel.anchor_left = 0.5
	_slayer_menu_panel.anchor_right = 0.5
	_slayer_menu_panel.anchor_top = 0.5
	_slayer_menu_panel.anchor_bottom = 0.5
	_slayer_menu_panel.offset_left = -210
	_slayer_menu_panel.offset_right = 210
	_slayer_menu_panel.offset_top = -150
	_slayer_menu_panel.offset_bottom = 150
	_slayer_menu_overlay.add_child(_slayer_menu_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.97)
	panel_style.border_color = Color(0.56, 0.43, 0.29, 0.70)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_slayer_menu_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.97),
		Color(0.13, 0.19, 0.14, 0.97),
		Color(0.56, 0.43, 0.29, 0.70),
		Color(0.64, 0.51, 0.35, 0.74)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_slayer_menu_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	root.add_child(header_row)

	_slayer_menu_title = Label.new()
	_slayer_menu_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slayer_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_slayer_menu_title.add_theme_font_size_override("font_size", 18)
	header_row.add_child(_slayer_menu_title)

	var slayer_close_btn := Button.new()
	slayer_close_btn.text = "Close"
	slayer_close_btn.custom_minimum_size = Vector2(78, 0)
	slayer_close_btn.pressed.connect(_close_slayer_menu)
	header_row.add_child(slayer_close_btn)

	_slayer_menu_info = Label.new()
	_slayer_menu_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slayer_menu_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_slayer_menu_info.add_theme_font_size_override("font_size", 12)
	root.add_child(_slayer_menu_info)

	_slayer_menu_scroll = ScrollContainer.new()
	_slayer_menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slayer_menu_scroll.custom_minimum_size = Vector2(0, 210)
	_slayer_menu_scroll.scroll_deadzone = 8
	root.add_child(_slayer_menu_scroll)

	_slayer_menu_content_root = VBoxContainer.new()
	_slayer_menu_content_root.add_theme_constant_override("separation", 10)
	_slayer_menu_content_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slayer_menu_scroll.add_child(_slayer_menu_content_root)

	var taro_title := Label.new()
	taro_title.text = "Taro Slayer"
	taro_title.add_theme_font_size_override("font_size", 15)
	_slayer_menu_content_root.add_child(taro_title)

	_slayer_menu_taro_info = Label.new()
	_slayer_menu_taro_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slayer_menu_taro_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_slayer_menu_taro_info.add_theme_font_size_override("font_size", 12)
	_slayer_menu_content_root.add_child(_slayer_menu_taro_info)

	var taro_grid := GridContainer.new()
	taro_grid.columns = 1
	taro_grid.add_theme_constant_override("h_separation", 4)
	taro_grid.add_theme_constant_override("v_separation", 4)
	_slayer_menu_content_root.add_child(taro_grid)

	_slayer_menu_buttons.clear()
	for level_value in range(1, SLAYER_LEVEL_MAX + 1):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 30)
		btn.pressed.connect(_on_slayer_level_button_pressed.bind(level_value))
		taro_grid.add_child(btn)
		_slayer_menu_buttons.append(btn)

	var separator := HSeparator.new()
	_slayer_menu_content_root.add_child(separator)

	var slime_title := Label.new()
	slime_title.text = "Slime Slayer"
	slime_title.add_theme_font_size_override("font_size", 15)
	_slayer_menu_content_root.add_child(slime_title)

	_slayer_menu_slime_info = Label.new()
	_slayer_menu_slime_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slayer_menu_slime_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_slayer_menu_slime_info.add_theme_font_size_override("font_size", 12)
	_slayer_menu_content_root.add_child(_slayer_menu_slime_info)

	var slime_grid := GridContainer.new()
	slime_grid.columns = 1
	slime_grid.add_theme_constant_override("h_separation", 4)
	slime_grid.add_theme_constant_override("v_separation", 4)
	_slayer_menu_content_root.add_child(slime_grid)

	_slime_slayer_menu_buttons.clear()
	for tier_value in range(1, SLIME_SLAYER_TIER_MAX + 1):
		var slime_btn := Button.new()
		slime_btn.custom_minimum_size = Vector2(0, 30)
		slime_btn.pressed.connect(_on_slime_slayer_tier_button_pressed.bind(tier_value))
		slime_grid.add_child(slime_btn)
		_slime_slayer_menu_buttons.append(slime_btn)

	var hint := Label.new()
	hint.text = "Scroll to view all tiers   |   Start cost: 30 coins"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

func _open_slayer_menu() -> void:
	if _slayer_menu_overlay == null:
		return
	_slayer_menu_open = true
	_slayer_menu_overlay.visible = true
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_update_slayer_menu_ui()

func _close_slayer_menu() -> void:
	if _slayer_menu_overlay == null:
		return
	_slayer_menu_open = false
	_slayer_menu_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false

func _on_slayer_level_button_pressed(level_value: int) -> void:
	_try_activate_slayer_quest(level_value)
	_update_slayer_menu_ui()

func _on_slime_slayer_tier_button_pressed(tier_value: int) -> void:
	_try_activate_slime_slayer_tier(tier_value)
	_update_slayer_menu_ui()

func _try_activate_slayer_quest(level_value: int) -> void:
	if level_value < 1 or level_value > SLAYER_LEVEL_MAX:
		return
	if _is_any_slayer_activity_running():
		return
	if not global.can_unlock_taro_level(level_value):
		return
	var xp_cost := global.get_taro_slayer_xp_cost(level_value)
	if skill_xp < xp_cost:
		return
	if coins < SLAYER_COIN_START_COST:
		return

	skill_xp -= xp_cost
	if not spend_coins(SLAYER_COIN_START_COST):
		skill_xp += xp_cost
		return
	global.activate_taro_quest(level_value)
	_feedback_label.text = "Slayer quest started: Taro Lv.%d" % level_value
	_save_persistent_state()
	_update_skill_tree_ui()
	_update_slayer_menu_ui()

func _try_activate_slime_slayer_tier(tier_value: int) -> void:
	if tier_value < 1 or tier_value > SLIME_SLAYER_TIER_MAX:
		return
	if _is_any_slayer_activity_running():
		return
	if not global.can_unlock_slime_slayer_tier(tier_value):
		return
	var xp_cost := global.get_slime_slayer_xp_cost(tier_value)
	if skill_xp < xp_cost or coins < SLAYER_COIN_START_COST:
		return

	skill_xp -= xp_cost
	if not spend_coins(SLAYER_COIN_START_COST):
		skill_xp += xp_cost
		return
	global.activate_slime_slayer_quest(tier_value)
	_feedback_label.text = "Slime Slayer started: T%d" % tier_value
	_save_persistent_state()
	_update_skill_tree_ui()
	_close_slayer_menu()
	global.transition_scene = false
	get_tree().paused = false
	get_tree().call_deferred("change_scene_to_file", SLIME_SLAYER_DUNGEON_SCENE)

func _is_any_slayer_activity_running() -> bool:
	return global.taro_active_quest_level > 0 or global.slime_slayer_active_tier > 0 or global.slime_slayer_in_progress or global.slime_slayer_pending_spawn

func _setup_inventory_defaults() -> void:
	if not inventory_items.is_empty():
		return
	_inventory_consumed_attack_bonus = 0
	inventory_items = [
		{
			"id": "heal_potion",
			"name": "Heal Potion",
			"type": "consumable",
			"description": "Restores 25% of your max HP.",
			"count": 4,
			"usable": true,
			"equippable": false,
			"equip_slot": "",
		},
		{
			"id": "power_tonic",
			"name": "Power Tonic",
			"type": "consumable",
			"description": "Adds +5 attack for this run.",
			"count": 1,
			"usable": true,
			"equippable": false,
			"equip_slot": "",
		},
		{
			"id": "bronze_charm",
			"name": "Bronze Charm",
			"type": "trinket",
			"description": "Equip to gain +2 attack.",
			"count": 1,
			"usable": false,
			"equippable": true,
			"equip_slot": "trinket",
			"accessory_rarity_tier": 0,
			"base_attack_bonus": 2,
			"attack_bonus": 2,
		},
		{
			"id": "guardian_ring",
			"name": "Guardian Ring",
			"type": "ring",
			"description": "Equip to gain +2 defense.",
			"count": 1,
			"usable": false,
			"equippable": true,
			"equip_slot": "ring",
			"accessory_rarity_tier": 0,
			"base_defense_bonus": 2,
			"defense_bonus": 2,
		},
	]
	equipped_items = {}
	_grant_named_starter_accessories_if_needed()

func _has_named_starter_slime_ring() -> bool:
	return STARTER_SLIME_RING_GAMERTAGS.has(global.gamertag.strip_edges())

func _has_vali_all_accessories_starter() -> bool:
	return global.gamertag.strip_edges() == "ValiWahlfish"

func _grant_inventory_item_if_missing(item_id: String) -> void:
	if _get_inventory_item_count(item_id) > 0:
		return
	var template := _get_inventory_item_template(item_id)
	if template.is_empty():
		return
	template["count"] = maxi(1, int(template.get("count", 1)))
	inventory_items.append(_normalize_inventory_item(template))

func _grant_named_starter_accessories_if_needed() -> void:
	if _has_vali_all_accessories_starter():
		for item_id in VALI_ALL_ACCESSORY_IDS:
			_grant_inventory_item_if_missing(String(item_id))
		return
	if _has_named_starter_slime_ring():
		_grant_inventory_item_if_missing("slime_summon_ring")

func _get_inventory_item_template(item_id: String) -> Dictionary:
	match item_id:
		"heal_potion":
			return {
				"id": "heal_potion",
				"name": "Heal Potion",
				"type": "consumable",
				"description": "Restores 25% of your max HP.",
				"count": 0,
				"usable": true,
				"equippable": false,
				"equip_slot": "",
			}
		"power_tonic":
			return {
				"id": "power_tonic",
				"name": "Power Tonic",
				"type": "consumable",
				"description": "Adds +5 attack for this run.",
				"count": 0,
				"usable": true,
				"equippable": false,
				"equip_slot": "",
			}
		"accessory_upgrader":
			return {
				"id": "accessory_upgrader",
				"name": "Accessory Upgrader",
				"type": "upgrade",
				"description": "Used automatically before coins when you upgrade an accessory.",
				"count": 0,
				"usable": false,
				"equippable": false,
				"equip_slot": "",
			}
		"slime_summon_ring":
			return {
				"id": "slime_summon_ring",
				"name": "Slime Summon Ring",
				"type": "accessory",
				"description": "Lets you summon friendly slimes while equipped.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "summon",
				"accessory_rarity_tier": 5,
				"base_health_bonus": 20,
				"health_bonus": 20,
			}
		"reach_charm":
			return {
				"id": "reach_charm",
				"name": "Reach Charm",
				"type": "accessory",
				"description": "Extends your attack radius and makes spin attacks reach farther.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "reach",
				"accessory_rarity_tier": 0,
				"base_range_bonus": 18.0,
				"range_bonus": 18.0,
			}
		"bronze_charm":
			return {
				"id": "bronze_charm",
				"name": "Bronze Charm",
				"type": "trinket",
				"description": "Equip to gain +2 attack.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "trinket",
				"accessory_rarity_tier": 0,
				"base_attack_bonus": 2,
				"attack_bonus": 2,
			}
		"guardian_ring":
			return {
				"id": "guardian_ring",
				"name": "Guardian Ring",
				"type": "ring",
				"description": "Equip to gain +2 defense.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "ring",
				"accessory_rarity_tier": 0,
				"base_defense_bonus": 2,
				"defense_bonus": 2,
			}
		"dungeon_slime_gel":
			return {
				"id": "dungeon_slime_gel",
				"name": "Dungeon Slime Gel",
				"type": "material",
				"description": "Sticky slime gel found in the dungeon.",
				"count": 0,
				"usable": false,
				"equippable": false,
				"equip_slot": "",
			}
		"dungeon_slime_core":
			return {
				"id": "dungeon_slime_core",
				"name": "Dungeon Slime Core",
				"type": "material",
				"description": "A dense core dropped by stronger dungeon slimes.",
				"count": 0,
				"usable": false,
				"equippable": false,
				"equip_slot": "",
			}
		"slime_charm":
			return {
				"id": "slime_charm",
				"name": "Slime Charm",
				"type": "accessory",
				"description": "A sticky charm that gives +4 attack.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "charm",
				"accessory_rarity_tier": 0,
				"base_attack_bonus": 4,
				"attack_bonus": 4,
			}
		"gel_ring":
			return {
				"id": "gel_ring",
				"name": "Gel Ring",
				"type": "accessory",
				"description": "A reinforced slime ring that gives +4 defense.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "ring",
				"accessory_rarity_tier": 0,
				"base_defense_bonus": 4,
				"defense_bonus": 4,
			}
		"ooze_amulet":
			return {
				"id": "ooze_amulet",
				"name": "Ooze Amulet",
				"type": "accessory",
				"description": "A pulsing amulet that gives +60 max HP.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "amulet",
				"accessory_rarity_tier": 0,
				"base_health_bonus": 60,
				"health_bonus": 60,
			}
		"swift_feather":
			return {
				"id": "swift_feather",
				"name": "Swift Feather",
				"type": "accessory",
				"description": "A light feather that grants +8 speed.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "feather",
				"accessory_rarity_tier": 0,
				"base_speed_bonus": 8.0,
				"speed_bonus": 8.0,
			}
		"hunter_lens":
			return {
				"id": "hunter_lens",
				"name": "Hunter Lens",
				"type": "accessory",
				"description": "A sharpened lens that grants +8% crit chance.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "lens",
				"accessory_rarity_tier": 1,
				"base_crit_bonus": 0.08,
				"crit_bonus": 0.08,
			}
		"war_banner":
			return {
				"id": "war_banner",
				"name": "War Banner",
				"type": "accessory",
				"description": "A battle banner that grants +7 attack.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "banner",
				"accessory_rarity_tier": 2,
				"base_attack_bonus": 7,
				"attack_bonus": 7,
			}
		"stone_heart":
			return {
				"id": "stone_heart",
				"name": "Stone Heart",
				"type": "accessory",
				"description": "A heavy core that grants +120 HP and +3 defense.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "heart",
				"accessory_rarity_tier": 3,
				"base_health_bonus": 120,
				"health_bonus": 120,
				"base_defense_bonus": 3,
				"defense_bonus": 3,
			}
		"ember_badge":
			return {
				"id": "ember_badge",
				"name": "Ember Badge",
				"type": "accessory",
				"description": "A burning badge that grants +6 attack and +4% crit chance.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "badge",
				"accessory_rarity_tier": 4,
				"base_attack_bonus": 6,
				"attack_bonus": 6,
				"base_crit_bonus": 0.04,
				"crit_bonus": 0.04,
			}
		"wither_shield_rune":
			return {
				"id": "wither_shield_rune",
				"name": "Wither Shield Rune",
				"type": "accessory",
				"description": "Creates a 30% bonus HP shield and prevents one-shots while equipped.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "wither_shield_rune_slot",
				"accessory_rarity_tier": 5,
			}
		"wither_explosion_rune":
			return {
				"id": "wither_explosion_rune",
				"name": "Wither Explosion Rune",
				"type": "accessory",
				"description": "Creates an explosion around you that deals 3% max HP to nearby enemies.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "wither_explosion_rune_slot",
				"accessory_rarity_tier": 5,
			}
		"wither_warp_rune":
			return {
				"id": "wither_warp_rune",
				"name": "Wither Warp Rune",
				"type": "accessory",
				"description": "Lets you warp a short distance forward whenever you dash.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "wither_warp_rune_slot",
				"accessory_rarity_tier": 5,
			}
		"wither_heal_rune":
			return {
				"id": "wither_heal_rune",
				"name": "Wither Heal Rune",
				"type": "accessory",
				"description": "Heals 3% max HP per second, or 6% if you are Healer.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "wither_heal_rune_slot",
				"accessory_rarity_tier": 5,
			}
		_:
			return {}

func _get_accessory_stack_level(copy_count: int) -> int:
	var safe_count := maxi(1, copy_count)
	var level_value := 1
	var requirement := 2
	while safe_count >= requirement:
		level_value += 1
		requirement *= 2
	return level_value

func _get_accessory_next_level_requirement(level_value: int) -> int:
	return maxi(2, 1 << maxi(1, level_value))

func _get_accessory_rarity_name(tier_value: int) -> String:
	return String(ACCESSORY_RARITY_NAMES[clampi(tier_value, 0, ACCESSORY_RARITY_NAMES.size() - 1)])

func _get_accessory_rarity_multiplier(tier_value: int) -> float:
	return float(ACCESSORY_RARITY_MULTIPLIERS[clampi(tier_value, 0, ACCESSORY_RARITY_MULTIPLIERS.size() - 1)])

func _get_accessory_rarity_color(tier_value: int) -> Color:
	return ACCESSORY_RARITY_COLORS.get(clampi(tier_value, 0, ACCESSORY_RARITY_NAMES.size() - 1), Color(1.0, 1.0, 1.0, 1.0)) as Color

func _get_accessory_shop_price(item: Dictionary) -> int:
	if not _is_accessory_item(item):
		return ACCESSORY_BUY_COSTS_BY_RARITY.get(0, 12000)
	var rarity_tier := clampi(int(item.get("accessory_rarity_tier", 0)), 0, 4)
	return int(ACCESSORY_BUY_COSTS_BY_RARITY.get(rarity_tier, ACCESSORY_BUY_COSTS_BY_RARITY.get(4, 750000)))

func _recalculate_accessory_item_stats(item: Dictionary) -> Dictionary:
	if not _is_accessory_item(item):
		return item
	var copy_count := int(item.get("count", 1))
	var stack_level := _get_accessory_stack_level(copy_count)
	var rarity_tier := clampi(int(item.get("accessory_rarity_tier", 0)), 0, ACCESSORY_RARITY_NAMES.size() - 1)
	var rarity_multiplier := _get_accessory_rarity_multiplier(rarity_tier)
	var total_multiplier := float(stack_level) * rarity_multiplier
	var base_attack := int(item.get("base_attack_bonus", 0))
	var base_defense := int(item.get("base_defense_bonus", 0))
	var base_health := int(item.get("base_health_bonus", 0))
	var base_speed := float(item.get("base_speed_bonus", 0.0))
	var base_crit := float(item.get("base_crit_bonus", 0.0))
	var base_range := float(item.get("base_range_bonus", 0.0))
	item["attack_bonus"] = int(round(float(base_attack) * total_multiplier))
	item["defense_bonus"] = int(round(float(base_defense) * total_multiplier))
	item["health_bonus"] = int(round(float(base_health) * total_multiplier))
	item["speed_bonus"] = base_speed * total_multiplier
	item["crit_bonus"] = base_crit * total_multiplier
	item["range_bonus"] = base_range * total_multiplier
	item["accessory_rarity_tier"] = rarity_tier
	return item

func _normalize_inventory_item(item: Dictionary) -> Dictionary:
	var item_id := String(item.get("id", ""))
	var template := _get_inventory_item_template(item_id)
	if template.is_empty():
		return item.duplicate(true)
	var normalized := template.duplicate(true)
	for key in item.keys():
		normalized[key] = item[key]
	if template.has("equip_slot"):
		normalized["equip_slot"] = template.get("equip_slot", "")
	if _is_accessory_item(normalized):
		var legacy_level := int(normalized.get("accessory_upgrade_level", 0))
		if legacy_level > 0:
			var legacy_count := int(normalized.get("count", 1))
			normalized["count"] = maxi(legacy_count, 1 << legacy_level)
		normalized.erase("accessory_upgrade_level")
		normalized = _recalculate_accessory_item_stats(normalized)
	return normalized

func _is_accessory_item(item: Dictionary) -> bool:
	return bool(item.get("equippable", false)) and not String(item.get("equip_slot", "")).is_empty()

func _is_special_inventory_item(item: Dictionary) -> bool:
	if not _is_accessory_item(item):
		return false
	return int(item.get("accessory_rarity_tier", 0)) >= ACCESSORY_RARITY_NAMES.size() - 1

func _get_item_display_name(item: Dictionary) -> String:
	var item_name := String(item.get("name", "Item"))
	if _is_accessory_item(item):
		var rarity_name := _get_accessory_rarity_name(int(item.get("accessory_rarity_tier", 0)))
		var stack_level := _get_accessory_stack_level(int(item.get("count", 1)))
		return "[%s] %s L%d" % [rarity_name, item_name, stack_level]
	return item_name

func _get_accessory_bonus_lines(item: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var attack_bonus := int(item.get("attack_bonus", 0))
	if attack_bonus != 0:
		lines.append("Attack +%d" % attack_bonus)
	var defense_bonus := int(item.get("defense_bonus", 0))
	if defense_bonus != 0:
		lines.append("Defense +%d" % defense_bonus)
	var health_bonus := int(item.get("health_bonus", 0))
	if health_bonus != 0:
		lines.append("HP +%d" % health_bonus)
	var speed_bonus := float(item.get("speed_bonus", 0.0))
	if absf(speed_bonus) > 0.001:
		lines.append("Speed +%.2f" % speed_bonus)
	var crit_bonus := float(item.get("crit_bonus", 0.0))
	if absf(crit_bonus) > 0.001:
		lines.append("Crit +%.2f%%" % (crit_bonus * 100.0))
	var range_bonus := float(item.get("range_bonus", 0.0))
	if absf(range_bonus) > 0.001:
		lines.append("Range +%.0f" % range_bonus)
	return lines

func _get_inventory_item_description(item: Dictionary) -> String:
	var description := String(item.get("description", ""))
	if _is_accessory_item(item):
		var lines := _get_accessory_bonus_lines(item)
		var copy_count := int(item.get("count", 0))
		var stack_level := _get_accessory_stack_level(copy_count)
		var next_requirement := _get_accessory_next_level_requirement(stack_level)
		var rarity_tier := int(item.get("accessory_rarity_tier", 0))
		if not lines.is_empty():
			description += "\n\nBonuses:\n%s" % "\n".join(lines)
		description += "\n\nLevel: %d  (%d copies)\nNext level at: %d copies\nRarity: %s" % [
			stack_level,
			copy_count,
			next_requirement,
			_get_accessory_rarity_name(rarity_tier)
		]
		if String(item.get("id", "")) == "slime_summon_ring":
			var next_ring_bonus_at := mini(SLIME_ARMY_KILL_REQUIREMENT, ((normal_slime_kill_count / SLIME_RING_KILL_STEP) + 1) * SLIME_RING_KILL_STEP)
			description += "\n\nSlime kills: %d / %d" % [normal_slime_kill_count, SLIME_ARMY_KILL_REQUIREMENT]
			if normal_slime_kill_count < SLIME_ARMY_KILL_REQUIREMENT:
				description += "\nNext summon bonus at: %d kills" % next_ring_bonus_at
			else:
				description += "\nSummon bonus progression maxed"
	return description

func _get_inventory_selected_item_index() -> int:
	if _inventory_selected_index < 0:
		return -1
	if _inventory_page == INVENTORY_PAGE_SHOP:
		return -1
	if _inventory_selected_index >= _inventory_view_indices.size():
		return -1
	return _inventory_view_indices[_inventory_selected_index]

func _get_selected_shop_item_id() -> String:
	if _inventory_page != INVENTORY_PAGE_SHOP:
		return ""
	if _inventory_selected_index < 0 or _inventory_selected_index >= _inventory_shop_item_ids.size():
		return ""
	return _inventory_shop_item_ids[_inventory_selected_index]

func _get_inventory_display_indices() -> Array[int]:
	var indices: Array[int] = []
	for i in range(inventory_items.size()):
		var item := inventory_items[i]
		var count := int(item.get("count", 0))
		if count <= 0:
			continue
		match _inventory_page:
			INVENTORY_PAGE_ITEMS:
				if _is_accessory_item(item):
					continue
			INVENTORY_PAGE_ACCESSORIES:
				if not _is_accessory_item(item):
					continue
			INVENTORY_PAGE_SELL:
				if _is_special_inventory_item(item):
					continue
				if not SWORDMASTER_SELL_VALUES.has(String(item.get("id", ""))):
					continue
			INVENTORY_PAGE_RNG:
				continue
			_:
				pass
		indices.append(i)
	return indices

func _get_selected_rng_item_id() -> String:
	if _inventory_page != INVENTORY_PAGE_RNG:
		return ""
	if _inventory_selected_index < 0 or _inventory_selected_index >= _inventory_rng_item_ids.size():
		return ""
	return _inventory_rng_item_ids[_inventory_selected_index]

func _has_inventory_item(item_id: String) -> bool:
	for item in inventory_items:
		if String(item.get("id", "")) == item_id and int(item.get("count", 0)) > 0:
			return true
	return false

func _find_inventory_item_index(item_id: String) -> int:
	for i in range(inventory_items.size()):
		var item := inventory_items[i]
		if String(item.get("id", "")) == item_id and int(item.get("count", 0)) > 0:
			return i
	return -1

func _get_inventory_item_count(item_id: String) -> int:
	var item_index := _find_inventory_item_index(item_id)
	if item_index < 0:
		return 0
	return int(inventory_items[item_index].get("count", 0))

func _consume_inventory_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0:
		return true
	var item_index := _find_inventory_item_index(item_id)
	if item_index < 0:
		return false
	var item := inventory_items[item_index]
	var count := int(item.get("count", 0))
	if count < amount:
		return false
	item["count"] = count - amount
	inventory_items[item_index] = item
	_save_persistent_state()
	return true

func _set_inventory_page(page: StringName) -> void:
	if _inventory_page == page:
		return
	_inventory_page = page
	_inventory_selected_index = -1
	_update_inventory_ui()

func _get_item_high_rarity_tier(item: Dictionary) -> int:
	var item_id := String(item.get("id", ""))
	if item_id == "accessory_upgrader":
		return ACCESSORY_RARITY_NAMES.size() - 1
	if _is_accessory_item(item):
		return clampi(int(item.get("accessory_rarity_tier", 0)), 0, ACCESSORY_RARITY_NAMES.size() - 1)
	return -1

func _get_floor_rng_points(floor_value: int) -> int:
	var safe_floor := maxi(1, floor_value)
	if safe_floor <= 50:
		return safe_floor * 5
	return 250 + ((safe_floor - 50) * 200)

func _ensure_valid_wither_rng_target() -> void:
	if not WITHER_RUNE_IDS.has(_wither_rng_target_id):
		_wither_rng_target_id = String(WITHER_RUNE_IDS[0])
	if _has_inventory_item(_wither_rng_target_id):
		for rune_id_variant in WITHER_RUNE_IDS:
			var rune_id := String(rune_id_variant)
			if not _has_inventory_item(rune_id):
				_wither_rng_target_id = rune_id
				return

func _get_wither_rng_progress(item_id: String) -> int:
	return int(_wither_rng_progress.get(item_id, 0))

func _grant_wither_rng_progress(floor_value: int, multiplier: float = 1.0) -> void:
	_ensure_valid_wither_rng_target()
	var target_id := _wither_rng_target_id
	if target_id.is_empty() or _has_inventory_item(target_id):
		return
	var gained := maxi(1, int(round(float(_get_floor_rng_points(floor_value)) * maxf(0.0, multiplier))))
	_wither_rng_progress[target_id] = _get_wither_rng_progress(target_id) + gained
	if _get_wither_rng_progress(target_id) >= WITHER_RUNE_RNG_COST:
		add_inventory_loot(target_id, 1, true)
		if _feedback_label != null:
			_feedback_label.text = "RNG drop obtained: %s" % String(_get_inventory_item_template(target_id).get("name", target_id))
	_ensure_valid_wither_rng_target()
	_save_persistent_state()

func _get_active_wither_rune_ids() -> Array[String]:
	var active_ids: Array[String] = []
	for rune_id_variant in WITHER_RUNE_IDS:
		var rune_id := String(rune_id_variant)
		var slot_id := String(WITHER_RUNE_SLOT_IDS.get(rune_id, ""))
		if slot_id.is_empty():
			continue
		if String(equipped_items.get(slot_id, "")) == rune_id:
			active_ids.append(rune_id)
	return active_ids

func _has_active_wither_rune(item_id: String) -> bool:
	var slot_id := String(WITHER_RUNE_SLOT_IDS.get(item_id, ""))
	if slot_id.is_empty():
		return false
	return String(equipped_items.get(slot_id, "")) == item_id

func _has_all_wither_runes_owned() -> bool:
	for rune_id_variant in WITHER_RUNE_IDS:
		if not _has_inventory_item(String(rune_id_variant)):
			return false
	return true

func _refresh_wither_rune_state() -> void:
	var previous_max := _wither_shield_max
	if _has_active_wither_rune("wither_shield_rune"):
		_wither_shield_max = maxi(1, int(round(float(current_max_health) * WITHER_SHIELD_BONUS_RATIO)))
		if previous_max <= 0:
			_wither_shield_current = _wither_shield_max
		else:
			var ratio := clampf(float(_wither_shield_current) / float(previous_max), 0.0, 1.0)
			_wither_shield_current = clampi(int(round(float(_wither_shield_max) * ratio)), 0, _wither_shield_max)
	else:
		_wither_shield_max = 0
		_wither_shield_current = 0
	if not _has_active_wither_rune("wither_heal_rune"):
		_wither_heal_window_started_at = -1.0
		_wither_heal_accumulated_this_window = 0

func _update_wither_rune_effects() -> void:
	pass

func _get_wither_heal_ratio_per_attack() -> float:
	var base_ratio := WITHER_HEAL_PER_ATTACK_HEALER_RATIO if _is_class("healer") else WITHER_HEAL_PER_ATTACK_BASE_RATIO
	return base_ratio + (float(regeneration_skill_level) * WITHER_HEAL_REGEN_UPGRADE_RATIO)

func _trigger_wither_heal_on_attack() -> void:
	if not _has_active_wither_rune("wither_heal_rune"):
		return
	if not alive or current_health <= 0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if _wither_heal_window_started_at < 0.0 or now - _wither_heal_window_started_at >= 1.0:
		_wither_heal_window_started_at = now
		_wither_heal_accumulated_this_window = 0
	var max_window_heal := maxi(1, int(round(float(current_max_health) * WITHER_HEAL_MAX_PER_SECOND_RATIO)))
	var remaining_window_heal := max_window_heal - _wither_heal_accumulated_this_window
	if remaining_window_heal <= 0:
		return
	var desired_heal := maxi(1, int(round(float(current_max_health) * _get_wither_heal_ratio_per_attack())))
	var heal_amount := mini(desired_heal, remaining_window_heal)
	if heal_amount <= 0:
		return
	var health_before := current_health
	heal(heal_amount)
	_wither_heal_accumulated_this_window += maxi(0, current_health - health_before)

func _trigger_wither_shield_on_attack() -> void:
	if not _has_active_wither_rune("wither_shield_rune"):
		return
	if _wither_shield_max <= 0:
		_refresh_wither_rune_state()
	if _wither_shield_max > 0:
		_wither_shield_current = _wither_shield_max

func _trigger_wither_runes_on_attack(direction: Vector2) -> void:
	_trigger_wither_shield_on_attack()
	_trigger_wither_heal_on_attack()
	_trigger_wither_explosion()

func _trigger_wither_explosion() -> void:
	if not _has_active_wither_rune("wither_explosion_rune"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _wither_explosion_cooldown_until:
		return
	_wither_explosion_cooldown_until = now + WITHER_EXPLOSION_COOLDOWN
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if not (node is Node2D):
			continue
		var target := node as Node2D
		if target == self or not is_instance_valid(target):
			continue
		if target.has_method("get_team") and target.get_team() == &"player":
			continue
		if target.has_method("is_alive") and not target.is_alive():
			continue
		if global_position.distance_to(target.global_position) > WITHER_EXPLOSION_RADIUS:
			continue
		if not target.has_method("take_damage"):
			continue
		var target_max_health := int(target.get("current_max_health"))
		var payload := make_damage_payload(target, 0, 16.0, false)
		payload["base_damage"] = maxi(1, int(round(float(maxi(1, target_max_health)) * WITHER_EXPLOSION_DAMAGE_RATIO)))
		payload["allow_ferocity"] = false
		target.take_damage(payload)

func _perform_wither_warp(direction: Vector2) -> bool:
	if not _has_active_wither_rune("wither_warp_rune"):
		return false
	var normalized := direction.normalized()
	var remaining := WITHER_WARP_DISTANCE
	while remaining >= WITHER_WARP_STEP:
		var motion := normalized * remaining
		if not test_move(global_transform, motion):
			global_position += motion
			return true
		remaining -= WITHER_WARP_STEP
	return false

func _play_high_rarity_loot_banner(text_value: String, subtitle_value: String, text_color: Color) -> void:
	if _floor_reward_roll_active:
		return
	_floor_reward_roll_active = true
	if _floor_reward_overlay == null or _floor_reward_label == null or _floor_reward_subtitle == null:
		_floor_reward_roll_active = false
		return
	_floor_reward_overlay.visible = true
	_floor_reward_overlay.color = Color(0.0, 0.0, 0.0, 0.34)
	_set_floor_reward_visual(text_value, subtitle_value, text_color)
	var show_tween := create_tween()
	show_tween.tween_property(_floor_reward_label, "scale", Vector2(1.12, 1.12), 0.10).from(Vector2(0.78, 0.78))
	show_tween.parallel().tween_property(_floor_reward_label, "modulate:a", 1.0, 0.10).from(0.0)
	await show_tween.finished
	await get_tree().create_timer(0.84).timeout
	var hide_tween := create_tween()
	hide_tween.tween_property(_floor_reward_overlay, "color:a", 0.0, 0.20)
	hide_tween.parallel().tween_property(_floor_reward_label, "modulate:a", 0.0, 0.20)
	hide_tween.parallel().tween_property(_floor_reward_subtitle, "modulate:a", 0.0, 0.20)
	await hide_tween.finished
	_floor_reward_overlay.visible = false
	_floor_reward_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_floor_reward_subtitle.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_floor_reward_label.scale = Vector2.ONE
	_floor_reward_roll_active = false

func _announce_high_rarity_loot(item: Dictionary, amount: int, was_new_stack: bool) -> void:
	var rarity_tier := _get_item_high_rarity_tier(item)
	if rarity_tier < HIGH_RARITY_LOOT_MIN_TIER:
		return
	if _is_accessory_item(item) and was_new_stack and rarity_tier >= ACCESSORY_RARITY_NAMES.size() - 1:
		global.unlock_special_gamertag()
		_update_level_label()
	var item_id := String(item.get("id", ""))
	var subtitle := "%s LOOT" % _get_accessory_rarity_name(rarity_tier).to_upper()
	if item_id == "accessory_upgrader":
		subtitle = "SPECIAL LOOT"
	var color := HIGH_RARITY_COLORS.get(rarity_tier, Color(0.04, 0.04, 0.04, 1.0)) as Color
	_play_high_rarity_loot_banner("%s x%d" % [_get_item_display_name(item), amount], subtitle, color)

func add_inventory_loot(item_id: String, amount: int = 1, show_high_rarity: bool = true) -> int:
	if amount <= 0:
		return 0
	var template := _get_inventory_item_template(item_id)
	if template.is_empty():
		return 0
	for i in range(inventory_items.size()):
		var existing := inventory_items[i]
		if String(existing.get("id", "")) != item_id:
			continue
		var previous_count := int(existing.get("count", 0))
		existing["count"] = previous_count + amount
		var normalized_existing := _normalize_inventory_item(existing)
		inventory_items[i] = normalized_existing
		_update_inventory_ui()
		_save_persistent_state()
		if show_high_rarity:
			_announce_high_rarity_loot(normalized_existing, amount, previous_count <= 0)
		return amount
	template["count"] = amount
	var normalized_template := _normalize_inventory_item(template)
	inventory_items.append(normalized_template)
	_update_inventory_ui()
	_save_persistent_state()
	if show_high_rarity:
		_announce_high_rarity_loot(normalized_template, amount, true)
	return amount

func register_normal_slime_kill(amount: int = 1) -> void:
	if amount <= 0:
		return
	normal_slime_kill_count += amount
	if not slime_army_unlocked and normal_slime_kill_count >= SLIME_ARMY_KILL_REQUIREMENT:
		slime_army_unlocked = true
		if _feedback_label != null:
			_feedback_label.text = "Secret unlocked: Slime Army"
	_save_persistent_state()

func _cleanup_friendly_slimes() -> void:
	var alive_slimes: Array[Node2D] = []
	for slime in _friendly_slimes:
		if slime != null and is_instance_valid(slime):
			alive_slimes.append(slime)
	_friendly_slimes = alive_slimes

func _get_slime_ring_bonus_summons() -> int:
	return clampi(int(floor(float(mini(normal_slime_kill_count, SLIME_ARMY_KILL_REQUIREMENT)) / float(SLIME_RING_KILL_STEP))), 0, SLIME_RING_MAX_SUMMONS - 1)

func _get_level_based_slime_army_summon_count() -> int:
	return clampi(maxi(1, int(floor(float(level) / 10.0))), 1, SLIME_ARMY_LEVEL_MAX_SUMMONS)

func _get_slime_ring_manual_summon_count() -> int:
	return clampi(_get_slime_ring_bonus_summons(), 0, SLIME_RING_MAX_SUMMONS)

func _get_slime_army_power_multiplier() -> int:
	return clampi(1 + int(floor(float(level) / 1000.0)), 1, 6)

func _spawn_slime_army(summon_count: int) -> int:
	_cleanup_friendly_slimes()
	for slime in _friendly_slimes:
		if slime != null and is_instance_valid(slime):
			slime.queue_free()
	_friendly_slimes.clear()
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return 0
	summon_count = maxi(1, summon_count)
	var power_multiplier := _get_slime_army_power_multiplier()
	var use_special_slimes := _has_all_wither_runes_owned()
	var angle_step := TAU / float(summon_count)
	for i in range(summon_count):
		var slime_instance := FRIENDLY_SLIME_SCENE.instantiate()
		if slime_instance == null or not (slime_instance is Node2D):
			continue
		var slime_node := slime_instance as Node2D
		slime_node.set_script(FRIENDLY_SLIME_SCRIPT)
		var angle := angle_step * float(i)
		slime_node.global_position = global_position + (Vector2.RIGHT.rotated(angle) * 42.0)
		current_scene.add_child(slime_node)
		var summon_kind: StringName = &"army"
		if use_special_slimes:
			summon_kind = SPECIAL_SLIME_SUMMON_KINDS[i % SPECIAL_SLIME_SUMMON_KINDS.size()]
		if slime_node.has_method("configure_friendly_slime"):
			slime_node.call("configure_friendly_slime", self, level, i, power_multiplier, summon_kind)
		_friendly_slimes.append(slime_node)
	if use_special_slimes and _feedback_label != null:
		_feedback_label.text = "Wither Swarm summoned: %d" % summon_count
	return summon_count

func _trigger_slime_army() -> void:
	if not _has_slime_summon_ring_equipped():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _slime_army_cooldown_until:
		if _feedback_label != null:
			var remaining := maxi(1, int(ceil(_slime_army_cooldown_until - now)))
			_feedback_label.text = "Slime Army cooldown: %ds" % remaining
		return
	var summon_count := _get_slime_ring_manual_summon_count()
	if summon_count <= 0:
		if _feedback_label != null:
			_feedback_label.text = "Your Slime Ring needs more kills first"
		return
	summon_count = _spawn_slime_army(summon_count)
	_slime_army_cooldown_until = now + SLIME_ARMY_COOLDOWN
	_update_cooldown_ui()
	if _feedback_label != null:
		_feedback_label.text = "Slime Army summoned: %d" % summon_count

func _has_slime_summon_ring_equipped() -> bool:
	return String(equipped_items.get("summon", "")) == "slime_summon_ring"

func _setup_inventory_ui() -> void:
	if _hud_root == null:
		return
	_inventory_overlay = ColorRect.new()
	_inventory_overlay.visible = false
	_inventory_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_inventory_overlay.anchor_left = 0.0
	_inventory_overlay.anchor_top = 0.0
	_inventory_overlay.anchor_right = 1.0
	_inventory_overlay.anchor_bottom = 1.0
	_inventory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_inventory_overlay)

	_inventory_panel = PanelContainer.new()
	_inventory_panel.anchor_left = 0.5
	_inventory_panel.anchor_right = 0.5
	_inventory_panel.anchor_top = 0.5
	_inventory_panel.anchor_bottom = 0.5
	_inventory_panel.offset_left = -420
	_inventory_panel.offset_right = 420
	_inventory_panel.offset_top = -220
	_inventory_panel.offset_bottom = 220
	_inventory_overlay.add_child(_inventory_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.97)
	panel_style.border_color = Color(0.56, 0.43, 0.29, 0.70)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	_inventory_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.97),
		Color(0.13, 0.19, 0.14, 0.97),
		Color(0.56, 0.43, 0.29, 0.70),
		Color(0.64, 0.51, 0.35, 0.74)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_inventory_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	root.add_child(header_row)

	_inventory_title = Label.new()
	_inventory_title.text = "INVENTORY"
	_inventory_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inventory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_inventory_title.add_theme_font_size_override("font_size", 18)
	header_row.add_child(_inventory_title)

	var inventory_close_btn := Button.new()
	inventory_close_btn.text = "Close"
	inventory_close_btn.custom_minimum_size = Vector2(78, 0)
	inventory_close_btn.pressed.connect(_close_inventory_menu)
	header_row.add_child(inventory_close_btn)

	var tabs_row := HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 6)
	root.add_child(tabs_row)

	_inventory_page_buttons.clear()
	var inventory_pages: Array[Dictionary] = [
		{"id": INVENTORY_PAGE_ITEMS, "label": "Items"},
		{"id": INVENTORY_PAGE_ACCESSORIES, "label": "Accessories"},
		{"id": INVENTORY_PAGE_SHOP, "label": "Buy"},
		{"id": INVENTORY_PAGE_SELL, "label": "Sell"},
		{"id": INVENTORY_PAGE_RNG, "label": "RNG"},
	]
	for entry in inventory_pages:
		var page_id: StringName = entry["id"]
		var tab_button := Button.new()
		tab_button.text = String(entry["label"])
		tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_button.custom_minimum_size = Vector2(0, 34)
		tab_button.pressed.connect(_set_inventory_page.bind(page_id))
		tabs_row.add_child(tab_button)
		_inventory_page_buttons[page_id] = tab_button

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 10)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(split)

	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(470, 320)
	split.add_child(left_panel)
	var left_style := StyleBoxFlat.new()
	left_style.bg_color = Color(0.12, 0.18, 0.13, 0.90)
	left_style.border_color = Color(0.48, 0.37, 0.25, 0.62)
	left_style.set_border_width_all(1)
	left_style.set_corner_radius_all(10)
	left_panel.add_theme_stylebox_override("panel", left_style)
	_register_ui_style(
		left_style,
		Color(0.12, 0.18, 0.13, 0.90),
		Color(0.15, 0.22, 0.16, 0.90),
		Color(0.48, 0.37, 0.25, 0.62),
		Color(0.56, 0.44, 0.30, 0.66)
	)

	var left_margin := MarginContainer.new()
	left_margin.add_theme_constant_override("margin_left", 8)
	left_margin.add_theme_constant_override("margin_right", 8)
	left_margin.add_theme_constant_override("margin_top", 8)
	left_margin.add_theme_constant_override("margin_bottom", 8)
	left_panel.add_child(left_margin)

	_inventory_grid = GridContainer.new()
	_inventory_grid.columns = 5
	_inventory_grid.add_theme_constant_override("h_separation", 6)
	_inventory_grid.add_theme_constant_override("v_separation", 6)
	left_margin.add_child(_inventory_grid)

	_inventory_slot_buttons.clear()
	for i in range(20):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(68, 56)
		btn.clip_text = true
		btn.pressed.connect(_on_inventory_slot_pressed.bind(i))
		_inventory_grid.add_child(btn)
		_inventory_slot_buttons.append(btn)

	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(320, 320)
	split.add_child(right_panel)
	var right_style := StyleBoxFlat.new()
	right_style.bg_color = Color(0.12, 0.18, 0.13, 0.90)
	right_style.border_color = Color(0.48, 0.37, 0.25, 0.62)
	right_style.set_border_width_all(1)
	right_style.set_corner_radius_all(10)
	right_panel.add_theme_stylebox_override("panel", right_style)
	_register_ui_style(
		right_style,
		Color(0.12, 0.18, 0.13, 0.90),
		Color(0.15, 0.22, 0.16, 0.90),
		Color(0.48, 0.37, 0.25, 0.62),
		Color(0.56, 0.44, 0.30, 0.66)
	)

	var right_margin := MarginContainer.new()
	right_margin.add_theme_constant_override("margin_left", 10)
	right_margin.add_theme_constant_override("margin_right", 10)
	right_margin.add_theme_constant_override("margin_top", 10)
	right_margin.add_theme_constant_override("margin_bottom", 10)
	right_panel.add_child(right_margin)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_margin.add_child(right_scroll)

	var right_vbox := VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 8)
	right_scroll.add_child(right_vbox)

	_inventory_detail_name = Label.new()
	_inventory_detail_name.text = "Select an item"
	_inventory_detail_name.add_theme_font_size_override("font_size", 17)
	right_vbox.add_child(_inventory_detail_name)

	_inventory_detail_type = Label.new()
	_inventory_detail_type.text = "Type: -"
	right_vbox.add_child(_inventory_detail_type)

	_inventory_detail_desc = Label.new()
	_inventory_detail_desc.text = "-"
	_inventory_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inventory_detail_desc.custom_minimum_size = Vector2(280, 142)
	right_vbox.add_child(_inventory_detail_desc)

	_inventory_equip_button = Button.new()
	_inventory_equip_button.text = "Equip"
	_inventory_equip_button.custom_minimum_size = Vector2(0, 32)
	_inventory_equip_button.pressed.connect(_on_inventory_equip_pressed)
	right_vbox.add_child(_inventory_equip_button)

	_inventory_use_button = Button.new()
	_inventory_use_button.text = "Use"
	_inventory_use_button.custom_minimum_size = Vector2(0, 32)
	_inventory_use_button.pressed.connect(_on_inventory_use_pressed)
	right_vbox.add_child(_inventory_use_button)

	_inventory_buy_button = Button.new()
	_inventory_buy_button.text = "Buy Heal Potion (30 coins)"
	_inventory_buy_button.custom_minimum_size = Vector2(0, 32)
	_inventory_buy_button.pressed.connect(_on_inventory_buy_pressed)
	right_vbox.add_child(_inventory_buy_button)

	_inventory_sell_button = Button.new()
	_inventory_sell_button.text = "Sell"
	_inventory_sell_button.custom_minimum_size = Vector2(0, 32)
	_inventory_sell_button.pressed.connect(_on_inventory_sell_pressed)
	right_vbox.add_child(_inventory_sell_button)

	_inventory_sell_stack_button = Button.new()
	_inventory_sell_stack_button.text = "Sell Whole Stack"
	_inventory_sell_stack_button.custom_minimum_size = Vector2(0, 32)
	_inventory_sell_stack_button.pressed.connect(_on_inventory_sell_stack_pressed)
	right_vbox.add_child(_inventory_sell_stack_button)

	_inventory_upgrade_button = Button.new()
	_inventory_upgrade_button.text = "Upgrade Accessory"
	_inventory_upgrade_button.custom_minimum_size = Vector2(0, 32)
	_inventory_upgrade_button.pressed.connect(_on_inventory_upgrade_pressed)
	right_vbox.add_child(_inventory_upgrade_button)

	var hint := Label.new()
	hint.text = "Close with your \"Close Menu\" binding."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

func _open_inventory_menu() -> void:
	if _inventory_overlay == null:
		return
	_inventory_menu_open = true
	_inventory_overlay.visible = true
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	if _inventory_selected_index < 0:
		_inventory_selected_index = 0
	_update_inventory_ui()

func _close_inventory_menu() -> void:
	if _inventory_overlay == null:
		return
	_inventory_menu_open = false
	_inventory_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false

func _setup_swordsmaster_trade_ui() -> void:
	if _hud_root == null:
		return
	_swordsmaster_trade_overlay = ColorRect.new()
	_swordsmaster_trade_overlay.visible = false
	_swordsmaster_trade_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_swordsmaster_trade_overlay.anchor_left = 0.0
	_swordsmaster_trade_overlay.anchor_top = 0.0
	_swordsmaster_trade_overlay.anchor_right = 1.0
	_swordsmaster_trade_overlay.anchor_bottom = 1.0
	_swordsmaster_trade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_swordsmaster_trade_overlay)

	_swordsmaster_trade_panel = PanelContainer.new()
	_swordsmaster_trade_panel.anchor_left = 0.5
	_swordsmaster_trade_panel.anchor_right = 0.5
	_swordsmaster_trade_panel.anchor_top = 0.5
	_swordsmaster_trade_panel.anchor_bottom = 0.5
	_swordsmaster_trade_panel.offset_left = -380
	_swordsmaster_trade_panel.offset_right = 380
	_swordsmaster_trade_panel.offset_top = -220
	_swordsmaster_trade_panel.offset_bottom = 220
	_swordsmaster_trade_overlay.add_child(_swordsmaster_trade_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.97)
	panel_style.border_color = Color(0.56, 0.43, 0.29, 0.74)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	_swordsmaster_trade_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.97),
		Color(0.13, 0.19, 0.14, 0.97),
		Color(0.56, 0.43, 0.29, 0.74),
		Color(0.64, 0.51, 0.35, 0.78)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_swordsmaster_trade_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	root.add_child(header_row)

	_swordsmaster_trade_title = Label.new()
	_swordsmaster_trade_title.text = "SWORDSMASTER"
	_swordsmaster_trade_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_swordsmaster_trade_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_swordsmaster_trade_title.add_theme_font_size_override("font_size", 20)
	header_row.add_child(_swordsmaster_trade_title)

	_swordsmaster_trade_close_button = Button.new()
	_swordsmaster_trade_close_button.text = "Close"
	_swordsmaster_trade_close_button.custom_minimum_size = Vector2(78, 0)
	_swordsmaster_trade_close_button.pressed.connect(_close_swordsmaster_trade_menu)
	header_row.add_child(_swordsmaster_trade_close_button)

	var body_row := HBoxContainer.new()
	body_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_theme_constant_override("separation", 12)
	root.add_child(body_row)

	var buy_panel := PanelContainer.new()
	buy_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_child(buy_panel)
	var buy_style := StyleBoxFlat.new()
	buy_style.bg_color = Color(0.12, 0.17, 0.13, 0.96)
	buy_style.border_color = Color(0.62, 0.48, 0.32, 0.74)
	buy_style.set_border_width_all(2)
	buy_style.set_corner_radius_all(10)
	buy_panel.add_theme_stylebox_override("panel", buy_style)
	_register_ui_style(
		buy_style,
		Color(0.12, 0.17, 0.13, 0.96),
		Color(0.15, 0.21, 0.15, 0.96),
		Color(0.62, 0.48, 0.32, 0.74),
		Color(0.70, 0.55, 0.37, 0.78)
	)
	var buy_margin := MarginContainer.new()
	buy_margin.add_theme_constant_override("margin_left", 12)
	buy_margin.add_theme_constant_override("margin_right", 12)
	buy_margin.add_theme_constant_override("margin_top", 10)
	buy_margin.add_theme_constant_override("margin_bottom", 10)
	buy_panel.add_child(buy_margin)
	var buy_root := VBoxContainer.new()
	buy_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	buy_root.add_theme_constant_override("separation", 8)
	buy_margin.add_child(buy_root)
	var buy_title := Label.new()
	buy_title.text = "Swordsmaster"
	buy_title.add_theme_font_size_override("font_size", 17)
	buy_root.add_child(buy_title)
	_swordsmaster_trade_info_label = Label.new()
	_swordsmaster_trade_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_swordsmaster_trade_info_label.custom_minimum_size = Vector2(0, 138)
	_swordsmaster_trade_info_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	buy_root.add_child(_swordsmaster_trade_info_label)

	_swordsmaster_trade_upgrade_button = Button.new()
	_swordsmaster_trade_upgrade_button.text = "Upgrade Sword"
	_swordsmaster_trade_upgrade_button.custom_minimum_size = Vector2(0, 36)
	_swordsmaster_trade_upgrade_button.pressed.connect(_on_swordsmaster_upgrade_pressed)
	buy_root.add_child(_swordsmaster_trade_upgrade_button)

	_swordsmaster_trade_buy_potion_button = Button.new()
	_swordsmaster_trade_buy_potion_button.text = "Buy Heal Potion (30 coins)"
	_swordsmaster_trade_buy_potion_button.custom_minimum_size = Vector2(0, 36)
	_swordsmaster_trade_buy_potion_button.pressed.connect(_on_swordsmaster_buy_potion_pressed)
	buy_root.add_child(_swordsmaster_trade_buy_potion_button)

	var sell_panel := PanelContainer.new()
	sell_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_child(sell_panel)
	var sell_style := StyleBoxFlat.new()
	sell_style.bg_color = Color(0.12, 0.16, 0.18, 0.96)
	sell_style.border_color = Color(0.51, 0.59, 0.42, 0.72)
	sell_style.set_border_width_all(2)
	sell_style.set_corner_radius_all(10)
	sell_panel.add_theme_stylebox_override("panel", sell_style)
	_register_ui_style(
		sell_style,
		Color(0.12, 0.16, 0.18, 0.96),
		Color(0.14, 0.19, 0.21, 0.96),
		Color(0.51, 0.59, 0.42, 0.72),
		Color(0.57, 0.66, 0.47, 0.76)
	)
	var sell_margin := MarginContainer.new()
	sell_margin.add_theme_constant_override("margin_left", 12)
	sell_margin.add_theme_constant_override("margin_right", 12)
	sell_margin.add_theme_constant_override("margin_top", 10)
	sell_margin.add_theme_constant_override("margin_bottom", 10)
	sell_panel.add_child(sell_margin)
	var sell_root := VBoxContainer.new()
	sell_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sell_root.add_theme_constant_override("separation", 8)
	sell_margin.add_child(sell_root)
	var sell_title := Label.new()
	sell_title.text = "Your Pack"
	sell_title.add_theme_font_size_override("font_size", 17)
	sell_root.add_child(sell_title)
	_swordsmaster_trade_sell_label = Label.new()
	_swordsmaster_trade_sell_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_swordsmaster_trade_sell_label.custom_minimum_size = Vector2(0, 172)
	_swordsmaster_trade_sell_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sell_root.add_child(_swordsmaster_trade_sell_label)

	_swordsmaster_trade_sell_button = Button.new()
	_swordsmaster_trade_sell_button.text = "Sell Slime Drops"
	_swordsmaster_trade_sell_button.custom_minimum_size = Vector2(0, 36)
	_swordsmaster_trade_sell_button.pressed.connect(_on_swordsmaster_sell_pressed)
	sell_root.add_child(_swordsmaster_trade_sell_button)

	var hint := Label.new()
	hint.text = "Left: buy or upgrade from the Swordsmaster. Right: sell your slime loot. The game pauses while you trade."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

func open_swordsmaster_trade_menu() -> void:
	if _swordsmaster_trade_overlay == null or _death_cutscene_active or not alive:
		return
	if _tutorial_prompt_active:
		return
	if _skill_tree_open:
		_close_skill_tree()
	if _slayer_menu_open:
		_close_slayer_menu()
	if _inventory_menu_open:
		_close_inventory_menu()
	if _settings_menu_open:
		_close_settings_menu()
	if _tutorial_menu_open:
		_close_tutorial_menu()
	_swordsmaster_trade_open = true
	_swordsmaster_trade_overlay.visible = true
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_update_swordsmaster_trade_ui()

func _close_swordsmaster_trade_menu() -> void:
	if _swordsmaster_trade_overlay == null:
		return
	_swordsmaster_trade_open = false
	_swordsmaster_trade_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false

func _get_sword_rarity_name() -> String:
	return String(SWORD_RARITY_NAMES[clampi(sword_rarity_tier, 0, SWORD_RARITY_NAMES.size() - 1)])

func _get_sword_attack_bonus() -> int:
	return int(SWORD_RARITY_ATTACK_BONUSES[clampi(sword_rarity_tier, 0, SWORD_RARITY_ATTACK_BONUSES.size() - 1)])

func _get_next_sword_upgrade_cost() -> int:
	if sword_rarity_tier >= SWORD_RARITY_UPGRADE_COSTS.size():
		return -1
	return int(SWORD_RARITY_UPGRADE_COSTS[sword_rarity_tier])

func _compact_inventory_items() -> void:
	var compacted: Array[Dictionary] = []
	for item in inventory_items:
		if int(item.get("count", 0)) > 0:
			compacted.append(item)
	inventory_items = compacted
	if _inventory_selected_index >= inventory_items.size():
		_inventory_selected_index = inventory_items.size() - 1

func _remove_inventory_loot(item_id: String, amount: int = 1) -> int:
	if amount <= 0:
		return 0
	for i in range(inventory_items.size()):
		var item := inventory_items[i]
		if String(item.get("id", "")) != item_id:
			continue
		var count := int(item.get("count", 0))
		if count <= 0:
			return 0
		var removed := mini(count, amount)
		item["count"] = count - removed
		inventory_items[i] = item
		_compact_inventory_items()
		_apply_inventory_equip_bonuses()
		_refresh_skill_derived_stats()
		_update_hud_stats()
		_update_inventory_ui()
		_update_swordsmaster_trade_ui()
		_save_persistent_state()
		return removed
	return 0

func _update_swordsmaster_trade_ui() -> void:
	if _swordsmaster_trade_info_label == null or _swordsmaster_trade_sell_label == null:
		return
	var current_name := _get_sword_rarity_name()
	var current_bonus := _get_sword_attack_bonus()
	var upgrade_cost := _get_next_sword_upgrade_cost()
	if upgrade_cost < 0:
		_swordsmaster_trade_info_label.text = "Coins: %d\n\nSword rarity: %s\nAttack bonus: +%d\n\nUpgrade service:\nThe Swordsmaster cannot improve your blade any further.\n\nStock:\nHeal Potion x1 = %d coins" % [coins, current_name, current_bonus, SWORDMASTER_HEAL_POTION_COST]
		if _swordsmaster_trade_upgrade_button != null:
			_swordsmaster_trade_upgrade_button.disabled = true
			_swordsmaster_trade_upgrade_button.text = "Sword Maxed"
	else:
		var next_name := String(SWORD_RARITY_NAMES[sword_rarity_tier + 1])
		var next_bonus := int(SWORD_RARITY_ATTACK_BONUSES[sword_rarity_tier + 1])
		_swordsmaster_trade_info_label.text = "Coins: %d\n\nSword rarity: %s\nCurrent attack bonus: +%d\nNext rarity: %s (+%d)\nUpgrade cost: %d coins\n\nStock:\nHeal Potion x1 = %d coins" % [coins, current_name, current_bonus, next_name, next_bonus, upgrade_cost, SWORDMASTER_HEAL_POTION_COST]
		if _swordsmaster_trade_upgrade_button != null:
			_swordsmaster_trade_upgrade_button.disabled = coins < upgrade_cost
			_swordsmaster_trade_upgrade_button.text = "Upgrade to %s" % next_name
	if _swordsmaster_trade_buy_potion_button != null:
		_swordsmaster_trade_buy_potion_button.disabled = coins < SWORDMASTER_HEAL_POTION_COST
		_swordsmaster_trade_buy_potion_button.text = "Buy Heal Potion (%d coins)" % SWORDMASTER_HEAL_POTION_COST
	var lines: Array[String] = []
	var total_value := 0
	for item_id in SWORDMASTER_SELL_VALUES.keys():
		var count := _get_inventory_item_count(String(item_id))
		if count <= 0:
			continue
		var value := int(SWORDMASTER_SELL_VALUES[item_id])
		total_value += count * value
		var template := _get_inventory_item_template(String(item_id))
		lines.append("%s x%d = %d coins" % [String(template.get("name", item_id)), count, count * value])
	if lines.is_empty():
		_swordsmaster_trade_sell_label.text = "You have nothing the Swordsmaster wants right now.\n\nBring slime drops, dungeon gel, cores, or slime accessories here to sell them."
		if _swordsmaster_trade_sell_button != null:
			_swordsmaster_trade_sell_button.disabled = true
	else:
		_swordsmaster_trade_sell_label.text = "Sellable items from your bag:\n%s\n\nTotal sale value: %d coins" % ["\n".join(lines), total_value]
		if _swordsmaster_trade_sell_button != null:
			_swordsmaster_trade_sell_button.disabled = false

func _on_swordsmaster_upgrade_pressed() -> void:
	var cost := _get_next_sword_upgrade_cost()
	if cost < 0:
		return
	if not spend_coins(cost):
		return
	sword_rarity_tier = mini(sword_rarity_tier + 1, SWORD_RARITY_NAMES.size() - 1)
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_update_swordsmaster_trade_ui()
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "Sword upgraded to %s" % _get_sword_rarity_name()

func _on_swordsmaster_buy_potion_pressed() -> void:
	if not spend_coins(SWORDMASTER_HEAL_POTION_COST):
		return
	add_inventory_loot("heal_potion", 1)
	_update_inventory_ui()
	_update_swordsmaster_trade_ui()
	if _feedback_label != null:
		_feedback_label.text = "Bought Heal Potion from Swordsmaster"

func _on_swordsmaster_sell_pressed() -> void:
	var total_coins := 0
	for item_id_variant in SWORDMASTER_SELL_VALUES.keys():
		var item_id := String(item_id_variant)
		var count := _get_inventory_item_count(item_id)
		if count <= 0:
			continue
		var removed := _remove_inventory_loot(item_id, count)
		total_coins += removed * int(SWORDMASTER_SELL_VALUES[item_id])
	if total_coins <= 0:
		return
	add_coins(total_coins)
	_update_swordsmaster_trade_ui()
	if _feedback_label != null:
		_feedback_label.text = "Sold slime drops for %d coins" % total_coins

func _setup_settings_menu_ui() -> void:
	if _hud_root == null:
		return
	_settings_overlay = ColorRect.new()
	_settings_overlay.visible = false
	_settings_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_settings_overlay.anchor_left = 0.0
	_settings_overlay.anchor_top = 0.0
	_settings_overlay.anchor_right = 1.0
	_settings_overlay.anchor_bottom = 1.0
	_settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_settings_overlay)

	_settings_panel = PanelContainer.new()
	_settings_panel.anchor_left = 0.5
	_settings_panel.anchor_right = 0.5
	_settings_panel.anchor_top = 0.5
	_settings_panel.anchor_bottom = 0.5
	_settings_panel.offset_left = -260
	_settings_panel.offset_right = 260
	_settings_panel.offset_top = -210
	_settings_panel.offset_bottom = 210
	_settings_overlay.add_child(_settings_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.97)
	panel_style.border_color = Color(0.56, 0.43, 0.29, 0.74)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_settings_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.97),
		Color(0.13, 0.19, 0.14, 0.97),
		Color(0.56, 0.43, 0.29, 0.74),
		Color(0.64, 0.51, 0.35, 0.78)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_settings_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	root.add_child(header_row)

	var title := Label.new()
	title.text = "SYSTEM"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_font_size_override("font_size", 22)
	header_row.add_child(title)

	var header_close_btn := Button.new()
	header_close_btn.text = "Close"
	header_close_btn.custom_minimum_size = Vector2(78, 0)
	header_close_btn.pressed.connect(_close_settings_menu)
	header_row.add_child(header_close_btn)

	var settings_scroll := ScrollContainer.new()
	settings_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(settings_scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	settings_scroll.add_child(content)

	_settings_volume_label = Label.new()
	_settings_volume_label.text = "Master Volume: 100%"
	_settings_volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_volume_label.add_theme_font_size_override("font_size", 14)
	content.add_child(_settings_volume_label)

	_settings_volume_slider = HSlider.new()
	_settings_volume_slider.min_value = 0.0
	_settings_volume_slider.max_value = 100.0
	_settings_volume_slider.step = 1.0
	_settings_volume_slider.value_changed.connect(_on_settings_volume_changed)
	content.add_child(_settings_volume_slider)

	var master_bus_index := AudioServer.get_bus_index("Master")
	var initial_linear := 1.0
	if master_bus_index >= 0:
		initial_linear = db_to_linear(AudioServer.get_bus_volume_db(master_bus_index))
	_settings_volume_slider.value = clampf(initial_linear * 100.0, 0.0, 100.0)
	_on_settings_volume_changed(_settings_volume_slider.value)

	_settings_brightness_label = Label.new()
	_settings_brightness_label.text = "Brightness: 50%"
	_settings_brightness_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_brightness_label.add_theme_font_size_override("font_size", 14)
	content.add_child(_settings_brightness_label)

	_settings_brightness_slider = HSlider.new()
	_settings_brightness_slider.min_value = 0.0
	_settings_brightness_slider.max_value = 100.0
	_settings_brightness_slider.step = 1.0
	_settings_brightness_slider.value_changed.connect(_on_settings_brightness_changed)
	content.add_child(_settings_brightness_slider)
	_settings_brightness_slider.value = _brightness_value
	_on_settings_brightness_changed(_brightness_value)

	_settings_fullscreen_button = CheckButton.new()
	_settings_fullscreen_button.text = "Fullscreen"
	_settings_fullscreen_button.button_pressed = _is_fullscreen_enabled()
	_settings_fullscreen_button.toggled.connect(_on_settings_fullscreen_toggled)
	content.add_child(_settings_fullscreen_button)

	var dungeon_title := Label.new()
	dungeon_title.text = "Dungeon"
	dungeon_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	dungeon_title.add_theme_font_size_override("font_size", 17)
	content.add_child(dungeon_title)

	_settings_dungeon_autoclear_button = CheckButton.new()
	_settings_dungeon_autoclear_button.text = "AutoClear Floors"
	_settings_dungeon_autoclear_button.toggled.connect(_on_settings_dungeon_autoclear_toggled)
	content.add_child(_settings_dungeon_autoclear_button)

	_settings_dungeon_status_label = Label.new()
	_settings_dungeon_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_dungeon_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_dungeon_status_label.modulate = Color(0.84, 0.90, 0.98, 0.90)
	_settings_dungeon_status_label.add_theme_font_size_override("font_size", 12)
	content.add_child(_settings_dungeon_status_label)

	_settings_display_status_label = Label.new()
	_settings_display_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_display_status_label.modulate = Color(0.84, 0.90, 0.98, 0.90)
	_settings_display_status_label.add_theme_font_size_override("font_size", 12)
	content.add_child(_settings_display_status_label)
	_refresh_display_settings_ui()

	var profile_title := Label.new()
	profile_title.text = "Profile"
	profile_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	profile_title.add_theme_font_size_override("font_size", 17)
	content.add_child(profile_title)

	_system_profile_name_input = LineEdit.new()
	_system_profile_name_input.placeholder_text = "Gamertag"
	_system_profile_name_input.text = global.gamertag
	content.add_child(_system_profile_name_input)

	_system_profile_class_select = OptionButton.new()
	var classes := ["berserk", "healer", "mage", "tank"]
	for class_item in classes:
		_system_profile_class_select.add_item(class_item.capitalize())
	var selected_idx := classes.find(player_class_id)
	_system_profile_class_select.select(selected_idx if selected_idx >= 0 else 0)
	content.add_child(_system_profile_class_select)

	_system_profile_status = Label.new()
	_system_profile_status.modulate = Color(0.95, 0.78, 0.62, 0.95)
	_system_profile_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_system_profile_status)

	var profile_row := HBoxContainer.new()
	profile_row.add_theme_constant_override("separation", 8)
	content.add_child(profile_row)

	var profile_apply_btn := Button.new()
	profile_apply_btn.text = "Apply Profile"
	profile_apply_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_apply_btn.custom_minimum_size = Vector2(0, 30)
	profile_apply_btn.pressed.connect(_on_apply_profile_pressed)
	profile_row.add_child(profile_apply_btn)

	var save_btn := Button.new()
	save_btn.text = "Save"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.custom_minimum_size = Vector2(0, 30)
	save_btn.pressed.connect(_on_manual_save_pressed)
	profile_row.add_child(save_btn)

	var new_game_btn := Button.new()
	new_game_btn.text = "New Game"
	new_game_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_game_btn.custom_minimum_size = Vector2(0, 30)
	new_game_btn.pressed.connect(_on_new_game_pressed)
	profile_row.add_child(new_game_btn)

	var rebirth_btn := Button.new()
	rebirth_btn.text = "Rebirth"
	rebirth_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rebirth_btn.custom_minimum_size = Vector2(0, 30)
	rebirth_btn.pressed.connect(_on_rebirth_pressed)
	profile_row.add_child(rebirth_btn)

	var warp_title := Label.new()
	warp_title.text = "Warp"
	warp_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	warp_title.add_theme_font_size_override("font_size", 17)
	content.add_child(warp_title)

	var warp_row := HBoxContainer.new()
	warp_row.add_theme_constant_override("separation", 8)
	content.add_child(warp_row)

	_system_warp_select = OptionButton.new()
	_system_warp_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	warp_row.add_child(_system_warp_select)

	_system_warp_button = Button.new()
	_system_warp_button.text = "Warp"
	_system_warp_button.custom_minimum_size = Vector2(110, 30)
	_system_warp_button.pressed.connect(_on_system_warp_pressed)
	warp_row.add_child(_system_warp_button)

	_system_warp_status = Label.new()
	_system_warp_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_system_warp_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_system_warp_status.modulate = Color(0.95, 0.78, 0.62, 0.95)
	content.add_child(_system_warp_status)

	_refresh_warp_options()

	var controls_title := Label.new()
	controls_title.text = "Controls"
	controls_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	controls_title.add_theme_font_size_override("font_size", 17)
	content.add_child(controls_title)

	_settings_rebind_hint_label = Label.new()
	_settings_rebind_hint_label.text = "Click an action, then press a key or mouse button."
	_settings_rebind_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_rebind_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_rebind_hint_label.add_theme_font_size_override("font_size", 12)
	_settings_rebind_hint_label.modulate = Color(0.86, 0.92, 1.0, 0.9)
	content.add_child(_settings_rebind_hint_label)

	var controls_scroll := ScrollContainer.new()
	controls_scroll.custom_minimum_size = Vector2(0, 230)
	controls_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(controls_scroll)

	_controls_rows_root = VBoxContainer.new()
	_controls_rows_root.add_theme_constant_override("separation", 6)
	controls_scroll.add_child(_controls_rows_root)
	_controls_action_buttons.clear()
	for action in REBINDABLE_ACTIONS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_controls_rows_root.add_child(row)

		var action_label := Label.new()
		action_label.text = _get_action_label(action)
		action_label.custom_minimum_size = Vector2(230, 0)
		action_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(action_label)

		var bind_button := Button.new()
		bind_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bind_button.text = _get_action_bindings_text(action)
		bind_button.pressed.connect(_on_rebind_button_pressed.bind(action))
		row.add_child(bind_button)
		_controls_action_buttons[action] = bind_button

	var reset_btn := Button.new()
	reset_btn.text = "Reset Controls to Default"
	reset_btn.custom_minimum_size = Vector2(0, 32)
	reset_btn.pressed.connect(_on_reset_controls_pressed)
	content.add_child(reset_btn)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(0, 32)
	close_btn.pressed.connect(_close_settings_menu)
	content.add_child(close_btn)

	var hint := Label.new()
	hint.text = "Close with your \"Close Menu\" binding."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	content.add_child(hint)

func _on_settings_volume_changed(value: float) -> void:
	if _settings_volume_label != null:
		_settings_volume_label.text = "Master Volume: %d%%" % int(round(value))
	var master_bus_index := AudioServer.get_bus_index("Master")
	if master_bus_index < 0:
		return
	var linear := clampf(value / 100.0, 0.0, 1.0)
	if linear <= 0.0001:
		AudioServer.set_bus_volume_db(master_bus_index, -80.0)
		return
	AudioServer.set_bus_volume_db(master_bus_index, linear_to_db(linear))

func _apply_brightness_overlay() -> void:
	if _brightness_overlay == null:
		return
	var normalized := clampf((_brightness_value - 50.0) / 50.0, -1.0, 1.0)
	if absf(normalized) <= 0.001:
		_brightness_overlay.visible = false
		_brightness_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
		return
	_brightness_overlay.visible = true
	if normalized < 0.0:
		_brightness_overlay.color = Color(0.0, 0.0, 0.0, absf(normalized) * 0.55)
	else:
		_brightness_overlay.color = Color(1.0, 1.0, 1.0, normalized * 0.22)

func _on_settings_brightness_changed(value: float) -> void:
	_brightness_value = clampf(value, 0.0, 100.0)
	if _settings_brightness_label != null:
		_settings_brightness_label.text = "Brightness: %d%%" % int(round(_brightness_value))
	_apply_brightness_overlay()
	_save_persistent_state()

func _is_fullscreen_enabled() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

func _is_dungeon_scene_for_autoclear() -> bool:
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return false
	var scene_path := String(current_scene.scene_file_path).to_lower()
	return scene_path.find("dungeon_1_etage_x.tscn") != -1

func is_dungeon_auto_clear_enabled() -> bool:
	return dungeon_autoclear_enabled

func _refresh_dungeon_settings_ui() -> void:
	var unlocked := _has_lock_ability_unlocked()
	if _settings_dungeon_autoclear_button != null:
		_settings_dungeon_autoclear_button.button_pressed = dungeon_autoclear_enabled
		_settings_dungeon_autoclear_button.disabled = not unlocked
	if _settings_dungeon_status_label != null:
		if not unlocked:
			_settings_dungeon_status_label.text = "AutoClear unlocks once Defense is maxed."
		elif dungeon_autoclear_enabled:
			if _is_dungeon_scene_for_autoclear():
				_settings_dungeon_status_label.text = "AutoClear will use Lock Ability, kill dungeon enemies, then warp you upward."
			else:
				_settings_dungeon_status_label.text = "AutoClear is armed and will start once you enter dungeon floors."
		else:
			if _is_dungeon_scene_for_autoclear():
				_settings_dungeon_status_label.text = "Turn this on to automatically clear dungeon floors."
			else:
				_settings_dungeon_status_label.text = "Turn this on now, then AutoClear will start automatically inside dungeon floors."

func _refresh_display_settings_ui() -> void:
	if _settings_fullscreen_button != null:
		_settings_fullscreen_button.button_pressed = _is_fullscreen_enabled()
	if _settings_display_status_label != null:
		_settings_display_status_label.text = "Display Mode: %s" % ("Fullscreen" if _is_fullscreen_enabled() else "Windowed")

func _set_fullscreen_enabled(enabled: bool, persist: bool = true) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED)
	_refresh_display_settings_ui()
	if persist:
		_save_persistent_state()

func _on_settings_fullscreen_toggled(enabled: bool) -> void:
	_set_fullscreen_enabled(enabled)

func _on_settings_dungeon_autoclear_toggled(enabled: bool) -> void:
	if enabled and not _has_lock_ability_unlocked():
		dungeon_autoclear_enabled = false
		_refresh_dungeon_settings_ui()
		if _feedback_label != null:
			_feedback_label.text = "AutoClear requires max Defense"
		return
	dungeon_autoclear_enabled = enabled
	_refresh_dungeon_settings_ui()
	if _feedback_label != null:
		_feedback_label.text = "Dungeon AutoClear %s" % ("enabled" if enabled else "disabled")
	_save_persistent_state()
	global.save_to_disk()

func _validate_gamertag(name_text: String) -> bool:
	var cleaned := name_text.strip_edges()
	if cleaned.length() < 3 or cleaned.length() > 16:
		return false
	var regex := RegEx.new()
	regex.compile("^[A-Za-z0-9_]+$")
	return regex.search(cleaned) != null

func _on_apply_profile_pressed() -> void:
	if _system_profile_name_input == null or _system_profile_class_select == null:
		return
	var new_name := _system_profile_name_input.text.strip_edges()
	if not _validate_gamertag(new_name):
		if _system_profile_status != null:
			_system_profile_status.text = "Invalid Gamertag (3-16, A-Z, 0-9, _)."
		return
	var class_options := ["berserk", "healer", "mage", "tank"]
	var selected_idx := clampi(_system_profile_class_select.selected, 0, class_options.size() - 1)
	var new_class_id: String = String(class_options[selected_idx])
	if _is_in_combat_now():
		if _system_profile_status != null:
			_system_profile_status.text = "Class can only be changed out of combat."
		return
	global.set_profile(new_name, new_class_id)
	player_class_id = new_class_id
	_grant_named_starter_accessories_if_needed()
	_refresh_skill_derived_stats()
	_save_persistent_state()
	if _system_profile_status != null:
		_system_profile_status.text = "Profile updated."

func _on_manual_save_pressed() -> void:
	_save_persistent_state()
	global.save_to_disk()
	if _system_profile_status != null:
		_system_profile_status.text = "Game saved."

func _on_new_game_pressed() -> void:
	global.stop_public_lobby_advertisement()
	global.reset_all_progress()
	if multiplayer.has_multiplayer_peer():
		multiplayer.set_multiplayer_peer(null)
	_close_settings_menu()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().call_deferred("change_scene_to_file", START_GATE_SCENE_PATH)

func _on_rebirth_pressed() -> void:
	if _is_in_combat_now():
		if _system_profile_status != null:
			_system_profile_status.text = "Rebirth is only available out of combat."
		return
	_perform_rebirth()
	if _system_profile_status != null:
		_system_profile_status.text = "Rebirth complete. You are back at Level 1."

func _refresh_warp_options() -> void:
	if _system_warp_select == null:
		return
	_system_warp_select.clear()
	_system_warp_targets.clear()
	var warp_entries := global.get_warp_scene_entries()
	var current_scene_path := ""
	var current_scene := get_tree().current_scene
	if current_scene != null:
		current_scene_path = String(current_scene.scene_file_path)
	for entry in warp_entries:
		var scene_path := String(entry.get("path", ""))
		var scene_name := String(entry.get("name", scene_path))
		var target_floor := int(entry.get("target_floor", 0))
		if scene_path.is_empty():
			continue
		var visited := global.has_visited_scene(scene_path)
		var display_name := scene_name
		if not visited:
			display_name += " (not visited)"
		var is_current_target := false
		if scene_path == current_scene_path:
			if target_floor <= 0:
				is_current_target = true
			elif scene_path == "res://dungeon_1_etage_x.tscn" and global.dungeon1_etage_floor == target_floor:
				is_current_target = true
		if is_current_target:
			display_name += " (current)"
		_system_warp_select.add_item(display_name)
		_system_warp_targets.append({
			"path": scene_path,
			"target_floor": target_floor,
		})
	if _system_warp_select.item_count <= 0:
		_system_warp_select.add_item("No available warp targets")
		_system_warp_select.disabled = true
		if _system_warp_button != null:
			_system_warp_button.disabled = true
		if _system_warp_status != null:
			_system_warp_status.text = "No non-boss warp scenes are available."
		return
	_system_warp_select.disabled = false
	if _system_warp_button != null:
		_system_warp_button.disabled = false

func _on_system_warp_pressed() -> void:
	if _system_warp_select == null or _system_warp_button == null:
		return
	if _is_in_combat_now():
		if _system_warp_status != null:
			_system_warp_status.text = "Warp is only available out of combat."
		return
	if _system_warp_targets.is_empty():
		if _system_warp_status != null:
			_system_warp_status.text = "No warp targets available."
		return
	var index := _system_warp_select.selected
	if index < 0 or index >= _system_warp_targets.size():
		if _system_warp_status != null:
			_system_warp_status.text = "Select a valid warp target."
		return
	var target := _system_warp_targets[index]
	var target_path := String(target.get("path", ""))
	var target_floor := int(target.get("target_floor", 0))
	var check := global.can_warp_to_scene(target_path, level, target_floor)
	var allowed := bool(check.get("ok", false))
	if not allowed:
		if _system_warp_status != null:
			_system_warp_status.text = String(check.get("reason", "Warp is not allowed."))
		return
	if target_path == "res://dungeon_1_etage_x.tscn" and target_floor > 0:
		global.set_dungeon1_active_floor(target_floor)
	_close_settings_menu()
	global.in_rimuru_trial = false
	global.transition_scene = true
	get_tree().call_deferred("change_scene_to_file", target_path)

func _perform_rebirth() -> void:
	var rebirth_level := level
	rebirth_count += 1
	if rebirth_level > 1000:
		high_level_rebirth_count += 1
	level = 1
	current_xp = 0
	xp_to_next_level = base_xp_to_next_level
	skill_xp = 0
	health_skill_level = 0
	attack_skill_level = 0
	defense_skill_level = 0
	speed_skill_level = 0
	crit_skill_level = 0
	attack_speed_skill_level = 0
	crit_damage_skill_level = 0
	true_defense_skill_level = 0
	stamina_skill_level = 0
	regeneration_skill_level = 0
	core_skill_unlocked = false
	speed_ult_unlocked = false
	crit_ult_unlocked = false
	speed_ult_enabled = true
	crit_ult_enabled = true
	_speed_dash_buffs_expiry.clear()
	_crit_dash_buffs_expiry.clear()
	_healer_active_buffs.clear()
	for key in _healer_external_bonuses.keys():
		_healer_external_bonuses[key] = 0.0
	_healer_circle_active_until = -1.0
	_healer_circle_tick_at = -1.0
	_tank_aura_active = false
	_class_skill_cooldown_until = 0.0
	_lock_ability_cooldown_until = 0.0
	_spin_attack_cooldown_until = 0.0
	_mage_special_summon_cooldown_until = 0.0
	_cleanup_mage_special_summons()
	for summon in _mage_special_summons:
		if summon != null and is_instance_valid(summon):
			summon.queue_free()
	_mage_special_summons.clear()
	var kept_inventory: Array[Dictionary] = []
	for entry in inventory_items:
		var item := _normalize_inventory_item((entry as Dictionary).duplicate(true))
		if _is_special_inventory_item(item):
			kept_inventory.append(item)
	inventory_items = kept_inventory
	var kept_equipped: Dictionary = {}
	for slot in equipped_items.keys():
		var equipped_id := String(equipped_items.get(slot, ""))
		for item in inventory_items:
			if String(item.get("id", "")) == equipped_id:
				kept_equipped[String(slot)] = equipped_id
				break
	equipped_items = kept_equipped
	coins = 0
	global.coins = 0
	sword_rarity_tier = 0
	_inventory_consumed_attack_bonus = 0
	normal_slime_kill_count = 0
	slime_army_unlocked = false
	_recalculate_stats(false)
	_refresh_skill_derived_stats()
	_apply_inventory_equip_bonuses()
	current_health = current_max_health
	current_stamina = _get_effective_stamina_max()
	_update_stamina_bar()
	_update_hud_stats()
	_update_cooldown_ui()
	_update_skill_tree_ui()
	_update_slayer_menu_ui()
	_save_persistent_state()
	global.save_to_disk()

func _open_settings_menu() -> void:
	if _settings_overlay == null:
		return
	_settings_menu_open = true
	_settings_overlay.visible = true
	if _system_profile_name_input != null:
		_system_profile_name_input.text = global.gamertag
	if _system_profile_class_select != null:
		var classes := ["berserk", "healer", "mage", "tank"]
		var idx := classes.find(player_class_id)
		_system_profile_class_select.select(idx if idx >= 0 else 0)
	if _system_profile_status != null:
		_system_profile_status.text = ""
	if _system_warp_status != null:
		_system_warp_status.text = ""
	_refresh_warp_options()
	if _settings_brightness_slider != null:
		_settings_brightness_slider.value = _brightness_value
	if _settings_brightness_label != null:
		_settings_brightness_label.text = "Brightness: %d%%" % int(round(_brightness_value))
	_refresh_dungeon_settings_ui()
	_refresh_display_settings_ui()
	_refresh_controls_bindings_ui()
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func _close_settings_menu() -> void:
	if _settings_overlay == null:
		return
	_cancel_controls_rebind()
	_settings_menu_open = false
	_settings_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false

func _get_action_label(action: StringName) -> String:
	match String(action):
		"move_left":
			return "Move Left"
		"move_right":
			return "Move Right"
		"move_up":
			return "Move Up"
		"move_down":
			return "Move Down"
		"attack":
			return "Attack"
		"sprint":
			return "Sprint"
		"dash":
			return "Dash"
		"class_skill":
			return "Class Skill"
		"lock_ability":
			return "Lock Ability"
		"spin_attack":
			return "Spin Attack"
		"slime_army":
			return "Slime Army"
		"trial_potion":
			return "Trial Potion"
		"menu_skill_tree":
			return "Open/Close Skill Tree"
		"menu_slayer":
			return "Open/Close Slayer Menu"
		"menu_inventory":
			return "Open/Close Inventory"
		"menu_system":
			return "Open/Close System Menu"
		"menu_tutorial":
			return "Open/Close Tutorial"
		"menu_close":
			return "Close Current Menu"
		"hud_nav_prev":
			return "HUD Select Previous"
		"hud_nav_next":
			return "HUD Select Next"
		"hud_nav_activate":
			return "HUD Activate Selection"
		"skilltree_toggle_stats":
			return "Skill Tree Toggle Stats"
		_:
			return String(action)

func _input_event_to_text(event: InputEvent) -> String:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		var code := key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		match mouse_event.button_index:
			MOUSE_BUTTON_LEFT:
				return "Mouse Left"
			MOUSE_BUTTON_RIGHT:
				return "Mouse Right"
			MOUSE_BUTTON_MIDDLE:
				return "Mouse Middle"
			MOUSE_BUTTON_WHEEL_UP:
				return "Mouse Wheel Up"
			MOUSE_BUTTON_WHEEL_DOWN:
				return "Mouse Wheel Down"
			_:
				return "Mouse Button %d" % mouse_event.button_index
	return event.as_text()

func _get_action_bindings_text(action: StringName) -> String:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return "Unbound"
	var entries: Array[String] = []
	for event in events:
		entries.append(_input_event_to_text(event))
	return ", ".join(entries)

func _refresh_controls_bindings_ui() -> void:
	for action in _controls_action_buttons.keys():
		var btn_variant: Variant = _controls_action_buttons[action]
		if btn_variant is Button:
			var btn := btn_variant as Button
			btn.text = _get_action_bindings_text(StringName(action))
	_update_class_skill_button_text()

func _update_class_skill_button_text() -> void:
	if _class_skill_button == null:
		return
	_class_skill_button.text = "H  (%s)" % _get_action_bindings_text(&"class_skill")

func _on_rebind_button_pressed(action: StringName) -> void:
	_cancel_controls_rebind()
	_controls_waiting_action = action
	var now := Time.get_ticks_msec() / 1000.0
	_controls_capture_started_at = now
	var btn_variant: Variant = _controls_action_buttons.get(action, null)
	if btn_variant is Button:
		_controls_waiting_button = btn_variant as Button
		_controls_waiting_button.text = "Press key or mouse..."
	if _settings_rebind_hint_label != null:
		_settings_rebind_hint_label.text = "Binding \"%s\"... (ESC to cancel)" % _get_action_label(action)

func _cancel_controls_rebind() -> void:
	if _controls_waiting_button != null and is_instance_valid(_controls_waiting_button):
		_controls_waiting_button.text = _get_action_bindings_text(_controls_waiting_action)
	_controls_waiting_button = null
	_controls_waiting_action = &""
	_controls_capture_started_at = -1.0
	if _settings_rebind_hint_label != null:
		_settings_rebind_hint_label.text = "Click an action, then press a key or mouse button."

func _handle_controls_rebind_capture(event: InputEvent) -> bool:
	if _controls_waiting_action == &"":
		return false
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return false
		if key_event.keycode == KEY_ESCAPE:
			_cancel_controls_rebind()
			return true
		_bind_action_to_single_event(_controls_waiting_action, key_event)
		return true
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if not mouse_event.pressed:
			return false
		var now := Time.get_ticks_msec() / 1000.0
		if (now - _controls_capture_started_at) < 0.16 and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			return false
		_bind_action_to_single_event(_controls_waiting_action, mouse_event)
		return true
	return false

func _bind_action_to_single_event(action: StringName, event: InputEvent) -> void:
	InputMap.action_erase_events(action)
	var cloned := event.duplicate() as InputEvent
	if cloned is InputEventKey:
		var cloned_key := cloned as InputEventKey
		if cloned_key.physical_keycode == 0:
			cloned_key.physical_keycode = cloned_key.keycode
		cloned_key.keycode = KEY_NONE
	InputMap.action_add_event(action, cloned)
	_refresh_controls_bindings_ui()
	_cancel_controls_rebind()
	_save_persistent_state()

func _on_reset_controls_pressed() -> void:
	for action in REBINDABLE_ACTIONS:
		InputMap.action_erase_events(action)
		var defaults := _get_default_action_events(action)
		for event in defaults:
			InputMap.action_add_event(action, event)
	_refresh_controls_bindings_ui()
	_cancel_controls_rebind()
	_save_persistent_state()

func _setup_math_menu_ui() -> void:
	if _hud_root == null:
		return
	_math_overlay = ColorRect.new()
	_math_overlay.visible = false
	_math_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_math_overlay.anchor_left = 0.0
	_math_overlay.anchor_top = 0.0
	_math_overlay.anchor_right = 1.0
	_math_overlay.anchor_bottom = 1.0
	_math_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_math_overlay)

	_math_panel = PanelContainer.new()
	_math_panel.anchor_left = 0.5
	_math_panel.anchor_right = 0.5
	_math_panel.anchor_top = 0.5
	_math_panel.anchor_bottom = 0.5
	_math_panel.offset_left = -420
	_math_panel.offset_right = 420
	_math_panel.offset_top = -250
	_math_panel.offset_bottom = 250
	_math_overlay.add_child(_math_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.97)
	panel_style.border_color = Color(0.56, 0.43, 0.29, 0.74)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_math_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.97),
		Color(0.13, 0.19, 0.14, 0.97),
		Color(0.56, 0.43, 0.29, 0.74),
		Color(0.64, 0.51, 0.35, 0.78)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_math_panel.add_child(margin)

	var math_scroll := ScrollContainer.new()
	math_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	math_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(math_scroll)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 10)
	math_scroll.add_child(root)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	root.add_child(header_row)

	var title := Label.new()
	title.text = "MATH"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_font_size_override("font_size", 22)
	header_row.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(78, 0)
	close_btn.pressed.connect(_close_math_menu)
	header_row.add_child(close_btn)

	var subtitle := Label.new()
	subtitle.text = "Write notes, draw by hand with mouse or trackpad, and calculate expressions."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.modulate = Color(0.86, 0.92, 1.0, 0.92)
	root.add_child(subtitle)

	var page_row := HBoxContainer.new()
	page_row.add_theme_constant_override("separation", 8)
	root.add_child(page_row)

	_math_page_name_input = LineEdit.new()
	_math_page_name_input.placeholder_text = "Page name"
	_math_page_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_row.add_child(_math_page_name_input)

	var save_page_btn := Button.new()
	save_page_btn.text = "Save Page"
	save_page_btn.custom_minimum_size = Vector2(110, 0)
	save_page_btn.pressed.connect(_on_math_save_page_pressed)
	page_row.add_child(save_page_btn)

	var rename_page_btn := Button.new()
	rename_page_btn.text = "Rename"
	rename_page_btn.custom_minimum_size = Vector2(96, 0)
	rename_page_btn.pressed.connect(_on_math_rename_page_pressed)
	page_row.add_child(rename_page_btn)

	var export_page_btn := Button.new()
	export_page_btn.text = "Export File"
	export_page_btn.custom_minimum_size = Vector2(110, 0)
	export_page_btn.pressed.connect(_on_math_export_page_pressed)
	page_row.add_child(export_page_btn)

	var load_row := HBoxContainer.new()
	load_row.add_theme_constant_override("separation", 8)
	root.add_child(load_row)

	_math_page_select = OptionButton.new()
	_math_page_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_row.add_child(_math_page_select)

	var load_page_btn := Button.new()
	load_page_btn.text = "Load Page"
	load_page_btn.custom_minimum_size = Vector2(110, 0)
	load_page_btn.pressed.connect(_on_math_load_page_pressed)
	load_row.add_child(load_page_btn)

	var new_page_btn := Button.new()
	new_page_btn.text = "New Page"
	new_page_btn.custom_minimum_size = Vector2(110, 0)
	new_page_btn.pressed.connect(_on_math_new_page_pressed)
	load_row.add_child(new_page_btn)

	var body := HSplitContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.split_offset = 320
	root.add_child(body)

	var notes_column := VBoxContainer.new()
	notes_column.add_theme_constant_override("separation", 8)
	body.add_child(notes_column)

	var notes_title := Label.new()
	notes_title.text = "Pages"
	notes_title.add_theme_font_size_override("font_size", 18)
	notes_column.add_child(notes_title)

	_math_page_list = ItemList.new()
	_math_page_list.custom_minimum_size = Vector2(0, 120)
	_math_page_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_math_page_list.item_selected.connect(_on_math_page_list_selected)
	notes_column.add_child(_math_page_list)

	var notes_subtitle := Label.new()
	notes_subtitle.text = "Notes"
	notes_subtitle.add_theme_font_size_override("font_size", 18)
	notes_column.add_child(notes_subtitle)

	var school_mode_btn := Button.new()
	school_mode_btn.text = "Open Fokus Mode"
	school_mode_btn.custom_minimum_size = Vector2(0, 32)
	school_mode_btn.pressed.connect(_open_math_school_mode)
	notes_column.add_child(school_mode_btn)
	_math_notes_edit = TextEdit.new()
	_math_notes_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_math_notes_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_math_notes_edit.placeholder_text = "Schreibe hier Mathe-Notizen, Aufgaben oder Ideen auf..."
	_math_notes_edit.text_changed.connect(_on_math_notes_text_changed)
	notes_column.add_child(_math_notes_edit)

	var notes_button_row := HBoxContainer.new()
	notes_button_row.add_theme_constant_override("separation", 8)
	notes_column.add_child(notes_button_row)

	var clear_notes_btn := Button.new()
	clear_notes_btn.text = "Clear Notes"
	clear_notes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_notes_btn.pressed.connect(_on_math_clear_notes_pressed)
	notes_button_row.add_child(clear_notes_btn)

	var right_column := VBoxContainer.new()
	right_column.add_theme_constant_override("separation", 8)
	body.add_child(right_column)

	var draw_title := Label.new()
	draw_title.text = "Handwriting"
	draw_title.add_theme_font_size_override("font_size", 18)
	right_column.add_child(draw_title)

	var draw_frame := PanelContainer.new()
	draw_frame.custom_minimum_size = Vector2(0, 220)
	draw_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var draw_style := StyleBoxFlat.new()
	draw_style.bg_color = Color(0.07, 0.10, 0.14, 0.96)
	draw_style.border_color = Color(0.46, 0.56, 0.66, 0.46)
	draw_style.set_border_width_all(1)
	draw_style.set_corner_radius_all(8)
	draw_frame.add_theme_stylebox_override("panel", draw_style)
	right_column.add_child(draw_frame)

	var draw_margin := MarginContainer.new()
	draw_margin.add_theme_constant_override("margin_left", 6)
	draw_margin.add_theme_constant_override("margin_right", 6)
	draw_margin.add_theme_constant_override("margin_top", 6)
	draw_margin.add_theme_constant_override("margin_bottom", 6)
	draw_frame.add_child(draw_margin)

	_math_canvas = MATH_CANVAS_SCRIPT.new()
	_math_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_math_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _math_canvas.has_method("set_navigation_enabled"):
		_math_canvas.call("set_navigation_enabled", false)
	if _math_canvas.has_signal("text_fields_changed"):
		_math_canvas.connect("text_fields_changed", Callable(self, "_on_math_canvas_text_fields_changed").bind(false))
	draw_margin.add_child(_math_canvas)

	var draw_buttons := HBoxContainer.new()
	draw_buttons.add_theme_constant_override("separation", 8)
	right_column.add_child(draw_buttons)

	var add_textfield_btn := Button.new()
	add_textfield_btn.text = "Add Textfeld"
	add_textfield_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_textfield_btn.pressed.connect(_on_math_add_text_field_pressed)
	draw_buttons.add_child(add_textfield_btn)

	var undo_canvas_btn := Button.new()
	undo_canvas_btn.text = "Undo"
	undo_canvas_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_canvas_btn.pressed.connect(_on_math_undo_canvas_pressed)
	draw_buttons.add_child(undo_canvas_btn)

	var clear_canvas_btn := Button.new()
	clear_canvas_btn.text = "Clear Drawing"
	clear_canvas_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_canvas_btn.pressed.connect(_on_math_clear_canvas_pressed)
	draw_buttons.add_child(clear_canvas_btn)

	var calc_title := Label.new()
	calc_title.text = "Calculator"
	calc_title.add_theme_font_size_override("font_size", 18)
	right_column.add_child(calc_title)

	var calc_row := HBoxContainer.new()
	calc_row.add_theme_constant_override("separation", 8)
	right_column.add_child(calc_row)

	_math_expression_input = LineEdit.new()
	_math_expression_input.placeholder_text = "z.B. (12+8)*3/2"
	_math_expression_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_math_expression_input.text_submitted.connect(_on_math_calculate_pressed)
	calc_row.add_child(_math_expression_input)

	var calc_button := Button.new()
	calc_button.text = "Calculate"
	calc_button.custom_minimum_size = Vector2(110, 0)
	calc_button.pressed.connect(_on_math_calculate_button_pressed)
	calc_row.add_child(calc_button)

	_math_result_label = Label.new()
	_math_result_label.text = "Result: -"
	_math_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_math_result_label.modulate = Color(0.95, 0.98, 1.0, 0.95)
	right_column.add_child(_math_result_label)

	var keypad := GridContainer.new()
	keypad.columns = 4
	keypad.add_theme_constant_override("h_separation", 6)
	keypad.add_theme_constant_override("v_separation", 6)
	right_column.add_child(keypad)

	for key_text in ["7", "8", "9", "/", "4", "5", "6", "*", "1", "2", "3", "-", "0", ".", "(", ")", "+", "C", "Del", "="]:
		var key_button := Button.new()
		key_button.text = key_text
		key_button.custom_minimum_size = Vector2(0, 34)
		key_button.pressed.connect(_on_math_keypad_pressed.bind(key_text))
		keypad.add_child(key_button)

	var hint := Label.new()
	hint.text = "Warp bleibt im System-Menü. Hier ist nur dein Mathe-Block."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

	_math_school_overlay = ColorRect.new()
	_math_school_overlay.visible = false
	_math_school_overlay.color = Color(0.02, 0.04, 0.08, 0.98)
	_math_school_overlay.anchor_left = 0.0
	_math_school_overlay.anchor_top = 0.0
	_math_school_overlay.anchor_right = 1.0
	_math_school_overlay.anchor_bottom = 1.0
	_math_school_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_math_overlay.add_child(_math_school_overlay)

	var school_margin := MarginContainer.new()
	school_margin.anchor_left = 0.0
	school_margin.anchor_top = 0.0
	school_margin.anchor_right = 1.0
	school_margin.anchor_bottom = 1.0
	school_margin.add_theme_constant_override("margin_left", 18)
	school_margin.add_theme_constant_override("margin_right", 18)
	school_margin.add_theme_constant_override("margin_top", 18)
	school_margin.add_theme_constant_override("margin_bottom", 18)
	_math_school_overlay.add_child(school_margin)

	var school_root := VBoxContainer.new()
	school_root.add_theme_constant_override("separation", 10)
	school_margin.add_child(school_root)

	var school_header := HBoxContainer.new()
	school_header.add_theme_constant_override("separation", 8)
	school_root.add_child(school_header)

	var school_title := Label.new()
	school_title.text = "FOKUS MODE"
	school_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	school_title.add_theme_font_size_override("font_size", 24)
	school_header.add_child(school_title)

	var school_hint := Label.new()
	school_hint.text = "Mausrad zoomt, rechte Maustaste bewegt, M schliesst"
	school_hint.modulate = Color(0.88, 0.92, 1.0, 0.88)
	school_header.add_child(school_hint)

	var school_add_textfield_btn := Button.new()
	school_add_textfield_btn.text = "Add Textfeld"
	school_add_textfield_btn.custom_minimum_size = Vector2(120, 0)
	school_add_textfield_btn.pressed.connect(_on_math_add_text_field_pressed)
	school_header.add_child(school_add_textfield_btn)

	var school_clear_btn := Button.new()
	school_clear_btn.text = "Clear"
	school_clear_btn.custom_minimum_size = Vector2(86, 0)
	school_clear_btn.pressed.connect(_on_math_clear_canvas_pressed)
	school_header.add_child(school_clear_btn)

	var school_undo_btn := Button.new()
	school_undo_btn.text = "Undo"
	school_undo_btn.custom_minimum_size = Vector2(86, 0)
	school_undo_btn.pressed.connect(_on_math_undo_canvas_pressed)
	school_header.add_child(school_undo_btn)

	var school_close_btn := Button.new()
	school_close_btn.text = "Close"
	school_close_btn.custom_minimum_size = Vector2(86, 0)
	school_close_btn.pressed.connect(_close_math_school_mode)
	school_header.add_child(school_close_btn)

	var school_frame := PanelContainer.new()
	school_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var school_style := StyleBoxFlat.new()
	school_style.bg_color = Color(0.06, 0.08, 0.12, 0.98)
	school_style.border_color = Color(0.54, 0.64, 0.76, 0.48)
	school_style.set_border_width_all(1)
	school_style.set_corner_radius_all(10)
	school_frame.add_theme_stylebox_override("panel", school_style)
	school_root.add_child(school_frame)

	var school_draw_margin := MarginContainer.new()
	school_draw_margin.add_theme_constant_override("margin_left", 8)
	school_draw_margin.add_theme_constant_override("margin_right", 8)
	school_draw_margin.add_theme_constant_override("margin_top", 8)
	school_draw_margin.add_theme_constant_override("margin_bottom", 8)
	school_frame.add_child(school_draw_margin)

	_math_school_canvas = MATH_CANVAS_SCRIPT.new()
	_math_school_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_math_school_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _math_school_canvas.has_method("set_navigation_enabled"):
		_math_school_canvas.call("set_navigation_enabled", true)
	if _math_school_canvas.has_signal("text_fields_changed"):
		_math_school_canvas.connect("text_fields_changed", Callable(self, "_on_math_canvas_text_fields_changed").bind(true))
	school_draw_margin.add_child(_math_school_canvas)

func _open_math_menu() -> void:
	if _math_overlay == null:
		return
	_math_menu_open = true
	_math_overlay.visible = true
	_math_school_open = false
	if _math_school_overlay != null:
		_math_school_overlay.visible = false
	_refresh_math_page_select()
	if not _math_active_page_name.is_empty() and _math_saved_pages.has(_math_active_page_name):
		var active_page: Variant = _math_saved_pages.get(_math_active_page_name, {})
		if active_page is Dictionary:
			_apply_math_page(active_page as Dictionary, _math_active_page_name)
	else:
		if _math_notes_edit != null:
			_math_notes_edit.text = _math_notes_text
		if _math_page_name_input != null:
			_math_page_name_input.text = _math_active_page_name
		if _math_expression_input != null:
			_math_expression_input.text = ""
		if _math_result_label != null:
			_math_result_label.text = "Result: -"
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func _close_math_menu() -> void:
	if _math_overlay == null:
		return
	if _math_school_open:
		_close_math_school_mode()
	if _math_notes_edit != null:
		_math_notes_text = _math_notes_edit.text
	_save_persistent_state()
	_math_menu_open = false
	_math_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false

func _on_math_notes_text_changed() -> void:
	if _math_notes_edit != null:
		_math_notes_text = _math_notes_edit.text

func _on_math_clear_notes_pressed() -> void:
	if _math_notes_edit != null:
		_math_notes_edit.text = ""
	_math_notes_text = ""

func _on_math_clear_canvas_pressed() -> void:
	if _math_canvas != null and _math_canvas.has_method("clear_canvas"):
		_math_canvas.call("clear_canvas")
	if _math_school_canvas != null and _math_school_canvas.has_method("clear_canvas"):
		_math_school_canvas.call("clear_canvas")

func _on_math_undo_canvas_pressed() -> void:
	if _math_school_open:
		if _math_school_canvas != null and _math_school_canvas.has_method("undo_last_stroke"):
			_math_school_canvas.call("undo_last_stroke")
		if _math_canvas != null and _math_canvas.has_method("set_strokes_data") and _math_school_canvas != null and _math_school_canvas.has_method("get_strokes_data"):
			_math_canvas.call("set_strokes_data", _math_school_canvas.call("get_strokes_data"))
		return
	if _math_canvas != null and _math_canvas.has_method("undo_last_stroke"):
		_math_canvas.call("undo_last_stroke")
	if _math_school_canvas != null and _math_school_canvas.has_method("set_strokes_data") and _math_canvas != null and _math_canvas.has_method("get_strokes_data"):
		_math_school_canvas.call("set_strokes_data", _math_canvas.call("get_strokes_data"))

func _sanitize_math_page_name(name_value: String) -> String:
	var cleaned := name_value.strip_edges()
	if cleaned.is_empty():
		return ""
	var invalid_chars := ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"]
	for invalid_char in invalid_chars:
		cleaned = cleaned.replace(invalid_char, "_")
	return cleaned.substr(0, min(cleaned.length(), 48))

func _get_math_canvas_strokes() -> Array[PackedVector2Array]:
	if _math_canvas != null and _math_canvas.has_method("get_strokes_data"):
		return _math_canvas.call("get_strokes_data") as Array[PackedVector2Array]
	return []

func _get_active_math_canvas() -> Control:
	if _math_school_open and _math_school_canvas != null:
		return _math_school_canvas
	return _math_canvas

func _get_math_text_fields() -> Array[String]:
	var active_canvas := _get_active_math_canvas()
	if active_canvas != null and active_canvas.has_method("get_text_fields_data"):
		return active_canvas.call("get_text_fields_data") as Array[String]
	return []

func _set_math_text_fields(text_fields: Array[String]) -> void:
	if _math_canvas != null and _math_canvas.has_method("set_text_fields_data"):
		_math_canvas.call("set_text_fields_data", text_fields)
	if _math_school_canvas != null and _math_school_canvas.has_method("set_text_fields_data"):
		_math_school_canvas.call("set_text_fields_data", text_fields)

func _on_math_add_text_field_pressed() -> void:
	var active_canvas := _get_active_math_canvas()
	if active_canvas != null and active_canvas.has_method("add_text_field"):
		active_canvas.call("add_text_field")
	if _math_result_label != null and not _math_school_open:
		_math_result_label.text = "Result: Textfeld hinzugefuegt"

func _on_math_canvas_text_fields_changed(text_fields: Array, from_school_canvas: bool) -> void:
	if _math_text_fields_syncing:
		return
	_math_text_fields_syncing = true
	var target_canvas: Control = _math_school_canvas if not from_school_canvas else _math_canvas
	if target_canvas != null and target_canvas.has_method("set_text_fields_data"):
		var typed_text_fields: Array[String] = []
		for text_value in text_fields:
			typed_text_fields.append(String(text_value))
		target_canvas.call("set_text_fields_data", typed_text_fields)
	_math_text_fields_syncing = false

func _set_math_canvas_strokes(strokes: Array[PackedVector2Array]) -> void:
	if _math_canvas != null and _math_canvas.has_method("set_strokes_data"):
		_math_canvas.call("set_strokes_data", strokes)
	if _math_school_canvas != null and _math_school_canvas.has_method("set_strokes_data"):
		_math_school_canvas.call("set_strokes_data", strokes)

func _serialize_math_strokes(strokes: Array[PackedVector2Array]) -> Array:
	var serialized: Array = []
	for stroke in strokes:
		var stroke_points: Array = []
		for point in stroke:
			stroke_points.append({"x": point.x, "y": point.y})
		serialized.append(stroke_points)
	return serialized

func _deserialize_math_strokes(serialized: Variant) -> Array[PackedVector2Array]:
	var strokes: Array[PackedVector2Array] = []
	if not (serialized is Array):
		return strokes
	for stroke_variant in serialized as Array:
		if not (stroke_variant is Array):
			continue
		var stroke := PackedVector2Array()
		for point_variant in stroke_variant as Array:
			if point_variant is Dictionary:
				stroke.append(Vector2(float((point_variant as Dictionary).get("x", 0.0)), float((point_variant as Dictionary).get("y", 0.0))))
		if not stroke.is_empty():
			strokes.append(stroke)
	return strokes

func _capture_current_math_page() -> Dictionary:
	return {
		"notes": _math_notes_edit.text if _math_notes_edit != null else _math_notes_text,
		"expression": _math_expression_input.text if _math_expression_input != null else "",
		"strokes": _serialize_math_strokes(_get_math_canvas_strokes()),
		"text_fields": _get_math_text_fields(),
	}

func _apply_math_page(page: Dictionary, page_name: String) -> void:
	_math_active_page_name = page_name
	_math_notes_text = String(page.get("notes", ""))
	if _math_notes_edit != null:
		_math_notes_edit.text = _math_notes_text
	if _math_expression_input != null:
		_math_expression_input.text = String(page.get("expression", ""))
	if _math_result_label != null:
		_math_result_label.text = "Result: -"
	_set_math_canvas_strokes(_deserialize_math_strokes(page.get("strokes", [])))
	var page_text_fields: Array[String] = []
	var text_fields_variant: Variant = page.get("text_fields", [])
	if text_fields_variant is Array:
		for text_value in text_fields_variant as Array:
			page_text_fields.append(String(text_value))
	_set_math_text_fields(page_text_fields)
	if _math_page_name_input != null:
		_math_page_name_input.text = page_name
	_refresh_math_page_select()

func _refresh_math_page_select() -> void:
	var page_names := PackedStringArray(_math_saved_pages.keys())
	page_names.sort()
	var selected_index := -1
	if _math_page_select != null:
		_math_page_select.clear()
	if _math_page_list != null:
		_math_page_list.clear()
	for i in range(page_names.size()):
		var page_name := String(page_names[i])
		if _math_page_select != null:
			_math_page_select.add_item(page_name)
		if _math_page_list != null:
			_math_page_list.add_item(page_name)
		if page_name == _math_active_page_name:
			selected_index = i
	if selected_index >= 0 and _math_page_select != null:
		_math_page_select.select(selected_index)
	if selected_index >= 0 and _math_page_list != null:
		_math_page_list.select(selected_index)

func _on_math_page_list_selected(index: int) -> void:
	if _math_page_list == null:
		return
	var page_name := _math_page_list.get_item_text(index)
	var saved_page: Variant = _math_saved_pages.get(page_name, {})
	if saved_page is Dictionary:
		_apply_math_page(saved_page as Dictionary, page_name)
		if _math_result_label != null:
			_math_result_label.text = "Result: Loaded page \"%s\"" % page_name

func _on_math_save_page_pressed() -> void:
	if _math_page_name_input == null:
		return
	var page_name := _sanitize_math_page_name(_math_page_name_input.text)
	if page_name.is_empty():
		if _math_result_label != null:
			_math_result_label.text = "Result: Enter a page name first"
		return
	_math_saved_pages[page_name] = _capture_current_math_page()
	_math_active_page_name = page_name
	_refresh_math_page_select()
	_save_persistent_state()
	if _math_result_label != null:
		_math_result_label.text = "Result: Saved page \"%s\"" % page_name

func _on_math_new_page_pressed() -> void:
	var page_index := _math_saved_pages.size() + 1
	var page_name := "Page %d" % page_index
	while _math_saved_pages.has(page_name):
		page_index += 1
		page_name = "Page %d" % page_index
	_math_active_page_name = page_name
	_math_notes_text = ""
	if _math_notes_edit != null:
		_math_notes_edit.text = ""
	if _math_expression_input != null:
		_math_expression_input.text = ""
	if _math_result_label != null:
		_math_result_label.text = "Result: New page ready"
	_set_math_canvas_strokes([])
	var empty_text_fields: Array[String] = []
	_set_math_text_fields(empty_text_fields)
	if _math_page_name_input != null:
		_math_page_name_input.text = page_name
	_refresh_math_page_select()

func _on_math_rename_page_pressed() -> void:
	if _math_page_name_input == null:
		return
	var old_name := _math_active_page_name
	if old_name.is_empty() and _math_page_select != null and _math_page_select.item_count > 0:
		old_name = _math_page_select.get_item_text(_math_page_select.selected)
	var new_name := _sanitize_math_page_name(_math_page_name_input.text)
	if old_name.is_empty() or new_name.is_empty():
		if _math_result_label != null:
			_math_result_label.text = "Result: Load a page and enter a new name"
		return
	if old_name == new_name:
		if _math_result_label != null:
			_math_result_label.text = "Result: Page already has that name"
		return
	if _math_saved_pages.has(new_name):
		if _math_result_label != null:
			_math_result_label.text = "Result: Page name already exists"
		return
	var page_payload: Variant = _math_saved_pages.get(old_name, {})
	if not (page_payload is Dictionary):
		page_payload = _capture_current_math_page()
	_math_saved_pages.erase(old_name)
	_math_saved_pages[new_name] = page_payload
	_math_active_page_name = new_name
	_refresh_math_page_select()
	_save_persistent_state()
	if _math_result_label != null:
		_math_result_label.text = "Result: Renamed to \"%s\"" % new_name

func _on_math_load_page_pressed() -> void:
	if _math_page_select == null or _math_page_select.item_count <= 0:
		if _math_result_label != null:
			_math_result_label.text = "Result: No saved pages yet"
		return
	var page_name := _math_page_select.get_item_text(_math_page_select.selected)
	var saved_page: Variant = _math_saved_pages.get(page_name, {})
	if saved_page is Dictionary:
		_apply_math_page(saved_page as Dictionary, page_name)
		if _math_result_label != null:
			_math_result_label.text = "Result: Loaded page \"%s\"" % page_name

func _on_math_export_page_pressed() -> void:
	var page_name := _sanitize_math_page_name(_math_page_name_input.text if _math_page_name_input != null else _math_active_page_name)
	if page_name.is_empty():
		page_name = "math_page"
	var page_payload := _capture_current_math_page()
	var export_dir := "user://math_pages"
	DirAccess.make_dir_recursive_absolute(export_dir)
	var export_path := "%s/%s.json" % [export_dir, page_name]
	var file := FileAccess.open(export_path, FileAccess.WRITE)
	if file == null:
		if _math_result_label != null:
			_math_result_label.text = "Result: Export failed"
		return
	file.store_string(JSON.stringify(page_payload, "\t"))
	file.close()
	var absolute_path := ProjectSettings.globalize_path(export_path)
	if _math_result_label != null:
		_math_result_label.text = "Result: Exported to %s" % absolute_path

func _open_math_school_mode() -> void:
	if _math_school_overlay == null:
		return
	_math_school_open = true
	if _math_school_canvas != null and _math_school_canvas.has_method("set_strokes_data") and _math_canvas != null and _math_canvas.has_method("get_strokes_data"):
		_math_school_canvas.call("set_strokes_data", _math_canvas.call("get_strokes_data"))
	if _math_school_canvas != null and _math_school_canvas.has_method("set_text_fields_data") and _math_canvas != null and _math_canvas.has_method("get_text_fields_data"):
		_math_school_canvas.call("set_text_fields_data", _math_canvas.call("get_text_fields_data"))
	_math_school_overlay.visible = true

func _close_math_school_mode() -> void:
	if _math_school_overlay == null:
		return
	if _math_canvas != null and _math_canvas.has_method("set_strokes_data") and _math_school_canvas != null and _math_school_canvas.has_method("get_strokes_data"):
		_math_canvas.call("set_strokes_data", _math_school_canvas.call("get_strokes_data"))
	if _math_canvas != null and _math_canvas.has_method("set_text_fields_data") and _math_school_canvas != null and _math_school_canvas.has_method("get_text_fields_data"):
		_math_canvas.call("set_text_fields_data", _math_school_canvas.call("get_text_fields_data"))
	_math_school_open = false
	_math_school_overlay.visible = false

func _on_math_calculate_button_pressed() -> void:
	_on_math_calculate_pressed("")

func _on_math_calculate_pressed(_submitted_text: String) -> void:
	if _math_expression_input == null or _math_result_label == null:
		return
	var expression_text := _math_expression_input.text.strip_edges()
	if expression_text.is_empty():
		_math_result_label.text = "Result: -"
		return
	var expression := Expression.new()
	var parse_error := expression.parse(expression_text, PackedStringArray())
	if parse_error != OK:
		_math_result_label.text = "Result: Invalid expression"
		return
	var result: Variant = expression.execute([], self, false)
	if expression.has_execute_failed():
		_math_result_label.text = "Result: Calculation failed"
		return
	_math_result_label.text = "Result: %s" % str(result)

func _on_math_keypad_pressed(key_text: String) -> void:
	if _math_expression_input == null:
		return
	match key_text:
		"C":
			_math_expression_input.text = ""
			if _math_result_label != null:
				_math_result_label.text = "Result: -"
		"Del":
			if not _math_expression_input.text.is_empty():
				_math_expression_input.text = _math_expression_input.text.substr(0, _math_expression_input.text.length() - 1)
		"=":
			_on_math_calculate_button_pressed()
		_:
			_math_expression_input.text += key_text
	_math_expression_input.grab_focus()
	_math_expression_input.caret_column = _math_expression_input.text.length()

func _setup_tutorial_menu_ui() -> void:
	if _hud_root == null:
		return
	_tutorial_overlay = ColorRect.new()
	_tutorial_overlay.visible = false
	_tutorial_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_tutorial_overlay.anchor_left = 0.0
	_tutorial_overlay.anchor_top = 0.0
	_tutorial_overlay.anchor_right = 1.0
	_tutorial_overlay.anchor_bottom = 1.0
	_tutorial_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_tutorial_overlay)

	_tutorial_panel = PanelContainer.new()
	_tutorial_panel.anchor_left = 0.5
	_tutorial_panel.anchor_right = 0.5
	_tutorial_panel.anchor_top = 0.5
	_tutorial_panel.anchor_bottom = 0.5
	_tutorial_panel.offset_left = -320
	_tutorial_panel.offset_right = 320
	_tutorial_panel.offset_top = -220
	_tutorial_panel.offset_bottom = 220
	_tutorial_overlay.add_child(_tutorial_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.97)
	panel_style.border_color = Color(0.56, 0.43, 0.29, 0.74)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_tutorial_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.97),
		Color(0.13, 0.19, 0.14, 0.97),
		Color(0.56, 0.43, 0.29, 0.74),
		Color(0.64, 0.51, 0.35, 0.78)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_tutorial_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var title := Label.new()
	title.text = "TUTORIAL: CONTROLS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	root.add_child(title)

	var text := RichTextLabel.new()
	text.fit_content = false
	text.scroll_active = true
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.bbcode_enabled = true
	text.text = "[b]Movement & Combat[/b]\nUse your current Move bindings to walk.\nUse your current Sprint binding to sprint (uses stamina).\nUse your current Attack binding to attack.\nUse your current Spin Attack binding for the AoE spin.\nUse your current Dash binding to dash.\nUse your current Class Skill binding to trigger your class ability.\nUse your current Lock Ability binding when Defense is maxed.\nUse your current Slime Army binding once the secret slime unlock is earned.\nUse your current Trial Potion binding in Rimuru Trial.\n\n[b]Menus[/b]\nSkill Tree, Slayer, Inventory, System and Tutorial can all be rebound.\nUse your current \"Close Menu\" binding to close open menus.\n\n[b]Skill Tree Extra[/b]\nToggle Stats can be rebound in System > Controls.\nMouse wheel = zoom\nHold left mouse and drag = pan\n\n[b]HUD Navigation[/b]\nSelect Previous / Select Next / Activate Selection are all rebindable.\n\n[b]Tip[/b]\nOpen [System -> Controls] anytime to change keys like in Minecraft."
	root.add_child(text)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(0, 32)
	close_btn.pressed.connect(_close_tutorial_menu)
	root.add_child(close_btn)

	var hint := Label.new()
	hint.text = "Close with your \"Close Menu\" or \"Open/Close Tutorial\" binding."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

func _open_tutorial_menu() -> void:
	if _tutorial_overlay == null:
		return
	_tutorial_menu_open = true
	_tutorial_overlay.visible = true
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func _close_tutorial_menu() -> void:
	if _tutorial_overlay == null:
		return
	_tutorial_menu_open = false
	_tutorial_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false

func _on_inventory_slot_pressed(index: int) -> void:
	_inventory_selected_index = index
	_update_inventory_ui()

func _on_inventory_equip_pressed() -> void:
	var item_index := _get_inventory_selected_item_index()
	if item_index < 0:
		return
	_equip_inventory_item(item_index)
	_update_inventory_ui()

func _on_inventory_use_pressed() -> void:
	var item_index := _get_inventory_selected_item_index()
	if item_index < 0:
		return
	_use_inventory_item(item_index)
	_update_inventory_ui()

func _on_inventory_buy_pressed() -> void:
	if _inventory_page == INVENTORY_PAGE_RNG:
		var rng_item_id := _get_selected_rng_item_id()
		if rng_item_id.is_empty():
			return
		if _has_inventory_item(rng_item_id):
			if _feedback_label != null:
				_feedback_label.text = "You already own that rune"
			return
		_wither_rng_target_id = rng_item_id
		_save_persistent_state()
		if _feedback_label != null:
			_feedback_label.text = "RNG target set to %s" % String(_get_inventory_item_template(rng_item_id).get("name", rng_item_id))
		_update_inventory_ui()
		return
	var shop_item_id := _get_selected_shop_item_id()
	if shop_item_id.is_empty():
		return
	_buy_inventory_shop_item(shop_item_id)
	_update_inventory_ui()

func _on_inventory_sell_pressed() -> void:
	var item_index := _get_inventory_selected_item_index()
	if item_index < 0:
		return
	_sell_inventory_item(item_index, false)
	_update_inventory_ui()

func _on_inventory_sell_stack_pressed() -> void:
	var item_index := _get_inventory_selected_item_index()
	if item_index < 0:
		return
	_sell_inventory_item(item_index, true)
	_update_inventory_ui()

func _on_inventory_upgrade_pressed() -> void:
	var item_index := _get_inventory_selected_item_index()
	if item_index < 0:
		return
	_upgrade_accessory(item_index)
	_update_inventory_ui()

func _buy_inventory_shop_item(item_id: String) -> void:
	var item_template := _get_inventory_item_template(item_id)
	if item_template.is_empty():
		return
	var price := SWORDMASTER_HEAL_POTION_COST if item_id == "heal_potion" else _get_accessory_shop_price(item_template)
	if not spend_coins(price):
		if _feedback_label != null:
			_feedback_label.text = "Not enough coins"
		return
	add_inventory_loot(item_id, 1)
	if _feedback_label != null:
		_feedback_label.text = "Bought %s for %d coins" % [String(item_template.get("name", item_id)), price]

func _sell_inventory_item(index: int, sell_all: bool = false) -> void:
	if index < 0 or index >= inventory_items.size():
		return
	var item := inventory_items[index]
	var item_id := String(item.get("id", ""))
	if _is_special_inventory_item(item):
		if _feedback_label != null:
			_feedback_label.text = "Special items cannot be sold"
		return
	if not SWORDMASTER_SELL_VALUES.has(item_id):
		return
	var count := int(item.get("count", 0))
	if count <= 0:
		return
	var sale_value := int(SWORDMASTER_SELL_VALUES[item_id])
	var sell_amount := count if sell_all else 1
	item["count"] = count - sell_amount
	inventory_items[index] = item
	add_coins(sale_value * sell_amount)
	if _feedback_label != null:
		_feedback_label.text = "Sold %s x%d for %d coins" % [String(item.get("name", "Item")), sell_amount, sale_value * sell_amount]
	if item["count"] <= 0 and _is_accessory_item(item):
		var slot := String(item.get("equip_slot", ""))
		if equipped_items.get(slot, "") == item_id:
			equipped_items.erase(slot)
	_apply_inventory_equip_bonuses()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()

func _upgrade_accessory(index: int) -> void:
	if index < 0 or index >= inventory_items.size():
		return
	var item := inventory_items[index]
	if not _is_accessory_item(item):
		return
	if int(item.get("count", 0)) <= 0:
		return
	var current_rarity_tier := int(item.get("accessory_rarity_tier", 0))
	if current_rarity_tier >= ACCESSORY_RARITY_NAMES.size() - 1:
		if _feedback_label != null:
			_feedback_label.text = "%s is already %s" % [String(item.get("name", "Accessory")), _get_accessory_rarity_name(current_rarity_tier)]
		return
	if not _consume_inventory_item("accessory_upgrader", 1):
		if _feedback_label != null:
			_feedback_label.text = "You need an Accessory Upgrader"
		return
	item["accessory_rarity_tier"] = current_rarity_tier + 1
	item = _recalculate_accessory_item_stats(item)
	inventory_items[index] = item
	_apply_inventory_equip_bonuses()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "%s rarity upgraded to %s" % [
			String(item.get("name", "Accessory")),
			_get_accessory_rarity_name(int(item.get("accessory_rarity_tier", 0)))
		]

func _equip_inventory_item(index: int) -> void:
	var item := inventory_items[index]
	if not bool(item.get("equippable", false)):
		return
	var count := int(item.get("count", 0))
	if count <= 0:
		return
	var slot := String(item.get("equip_slot", ""))
	if slot.is_empty():
		return
	var item_id := String(item.get("id", ""))
	if String(equipped_items.get(slot, "")) == item_id:
		equipped_items.erase(slot)
		if _feedback_label != null:
			_feedback_label.text = "%s unequipped" % _get_item_display_name(item)
	else:
		equipped_items[slot] = item_id
		if _feedback_label != null:
			_feedback_label.text = "%s equipped" % _get_item_display_name(item)
	_apply_inventory_equip_bonuses()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()

func _use_inventory_item(index: int) -> void:
	var item := inventory_items[index]
	if not bool(item.get("usable", false)):
		return
	var count := int(item.get("count", 0))
	if count <= 0:
		return
	var item_id := String(item.get("id", ""))
	if item_id == "heal_potion":
		var heal_amount := maxi(1, int(round(float(current_max_health) * 0.25)))
		heal(heal_amount)
		if _feedback_label != null:
			_feedback_label.text = "Heal Potion used"
	elif item_id == "power_tonic":
		_inventory_consumed_attack_bonus += 5
		_refresh_skill_derived_stats()
		if _feedback_label != null:
			_feedback_label.text = "Power Tonic used"
	else:
		return
	item["count"] = count - 1
	inventory_items[index] = item
	if item["count"] <= 0 and _is_accessory_item(item):
		var slot := String(item.get("equip_slot", ""))
		if equipped_items.get(slot, "") == item_id:
			equipped_items.erase(slot)
	_update_hud_stats()
	_save_persistent_state()

func _apply_inventory_equip_bonuses() -> void:
	_inventory_attack_bonus = 0
	_inventory_defense_bonus = 0
	_inventory_health_bonus = 0
	_inventory_speed_bonus = 0.0
	_inventory_crit_bonus = 0.0
	_inventory_range_bonus = 0.0
	var invalid_slots: Array[String] = []
	for slot in equipped_items.keys():
		var equipped_id := String(equipped_items[slot])
		var matched := false
		for item in inventory_items:
			if String(item.get("id", "")) != equipped_id:
				continue
			if int(item.get("count", 0)) <= 0:
				break
			matched = true
			_inventory_attack_bonus += int(item.get("attack_bonus", 0))
			_inventory_defense_bonus += int(item.get("defense_bonus", 0))
			_inventory_health_bonus += int(item.get("health_bonus", 0))
			_inventory_speed_bonus += float(item.get("speed_bonus", 0.0))
			_inventory_crit_bonus += float(item.get("crit_bonus", 0.0))
			_inventory_range_bonus += float(item.get("range_bonus", 0.0))
			break
		if not matched:
			invalid_slots.append(String(slot))
	for slot in invalid_slots:
		equipped_items.erase(slot)
	_refresh_attack_hitbox_range()

func _update_inventory_ui() -> void:
	if _inventory_grid == null:
		return
	_inventory_shop_item_ids = ["heal_potion"]
	for item_id in INVENTORY_ACCESSORY_SHOP_IDS:
		_inventory_shop_item_ids.append(item_id)
	_inventory_rng_item_ids.clear()
	for rune_id_variant in WITHER_RUNE_IDS:
		_inventory_rng_item_ids.append(String(rune_id_variant))
	_inventory_view_indices = _get_inventory_display_indices()
	var visible_entries := _inventory_view_indices.size()
	if _inventory_page == INVENTORY_PAGE_SHOP:
		visible_entries = _inventory_shop_item_ids.size()
	elif _inventory_page == INVENTORY_PAGE_RNG:
		visible_entries = _inventory_rng_item_ids.size()
	if visible_entries <= 0:
		_inventory_selected_index = -1
	elif _inventory_selected_index >= visible_entries:
		_inventory_selected_index = visible_entries - 1
	elif _inventory_selected_index < 0:
		_inventory_selected_index = 0
	for page_key in _inventory_page_buttons.keys():
		var page_button := _inventory_page_buttons[page_key] as Button
		if page_button == null:
			continue
		page_button.disabled = StringName(page_key) == _inventory_page
	match _inventory_page:
		INVENTORY_PAGE_ACCESSORIES:
			_inventory_title.text = "INVENTORY / ACCESSORIES"
		INVENTORY_PAGE_SHOP:
			_inventory_title.text = "INVENTORY / BUY"
		INVENTORY_PAGE_SELL:
			_inventory_title.text = "INVENTORY / SELL"
		INVENTORY_PAGE_RNG:
			_inventory_title.text = "INVENTORY / RNG"
		_:
			_inventory_title.text = "INVENTORY / ITEMS"
	for i in range(_inventory_slot_buttons.size()):
		var btn := _inventory_slot_buttons[i]
		var fill_color := Color(0.13, 0.20, 0.14, 0.92)
		var border_color := Color(0.52, 0.41, 0.28, 0.72)
		var style := StyleBoxFlat.new()
		var is_selected := i == _inventory_selected_index
		style.set_border_width_all(1)
		style.set_corner_radius_all(10)
		if i >= visible_entries:
			style.bg_color = Color(0.13, 0.20, 0.14, 0.92)
			style.border_color = Color(0.52, 0.41, 0.28, 0.72)
			btn.add_theme_stylebox_override("normal", style)
			btn.add_theme_stylebox_override("hover", style)
			btn.add_theme_stylebox_override("pressed", style)
			btn.text = "Empty"
			btn.disabled = true
			continue
		btn.disabled = false
		if _inventory_page == INVENTORY_PAGE_SHOP:
			var shop_item_id := _inventory_shop_item_ids[i]
			var shop_item := _get_inventory_item_template(shop_item_id)
			if _is_accessory_item(shop_item):
				var shop_rarity_color := _get_accessory_rarity_color(int(shop_item.get("accessory_rarity_tier", 0)))
				fill_color = shop_rarity_color.lerp(fill_color, 0.78)
				border_color = shop_rarity_color
			var shop_price := SWORDMASTER_HEAL_POTION_COST if shop_item_id == "heal_potion" else _get_accessory_shop_price(shop_item)
			btn.text = "%s\n%d coins" % [_get_item_display_name(shop_item), shop_price]
		elif _inventory_page == INVENTORY_PAGE_RNG:
			var rune_id := _inventory_rng_item_ids[i]
			var rune_item := _get_inventory_item_template(rune_id)
			var rune_progress := _get_wither_rng_progress(rune_id)
			var owned_text := "OWNED" if _has_inventory_item(rune_id) else "%d / %d RNG" % [rune_progress, WITHER_RUNE_RNG_COST]
			var rune_color := _get_accessory_rarity_color(int(rune_item.get("accessory_rarity_tier", 0)))
			fill_color = rune_color.lerp(fill_color, 0.78)
			border_color = rune_color
			btn.text = "%s\n%s" % [String(rune_item.get("name", "Rune")), owned_text]
		else:
			var item := inventory_items[_inventory_view_indices[i]]
			if _is_accessory_item(item):
				var rarity_color := _get_accessory_rarity_color(int(item.get("accessory_rarity_tier", 0)))
				fill_color = rarity_color.lerp(fill_color, 0.78)
				border_color = rarity_color
			btn.text = "%s\nx%d" % [_get_item_display_name(item), int(item.get("count", 0))]
		if is_selected:
			fill_color = fill_color.lerp(Color(0.32, 0.68, 0.42, 0.92), 0.55)
			border_color = border_color.lerp(Color(0.96, 0.88, 0.68, 1.0), 0.18)
		style.bg_color = fill_color
		style.border_color = border_color
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("pressed", style)

	if _inventory_selected_index < 0:
		_inventory_detail_name.text = "Select an item"
		_inventory_detail_type.text = "Type: -"
		_inventory_detail_desc.text = "-"
		_inventory_detail_name.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86, 1.0))
		_inventory_equip_button.disabled = true
		_inventory_use_button.disabled = true
		_inventory_buy_button.disabled = true
		_inventory_sell_button.disabled = true
		_inventory_sell_stack_button.disabled = true
		_inventory_upgrade_button.disabled = true
		return

	var selected_item: Dictionary
	if _inventory_page == INVENTORY_PAGE_SHOP:
		selected_item = _get_inventory_item_template(_inventory_shop_item_ids[_inventory_selected_index])
	elif _inventory_page == INVENTORY_PAGE_RNG:
		selected_item = _get_inventory_item_template(_inventory_rng_item_ids[_inventory_selected_index])
	else:
		selected_item = inventory_items[_inventory_view_indices[_inventory_selected_index]]
	_inventory_detail_name.text = _get_item_display_name(selected_item)
	_inventory_detail_name.add_theme_color_override("font_color", _get_accessory_rarity_color(int(selected_item.get("accessory_rarity_tier", 0))) if _is_accessory_item(selected_item) else Color(0.96, 0.94, 0.86, 1.0))
	_inventory_detail_type.text = "Type: %s" % String(selected_item.get("type", "unknown"))
	_inventory_detail_desc.text = _get_inventory_item_description(selected_item)
	var selected_count := int(selected_item.get("count", 0))
	var selected_item_id := String(selected_item.get("id", ""))
	var is_shop_page := _inventory_page == INVENTORY_PAGE_SHOP
	var is_rng_page := _inventory_page == INVENTORY_PAGE_RNG
	var is_accessory := _is_accessory_item(selected_item)
	_inventory_equip_button.disabled = is_shop_page or is_rng_page or (not bool(selected_item.get("equippable", false))) or selected_count <= 0
	_inventory_use_button.disabled = is_shop_page or is_rng_page or (not bool(selected_item.get("usable", false))) or selected_count <= 0
	_inventory_buy_button.disabled = (not is_shop_page and not is_rng_page)
	_inventory_sell_button.disabled = is_shop_page or is_rng_page or _inventory_page != INVENTORY_PAGE_SELL or not SWORDMASTER_SELL_VALUES.has(selected_item_id) or _is_special_inventory_item(selected_item)
	_inventory_sell_stack_button.disabled = _inventory_sell_button.disabled or selected_count <= 1
	_inventory_upgrade_button.disabled = is_shop_page or is_rng_page or (not is_accessory) or selected_count <= 0
	if is_shop_page:
		var price := SWORDMASTER_HEAL_POTION_COST if selected_item_id == "heal_potion" else _get_accessory_shop_price(selected_item)
		_inventory_buy_button.text = "Buy for %d coins" % price
		_inventory_buy_button.disabled = coins < price
	elif is_rng_page:
		_inventory_buy_button.text = "Current target" if selected_item_id == _wither_rng_target_id else "Set Target"
		_inventory_buy_button.disabled = _has_inventory_item(selected_item_id)
	else:
		_inventory_buy_button.text = "Buy"
	if is_accessory and not is_shop_page:
		var slot := String(selected_item.get("equip_slot", ""))
		var equipped := String(equipped_items.get(slot, "")) == selected_item_id
		_inventory_equip_button.text = "Unequip" if equipped else "Equip"
		var current_rarity_tier := int(selected_item.get("accessory_rarity_tier", 0))
		var upgrader_count := _get_inventory_item_count("accessory_upgrader")
		if current_rarity_tier >= ACCESSORY_RARITY_NAMES.size() - 1:
			_inventory_upgrade_button.text = "Rarity Maxed"
			_inventory_upgrade_button.disabled = true
		elif upgrader_count > 0:
			_inventory_upgrade_button.text = "Rarity -> %s  (Upgrader x%d)" % [
				_get_accessory_rarity_name(current_rarity_tier + 1),
				upgrader_count
			]
			_inventory_upgrade_button.disabled = false
		else:
			_inventory_upgrade_button.text = "Need Accessory Upgrader"
			_inventory_upgrade_button.disabled = true
	else:
		_inventory_equip_button.text = "Equip"
		_inventory_upgrade_button.text = "Upgrade Accessory"
	if _inventory_page == INVENTORY_PAGE_SELL and SWORDMASTER_SELL_VALUES.has(selected_item_id):
		var single_value := int(SWORDMASTER_SELL_VALUES[selected_item_id])
		_inventory_sell_button.text = "Sell 1 for %d coins" % single_value
		_inventory_sell_stack_button.text = "Sell stack for %d coins" % (single_value * selected_count)
	else:
		_inventory_sell_button.text = "Sell"
		_inventory_sell_stack_button.text = "Sell Whole Stack"
	if is_rng_page:
		var rng_progress := _get_wither_rng_progress(selected_item_id)
		var status_text := "Owned" if _has_inventory_item(selected_item_id) else "Progress: %d / %d RNG" % [rng_progress, WITHER_RUNE_RNG_COST]
		var target_text := "Current target" if selected_item_id == _wither_rng_target_id else "Not targeted"
		_inventory_detail_desc.text = "%s\n\n%s\n%s\nFloor RNG: F1-F50 gives floor x5 RNG. After F50, each floor adds +200 RNG.\nThese runes are special and cannot be sold." % [
			_get_inventory_item_description(selected_item),
			status_text,
			target_text,
		]

func _is_in_attacker_green_sector(attacker: Node) -> bool:
	if attacker == null or not is_instance_valid(attacker):
		return false
	if not (attacker is Node2D):
		return false
	if not attacker.has_method("_is_position_in_safe_sector"):
		return false
	var in_sector: Variant = attacker.call("_is_position_in_safe_sector", global_position)
	return bool(in_sector)

func _is_slayer_boss_source(source: Node) -> bool:
	if source == null or not is_instance_valid(source):
		return false
	if source.has_method("set_taro_level"):
		return true
	if source.has_method("get_team") and source.get_team() == &"boss":
		return true
	var source_script: Script = source.get_script()
	if source_script != null:
		var script_path := String(source_script.resource_path)
		if script_path.ends_with("/taro.gd") or script_path.ends_with("/rimuru.gd"):
			return true
	return false

func take_damage(damage_info: Dictionary) -> int:
	if not alive or not can_take_damage:
		return 0

	var source: Node = damage_info.get("source", null)
	var source_team: StringName = damage_info.get("team_tag", &"neutral")
	if source_team == team_tag and source_team != &"neutral":
		return 0

	var base_damage: int = int(damage_info.get("base_damage", 1))
	var is_crit: bool = bool(damage_info.get("is_crit", false))
	var crit_bonus: float = float(damage_info.get("crit_bonus", 1.5))
	var knockback_strength: float = float(damage_info.get("knockback", 0.0))
	var redirected_damage := bool(damage_info.get("tank_redirected", false))
	var redirect_defense_scale := float(damage_info.get("redirect_defense_scale", 1.0))
	if _has_active_meta_timer("slime_slayer_one_hit_until"):
		base_damage = maxi(base_damage, current_max_health + current_defense + 99999)

	if not redirected_damage and source_team != &"player":
		var guardian := _find_active_tank_guardian()
		if guardian != null:
			var redirect_amount := maxi(1, int(round(float(base_damage) * 0.5)))
			base_damage = maxi(1, base_damage - redirect_amount)
			var redirect_payload := damage_info.duplicate(true)
			redirect_payload["base_damage"] = redirect_amount
			redirect_payload["tank_redirected"] = true
			redirect_payload["redirect_defense_scale"] = 0.99
			guardian.take_damage(redirect_payload)

	var mitigated: int = 0
	if _is_slayer_boss_source(source):
		var scaled_damage := maxi(1, base_damage)
		if is_crit:
			scaled_damage = maxi(1, int(round(float(scaled_damage) * crit_bonus)))
		var normal_part := int(round(float(scaled_damage) * 0.40))
		normal_part = clampi(normal_part, 0, scaled_damage)
		var true_part := maxi(0, (scaled_damage - normal_part) - current_true_defense)
		var mitigated_normal := 0
		if normal_part > 0:
			mitigated_normal = maxi(1, normal_part - current_defense)
		mitigated = maxi(1, true_part + mitigated_normal)
	else:
		var defense_value := int(round(float(current_defense) * redirect_defense_scale))
		mitigated = maxi(1, base_damage - defense_value)
		if is_crit:
			mitigated = maxi(1, int(round(float(mitigated) * crit_bonus)))

	if source_team != &"player" and _is_in_attacker_green_sector(source):
		var reduction_multiplier: float = 1.0 - clampf(green_sector_damage_reduction, 0.0, 0.9)
		mitigated = maxi(1, int(round(float(mitigated) * reduction_multiplier)))
	if source_team != &"player" and _is_class("tank"):
		mitigated = maxi(1, int(round(float(mitigated) * (1.0 - _get_tank_damage_reduction()))))

	if source_team != &"player" and _has_active_wither_rune("wither_shield_rune") and _wither_shield_current > 0:
		var absorbed := mini(_wither_shield_current, mitigated)
		_wither_shield_current -= absorbed
		mitigated -= absorbed
	if mitigated <= 0:
		can_take_damage = false
		_invuln_timer.wait_time = maxf(invulnerability_duration, 0.5)
		_invuln_timer.start()
		emit_signal("damage_taken", source, 0, is_crit)
		return 0
	if source_team != &"player" and _has_active_wither_rune("wither_shield_rune") and mitigated >= current_health:
		current_health = 1
		_wither_shield_current = 0
		can_take_damage = false
		_invuln_timer.wait_time = maxf(invulnerability_duration, 0.5)
		_invuln_timer.start()
		_apply_knockback(source, knockback_strength)
		_flash_sprite()
		_spawn_damage_text(maxi(1, mitigated), is_crit)
		emit_signal("damage_taken", source, mitigated, is_crit)
		emit_signal("health_changed", current_health, current_max_health)
		_update_healthbar(true)
		return mitigated

	current_health = maxi(0, current_health - mitigated)
	can_take_damage = false
	_invuln_timer.wait_time = invulnerability_duration
	_invuln_timer.start()

	_apply_knockback(source, knockback_strength)
	_flash_sprite()
	_spawn_damage_text(mitigated, is_crit)

	emit_signal("damage_taken", source, mitigated, is_crit)
	emit_signal("health_changed", current_health, current_max_health)
	_update_healthbar(true)

	if source is Combatant:
		var combat_source: Combatant = source as Combatant
		if combat_source != null:
			combat_source._emit_damage_dealt(self, mitigated, is_crit)
	elif source != null and source.has_signal("damage_dealt"):
		source.emit_signal("damage_dealt", self, mitigated, is_crit)

	if current_health <= 0:
		_die(source)

	return mitigated

func _queue_initial_tutorial_messages() -> void:
	if not global.tutorial_intro_shown:
		global.tutorial_intro_shown = true
		global.queue_tutorial_text("Kill a slime")
	_check_level4_tutorial_unlock()

func heal(amount: int) -> void:
	if _has_active_meta_timer("slime_slayer_heal_block_until"):
		return
	super.heal(amount)

func _has_active_meta_timer(meta_key: String) -> bool:
	if not has_meta(meta_key):
		return false
	return Time.get_ticks_msec() / 1000.0 < float(get_meta(meta_key))

func _check_level4_tutorial_unlock() -> void:
	if global.tutorial_level4_shown:
		return
	if not global.tutorial_slime_killed:
		return
	if level < 4:
		return
	global.tutorial_level4_shown = true
	global.queue_tutorial_text("Go to the point where both paths end.")

func _setup_tutorial_prompt_ui() -> void:
	_tutorial_prompt_layer = CanvasLayer.new()
	_tutorial_prompt_layer.layer = 300
	add_child(_tutorial_prompt_layer)

	var shade := ColorRect.new()
	shade.anchor_left = 0.0
	shade.anchor_right = 1.0
	shade.anchor_top = 0.0
	shade.anchor_bottom = 1.0
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.color = Color(0.02, 0.04, 0.08, 0.70)
	_tutorial_prompt_layer.add_child(shade)

	_tutorial_prompt_panel = PanelContainer.new()
	_tutorial_prompt_panel.anchor_left = 0.5
	_tutorial_prompt_panel.anchor_right = 0.5
	_tutorial_prompt_panel.anchor_top = 1.0
	_tutorial_prompt_panel.anchor_bottom = 1.0
	_tutorial_prompt_panel.offset_left = -210
	_tutorial_prompt_panel.offset_right = 210
	_tutorial_prompt_panel.offset_top = -118
	_tutorial_prompt_panel.offset_bottom = -28
	_tutorial_prompt_layer.add_child(_tutorial_prompt_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.93, 0.96, 0.90, 0.96)
	panel_style.border_color = Color(0.56, 0.44, 0.28, 1.0)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(14)
	_tutorial_prompt_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.93, 0.96, 0.90, 0.96),
		Color(0.96, 0.98, 0.93, 0.96),
		Color(0.56, 0.44, 0.28, 1.0),
		Color(0.64, 0.52, 0.34, 1.0)
	)

	var prompt_margin := MarginContainer.new()
	prompt_margin.add_theme_constant_override("margin_left", 14)
	prompt_margin.add_theme_constant_override("margin_right", 14)
	prompt_margin.add_theme_constant_override("margin_top", 10)
	prompt_margin.add_theme_constant_override("margin_bottom", 10)
	_tutorial_prompt_panel.add_child(prompt_margin)

	_tutorial_prompt_label = Label.new()
	_tutorial_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tutorial_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tutorial_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_prompt_label.add_theme_font_size_override("font_size", 14)
	_tutorial_prompt_label.add_theme_color_override("font_color", Color(0.18, 0.28, 0.18, 1.0))
	prompt_margin.add_child(_tutorial_prompt_label)

	_tutorial_prompt_layer.visible = false

	_tutorial_prompt_delay_timer = Timer.new()
	_tutorial_prompt_delay_timer.one_shot = true
	_tutorial_prompt_delay_timer.wait_time = PROMPT_DISMISS_DELAY
	_tutorial_prompt_delay_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_tutorial_prompt_delay_timer)
	_tutorial_prompt_delay_timer.timeout.connect(_on_tutorial_prompt_delay_timeout)
	_on_viewport_resized()

func _consume_queued_tutorial_prompt() -> void:
	if _tutorial_prompt_active or _death_cutscene_active:
		return
	if _respawn_prompt_delay_until > 0.0:
		var now := Time.get_ticks_msec() / 1000.0
		if now < _respawn_prompt_delay_until:
			return
		_respawn_prompt_delay_until = -1.0
	var text := global.pop_tutorial_text()
	if text.is_empty():
		return
	_show_tutorial_prompt(text)

func _show_tutorial_prompt(text: String, on_close: Callable = Callable()) -> void:
	if _tutorial_prompt_layer == null or _tutorial_prompt_label == null:
		return
	if _skill_tree_open:
		_close_skill_tree()
	if _slayer_menu_open:
		_close_slayer_menu()
	if _inventory_menu_open:
		_close_inventory_menu()
	if _settings_menu_open:
		_close_settings_menu()
	if _tutorial_menu_open:
		_close_tutorial_menu()
	if _swordsmaster_trade_open:
		_close_swordsmaster_trade_menu()
	_tutorial_prompt_base_text = text.replace("your dead", "you're dead")
	_tutorial_prompt_callback = on_close
	_tutorial_prompt_can_close = false
	_tutorial_prompt_label.text = _tutorial_prompt_base_text
	_tutorial_prompt_layer.visible = true
	_tutorial_prompt_active = true
	if _tutorial_prompt_delay_timer != null:
		_tutorial_prompt_delay_timer.start()
	get_tree().paused = true

func _on_tutorial_prompt_delay_timeout() -> void:
	if not _tutorial_prompt_active:
		return
	_tutorial_prompt_can_close = true
	if _tutorial_prompt_label != null:
		_tutorial_prompt_label.text = _tutorial_prompt_base_text + "\n\nPress any key..."

func _dismiss_tutorial_prompt() -> void:
	if not _tutorial_prompt_active:
		return
	_tutorial_prompt_active = false
	_tutorial_prompt_can_close = false
	_tutorial_prompt_base_text = ""
	if _tutorial_prompt_delay_timer != null:
		_tutorial_prompt_delay_timer.stop()
	if _tutorial_prompt_layer != null:
		_tutorial_prompt_layer.visible = false
	var on_close := _tutorial_prompt_callback
	_tutorial_prompt_callback = Callable()
	if on_close.is_valid():
		on_close.call_deferred()
		return
	get_tree().paused = false
	call_deferred("_consume_queued_tutorial_prompt")

func skip_all_tutorial_prompts() -> void:
	if global.has_method("clear_tutorial_text_queue"):
		global.clear_tutorial_text_queue()
	if _tutorial_prompt_active:
		_tutorial_prompt_active = false
		_tutorial_prompt_can_close = false
		_tutorial_prompt_base_text = ""
		if _tutorial_prompt_delay_timer != null:
			_tutorial_prompt_delay_timer.stop()
		if _tutorial_prompt_layer != null:
			_tutorial_prompt_layer.visible = false
		_tutorial_prompt_callback = Callable()
	if not _death_cutscene_active:
		get_tree().paused = false

func _restore_persistent_state() -> void:
	var state: Dictionary = global.load_player_state()
	if state.is_empty():
		coins = global.coins
		_setup_inventory_defaults()
		_apply_inventory_equip_bonuses()
		_brightness_value = 50.0
		_apply_brightness_overlay()
		current_health = current_max_health
		current_stamina = _get_effective_stamina_max()
		return

	_apply_saved_action_bindings(state.get("action_bindings", {}))
	player_class_id = String(state.get("class_id", global.class_id))
	global.class_id = player_class_id
	_tank_aura_active = bool(state.get("tank_aura_active", false))
	_brightness_value = float(state.get("brightness_value", 50.0))
	_math_notes_text = String(state.get("math_notes_text", ""))
	_math_active_page_name = String(state.get("math_active_page_name", ""))
	_math_saved_pages.clear()
	var saved_math_pages: Variant = state.get("math_saved_pages", {})
	if saved_math_pages is Dictionary:
		for key in (saved_math_pages as Dictionary).keys():
			var page_name := String(key)
			var page_payload: Variant = (saved_math_pages as Dictionary).get(key, {})
			if page_payload is Dictionary:
				_math_saved_pages[page_name] = (page_payload as Dictionary).duplicate(true)
	_apply_brightness_overlay()
	_set_fullscreen_enabled(bool(state.get("fullscreen_enabled", false)), false)

	level = int(state.get("level", level))
	current_xp = int(state.get("current_xp", 0))
	xp_to_next_level = int(state.get("xp_to_next_level", base_xp_to_next_level))
	skill_xp = int(state.get("skill_xp", 0))
	rebirth_count = int(state.get("rebirth_count", 0))
	high_level_rebirth_count = int(state.get("high_level_rebirth_count", 0))
	normal_slime_kill_count = int(state.get("normal_slime_kill_count", 0))
	slime_army_unlocked = bool(state.get("slime_army_unlocked", normal_slime_kill_count >= SLIME_ARMY_KILL_REQUIREMENT))
	slime_army_cutscene_seen = bool(state.get("slime_army_cutscene_seen", false))
	highest_damage_dealt = int(state.get("highest_damage_dealt", 0))
	health_skill_level = int(state.get("health_skill_level", 0))
	attack_skill_level = int(state.get("attack_skill_level", 0))
	defense_skill_level = int(state.get("defense_skill_level", 0))
	speed_skill_level = int(state.get("speed_skill_level", 0))
	crit_skill_level = int(state.get("crit_skill_level", 0))
	attack_speed_skill_level = int(state.get("attack_speed_skill_level", 0))
	crit_damage_skill_level = int(state.get("crit_damage_skill_level", 0))
	true_defense_skill_level = int(state.get("true_defense_skill_level", 0))
	stamina_skill_level = int(state.get("stamina_skill_level", 0))
	regeneration_skill_level = int(state.get("regeneration_skill_level", 0))
	sword_rarity_tier = clampi(int(state.get("sword_rarity_tier", 0)), 0, SWORD_RARITY_NAMES.size() - 1)
	coins = int(state.get("coins", 0))
	var has_saved_inventory := state.has("inventory_items")
	var saved_inventory: Variant = state.get("inventory_items", [])
	inventory_items.clear()
	if saved_inventory is Array:
		for entry in (saved_inventory as Array):
			if entry is Dictionary:
				inventory_items.append(_normalize_inventory_item((entry as Dictionary).duplicate(true)))
	if inventory_items.is_empty() and not has_saved_inventory:
		_setup_inventory_defaults()
	var saved_equipped: Variant = state.get("equipped_items", {})
	equipped_items.clear()
	if saved_equipped is Dictionary:
		for key in (saved_equipped as Dictionary).keys():
			var slot_key := String(key)
			var equipped_id := String((saved_equipped as Dictionary)[key])
			if slot_key == "wither_rune" and WITHER_RUNE_IDS.has(equipped_id):
				var migrated_slot := String(WITHER_RUNE_SLOT_IDS.get(equipped_id, ""))
				if not migrated_slot.is_empty():
					equipped_items[migrated_slot] = equipped_id
			else:
				equipped_items[slot_key] = equipped_id
	var saved_wither_rng_target := String(state.get("wither_rng_target_id", _wither_rng_target_id))
	if WITHER_RUNE_IDS.has(saved_wither_rng_target):
		_wither_rng_target_id = saved_wither_rng_target
	var saved_wither_rng_progress: Variant = state.get("wither_rng_progress", {})
	if saved_wither_rng_progress is Dictionary:
		for rune_id_variant in WITHER_RUNE_IDS:
			var rune_id := String(rune_id_variant)
			_wither_rng_progress[rune_id] = int((saved_wither_rng_progress as Dictionary).get(rune_id, _wither_rng_progress.get(rune_id, 0)))
	_grant_named_starter_accessories_if_needed()
	_apply_inventory_equip_bonuses()
	_ensure_valid_wither_rng_target()
	core_skill_unlocked = bool(state.get(
		"core_skill_unlocked",
		health_skill_level > 0 or attack_skill_level > 0 or defense_skill_level > 0 or speed_skill_level > 0 or crit_skill_level > 0
	))
	speed_ult_unlocked = bool(state.get("speed_ult_unlocked", speed_skill_level >= SKILL_MAX_LEVEL))
	crit_ult_unlocked = bool(state.get("crit_ult_unlocked", crit_skill_level >= SKILL_MAX_LEVEL))
	speed_ult_enabled = bool(state.get("speed_ult_enabled", true))
	crit_ult_enabled = bool(state.get("crit_ult_enabled", true))
	dungeon_autoclear_enabled = bool(state.get("dungeon_autoclear_enabled", false)) and _has_lock_ability_unlocked()
	global.coins = coins
	global.taro_highest_defeated_level = int(state.get("taro_highest_defeated_level", global.taro_highest_defeated_level))
	global.taro_active_quest_level = int(state.get("taro_active_quest_level", global.taro_active_quest_level))
	global.slime_slayer_highest_defeated_tier = int(state.get("slime_slayer_highest_defeated_tier", global.slime_slayer_highest_defeated_tier))
	global.slime_slayer_active_tier = int(state.get("slime_slayer_active_tier", global.slime_slayer_active_tier))
	global.slime_slayer_in_progress = bool(state.get("slime_slayer_in_progress", global.slime_slayer_in_progress))
	global.slime_slayer_pending_spawn = bool(state.get("slime_slayer_pending_spawn", global.slime_slayer_pending_spawn))
	_recalculate_stats(false)
	_refresh_skill_derived_stats()
	if global.in_rimuru_trial:
		# Trial ignores normal level progression, but keeps skill-tree investments.
		level = 1
		current_xp = 0
		xp_to_next_level = base_xp_to_next_level
		_recalculate_stats(false)
		_refresh_skill_derived_stats()
	current_health = clampi(int(state.get("current_health", current_max_health)), 1, current_max_health)
	current_stamina = clampf(float(state.get("current_stamina", _get_effective_stamina_max())), 0.0, _get_effective_stamina_max())
	_update_level_label()

func _save_persistent_state() -> void:
	var state_to_save := {
		"level": level,
		"current_xp": current_xp,
		"xp_to_next_level": xp_to_next_level,
		"current_health": current_health,
		"current_stamina": current_stamina,
		"class_id": player_class_id,
		"tank_aura_active": _tank_aura_active,
		"gamertag": global.gamertag,
			"skill_xp": skill_xp,
			"rebirth_count": rebirth_count,
		"high_level_rebirth_count": high_level_rebirth_count,
		"normal_slime_kill_count": normal_slime_kill_count,
		"slime_army_unlocked": slime_army_unlocked,
		"slime_army_cutscene_seen": slime_army_cutscene_seen,
		"highest_damage_dealt": highest_damage_dealt,
		"health_skill_level": health_skill_level,
		"attack_skill_level": attack_skill_level,
		"defense_skill_level": defense_skill_level,
		"speed_skill_level": speed_skill_level,
		"crit_skill_level": crit_skill_level,
		"attack_speed_skill_level": attack_speed_skill_level,
		"crit_damage_skill_level": crit_damage_skill_level,
		"true_defense_skill_level": true_defense_skill_level,
		"stamina_skill_level": stamina_skill_level,
		"regeneration_skill_level": regeneration_skill_level,
		"sword_rarity_tier": sword_rarity_tier,
		"coins": coins,
		"core_skill_unlocked": core_skill_unlocked,
		"speed_ult_unlocked": speed_ult_unlocked,
		"crit_ult_unlocked": crit_ult_unlocked,
		"speed_ult_enabled": speed_ult_enabled,
		"crit_ult_enabled": crit_ult_enabled,
		"taro_highest_defeated_level": global.taro_highest_defeated_level,
		"taro_active_quest_level": global.taro_active_quest_level,
		"slime_slayer_highest_defeated_tier": global.slime_slayer_highest_defeated_tier,
		"slime_slayer_active_tier": global.slime_slayer_active_tier,
		"slime_slayer_in_progress": global.slime_slayer_in_progress,
		"slime_slayer_pending_spawn": global.slime_slayer_pending_spawn,
		"inventory_items": inventory_items,
		"equipped_items": equipped_items,
		"wither_rng_target_id": _wither_rng_target_id,
		"wither_rng_progress": _wither_rng_progress,
		"brightness_value": _brightness_value,
		"math_active_page_name": _math_active_page_name,
		"math_saved_pages": _math_saved_pages,
		"math_notes_text": _math_notes_text,
		"dungeon_autoclear_enabled": dungeon_autoclear_enabled,
		"fullscreen_enabled": _is_fullscreen_enabled(),
		"action_bindings": _serialize_action_bindings(),
	}
	if global.in_rimuru_trial:
		# Trial should not overwrite normal level/xp/hp progress, only keep skill tree persisted.
		var persisted: Dictionary = global.load_player_state()
		if not persisted.is_empty():
			state_to_save["level"] = int(persisted.get("level", level))
			state_to_save["current_xp"] = int(persisted.get("current_xp", current_xp))
			state_to_save["xp_to_next_level"] = int(persisted.get("xp_to_next_level", xp_to_next_level))
			state_to_save["current_health"] = int(persisted.get("current_health", current_health))
	global.save_player_state(state_to_save)

func _update_playtime_counter(delta: float) -> void:
	if delta <= 0.0:
		return
	_playtime_accumulator += delta
	var whole_seconds := int(floor(_playtime_accumulator))
	if whole_seconds <= 0:
		return
	_playtime_accumulator -= float(whole_seconds)
	global.add_play_time_seconds(whole_seconds)
	_update_playtime_label()

func _update_playtime_label() -> void:
	if _playtime_label == null:
		return
	_playtime_label.text = "Play Time  %s" % _format_playtime(global.total_play_time_seconds)
	_update_level_label()

func grant_dungeon_floor_clear_reward(floor_value: int, from_autoclear: bool = false) -> void:
	_grant_wither_rng_progress(floor_value, 0.01 if from_autoclear else 1.0)
	var reward := _roll_dungeon_floor_clear_reward(floor_value)
	var reward_id := String(reward.get("item_id", ""))
	var reward_amount := int(reward.get("amount", 0))
	if reward_amount > 0 and not reward_id.is_empty():
		add_inventory_loot(reward_id, reward_amount, false)
	if _feedback_label != null:
		_feedback_label.text = "Floor %d reward: %s" % [floor_value, String(reward.get("text", "Reward"))]
	_play_floor_reward_roll(reward)

func _roll_dungeon_floor_clear_reward(floor_value: int) -> Dictionary:
	var roll := _floor_reward_rng.randf()
	var floor_bonus := maxi(0, int(floor(float(maxi(1, floor_value) - 1) / 5.0)))
	if roll <= 0.08:
		return {
			"item_id": "accessory_upgrader",
			"amount": 1,
			"text": "ACCESSORY UPGRADER",
			"subtitle": "ULTRA RARE",
			"color": FLOOR_REWARD_UPGRADER_COLOR,
		}
	if roll <= 0.33:
		return {
			"item_id": "dungeon_slime_core",
			"amount": _floor_reward_rng.randi_range(4 + floor_bonus, 8 + floor_bonus),
			"text": "SLIME CORE CACHE",
			"subtitle": "RARE LOOT",
			"color": FLOOR_REWARD_CORE_COLOR,
		}
	return {
		"item_id": "dungeon_slime_gel",
		"amount": _floor_reward_rng.randi_range(18 + (floor_bonus * 2), 34 + (floor_bonus * 3)),
		"text": "MEGA SLIME GEL",
		"subtitle": "LUCKY ROLL",
		"color": FLOOR_REWARD_GEL_COLOR,
	}

func _play_floor_reward_roll(reward: Dictionary) -> void:
	if _floor_reward_roll_active:
		return
	_run_floor_reward_roll(reward)

func _run_floor_reward_roll(reward: Dictionary) -> void:
	_floor_reward_roll_active = true
	if _floor_reward_overlay == null or _floor_reward_label == null or _floor_reward_subtitle == null:
		_floor_reward_roll_active = false
		return
	_floor_reward_overlay.visible = true
	_floor_reward_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	var preview_rewards: Array[Dictionary] = [
		{"text": "SLIME GEL", "subtitle": "COMMON", "color": FLOOR_REWARD_GEL_COLOR},
		{"text": "SLIME CORE", "subtitle": "RARE", "color": FLOOR_REWARD_CORE_COLOR},
		{"text": "ACCESSORY UPGRADER", "subtitle": "ULTRA RARE", "color": FLOOR_REWARD_UPGRADER_COLOR},
	]
	for step in range(7):
		var preview := preview_rewards[_floor_reward_rng.randi_range(0, preview_rewards.size() - 1)]
		_set_floor_reward_visual(
			String(preview.get("text", "REWARD")),
			String(preview.get("subtitle", "LUCK")),
			preview.get("color", Color.WHITE) as Color
		)
		_play_floor_reward_roll_sound()
		_floor_reward_overlay.color = Color(0.0, 0.0, 0.0, 0.18 + (0.03 * float(step)))
		await get_tree().create_timer(0.06 + (float(step) * 0.02)).timeout
	_set_floor_reward_visual(
		"%s x%d" % [String(reward.get("text", "REWARD")), int(reward.get("amount", 1))],
		String(reward.get("subtitle", "FLOOR CLEAR")),
		reward.get("color", Color.WHITE) as Color
	)
	_play_floor_reward_roll_sound()
	_floor_reward_overlay.color = Color(0.0, 0.0, 0.0, 0.36)
	var show_tween := create_tween()
	show_tween.tween_property(_floor_reward_label, "scale", Vector2(1.16, 1.16), 0.12).from(Vector2(0.72, 0.72))
	show_tween.parallel().tween_property(_floor_reward_label, "modulate:a", 1.0, 0.12).from(0.0)
	await show_tween.finished
	await get_tree().create_timer(0.72).timeout
	var hide_tween := create_tween()
	hide_tween.tween_property(_floor_reward_overlay, "color:a", 0.0, 0.22)
	hide_tween.parallel().tween_property(_floor_reward_label, "modulate:a", 0.0, 0.22)
	hide_tween.parallel().tween_property(_floor_reward_subtitle, "modulate:a", 0.0, 0.22)
	await hide_tween.finished
	_floor_reward_overlay.visible = false
	_floor_reward_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_floor_reward_subtitle.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_floor_reward_label.scale = Vector2.ONE
	_floor_reward_roll_active = false

func _play_floor_reward_roll_sound() -> void:
	if _floor_reward_sound_player == null or _floor_reward_sound_player.stream == null:
		return
	_floor_reward_sound_player.stop()
	_floor_reward_sound_player.play()

func _set_floor_reward_visual(text_value: String, subtitle_value: String, text_color: Color) -> void:
	if _floor_reward_label == null or _floor_reward_subtitle == null:
		return
	_floor_reward_label.text = text_value
	_floor_reward_label.modulate = text_color
	_floor_reward_label.scale = Vector2.ONE
	_floor_reward_subtitle.text = subtitle_value
	_floor_reward_subtitle.modulate = Color(0.97, 0.92, 0.74, 0.96)

func _format_playtime(total_seconds: int) -> String:
	var safe_seconds := maxi(0, total_seconds)
	var hours := safe_seconds / 3600
	var minutes := (safe_seconds % 3600) / 60
	var seconds := safe_seconds % 60
	return "%02d:%02d:%02d" % [hours, minutes, seconds]

func _serialize_input_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return {
			"type": "key",
			"physical_keycode": int(key_event.physical_keycode),
			"keycode": int(key_event.keycode),
		}
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		return {
			"type": "mouse_button",
			"button_index": int(mouse_event.button_index),
		}
	return {}

func _deserialize_input_event(data: Dictionary) -> InputEvent:
	var event_type := String(data.get("type", ""))
	if event_type == "key":
		var key_event := InputEventKey.new()
		key_event.physical_keycode = int(data.get("physical_keycode", 0)) as Key
		key_event.keycode = int(data.get("keycode", 0)) as Key
		return key_event
	if event_type == "mouse_button":
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = int(data.get("button_index", 0)) as MouseButton
		return mouse_event
	return null

func _serialize_action_bindings() -> Dictionary:
	var serialized := {}
	for action in REBINDABLE_ACTIONS:
		var entries: Array[Dictionary] = []
		for event in InputMap.action_get_events(action):
			var encoded := _serialize_input_event(event)
			if not encoded.is_empty():
				entries.append(encoded)
		serialized[String(action)] = entries
	return serialized

func _apply_saved_action_bindings(saved_bindings: Variant) -> void:
	if not (saved_bindings is Dictionary):
		return
	var bindings := saved_bindings as Dictionary
	for action in REBINDABLE_ACTIONS:
		if not bindings.has(String(action)):
			continue
		InputMap.action_erase_events(action)
		var events_data: Variant = bindings[String(action)]
		if events_data is Array:
			for entry in (events_data as Array):
				if not (entry is Dictionary):
					continue
				var decoded := _deserialize_input_event(entry as Dictionary)
				if decoded != null:
					InputMap.action_add_event(action, decoded)
		if InputMap.action_get_events(action).is_empty():
			var defaults := _get_default_action_events(action)
			for event in defaults:
				InputMap.action_add_event(action, event)

func add_xp(amount: int) -> void:
	if global.in_rimuru_trial:
		return
	if amount <= 0:
		return
	var early_level_multiplier := 1.0
	if level <= 4:
		early_level_multiplier = 2.4
	elif level <= 10:
		early_level_multiplier = 1.45
	var scaled_amount := maxi(1, int(round(float(amount) * PLAYER_XP_GAIN_MULTIPLIER * early_level_multiplier)))
	super.add_xp(scaled_amount)
	skill_xp += scaled_amount
	_update_level_label()
	_update_skill_tree_ui()
	_update_slayer_menu_ui()

func ensure_min_level(target_level: int) -> void:
	if target_level <= level:
		return
	var safety := 0
	while level < target_level and safety < 50:
		safety += 1
		var needed := maxi(1, xp_to_next_level - current_xp)
		add_xp(needed)
	_save_persistent_state()

func make_damage_payload(target: Node = null, bonus_damage: int = 0, knockback_strength: float = 0.0, forced_crit: bool = false) -> Dictionary:
	var crit_roll := _rng.randf() < clampf(_get_effective_crit_chance(), 0.0, 1.0)
	var is_crit := forced_crit or crit_roll
	var scaled_damage := _clamp_positive_combat_int(float(current_attack) + float(bonus_damage), 1)
	if _is_class("berserk"):
		scaled_damage = _scale_combat_int(scaled_damage, _get_berserk_damage_multiplier(), 1)
	var payload := {
		"source": self,
		"base_damage": scaled_damage,
		"crit_bonus": _get_effective_crit_bonus_multiplier(),
		"is_crit": is_crit,
		"knockback": knockback_strength,
		"team_tag": team_tag,
	}
	if target != null:
		payload["target"] = target
	return payload

func _get_ferocity_extra_hits() -> int:
	if current_ferocity <= 0:
		return 0
	var guaranteed_hits := current_ferocity / 100
	var extra_hit_chance := current_ferocity % 100
	var extra_hits := guaranteed_hits
	if _rng_local.randf() < (float(extra_hit_chance) / 100.0):
		extra_hits += 1
	return mini(extra_hits, MAX_FEROCITY_EXTRA_HITS_PER_ATTACK)

func _apply_damage_payload_with_ferocity(target: Node, payload: Dictionary) -> void:
	if target == null or not is_instance_valid(target) or not target.has_method("take_damage"):
		return
	if not bool(payload.get("allow_ferocity", true)):
		target.take_damage(payload)
		return
	var allow_ferocity := false
	if _node_has_property(target, "current_health") and _node_has_property(target, "current_defense"):
		var target_health := int(target.get("current_health"))
		var target_defense := int(target.get("current_defense"))
		var base_damage := int(payload.get("base_damage", 1))
		var mitigated := maxi(1, base_damage - target_defense)
		if bool(payload.get("is_crit", false)):
			mitigated = _scale_combat_int(mitigated, float(payload.get("crit_bonus", 1.5)), 1)
		allow_ferocity = target_health > mitigated
	target.take_damage(payload)
	if not allow_ferocity:
		return
	var extra_hits := _get_ferocity_extra_hits()
	if extra_hits <= 0:
		return
	for _i in range(extra_hits):
		if target == null or not is_instance_valid(target):
			break
		if target.has_method("is_alive") and not target.is_alive():
			break
		var extra_payload := payload.duplicate(false)
		extra_payload["bypass_invulnerability"] = true
		extra_payload["knockback"] = 0.0
		target.take_damage(extra_payload)

func _get_speed_upgrade_cost() -> int:
	return _get_next_upgrade_cost()

func _get_crit_upgrade_cost() -> int:
	return _get_next_upgrade_cost()

func _get_total_purchased_nodes() -> int:
	var total := health_skill_level + attack_skill_level + defense_skill_level + speed_skill_level + crit_skill_level
	total += attack_speed_skill_level + crit_damage_skill_level + true_defense_skill_level + stamina_skill_level + regeneration_skill_level
	if core_skill_unlocked:
		total += 1
	return total

func _get_next_upgrade_cost() -> int:
	return CORE_UNLOCK_COST + (_get_total_purchased_nodes() * 10)

func _get_skill_level(skill_id: String) -> int:
	match skill_id:
		"HEALTH":
			return health_skill_level
		"ATTACK":
			return attack_skill_level
		"DEFENSE":
			return defense_skill_level
		"SPEED":
			return speed_skill_level
		"CRIT":
			return crit_skill_level
		_:
			return 0

func _get_hybrid_skill_level(skill_id: String) -> int:
	match skill_id:
		"ATTACK_SPEED":
			return attack_speed_skill_level
		"CRIT_DAMAGE":
			return crit_damage_skill_level
		"TRUE_DEFENSE":
			return true_defense_skill_level
		"STAMINA":
			return stamina_skill_level
		"REGENERATION":
			return regeneration_skill_level
		_:
			return 0

func _get_skill_display_name(skill_id: String) -> String:
	match skill_id:
		"HEALTH":
			return "Health"
		"ATTACK":
			return "Strength"
		"DEFENSE":
			return "Defense"
		"SPEED":
			return "Speed"
		"CRIT":
			return "Crit"
		"ATTACK_SPEED":
			return "Attack Speed"
		"CRIT_DAMAGE":
			return "Crit Damage"
		"TRUE_DEFENSE":
			return "True Defense"
		"STAMINA":
			return "Stamina"
		"REGENERATION":
			return "Regeneration"
		_:
			return skill_id.capitalize()

func _get_skill_tooltip(skill_id: String) -> String:
	var cost := _get_next_upgrade_cost()
	match skill_id:
		"HEALTH":
			return "%s\nCurrent: +%d%% max HP\nNext: +1%% max HP\nCost: %d Skill XP" % [_get_skill_display_name(skill_id), health_skill_level, cost]
		"ATTACK":
			return "%s\nCurrent: +%d%% damage\nNext: +1%% damage\nCost: %d Skill XP" % [_get_skill_display_name(skill_id), attack_skill_level, cost]
		"DEFENSE":
			var extra := "\nMaxed bonus: unlocks Lock Ability" if defense_skill_level >= SKILL_MAX_LEVEL else "\nAt max: unlocks Lock Ability"
			return "%s\nCurrent: +%d%% defense\nNext: +1%% defense\nCost: %d Skill XP%s" % [_get_skill_display_name(skill_id), defense_skill_level, cost, extra]
		"SPEED":
			return "%s\nCurrent: +%d%% move speed\nNext: +1%% move speed\nCost: %d Skill XP" % [_get_skill_display_name(skill_id), speed_skill_level, cost]
		"CRIT":
			return "%s\nCurrent: +%d%% crit chance\nNext: +1%% crit chance\nCost: %d Skill XP" % [_get_skill_display_name(skill_id), crit_skill_level, cost]
		"ATTACK_SPEED":
			return "%s\nCurrent: x%.2f attack rate\nNext: +%.0f%% attack speed\nCost: %d Skill XP\nNeeds: Strength max + Speed max" % [_get_skill_display_name(skill_id), _get_effective_attack_speed_multiplier(), HYBRID_ATTACK_SPEED_BONUS_PER_LEVEL * 100.0, cost]
		"CRIT_DAMAGE":
			return "%s\nCurrent: x%.2f crit multiplier\nNext: +%.0f%% crit multiplier\nCost: %d Skill XP\nNeeds: Strength max + Crit max" % [_get_skill_display_name(skill_id), _get_effective_crit_bonus_multiplier(), HYBRID_CRIT_DAMAGE_BONUS_PER_LEVEL * 100.0, cost]
		"TRUE_DEFENSE":
			return "%s\nCurrent: %d true defense\nNext: +%d true defense\nCost: %d Skill XP\nNeeds: Crit max + Defense max" % [_get_skill_display_name(skill_id), current_true_defense, HYBRID_TRUE_DEFENSE_PER_LEVEL, cost]
		"STAMINA":
			return "%s\nCurrent: %.0f max stamina\nNext: +%.0f max stamina\nCost: %d Skill XP\nNeeds: Defense max + Health max" % [_get_skill_display_name(skill_id), _get_effective_stamina_max(), HYBRID_STAMINA_BONUS_PER_LEVEL, cost]
		"REGENERATION":
			return "%s\nCurrent: %d HP per regen tick\nNext: +%d HP per tick\nCost: %d Skill XP\nNeeds: Health max + Speed max" % [_get_skill_display_name(skill_id), _get_effective_regen_amount(), HYBRID_REGEN_PER_LEVEL, cost]
		_:
			return _get_skill_display_name(skill_id)

func _get_core_tooltip() -> String:
	if core_skill_unlocked:
		return "Core\nUnlocked\nLets you start upgrading the whole tree."
	return "Core\nUnlocks the skill tree.\nCost: %d Skill XP" % _get_next_upgrade_cost()

func _set_skill_level(skill_id: String, value: int) -> void:
	var level_value := clampi(value, 0, SKILL_MAX_LEVEL)
	match skill_id:
		"HEALTH":
			health_skill_level = level_value
		"ATTACK":
			attack_skill_level = level_value
		"DEFENSE":
			defense_skill_level = level_value
		"SPEED":
			speed_skill_level = level_value
		"CRIT":
			crit_skill_level = level_value

func _set_hybrid_skill_level(skill_id: String, value: int) -> void:
	var level_value := maxi(0, value)
	match skill_id:
		"ATTACK_SPEED":
			attack_speed_skill_level = level_value
		"CRIT_DAMAGE":
			crit_damage_skill_level = level_value
		"TRUE_DEFENSE":
			true_defense_skill_level = level_value
		"STAMINA":
			stamina_skill_level = level_value
		"REGENERATION":
			regeneration_skill_level = level_value

func _is_hybrid_skill_unlocked(skill_id: String) -> bool:
	var requirements: Array = HYBRID_SKILL_REQUIREMENTS.get(skill_id, [])
	if requirements.size() != 2:
		return false
	return _get_skill_level(String(requirements[0])) >= SKILL_MAX_LEVEL and _get_skill_level(String(requirements[1])) >= SKILL_MAX_LEVEL

func _refresh_skill_derived_stats() -> void:
	var previous_max := maxi(1, current_max_health)
	var previous_health := current_health
	var previous_stamina := current_stamina
	var rebirth_multiplier := pow(1.10, float(high_level_rebirth_count))
	var level_offset := maxi(0, level - 1)
	var base_health := _clamp_positive_combat_int(float(base_max_health) + (float(health_growth) * float(level_offset)), 1)
	var base_attack_value := _clamp_positive_combat_int(float(base_attack) + (float(attack_growth) * float(level_offset)), 1)
	var base_defense_value := maxi(0, base_defense)
	var base_speed_value := base_speed
	var base_crit_value := clampf(base_crit_chance, 0.0, 1.0)
	var core_flat_bonus := 5 if core_skill_unlocked else 0
	var core_crit_bonus := 0.05 if core_skill_unlocked else 0.0

	var health_bonus := 1.0 + (float(health_skill_level) * 0.01)
	var attack_bonus := 1.0 + (float(attack_skill_level) * 0.01)
	var defense_bonus := 1.0 + (float(defense_skill_level) * 0.01)
	health_bonus += float(_healer_external_bonuses.get("HEALTH", 0.0))
	attack_bonus += float(_healer_external_bonuses.get("ATTACK", 0.0))
	defense_bonus += float(_healer_external_bonuses.get("DEFENSE", 0.0))

	current_max_health = _clamp_positive_combat_int((float(int(round(float(base_health) * health_bonus)) + core_flat_bonus + _inventory_health_bonus)) * rebirth_multiplier, 1)
	var flat_attack_bonus := core_flat_bonus + _inventory_attack_bonus + _get_sword_attack_bonus()
	var uncapped_attack := _get_attack_value_for_level(level, attack_bonus, flat_attack_bonus, rebirth_multiplier)
	current_attack = uncapped_attack
	current_defense = maxi(0, _clamp_positive_combat_int((float(int(round(float(base_defense_value) * defense_bonus)) + core_flat_bonus + _inventory_defense_bonus)) * rebirth_multiplier, 0))
	current_true_defense = maxi(0, _clamp_positive_combat_int(float(true_defense_skill_level * HYBRID_TRUE_DEFENSE_PER_LEVEL) * rebirth_multiplier, 0))
	current_speed = (((base_speed_value + float(core_flat_bonus) + _inventory_speed_bonus)) * (1.0 + float(_healer_external_bonuses.get("SPEED", 0.0)))) * rebirth_multiplier
	current_crit_chance = clampf(((base_crit_value + core_crit_bonus + float(_healer_external_bonuses.get("CRIT", 0.0)) + _inventory_crit_bonus)) * rebirth_multiplier, 0.0, 1.0)
	crit_bonus_multiplier = (1.5 + (float(crit_damage_skill_level) * HYBRID_CRIT_DAMAGE_BONUS_PER_LEVEL)) * rebirth_multiplier
	current_ferocity = 0

	var hp_ratio := clampf(float(previous_health) / float(previous_max), 0.0, 1.0)
	current_health = clampi(int(round(float(current_max_health) * hp_ratio)), 1, current_max_health)
	current_stamina = clampf(previous_stamina, 0.0, _get_effective_stamina_max())
	_refresh_wither_rune_state()
	emit_signal("health_changed", current_health, current_max_health)

func _get_speed_dash_bonus() -> float:
	return min(2.0, float(_speed_dash_buffs_expiry.size()) * 0.5)

func _get_crit_dash_bonus() -> float:
	return min(0.8, float(_crit_dash_buffs_expiry.size()) * 0.25)

func _get_effective_speed() -> float:
	var skill_bonus := float(speed_skill_level) * 0.01
	return minf(PLAYER_MAX_SPEED, current_speed * (1.0 + skill_bonus + _get_speed_dash_bonus()))

func _get_effective_crit_chance() -> float:
	var skill_bonus := float(crit_skill_level) * 0.01
	return clampf(current_crit_chance + skill_bonus + _get_crit_dash_bonus(), 0.0, 1.0)

func _get_attack_value_for_level(level_value: int, attack_bonus: float, flat_attack_bonus: int, rebirth_multiplier: float) -> int:
	var level_offset := maxi(0, level_value - 1)
	var level_base_attack := _clamp_positive_combat_int(float(base_attack) + (float(attack_growth) * float(level_offset)), 1)
	var scaled_attack := (float(int(round(float(level_base_attack) * attack_bonus)) + flat_attack_bonus)) * rebirth_multiplier
	return _clamp_positive_combat_int(scaled_attack * PLAYER_DAMAGE_VALUE_MULTIPLIER, 1)

func _get_effective_attack_speed_multiplier() -> float:
	return 1.0 + (float(attack_speed_skill_level) * HYBRID_ATTACK_SPEED_BONUS_PER_LEVEL)

func _get_effective_attack_cooldown() -> float:
	return maxf(0.08, 0.35 / _get_effective_attack_speed_multiplier())

func _get_effective_attack_window() -> float:
	return maxf(0.06, 0.28 / _get_effective_attack_speed_multiplier())

func _get_effective_crit_bonus_multiplier() -> float:
	return crit_bonus_multiplier

func _get_effective_stamina_max() -> float:
	return (STAMINA_MAX + (float(stamina_skill_level) * HYBRID_STAMINA_BONUS_PER_LEVEL)) * pow(1.10, float(high_level_rebirth_count))

func _get_effective_regen_amount() -> int:
	return maxi(1, int(round(float(REGEN_AMOUNT + (regeneration_skill_level * HYBRID_REGEN_PER_LEVEL)) * pow(1.10, float(high_level_rebirth_count)))))

func _apply_dash_ult_buffs() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if speed_ult_unlocked and speed_ult_enabled and _speed_dash_buffs_expiry.size() < 4:
		_speed_dash_buffs_expiry.append(now + 20.0)
	if crit_ult_unlocked and crit_ult_enabled and _crit_dash_buffs_expiry.size() < 4:
		_crit_dash_buffs_expiry.append(now + 20.0)
	_update_hud_stats()

func _update_ult_buffs() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var speed_before := _speed_dash_buffs_expiry.size()
	var crit_before := _crit_dash_buffs_expiry.size()
	_speed_dash_buffs_expiry = _speed_dash_buffs_expiry.filter(func(expire_at: float): return expire_at > now)
	_crit_dash_buffs_expiry = _crit_dash_buffs_expiry.filter(func(expire_at: float): return expire_at > now)
	if speed_before != _speed_dash_buffs_expiry.size() or crit_before != _crit_dash_buffs_expiry.size():
		_update_hud_stats()

func _setup_skill_tree_ui() -> void:
	_skill_tree_overlay = ColorRect.new()
	_skill_tree_overlay.visible = false
	_skill_tree_overlay.color = Color(0.01, 0.03, 0.08, 0.99)
	_skill_tree_overlay.anchor_left = 0.0
	_skill_tree_overlay.anchor_top = 0.0
	_skill_tree_overlay.anchor_right = 1.0
	_skill_tree_overlay.anchor_bottom = 1.0
	_skill_tree_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_skill_tree_overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.08, 0.12, 0.09, 0.54)
	backdrop.anchor_left = 0.0
	backdrop.anchor_top = 0.0
	backdrop.anchor_right = 1.0
	backdrop.anchor_bottom = 1.0
	_skill_tree_overlay.add_child(backdrop)

	_skill_tree_margins = MarginContainer.new()
	_skill_tree_margins.anchor_left = 0.0
	_skill_tree_margins.anchor_top = 0.0
	_skill_tree_margins.anchor_right = 1.0
	_skill_tree_margins.anchor_bottom = 1.0
	_skill_tree_margins.add_theme_constant_override("margin_left", 24)
	_skill_tree_margins.add_theme_constant_override("margin_top", 18)
	_skill_tree_margins.add_theme_constant_override("margin_right", 24)
	_skill_tree_margins.add_theme_constant_override("margin_bottom", 18)
	_skill_tree_overlay.add_child(_skill_tree_margins)

	_skill_tree_panel = PanelContainer.new()
	_skill_tree_margins.add_child(_skill_tree_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.90)
	panel_style.border_color = Color(0.48, 0.38, 0.26, 0.68)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(10)
	_skill_tree_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.90),
		Color(0.13, 0.19, 0.14, 0.90),
		Color(0.48, 0.38, 0.26, 0.68),
		Color(0.56, 0.45, 0.31, 0.72)
	)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 8)
	_skill_tree_panel.add_child(root)

	var header_box := HBoxContainer.new()
	header_box.custom_minimum_size = Vector2(0, 36)
	header_box.add_theme_constant_override("separation", 12)
	root.add_child(header_box)

	var title := Label.new()
	title.text = "SKILL TREE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.modulate = Color(0.92, 0.95, 1.0, 0.95)
	header_box.add_child(title)

	var skilltree_close_btn := Button.new()
	skilltree_close_btn.text = "Close"
	skilltree_close_btn.custom_minimum_size = Vector2(82, 0)
	skilltree_close_btn.pressed.connect(_close_skill_tree)
	header_box.add_child(skilltree_close_btn)

	_skill_tree_scroll = ScrollContainer.new()
	_skill_tree_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_tree_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_skill_tree_scroll)

	_skill_tree_graph = Control.new()
	_skill_tree_graph.custom_minimum_size = Vector2(4200, 4200)
	_skill_tree_graph.scale = Vector2.ONE * _skill_tree_zoom
	_skill_tree_graph.mouse_filter = Control.MOUSE_FILTER_PASS
	_skill_tree_graph.gui_input.connect(_on_skill_tree_graph_gui_input)
	_skill_tree_scroll.add_child(_skill_tree_graph)

	var graph_bg := ColorRect.new()
	graph_bg.position = Vector2.ZERO
	graph_bg.size = _skill_tree_graph.custom_minimum_size
	graph_bg.color = Color(0.01, 0.04, 0.11, 0.55)
	_skill_tree_graph.add_child(graph_bg)

	_core_center = Vector2(2100, 2100)
	var node_step := 98.0
	var skill_styles := {
		"HEALTH": {"dir": Vector2(-0.82, -0.58), "color": Color(0.24, 0.93, 0.48, 1.0)},
		"ATTACK": {"dir": Vector2(0.82, -0.58), "color": Color(0.98, 0.54, 0.20, 1.0)},
		"DEFENSE": {"dir": Vector2(-0.88, 0.46), "color": Color(0.38, 0.72, 1.0, 1.0)},
		"SPEED": {"dir": Vector2(0.0, -1.0), "color": Color(1.0, 0.90, 0.22, 1.0)},
		"CRIT": {"dir": Vector2(0.90, 0.42), "color": Color(0.95, 0.25, 0.30, 1.0)}
	}

	_center_node_button = _make_skill_node_button(Color(0.95, 0.90, 0.22, 1.0), "CORE")
	_center_node_button.position = _node_top_left(_core_center, 64.0)
	_center_node_button.pressed.connect(_on_core_upgrade_pressed)
	_skill_tree_graph.add_child(_center_node_button)

	_skill_nodes_by_id.clear()
	_skill_lines_by_id.clear()
	_hybrid_skill_nodes.clear()
	_hybrid_skill_lines.clear()

	for skill_id in SKILL_IDS:
		_skill_nodes_by_id[skill_id] = []
		_skill_lines_by_id[skill_id] = []
		var style: Dictionary = skill_styles[skill_id]
		var direction: Vector2 = (style["dir"] as Vector2).normalized()
		var color: Color = style["color"] as Color

		for i in range(SKILL_MAX_LEVEL):
			var distance := node_step * float(i + 1)
			var skill_center := _core_center + (direction * distance)

			var line := _make_connector_line(_core_center, skill_center, Color(color.r, color.g, color.b, 0.82))
			line.visible = false
			_skill_tree_graph.add_child(line)
			(_skill_lines_by_id[skill_id] as Array).append(line)

			var skill_node := _make_path_node_button(skill_id, color)
			skill_node.position = _node_top_left(skill_center, 52.0)
			skill_node.pressed.connect(_on_skill_upgrade_pressed.bind(skill_id))
			skill_node.visible = false
			_skill_tree_graph.add_child(skill_node)
			(_skill_nodes_by_id[skill_id] as Array).append(skill_node)

	for hybrid_id in HYBRID_SKILL_IDS:
		var requirements: Array = HYBRID_SKILL_REQUIREMENTS.get(hybrid_id, [])
		if requirements.size() != 2:
			continue
		var left_skill := String(requirements[0])
		var right_skill := String(requirements[1])
		var left_style: Dictionary = skill_styles.get(left_skill, {})
		var right_style: Dictionary = skill_styles.get(right_skill, {})
		if left_style.is_empty() or right_style.is_empty():
			continue
		var left_center := _core_center + ((left_style["dir"] as Vector2).normalized() * node_step * float(SKILL_MAX_LEVEL))
		var right_center := _core_center + ((right_style["dir"] as Vector2).normalized() * node_step * float(SKILL_MAX_LEVEL))
		var hybrid_center := left_center.lerp(right_center, 0.5)
		var hybrid_style: Dictionary = HYBRID_SKILL_STYLES.get(hybrid_id, {})
		var hybrid_color: Color = hybrid_style.get("color", Color(1.0, 1.0, 1.0, 1.0))
		var hybrid_caption := String(hybrid_style.get("caption", hybrid_id))

		var left_line := _make_connector_line(left_center, hybrid_center, Color(hybrid_color.r, hybrid_color.g, hybrid_color.b, 0.68))
		left_line.visible = false
		_skill_tree_graph.add_child(left_line)
		var right_line := _make_connector_line(right_center, hybrid_center, Color(hybrid_color.r, hybrid_color.g, hybrid_color.b, 0.68))
		right_line.visible = false
		_skill_tree_graph.add_child(right_line)
		_hybrid_skill_lines[hybrid_id] = [left_line, right_line]

		var hybrid_node := _make_path_node_button(hybrid_caption, hybrid_color)
		hybrid_node.position = _node_top_left(hybrid_center, 52.0)
		hybrid_node.pressed.connect(_on_hybrid_skill_upgrade_pressed.bind(hybrid_id))
		hybrid_node.visible = false
		_skill_tree_graph.add_child(hybrid_node)
		_hybrid_skill_nodes[hybrid_id] = hybrid_node

	_skill_tree_stats_panel = PanelContainer.new()
	_skill_tree_stats_panel.visible = false
	_skill_tree_stats_panel.anchor_left = 0.5
	_skill_tree_stats_panel.anchor_right = 0.5
	_skill_tree_stats_panel.anchor_top = 1.0
	_skill_tree_stats_panel.anchor_bottom = 1.0
	_skill_tree_stats_panel.offset_left = -290
	_skill_tree_stats_panel.offset_right = 290
	_skill_tree_stats_panel.offset_top = -188
	_skill_tree_stats_panel.offset_bottom = -24
	_skill_tree_stats_panel.custom_minimum_size = Vector2(560, 152)
	_skill_tree_overlay.add_child(_skill_tree_stats_panel)

	var stats_style := StyleBoxFlat.new()
	stats_style.bg_color = Color(0.12, 0.18, 0.13, 0.76)
	stats_style.border_color = Color(0.50, 0.39, 0.26, 0.72)
	stats_style.set_border_width_all(1)
	stats_style.set_corner_radius_all(8)
	_skill_tree_stats_panel.add_theme_stylebox_override("panel", stats_style)
	_register_ui_style(
		stats_style,
		Color(0.12, 0.18, 0.13, 0.76),
		Color(0.15, 0.22, 0.16, 0.76),
		Color(0.50, 0.39, 0.26, 0.72),
		Color(0.58, 0.46, 0.32, 0.76)
	)

	var stats_root := VBoxContainer.new()
	stats_root.add_theme_constant_override("separation", 10)
	stats_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_skill_tree_stats_panel.add_child(stats_root)

	_skill_tree_stats_label = Label.new()
	_skill_tree_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skill_tree_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_tree_stats_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_skill_tree_stats_label.add_theme_font_size_override("font_size", 20)
	_skill_tree_stats_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats_root.add_child(_skill_tree_stats_label)

	var ult_toggle_row := HBoxContainer.new()
	ult_toggle_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ult_toggle_row.add_theme_constant_override("separation", 12)
	stats_root.add_child(ult_toggle_row)

	_speed_ult_toggle_button = Button.new()
	_speed_ult_toggle_button.custom_minimum_size = Vector2(180, 34)
	_speed_ult_toggle_button.pressed.connect(_on_speed_ult_toggle_pressed)
	ult_toggle_row.add_child(_speed_ult_toggle_button)

	_crit_ult_toggle_button = Button.new()
	_crit_ult_toggle_button.custom_minimum_size = Vector2(180, 34)
	_crit_ult_toggle_button.pressed.connect(_on_crit_ult_toggle_pressed)
	ult_toggle_row.add_child(_crit_ult_toggle_button)

func _on_core_upgrade_pressed() -> void:
	if core_skill_unlocked:
		return
	var cost := _get_next_upgrade_cost()
	if skill_xp < cost:
		return
	skill_xp -= cost
	core_skill_unlocked = true
	_refresh_skill_derived_stats()
	_update_skill_tree_ui()
	_update_hud_stats()
	_update_cooldown_ui()
	_update_stamina_bar()
	_save_persistent_state()

func _open_skill_tree() -> void:
	if _skill_tree_panel == null or _skill_tree_overlay == null or _skill_tree_scroll == null:
		return
	_skill_tree_open = true
	_skill_tree_show_stats = false
	_skill_tree_overlay.visible = true
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_update_skill_tree_ui()
	_set_skill_tree_zoom(1.0)
	_center_skill_tree_view()
	call_deferred("_reset_skill_tree_spawn_to_core")

func _reset_skill_tree_spawn_to_core() -> void:
	if not _skill_tree_open or _skill_tree_scroll == null or _skill_tree_graph == null:
		return
	_center_skill_tree_view()

func _close_skill_tree() -> void:
	if _skill_tree_panel == null or _skill_tree_overlay == null:
		return
	_skill_tree_open = false
	_skill_tree_show_stats = false
	_skill_tree_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false
	_dragging_tree = false

func _on_skill_upgrade_pressed(skill_id: String) -> void:
	if not core_skill_unlocked:
		return
	var level_value := _get_skill_level(skill_id)
	if level_value >= SKILL_MAX_LEVEL:
		return
	var cost := _get_next_upgrade_cost()
	if skill_xp < cost:
		return
	skill_xp -= cost
	_set_skill_level(skill_id, level_value + 1)
	if skill_id == "SPEED" and speed_skill_level >= SKILL_MAX_LEVEL:
		speed_ult_unlocked = true
	if skill_id == "CRIT" and crit_skill_level >= SKILL_MAX_LEVEL:
		crit_ult_unlocked = true
	_refresh_skill_derived_stats()
	_update_skill_tree_ui()
	_update_hud_stats()
	_update_cooldown_ui()
	_update_stamina_bar()
	_save_persistent_state()

func _on_hybrid_skill_upgrade_pressed(skill_id: String) -> void:
	if not _is_hybrid_skill_unlocked(skill_id):
		return
	var cost := _get_next_upgrade_cost()
	if skill_xp < cost:
		return
	skill_xp -= cost
	_set_hybrid_skill_level(skill_id, _get_hybrid_skill_level(skill_id) + 1)
	_refresh_skill_derived_stats()
	_update_skill_tree_ui()
	_update_hud_stats()
	_update_cooldown_ui()
	_update_stamina_bar()
	_save_persistent_state()

func _on_speed_ult_toggle_pressed() -> void:
	if not speed_ult_unlocked:
		return
	speed_ult_enabled = not speed_ult_enabled
	_update_skill_tree_ui()
	_save_persistent_state()

func _on_crit_ult_toggle_pressed() -> void:
	if not crit_ult_unlocked:
		return
	crit_ult_enabled = not crit_ult_enabled
	_update_skill_tree_ui()
	_save_persistent_state()

func _update_skill_tree_ui() -> void:
	if _center_node_button == null:
		return
	if _level_label != null:
		_update_level_label()
	if core_skill_unlocked:
		_center_node_button.text = "CORE"
		_center_node_button.disabled = true
	else:
		_center_node_button.text = "CORE"
		_center_node_button.disabled = skill_xp < _get_next_upgrade_cost()
	_center_node_button.tooltip_text = _get_core_tooltip()

	for skill_id in SKILL_IDS:
		var nodes_variant: Variant = _skill_nodes_by_id.get(skill_id, [])
		var lines_variant: Variant = _skill_lines_by_id.get(skill_id, [])
		var nodes: Array = nodes_variant as Array
		var lines: Array = lines_variant as Array
		var level_value := _get_skill_level(skill_id)
		for i in range(nodes.size()):
			var is_purchased := core_skill_unlocked and i < level_value
			var is_next := core_skill_unlocked and i == level_value and level_value < SKILL_MAX_LEVEL
			var is_first_locked := not core_skill_unlocked and i == 0
			var node: Button = nodes[i] as Button
			var line: ColorRect = lines[i] as ColorRect
			if line != null:
				line.visible = is_purchased
			if node == null:
				continue
			node.visible = is_purchased or is_next or is_first_locked
			node.disabled = not is_next or skill_xp < _get_next_upgrade_cost()
			node.modulate = Color(1.0, 1.0, 1.0, 1.0) if (is_purchased or is_next) else Color(1.0, 1.0, 1.0, 0.55)
			node.tooltip_text = _get_skill_tooltip(skill_id)

	for hybrid_id in HYBRID_SKILL_IDS:
		var hybrid_unlocked := _is_hybrid_skill_unlocked(hybrid_id)
		var hybrid_level := _get_hybrid_skill_level(hybrid_id)
		var hybrid_button_variant: Variant = _hybrid_skill_nodes.get(hybrid_id, null)
		var hybrid_lines_variant: Variant = _hybrid_skill_lines.get(hybrid_id, [])
		var hybrid_style: Dictionary = HYBRID_SKILL_STYLES.get(hybrid_id, {})
		var hybrid_caption := String(hybrid_style.get("caption", hybrid_id))
		if hybrid_lines_variant is Array:
			for line_variant in hybrid_lines_variant:
				if line_variant is ColorRect:
					(line_variant as ColorRect).visible = hybrid_unlocked
		if not (hybrid_button_variant is Button):
			continue
		var hybrid_button := hybrid_button_variant as Button
		hybrid_button.visible = hybrid_unlocked
		hybrid_button.text = "%s\n%d" % [hybrid_caption, hybrid_level]
		hybrid_button.disabled = not hybrid_unlocked or skill_xp < _get_next_upgrade_cost()
		hybrid_button.modulate = Color(1.0, 1.0, 1.0, 1.0) if hybrid_unlocked else Color(1.0, 1.0, 1.0, 0.45)
		hybrid_button.tooltip_text = _get_skill_tooltip(hybrid_id)

	if _skill_tree_stats_panel != null:
		_skill_tree_stats_panel.visible = _skill_tree_show_stats
	if _skill_tree_stats_label != null:
		var attack_ready := _attack_cooldown != null and _attack_cooldown.is_stopped() and not attack_in_progress
		var dash_ready := can_dash and not is_dashing
		_skill_tree_stats_label.text = "ATK %d   FER %d%%   DEF %d   TDEF %d   SPD %.0f   CRIT %.0f%%\nSkill XP %d   HP %d/%d   STA %.0f/%.0f   REGEN %d\nAttack %s   Dash %s   AS x%.2f   CDMG x%.2f   RNG +%.0f\nHighest DMG %d\nLv: HP %d  ATK %d  DEF %d  SPD %d  CRIT %d\nWeb: AS %d  CD %d  TD %d  STA %d  REG %d\nRebirth Bonus: x%.2f  (%d runs >1000)" % [
			current_attack,
			current_ferocity,
			current_defense,
			current_true_defense,
			_get_effective_speed(),
			_get_effective_crit_chance() * 100.0,
			skill_xp,
			current_health,
			current_max_health,
			current_stamina,
			_get_effective_stamina_max(),
			_get_effective_regen_amount(),
			"Ready" if attack_ready else "Cooldown",
			"Ready" if dash_ready else "Cooldown",
			_get_effective_attack_speed_multiplier(),
			_get_effective_crit_bonus_multiplier(),
			_inventory_range_bonus,
			highest_damage_dealt,
			health_skill_level,
			attack_skill_level,
			defense_skill_level,
			speed_skill_level,
			crit_skill_level,
			attack_speed_skill_level,
			crit_damage_skill_level,
			true_defense_skill_level,
			stamina_skill_level,
			regeneration_skill_level,
			pow(1.10, float(high_level_rebirth_count)),
			high_level_rebirth_count
		]
	if _speed_ult_toggle_button != null:
		_speed_ult_toggle_button.visible = speed_ult_unlocked
		_speed_ult_toggle_button.text = "Speed Ult: %s" % ("ON" if speed_ult_enabled else "OFF")
		_speed_ult_toggle_button.disabled = not speed_ult_unlocked
	if _crit_ult_toggle_button != null:
		_crit_ult_toggle_button.visible = crit_ult_unlocked
		_crit_ult_toggle_button.text = "Crit Ult: %s" % ("ON" if crit_ult_enabled else "OFF")
		_crit_ult_toggle_button.disabled = not crit_ult_unlocked

func _update_slayer_menu_ui() -> void:
	if _slayer_menu_title == null or _slayer_menu_info == null:
		return
	_slayer_menu_title.text = "SLAYER MENU"
	var active_text := "None"
	if global.slime_slayer_in_progress or global.slime_slayer_pending_spawn or global.slime_slayer_active_tier > 0:
		active_text = "Slime Slayer T%d" % maxi(1, global.slime_slayer_active_tier)
	elif global.taro_active_quest_level > 0:
		active_text = "Taro Lv.%d" % global.taro_active_quest_level
	_slayer_menu_info.text = "Coins: %d   |   Skill XP: %d\nActive slayer run: %s" % [
		coins,
		skill_xp,
		active_text
	]
	if _slayer_menu_taro_info != null:
		var taro_active_text := "None"
		if global.taro_active_quest_level > 0:
			taro_active_text = "Taro Lv.%d" % global.taro_active_quest_level
		_slayer_menu_taro_info.text = "Highest defeated: Lv.%d\nActive quest: %s" % [
			global.taro_highest_defeated_level,
			taro_active_text
		]
	if _slayer_menu_slime_info != null:
		var slime_active_text := "None"
		var slime_highest_text := "None" if global.slime_slayer_highest_defeated_tier <= 0 else "T%d" % global.slime_slayer_highest_defeated_tier
		if global.slime_slayer_in_progress:
			slime_active_text = "Boss active: T%d" % maxi(1, global.slime_slayer_active_tier)
		elif global.slime_slayer_pending_spawn or global.slime_slayer_active_tier > 0:
			slime_active_text = "Queued: T%d" % maxi(1, global.slime_slayer_active_tier)
		_slayer_menu_slime_info.text = "Highest defeated: %s\nActive quest: %s" % [slime_highest_text, slime_active_text]
	var any_busy := _is_any_slayer_activity_running()
	for i in range(_slayer_menu_buttons.size()):
		var level_value := i + 1
		var btn := _slayer_menu_buttons[i]
		if btn == null:
			continue
		var unlocked := global.can_unlock_taro_level(level_value)
		var xp_cost := global.get_taro_slayer_xp_cost(level_value)
		var can_afford := skill_xp >= xp_cost and coins >= SLAYER_COIN_START_COST
		btn.text = "Summon Taro Lv.%d  (XP %d + 30 coins)" % [level_value, xp_cost]
		if not unlocked:
			btn.text = "Lv.%d Locked - Defeat Lv.%d first" % [level_value, level_value - 1]
		elif any_busy:
			btn.text = "Slayer run already active"
		btn.disabled = (not unlocked) or any_busy or (not can_afford)
	for i in range(_slime_slayer_menu_buttons.size()):
		var tier_value := i + 1
		var slime_btn := _slime_slayer_menu_buttons[i]
		if slime_btn == null:
			continue
		var slime_unlocked := global.can_unlock_slime_slayer_tier(tier_value)
		var slime_xp_cost := global.get_slime_slayer_xp_cost(tier_value)
		var slime_affordable := skill_xp >= slime_xp_cost and coins >= SLAYER_COIN_START_COST
		slime_btn.text = "Summon Slime Slayer T%d  (XP %d + 30 coins)" % [tier_value, slime_xp_cost]
		if not slime_unlocked:
			slime_btn.text = "T%d Locked - Defeat T%d first" % [tier_value, tier_value - 1]
		elif any_busy:
			slime_btn.text = "Slayer run already active"
		slime_btn.disabled = (not slime_unlocked) or any_busy or (not slime_affordable)

func _center_skill_tree_view() -> void:
	if _skill_tree_scroll == null or _skill_tree_graph == null:
		return
	var view_size := _skill_tree_scroll.size
	var scaled_core := _core_center * _skill_tree_zoom
	_skill_tree_scroll.scroll_horizontal = maxi(0, int(scaled_core.x - (view_size.x * 0.5)))
	_skill_tree_scroll.scroll_vertical = maxi(0, int(scaled_core.y - (view_size.y * 0.5)))

func _set_skill_tree_zoom(new_zoom: float) -> void:
	if _skill_tree_scroll == null or _skill_tree_graph == null:
		return
	var old_zoom := _skill_tree_zoom
	_skill_tree_zoom = clampf(new_zoom, SKILL_TREE_ZOOM_MIN, SKILL_TREE_ZOOM_MAX)
	if is_equal_approx(old_zoom, _skill_tree_zoom):
		return

	var view_size := _skill_tree_scroll.size
	var old_center := Vector2(
		float(_skill_tree_scroll.scroll_horizontal),
		float(_skill_tree_scroll.scroll_vertical)
	) + (view_size * 0.5)
	var scale_ratio := _skill_tree_zoom / old_zoom

	_skill_tree_graph.scale = Vector2.ONE * _skill_tree_zoom

	var new_center := old_center * scale_ratio
	_skill_tree_scroll.scroll_horizontal = maxi(0, int(new_center.x - (view_size.x * 0.5)))
	_skill_tree_scroll.scroll_vertical = maxi(0, int(new_center.y - (view_size.y * 0.5)))

func _on_skill_tree_graph_gui_input(event: InputEvent) -> void:
	if not _skill_tree_open or _skill_tree_scroll == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging_tree = mb.pressed
			_drag_last_mouse = mb.position
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_set_skill_tree_zoom(_skill_tree_zoom + SKILL_TREE_ZOOM_STEP)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_set_skill_tree_zoom(_skill_tree_zoom - SKILL_TREE_ZOOM_STEP)
	if event is InputEventMouseMotion and _dragging_tree:
		var mm := event as InputEventMouseMotion
		_skill_tree_scroll.scroll_horizontal -= int(mm.relative.x)
		_skill_tree_scroll.scroll_vertical -= int(mm.relative.y)

func _make_connector_line(from_pos: Vector2, to_pos: Vector2, color: Color) -> ColorRect:
	var line := ColorRect.new()
	var delta := to_pos - from_pos
	line.color = color
	line.position = from_pos
	line.size = Vector2(delta.length(), 4)
	line.rotation = delta.angle()
	return line

func _node_top_left(center_pos: Vector2, half_size: float) -> Vector2:
	return center_pos - Vector2(half_size, half_size)

func _make_path_node_button(caption: String, color: Color) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.custom_minimum_size = Vector2(104, 104)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.03, 0.06, 0.12, 0.95)
	normal.border_color = color
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(52)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.12, 0.15, 0.24, 1.0)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.02, 0.05, 0.11, 0.9)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn

func _make_skill_node_button(border_color: Color, caption: String) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.custom_minimum_size = Vector2(128, 128)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.03, 0.06, 0.12, 0.97)
	normal.border_color = border_color
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(64)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.10, 0.15, 0.24, 1.0)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.02, 0.05, 0.11, 0.92)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn
