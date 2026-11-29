extends "res://scripts/combatant.gd"

const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.2
const SPRINT_SPEED_MULTIPLIER := 1.6
const STAMINA_MAX := 100.0
const STAMINA_DRAIN_PER_SECOND := 32.0
const STAMINA_REGEN_PER_SECOND := 24.0
const STAMINA_REGEN_DELAY := 0.45
const SPRINT_DOUBLE_TAP_WINDOW := 0.28
const ATTACK_BONUS_DAMAGE := 0
const REGEN_INTERVAL := 1.25
const REGEN_AMOUNT := 3
const REGEN_COMBAT_LOCKOUT := 4.0
const DEATH_CUTSCENE_SCRIPT := preload("res://scripts/death_cutscene.gd")
const CLASS_SPIRIT_SCRIPT := preload("res://scripts/class_spirit.gd")
const REBIRTH_ENVIRONMENT_TUTORIAL_SCRIPT := preload("res://scripts/rebirth_environment_tutorial.gd")
const CLASS_PLAYER_DESIGNS := preload("res://scripts/class_player_designs.gd")
const PLAYER_BRACELET_REDESIGN_SHEET := preload("res://art/player_bracelet_redesign.png")
const PLAYER_BRACELET_POWER_SHEET := preload("res://art/player_bracelet_power_grayed.png")
const BRACELET_FOG_AURA_SCENE := preload("res://scenes/fog_aura.tscn")
const BRACELET_FOG_EYE_SCENE := preload("res://scenes/fog_eye.tscn")
const QUICK_SELECT_WHEEL_SCRIPT := preload("res://scripts/quick_select_wheel.gd")
const SHOW_QUICK_SELECT_WHEEL := false
const FLOOR_GAMBLING_SYMBOLS := preload("res://art/ui/generated/floor_gambling_symbols.png")
const GAME_OF_MYSTERIES_FOG := preload("res://art/ui/generated/lucky_roll/game_of_mysteries_fog.png")
const GAME_OF_MYSTERIES_CARD_BACK_SHEET := preload("res://art/ui/load_symbol.png")
const GOLDEN_JOKER_CARD := preload("res://art/ui/generated/lucky_roll/golden_joker.png")
const ELECTRO_SLIME_TUTORIAL_IMAGE := preload("res://art/ui/generated/tutorials/electro_slime_green_arc_tutorial.png")
const MOVEMENT_TUTORIAL_IMAGE := preload("res://art/ui/generated/tutorials/movement_vertical_tutorial.png")
const ATTACK_TUTORIAL_IMAGE := preload("res://art/ui/generated/tutorials/attack_tutorial.png")
const FOG_TUTORIAL_IMAGE := preload("res://art/ui/generated/tutorials/fog_tutorial.png")
const HEAL_TUTORIAL_IMAGE := preload("res://art/ui/generated/tutorials/heal_tutorial.png")
const MENU_COINS_SHOP_TUTORIAL_IMAGE := preload("res://art/ui/generated/tutorials/menu_coins_shop_tutorial.png")
const MYSTERY_GAME_TUTORIAL_IMAGE := preload("res://art/ui/generated/tutorials/mystery_game_tutorial.png")
const BOSS_PHASES_TUTORIAL_IMAGE := preload("res://art/ui/generated/tutorials/boss_phases_visual_tutorial.png")
const SCREENSHOT_TUTORIAL_MUSIC_PATHS: Array[String] = ["res://music/tutorial_screenshots.wav"]
const SHOP_MUSIC_PATHS: Array[String] = ["res://music/shop_warm_market.wav"]
const PREMIUM_SHOP_MUSIC_PATHS: Array[String] = ["res://music/premium_shop_grand_wager.wav"]
const SCREENSHOT_TUTORIAL_MUSIC_VOLUME_DB := -21.0
const SHOP_MUSIC_VOLUME_DB := -20.0
const PREMIUM_SHOP_MUSIC_VOLUME_DB := -19.0
const FLOOR_GAMBLING_SYMBOL_SIZE := Vector2(32.0, 32.0)
const FLOOR_GAMBLING_SYMBOL_COUNT := 4
const FLOOR_GAMBLING_MAX_CARD_COUNT := 5
const FLOOR_GAMBLING_GOLDEN_JOKER_SYMBOL := -1
const FLOOR_GAMBLING_SPIN_STEPS := 5
const FLOOR_REWARD_SAFETY_TIMEOUT_SECONDS := 18.0
# Public, fixed Game of Mysteries odds. Ultra Rare is exclusive and reveals a
# fifth Golden Joker card beside the four matching base cards.
const GAME_OF_MYSTERIES_TWO_OF_A_KIND_CHANCE := 0.40
const GAME_OF_MYSTERIES_THREE_OF_A_KIND_CHANCE := 0.20
const GAME_OF_MYSTERIES_FOUR_OF_A_KIND_CHANCE := 0.10
const GAME_OF_MYSTERIES_NO_MATCH_CHANCE := 0.29
const GAME_OF_MYSTERIES_ULTRA_RARE_CHANCE := 0.01
const MYSTERY_LOOT_ROLL_COST := 1000
const MYSTERY_LOOT_ULTRA_RARE_CHANCE := 0.05
const MYSTERY_LOOT_FOUR_OF_A_KIND_CHANCE := 0.25
const MYSTERY_LOOT_THREE_OF_A_KIND_CHANCE := 0.55
const MYSTERY_LOOT_TWO_OF_A_KIND_CHANCE := 0.1499
const MYSTERY_LOOT_COIN_SPECIAL_CHANCE := 0.0001
const UNHOLY_UPGRADE_POWER_PER_LEVEL := 0.08
const SPECIAL_DROP_ULTRA_RARE_CHANCE := 0.10
const SPECIAL_DROP_FOUR_OF_A_KIND_CHANCE := 0.40
const SPECIAL_DROP_THREE_OF_A_KIND_CHANCE := 0.50
const SPECIAL_DROP_PRICE_TEXT := "0,99 €"
const HUMBLE_KING_COOLDOWN_REDUCTION := 0.10

enum GameOfMysteriesOutcome {
	NO_MATCH,
	TWO_OF_A_KIND,
	THREE_OF_A_KIND,
	FOUR_OF_A_KIND,
	ULTRA_RARE,
	COIN_SPECIAL,
}

const MOBILE_CONTROLS_SCRIPT := preload("res://scripts/mobile_controls.gd")
const MOBILE_CONTROLS_TUTORIAL_PREVIEW_SCRIPT := preload("res://scripts/mobile_controls_tutorial_preview.gd")
const VOLKLORE_ENABLED := false
const SPIRIT_IDLE_TEXTURE_PATH := "res://art/spirits/class_spirits.png"
const NECRON_BOOK_FONT := preload("res://art/fonts/EagleLake-Regular.ttf")
const TRIAL_POTION_COUNT := 8
const TRIAL_POTION_HEAL_RATIO := 0.35
const PLAYER_XP_GAIN_MULTIPLIER := 0.22
# Combat values are displayed as real damage values.  The old 0.22 conversion
# made a new hero deal 1 damage through a starter slime's defense, turning F1
# into a 100+ hit encounter before any upgrades could be earned.
const PLAYER_DAMAGE_VALUE_MULTIPLIER := 1.20
const STARTING_PLAYER_LEVEL := 7
const PROMPT_DISMISS_DELAY := 2.0
const MOBILE_HEAL_COOLDOWN_SECONDS := 4.0
const CLASS_HEAL_RADIUS := 280.0
const CLASS_TANK_AURA_RADIUS := 260.0
const LORE_AWAKENING_HEALTH_MULTIPLIER := 1.85
const LORE_AWAKENING_ATTACK_MULTIPLIER := 2.65
const LORE_AWAKENING_DEFENSE_MULTIPLIER := 2.30
const LORE_AWAKENING_SPEED_MULTIPLIER := 1.35
const LORE_AWAKENING_CRIT_BONUS := 0.22
const LORE_AWAKENING_DAMAGE_REDUCTION := 0.58
const LORE_AWAKENING_VISUAL_SCALE := 1.12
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
const NORMAL_SWORD_ID := "normal_sword"
const NORMAL_SWORD_ICON_TEXTURE := preload("res://art/ui/generated/normal_sword_icon.png")
const BANANA_RANG_ID := "banana_rang"
const BANANA_RANG_SCENE := preload("res://scenes/banana_rang.tscn")
const BANANA_RANG_ICON_TEXTURE := preload("res://art/weapons/banana_rang.png")
const PHOENIX_WHIP_ID := "phoenix_whip"
const PHOENIX_WHIP_TEXTURE := preload("res://art/weapons/phoenix_whip_missile.png")
const PHOENIX_WHIP_ATTACK_TEXTURE := preload("res://art/weapons/phoenix_whip_attack.png")
const PHOENIX_WHIP_FRAME_SIZE := Vector2(32.0, 32.0)
const PHOENIX_WHIP_FRAME_COUNT := 24
const PHOENIX_WHIP_ATTACK_FRAME_SIZE := Vector2(64.0, 64.0)
const PHOENIX_WHIP_ATTACK_FRAME_COUNT := 5
const PHOENIX_WHIP_VOLLEY_COUNT := 5
const PHOENIX_WHIP_SPREAD_DEGREES := 8.0
const PHOENIX_WHIP_SPEED := 390.0
const PHOENIX_WHIP_LIFETIME := 1.8
const PHOENIX_WHIP_CORRECTION_DELAY := 0.14
const PHOENIX_WHIP_CORRECTION_RANGE := 720.0
const PHOENIX_WHIP_MAX_TURN_RADIANS := PI / 4.0
const PHOENIX_WHIP_HIT_RADIUS := 18.0
const PHOENIX_WHIP_DAMAGE_MULTIPLIER := 0.46
const PHOENIX_WHIP_COOLDOWN_SECONDS := 5.0
const ANCIENT_MONSTER_RING_ID := "ancient_monster_ring"
const ANCIENT_MONSTER_RING_TEXTURE := preload("res://art/Accessories/ancient_monster_ring.png")
const ANCIENT_MONSTER_RING_FRAME_SIZE := Vector2(32.0, 32.0)
const ANCIENT_MONSTER_RING_FRAME_COUNT := 37
const MUSHROOM_CATALOG := preload("res://scripts/mushroom_catalog.gd")
const FISHING_LOOT := preload("res://scripts/fishing_loot.gd")
const FISHING_BAIT := preload("res://scripts/fishing_bait.gd")
const FISHING_ROD_BROWN_ICON := preload("res://art/fishing/fishing_rod_brown.png")
const FISHING_ROD_SILVER_ICON := preload("res://art/fishing/fishing_rod_silver.png")
const CRAFTING_RECIPES := preload("res://scripts/crafting_recipes.gd")
const CRAFTING_TABLE_SCRIPT := preload("res://scripts/crafting_table.gd")
const FISHING_PROGRESSION := preload("res://scripts/fishing_progression.gd")
const SMALL_HEAL_POTION_ID := "small_heal_potion"
const MEDIUM_HEAL_POTION_ID := "medium_heal_potion"
const BIG_HEAL_POTION_ID := "big_heal_potion"
const MANA_POTION_ID := "mana_potion"
const SMALL_HEAL_POTION_COST := 10
const MEDIUM_HEAL_POTION_COST := 30
const BIG_HEAL_POTION_COST := 50
const SMALL_HEAL_POTION_RATIO := 0.05
const MEDIUM_HEAL_POTION_RATIO := 0.15
const BIG_HEAL_POTION_RATIO := 0.25
const MANA_POTION_RATIO := 0.35
const BIG_HEAL_POTION_REGEN_RATIO_PER_STACK := 0.02
const BIG_HEAL_POTION_REGEN_DURATION := 3.0
const BIG_HEAL_POTION_REGEN_MAX_STACKS := 3
const BIG_HEAL_POTION_REGEN_TICK_INTERVAL := 1.0
const DEER_MEAT_COOK_DURATION := 60.0
const BASE_INTELLIGENCE_MIN := 100
const BASE_INTELLIGENCE_MAX := 5000
const MAGE_ATTACK_MANA_COST := 5.0
const MANA_REGEN_OUT_OF_ATTACK := 1.0
const MANA_REGEN_ATTACKING := 0.5
const MANA_REGEN_FROM_BASE_REGEN_RATIO := 0.0001
const LIFEBLOOM_PRISM_ID := "lifebloom_prism"
const LIFEBLOOM_MANA_FROM_HEALTH_REGEN_RATIO := 0.05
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
const INVENTORY_PAGE_PETS: StringName = &"pets"
const INVENTORY_ICON_PREVIEW_POSITION := Vector2(16.0, 5.0)
const INVENTORY_ICON_PREVIEW_SIZE := Vector2(56.0, 48.0)
const INVENTORY_ICON_PREVIEW_CENTER := Vector2(44.0, 29.0)
const INVENTORY_PAGE_SPIRITS: StringName = &"spirits"
const INVENTORY_PAGE_WEAPONS: StringName = &"weapons"
const INVENTORY_PAGE_ACCESSORIES: StringName = &"accessories"
const INVENTORY_PAGE_SHOP: StringName = &"shop"
const INVENTORY_PAGE_SELL: StringName = &"sell"
const INVENTORY_PAGE_RNG: StringName = &"rng"
const SPIRIT_CLASS_IDS: Array[String] = ["berserk", "healer", "mage", "tank"]
const SPIRIT_ROWS := {
	"berserk": 0,
	"healer": 1,
	"mage": 2,
	"tank": 3,
}
const SPIRIT_COLLECTION_DATA := {
	"berserk": {
		"name": "Ember Wraith",
		"class_name": "Berserk",
		"description": "A fierce ember spirit bound to the Berserk path. It mirrors every attack with a blazing salto.",
		"color": Color(1.0, 0.34, 0.16, 1.0),
	},
	"healer": {
		"name": "Verdant Grace",
		"class_name": "Healer",
		"description": "A gentle verdant spirit bound to the Healer path. It carries restorative life energy.",
		"color": Color(0.42, 1.0, 0.25, 1.0),
	},
	"mage": {
		"name": "Astral Echo",
		"class_name": "Mage",
		"description": "A curious astral spirit bound to the Mage path. Arcane energy shimmers through its flame.",
		"color": Color(0.65, 0.42, 1.0, 1.0),
	},
	"tank": {
		"name": "Aegis Soul",
		"class_name": "Tank",
		"description": "A steadfast cyan spirit bound to the Tank path. It watches over its companion like a living shield.",
		"color": Color(0.31, 0.84, 1.0, 1.0),
	},
}
const TARO_SWORD_TEXTURE_PATH := "res://art/mystic_woods_free_2/sprites/characters/Taro_sword.png"
const SLIME_SUMMON_RING_TEXTURE_PATH := "res://art/mystic_woods_free_2/sprites/objects/Slime_summon_ring.png"
const HEAL_POTIONS_TEXTURE_PATH := "res://art/mystic_woods_free_2/sprites/objects/Heal-Potions.png"
const UNHOLY_ITEMS_TEXTURE_PATH := "res://art/mystic_woods_free_2/sprites/objects/Unholy items.png"
const DEVASTATION_BRACELET_TEXTURE_PATH := "res://art/Accessories/generated/bracelet_of_devastation_atlas.png"
const WINDY_UNHOLY_STRENGTH_BONUS := 8
const WINDY_UNHOLY_CRIT_BONUS := 0.08
const EYE_OF_THE_ONE_SCENE := preload("res://scenes/the_eye_of_the_one.tscn")
const WAR_BANNER_SCENE := preload("res://scenes/war_banner.tscn")
const FOX_PET_TEXTURE_PATH := "res://art/Wild animals/Tiled/Fox_Idle_with_shadow.png"
const DEER_PET_TEXTURE_PATH := "res://art/Wild animals/Tiled/Deer_Idle_with_shadow.png"
const TURKEY_PET_TEXTURE_PATH := "res://art/half wild animal/Tiled/Turkey_animation_with_shadow.png"
const WHEAT_ITEM_ID := "wheat"
const TAME_DEER_ITEM_ID := "tame_deer"
const TAME_FOX_ITEM_ID := "tame_fox"
const TURKEY_TAMER_ITEM_ID := "turkey_tamer"
const SYSTEM_DEBUG_ITEM_ID := "system_debug_item"
const FOX_PET_ID := "fox_pet"
const DEER_PET_ID := "deer_pet"
const TURKEY_PET_ID := "turkey_pet"
const LEGACY_TURKEY_PET_ID := "turkey_p et"
const MISSING_ITEM_DESIGNS_TEXTURE := preload("res://art/ui/generated/missing_item_designs.png")
const FOX_PELT_ICON_TEXTURE := preload("res://art/ui/generated/fox_pelt_icon.png")
const MISSING_ITEM_ICON_REGIONS := {
	MANA_POTION_ID: Rect2(0.0, 0.0, 16.0, 28.0),
	"power_tonic": Rect2(16.0, 0.0, 16.0, 28.0),
	WHEAT_ITEM_ID: Rect2(32.0, 0.0, 22.0, 28.0),
	TAME_DEER_ITEM_ID: Rect2(56.0, 0.0, 22.0, 28.0),
	TURKEY_TAMER_ITEM_ID: Rect2(96.0, 0.0, 16.0, 28.0),
	SYSTEM_DEBUG_ITEM_ID: Rect2(112.0, 0.0, 16.0, 28.0),
	"deer_meat": Rect2(128.0, 0.0, 16.0, 28.0),
	"turkey_drumstick": Rect2(160.0, 0.0, 16.0, 28.0),
	"cooked_deer": Rect2(176.0, 0.0, 22.0, 28.0),
	"accessory_upgrader": Rect2(198.0, 0.0, 20.0, 28.0),
	"reach_charm": Rect2(216.0, 0.0, 22.0, 28.0),
	"bronze_charm": Rect2(238.0, 0.0, 16.0, 28.0),
	"guardian_ring": Rect2(252.0, 0.0, 20.0, 28.0),
	"dungeon_slime_gel": Rect2(270.0, 0.0, 16.0, 28.0),
	"dungeon_slime_core": Rect2(284.0, 0.0, 16.0, 28.0),
	"slime_charm": Rect2(292.0, 0.0, 18.0, 28.0),
	"gel_ring": Rect2(306.0, 0.0, 20.0, 28.0),
	"ooze_amulet": Rect2(326.0, 0.0, 28.0, 28.0),
	"swift_feather": Rect2(354.0, 0.0, 30.0, 28.0),
	"hunter_lens": Rect2(386.0, 0.0, 28.0, 28.0),
	"stone_heart": Rect2(418.0, 0.0, 14.0, 28.0),
	"ember_badge": Rect2(432.0, 0.0, 18.0, 28.0),
	"rift_echo_sigil": Rect2(448.0, 0.0, 34.0, 28.0),
}
const CUSTOM_ITEM_ICON_ANIMATED_IDS := [SYSTEM_DEBUG_ITEM_ID, "accessory_upgrader", "stone_heart", "ember_badge", "rift_echo_sigil"]
const FOX_PET_LEVEL_MAX := 100
const FOX_PET_XP_COST_START := 25000
const FOX_PET_XP_COST_END := 1000000000
const WHEAT_PRICE := 50
const WHEAT_NEEDED_FOR_DEER_TAME := 20
const COOKED_DEER_NEEDED_FOR_FOX_TAME := 10
const TURKEY_TAMER_PRICE := 10000
const TAME_RING_RADIUS_DEER := 520.0
const TAME_RING_RADIUS_FOX := 280.0
const TAME_RING_RADIUS_TURKEY := 320.0
const FOX_PET_PLAYER_ATTACK_RATIO := 0.12
const FOX_PET_PLAYER_HEALTH_RATIO := 0.18
const FOX_PET_ATTACK_PER_LEVEL := 1.4
const FOX_PET_HEALTH_PER_LEVEL := 14
const FOX_PET_LOW_HEALTH_RATIO := 0.01
const FOX_PET_RECOVER_RATIO := 0.20
const FOX_PET_HIDE_REGEN_RATIO := 0.06
const FOX_PET_PLAYER_ATTACK_BONUS_AT_MAX := 0.20
const FOX_PET_PLAYER_CRIT_DAMAGE_BONUS_AT_MAX := 0.20
const FOX_PET_INTELLIGENCE_BONUS_AT_MAX := 250
const FOX_PET_COMPANION_DAMAGE_BONUS_AT_MAX := 0.60
const FOX_PET_COMPANION_SPEED_BONUS_AT_MAX := 0.30
const DEER_PET_PLAYER_ATTACK_BONUS_AT_MAX := 0.20
const DEER_PET_PLAYER_HEALTH_BONUS_AT_MAX := 0.15
const DEER_PET_PLAYER_RANGE_BONUS_AT_MAX := 24.0
const DEER_PET_LAST_STAND_TRIGGER_RATIO := 0.20
const DEER_PET_LAST_STAND_DAMAGE_REDUCTION := 0.20
const DEER_PET_LAST_STAND_SHIELD_RATIO := 0.40
const DEER_PET_LAST_STAND_ATTACK_BONUS := 0.40
const DEER_PET_LAST_STAND_DURATION := 12.0
const DEER_PET_LAST_STAND_COOLDOWN := 60.0
const DEER_PET_RICOCHET_CHANCE_AT_MAX := 0.25
const DEER_PET_TOSS_HIT_COUNT := 5
const DEER_PET_TOSS_DAMAGE_MULTIPLIER := 5.0
const DEER_PET_TOSS_COOLDOWN := 5.0
const TURKEY_PET_INTELLIGENCE_BONUS_AT_MAX := 150
const TURKEY_PET_COOLDOWN_REDUCTION_AT_MAX := 0.15
const TURKEY_PET_CAMOUFLAGE_DEFENSE_RATIO_AT_MAX := 0.20
const TURKEY_PET_CAMOUFLAGE_DEFENSE_CAP := 500
const TURKEY_PET_CAMOUFLAGE_DURATION := 20.0
const TURKEY_PET_MANA_SAVE_CHANCE_AT_MAX := 0.15
const SYSTEM_XP_OVERDRIVE_COST := 40
const SYSTEM_BETTER_STATS_COST := 25
const SYSTEM_BETTER_STATS_MAX_LEVEL := 5
const SYSTEM_BETTER_STATS_RATIO_PER_LEVEL := 0.05
const SYSTEM_BETTER_INTELLIGENCE_PER_LEVEL := 180
const CREATOR_SUPPORT_STAT_MULTIPLIER := 1.10
# Replace these entries with the channels you want to feature.  Keeping the
# list here makes it impossible for a UI edit to accidentally hide a link.
const CREATOR_CHANNELS: Array[Dictionary] = [
	{
		"name": "Spotlight on Bluelight",
		"url": "https://www.youtube.com/@SpotlightonBluelight?sub_confirmation=1",
	},
]
const DUNGEON_FLOOR_COIN_BASE := 18
const DUNGEON_FLOOR_COIN_PER_FLOOR := 6
const DUNGEON_AUTO_ACCESSORY_UPGRADE_BASE_COST := 70
const DUNGEON_PLAYER_UPGRADE_BASE_COST := 100
const DUNGEON_PLAYER_UPGRADE_COST_STEP := 60
const DUNGEON_ENEMY_CAPACITY_BASE := 3
const DUNGEON_ENEMY_CAPACITY_MAX_LEVEL := 7
const DUNGEON_ENEMY_CAPACITY_BASE_COST := 100
const DUNGEON_ENEMY_CAPACITY_COST_MULTIPLIER := 1.85
const SYSTEM_IMPORTANT_QUEST_DURATION := 600.0
const SYSTEM_IMPORTANT_QUEST_FAIL_COIN_RATIO := 0.5
const SYSTEM_IMPORTANT_QUEST_FAIL_XP_RATIO := 0.5
const SYSTEM_QUEST_TIER_ORDER: Array[String] = [
	"very easy",
	"easy",
	"medium",
	"medium hard",
	"difficult",
	"hard",
	"special",
	"very special",
]
const WITHER_RUNE_RNG_COST := 250000
const RIFT_RELIC_RNG_COST := 1000000
const WITHER_SHIELD_BONUS_RATIO := 0.18
const WITHER_SHIELD_RECHARGE_SECONDS := 6.0
const WITHER_TELEPORT_EXPLOSION_SCENE := preload("res://scenes/unholy_explosion_explo.tscn")
const WITHER_TELEPORT_TRAIL_SCENE := preload("res://scenes/unholy_teleportation_anim.tscn")
const WITHER_HEAL_ANIMATION_SCENE := preload("res://scenes/unholy_heal_anim.tscn")
const WITHER_PROTECTION_ANIMATION_SCENE := preload("res://scenes/unholy_protection_anim.tscn")
const WITHER_HEALI_COMBO_ANIMATION_SCENE := preload("res://scenes/heali.tscn")
const WITHER_EXPLOSION_RADIUS := 140.0
const WITHER_EXPLOSION_DAMAGE_RATIO := 0.0125
const WITHER_EXPLOSION_COOLDOWN := 2.4
const WITHER_WARP_DISTANCE := 120.0
const WITHER_WARP_STEP := 24.0
const WITHER_TELEPORT_EXPLOSION_HALF_EXTENTS := Vector2(16.0, 16.0)
const WITHER_TELEPORT_EXPLOSION_DURATION := 1.2
const WITHER_EXPLOSION_PUSH_STRENGTH := 65.0
const WITHER_EXPLOSION_PULL_STRENGTH := 220.0
const WITHER_TELEPORT_TRAIL_SPACING := 24.0
const WITHER_TELEPORT_TRAIL_DURATION := 1.35
const WITHER_TELEPORT_TRAIL_DAMAGE_RADIUS := 18.0
const WITHER_TELEPORT_TRAIL_DAMAGE_INTERVAL := 1.0
const WITHER_TELEPORT_TRAIL_DAMAGE_OFFSET := 1
const WITHER_WATER_TRAIL_DAMAGE_OFFSET := 2
const WITHER_WATER_TRAIL_DAMAGE_MULTIPLIER := 1.5
const WITHER_RUNE_VISUAL_DURATION := 2.5
const WITHER_RUNE_VISUAL_EXPIRES_META := &"wither_rune_visual_expires_at"
const WITHER_EFFECT_Z_INDEX := 32
const WITHER_RUNE_VISUAL_SCALE := Vector2(2.0, 2.0)
const WITHER_HEALI_COMBO_VISUAL_SCALE := Vector2(2.6, 2.6)
const WITHER_TELEPORT_TRAIL_SCALE := Vector2(1.5, 1.5)
const WITHER_EXPLOSION_VISUAL_SCALE := Vector2(1.5, 1.5)
const WITHER_HEAL_VISUAL_OFFSET := Vector2.ZERO
const WITHER_PROTECTION_VISUAL_OFFSET := Vector2(0.0, -4.0)
const WITHER_HEAL_CONTACT_RADIUS := 26.0
const WITHER_HEAL_POISON_DAMAGE_RATIO := 1.0
const WITHER_HEAL_POISON_DURATION := 3.0
const WITHER_HEAL_POISON_TICK_INTERVAL := 1.0
const WITHER_SHIELD_CONTACT_RADIUS := 28.0
const WITHER_SHIELD_CONTACT_COOLDOWN := 0.65
const WITHER_SHIELD_BOSS_STUN_DURATION := 1.0
const WITHER_SHIELD_NORMAL_KNOCKBACK := 150.0
const WITHER_SHIELD_SEMIBOSS_KNOCKBACK := 70.0
const WITHER_HEAL_PER_ATTACK_BASE_RATIO := 0.008
const WITHER_HEAL_PER_ATTACK_HEALER_RATIO := 0.014
const WITHER_HEAL_REGEN_UPGRADE_RATIO := 0.0001
const WITHER_HEAL_MAX_PER_SECOND_RATIO := 0.08
const ESC_MENU_BG_DAY_IMAGE_PATH := "res://art/ui/generated/dungeon_menu_topdown_forest.png"
const ESC_MENU_BG_NIGHT_IMAGE_PATH := "res://art/ui/generated/dungeon_menu_topdown_forest.png"
const PAUSE_MENU_BACKGROUND := preload("res://art/ui/generated/dungeon_menu_topdown_forest.png")
const MYSTIC_MENU_SIGIL_SCRIPT := preload("res://scripts/mystic_menu_sigil.gd")
const MENU_LIQUID_GLASS_SHADER := preload("res://shaders/menu_liquid_glass.gdshader")
const MENU_BUTTON_LIQUID_GLASS_SHADER := preload("res://shaders/menu_button_liquid_glass.gdshader")
const SHOP_PIXEL_LIQUID_BUTTON_FRAME := preload("res://art/ui/generated/shop_pixel_liquid_button_frame.png")
const PREMIUM_SHOP_PIXEL_LIQUID_BUTTON_FRAME := preload("res://art/ui/generated/shop_pixel_liquid_button_frame_premium_gold.png")
const DUNGEON_SHOP_GOLD_BACKGROUND := preload("res://art/ui/generated/dungeon_shop_gold_coins_pixel.png")
const PREMIUM_SHOP_GEM_BACKGROUND := preload("res://art/ui/generated/premium_shop_gems_pixel.png")
const DUNGEON_SHOP_ATTACK_ICON := preload("res://art/ui/generated/shop_icons/dungeon_attack.png")
const DUNGEON_SHOP_HEALTH_ICON := preload("res://art/ui/generated/shop_icons/dungeon_health.png")
const DUNGEON_SHOP_SPEED_ICON := preload("res://art/ui/generated/shop_icons/dungeon_speed.png")
const PREMIUM_SHOP_AUTO_DUNGEON_ICON := preload("res://art/ui/generated/shop_icons/premium_auto_dungeon.png")
const PREMIUM_SHOP_DOUBLE_XP_ICON := preload("res://art/ui/generated/shop_icons/premium_double_xp.png")
const PREMIUM_SHOP_OFFLINE_1H_ICON := preload("res://art/ui/generated/shop_icons/premium_offline_1h.png")
const PREMIUM_SHOP_OFFLINE_9H_ICON := preload("res://art/ui/generated/shop_icons/premium_offline_9h.png")
const PREMIUM_SHOP_AD_FREE_ICON := preload("res://art/ui/generated/shop_icons/premium_ad_free.png")
const PAUSE_MENU_WEATHER_SHADER := preload("res://shaders/pause_menu_weather.gdshader")
const PAUSE_BOOK_RAIN_SHADER := preload("res://shaders/pause_book_rain.gdshader")
const HUD_LIQUID_GLASS_SHADER := preload("res://shaders/hud_liquid_glass.gdshader")
const TOP_RIGHT_COINS_PIXELART := preload("res://art/ui/generated/top_right_hud/coins_pixelart.png")
const TOP_RIGHT_CREATOR_PIXELART := preload("res://art/ui/generated/top_right_hud/creator_pixelart.png")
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
	LIFEBLOOM_PRISM_ID,
]
const WITHER_RUNE_IDS := [
	"wither_shield_rune",
	"wither_explosion_rune",
	"wither_warp_rune",
	"wither_heal_rune",
]
const DUNGEON_RUN_ACCESSORY_IDS := [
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
	LIFEBLOOM_PRISM_ID,
]
const DUNGEON_UNHOLY_REWARD_INTERVAL := 20
const RIFT_RNG_ITEM_IDS := [
	"rift_echo_sigil",
]
const WITHER_RUNE_SLOT_IDS := {
	"wither_shield_rune": "wither_shield_rune_slot",
	"wither_explosion_rune": "wither_explosion_rune_slot",
	"wither_warp_rune": "wither_warp_rune_slot",
	"wither_heal_rune": "wither_heal_rune_slot",
}
const SPECIAL_SLIME_SUMMON_KINDS := [&"magma_special", &"wind_special", &"poison_special"]
const SWORDMASTER_SELL_VALUES := {
	"fish_nebelhecht": 8,
	"fish_sonnenflosse": 16,
	"fish_grauschlund": 35,
	"fish_mondrochen": 85,
	"fish_versunkener_stiefel": 2,
	"fish_sonnendublone": 70,
	"fish_tiefenkristall": 120,
	"fish_gezeitenkern": 240,
	"fish_wrackfragment": 400,
	"fish_kapitaensschluessel": 1200,
	"fish_nebelauge": 5000,
	"mushroom_blitzling": 8,
	"mushroom_himmelsroehrling": 10,
	"mushroom_brandling": 12,
	"mushroom_luftblaetterling": 9,
	"mushroom_erdpilz": 8,
	"mushroom_schleimpilz": 30,
	"mushroom_hutpilz": 28,
	"mushroom_stolperpilz": 35,
	"mushroom_muenzling": 320,
	"mushroom_brandling_seared": 55,
	"mushroom_luftblaetterling_cooked": 25,
	"mushroom_schleim_bomb": 65,
	"mushroom_hutpilz_cooked": 40,
	"mushroom_stolper_medicine": 55,
	SMALL_HEAL_POTION_ID: 5,
	MEDIUM_HEAL_POTION_ID: 15,
	BIG_HEAL_POTION_ID: 25,
	"power_tonic": 20,
	TAME_DEER_ITEM_ID: 50,
	"cooked_deer": 18,
	"fox_pelt": 12,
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
const SYSTEM_QUEST_DEFINITIONS := [
	{
		"id": "very_easy_xp",
		"tier": "very easy",
		"type": "xp",
		"title": "Page I — The Nameless Stirring",
		"description": "The Book remembers Necron's first awakening. Gather 120 essence so the lost name may take root.",
		"target": 120,
		"duration": 180.0,
		"reward": 4,
		"social_reward": 1,
		"important": false,
	},
	{
		"id": "easy_slimes",
		"tier": "easy",
		"type": "slime_kills",
		"title": "Page II — Green Omens",
		"description": "Slimes gather where Lumi's fading light touches the soil. Silence ten before the omen spreads.",
		"target": 10,
		"duration": 220.0,
		"reward": 8,
		"social_reward": 2,
		"important": false,
	},
	{
		"id": "medium_xp",
		"tier": "medium",
		"type": "xp",
		"title": "Page III — Lumi's Echo",
		"description": "Follow the warmth left by Lumi and gather 600 essence before her echo is swallowed by the woods.",
		"target": 600,
		"duration": 300.0,
		"reward": 14,
		"social_reward": 3,
		"important": false,
	},
	{
		"id": "medium_hard_slimes",
		"tier": "medium hard",
		"type": "slime_kills",
		"title": "Page IV — Taro's First Shadow",
		"description": "Taro's corruption stains the lesser creatures. Defeat twenty-four marked slimes and deny the shadow its scouts.",
		"target": 24,
		"duration": 330.0,
		"reward": 20,
		"social_reward": 4,
		"important": false,
	},
	{
		"id": "difficult_xp",
		"tier": "difficult",
		"type": "xp",
		"title": "Page V — The Foggy Remembers",
		"description": "The living fog opens for strength alone. Gather 1800 essence and awaken the memory of the Foggy.",
		"target": 1800,
		"duration": 420.0,
		"reward": 28,
		"social_reward": 5,
		"important": false,
	},
	{
		"id": "hard_slimes",
		"tier": "hard",
		"type": "slime_kills",
		"title": "Page VI — Oath of the Fellowship",
		"description": "Necron's fellowship endured by standing as one. Defeat forty-two slimes and renew their forgotten oath.",
		"target": 42,
		"duration": 540.0,
		"reward": 38,
		"social_reward": 6,
		"important": false,
	},
	{
		"id": "special_xp",
		"tier": "special",
		"type": "xp",
		"title": "Forbidden Leaf — The Withered Crown",
		"description": "A forbidden page names Taro before darkness claimed him. Gather 4200 essence before the ink turns to ash.",
		"target": 4200,
		"duration": SYSTEM_IMPORTANT_QUEST_DURATION,
		"reward": 54,
		"social_reward": 7,
		"important": true,
	},
	{
		"id": "very_special_slimes",
		"tier": "very special",
		"type": "slime_kills",
		"title": "Final Leaf — Before Taro's Gate",
		"description": "The last road to Taro's castle was paid in death. Defeat ninety slimes before the gate seals once more.",
		"target": 90,
		"duration": SYSTEM_IMPORTANT_QUEST_DURATION,
		"reward": 72,
		"social_reward": 8,
		"important": true,
	},
]
const CLASS_SKILL_COOLDOWN := 8.0
const HEALER_BUFF_DURATION := 20.0
const HEALER_CIRCLE_DURATION := 6.0
const HEALER_CIRCLE_TICK_INTERVAL := 1.0
const HEALER_GOLDEN_AEGIS_RATIO := 0.16
const HEALER_GOLDEN_AEGIS_DURATION := 8.0
const MAGE_PROJECTILE_SPEED := 420.0
const MAGE_PROJECTILE_RADIUS := 14.0
const MAGE_PROJECTILE_DAMAGE_MULT := 0.65
const MAGE_PROJECTILE_HIT_RADIUS := MAGE_PROJECTILE_RADIUS + 10.0
const MAGE_PROJECTILE_GRID_CELL_SIZE := 64.0
const MAGE_PROJECTILE_GRID_WORK_THRESHOLD := 96
const MAGE_PROJECTILE_NODE_POOL_LIMIT := 32
const MAGE_YELLOW_CONE_DEGREES := 90.0
const MAGE_YELLOW_CONE_RANGE := 220.0
const MAGE_COLOR_CHANCE := 0.15
const MAGE_SPECIAL_SUMMON_COOLDOWN := 10.0
const MAGE_SPECIAL_SUMMON_LIMIT := 6
const MAGE_SPELL_ORDER: Array[StringName] = [&"rift_bolt", &"ember_sigil", &"frost_lance", &"astral_echo"]
const MAGE_SPELL_NAMES := {
	&"rift_bolt": "Sadan's Foggy Bolt",
	&"ember_sigil": "Ember Sigil",
	&"frost_lance": "Frost Lance",
	&"astral_echo": "Astral Echo",
}
const MAGE_SPELL_COLORS := {
	&"rift_bolt": Color(0.22, 0.72, 1.0, 1.0),
	&"ember_sigil": Color(1.0, 0.38, 0.08, 1.0),
	&"frost_lance": Color(0.38, 0.96, 1.0, 1.0),
	&"astral_echo": Color(0.72, 0.30, 1.0, 1.0),
}
const MAGE_EMBER_RADIUS := 92.0
const MAGE_ASTRAL_CHAIN_RADIUS := 150.0
const MAGE_ASTRAL_CHAIN_COUNT := 3
const VISUAL_UI_UPDATE_INTERVAL := 0.05
const PET_PROFILE_SYNC_INTERVAL := 0.25
const BERSERK_CLEAVE_RADIUS := 125.0
const TANK_SHIELD_BASH_KNOCKBACK := 210.0
const BERSERK_BASE_MULT := 2.5
const HEALER_ATTACK_WINDOW_MULTIPLIER := 2.45
const HEALER_ATTACK_COOLDOWN_MULTIPLIER := 1.95
const HEALER_ATTACK_DAMAGE_MULTIPLIER := 1.22
const HEALER_ATTACK_SELF_HEAL_RATIO := 0.18
const HEALER_ATTACK_TICK_INTERVAL := 0.5
const PLAYER_MAX_SPEED := 350.0
const START_GATE_SCENE_PATH := "res://scenes/start_gate.tscn"
const ATMOSPHERE_SHADER_PATH := "res://shaders/atmo_night_fog.gdshader"
const PIXEL_HUD_FRAME_TEXTURE := preload("res://art/ui/generated/pixel_hud_frame.png")
const UI_FRAME_STATUS_DAY := preload("res://art/ui/generated/frames_v2/hud_status_day.png")
const UI_FRAME_STATUS_NIGHT := preload("res://art/ui/generated/frames_v2/hud_status_night.png")
const UI_FRAME_SPIRIT_DAY := preload("res://art/ui/generated/frames_v2/hud_spirit_day.png")
const UI_FRAME_SPIRIT_NIGHT := preload("res://art/ui/generated/frames_v2/hud_spirit_night.png")
const UI_FRAME_BOOK_DAY := preload("res://art/ui/generated/frames_v2/hud_book_day.png")
const UI_FRAME_BOOK_NIGHT := preload("res://art/ui/generated/frames_v2/hud_book_night.png")
const UI_FRAME_CLOCK_DAY := preload("res://art/ui/generated/frames_v2/hud_clock_day.png")
const UI_FRAME_CLOCK_NIGHT := preload("res://art/ui/generated/frames_v2/hud_clock_night.png")
const UI_FRAME_MENU_DAY := preload("res://art/ui/generated/frames_v2/menu_panel_day.png")
const UI_FRAME_MENU_NIGHT := preload("res://art/ui/generated/frames_v2/menu_panel_night.png")
const UI_FRAME_BUTTON_DAY := preload("res://art/ui/generated/frames_v2/menu_button_day.png")
const UI_FRAME_BUTTON_NIGHT := preload("res://art/ui/generated/frames_v2/menu_button_night.png")
const PAUSE_BUTTON_RESUME_DAY := preload("res://art/ui/generated/fixed_pause_buttons/pause_resume_day.png")
const PAUSE_BUTTON_RESUME_NIGHT := preload("res://art/ui/generated/fixed_pause_buttons/pause_resume_night.png")
const PAUSE_BUTTON_SKILL_TREE_DAY := preload("res://art/ui/generated/fixed_pause_buttons/pause_skill_tree_day.png")
const PAUSE_BUTTON_SKILL_TREE_NIGHT := preload("res://art/ui/generated/fixed_pause_buttons/pause_skill_tree_night.png")
const PAUSE_BUTTON_INVENTORY_DAY := preload("res://art/ui/generated/fixed_pause_buttons/pause_inventory_day.png")
const PAUSE_BUTTON_INVENTORY_NIGHT := preload("res://art/ui/generated/fixed_pause_buttons/pause_inventory_night.png")
const PAUSE_BUTTON_SLAYER_DAY := preload("res://art/ui/generated/fixed_pause_buttons/pause_slayer_day.png")
const PAUSE_BUTTON_SLAYER_NIGHT := preload("res://art/ui/generated/fixed_pause_buttons/pause_slayer_night.png")
const PAUSE_BUTTON_WARP_DAY := preload("res://art/ui/generated/fixed_pause_buttons/pause_warp_day.png")
const PAUSE_BUTTON_WARP_NIGHT := preload("res://art/ui/generated/fixed_pause_buttons/pause_warp_night.png")
const PAUSE_BUTTON_TUTORIAL_DAY := preload("res://art/ui/generated/fixed_pause_buttons/pause_tutorial_day.png")
const PAUSE_BUTTON_TUTORIAL_NIGHT := preload("res://art/ui/generated/fixed_pause_buttons/pause_tutorial_night.png")
const PAUSE_BUTTON_MATH_DAY := preload("res://art/ui/generated/fixed_pause_buttons/pause_math_day.png")
const PAUSE_BUTTON_MATH_NIGHT := preload("res://art/ui/generated/fixed_pause_buttons/pause_math_night.png")
const PAUSE_BUTTON_SYSTEM_DAY := preload("res://art/ui/generated/fixed_pause_buttons/pause_system_day.png")
const PAUSE_BUTTON_SYSTEM_NIGHT := preload("res://art/ui/generated/fixed_pause_buttons/pause_system_night.png")
const PAUSE_BUTTON_SAVE_DAY := preload("res://art/ui/generated/fixed_pause_buttons/pause_save_day.png")
const PAUSE_BUTTON_SAVE_NIGHT := preload("res://art/ui/generated/fixed_pause_buttons/pause_save_night.png")
const PAUSE_BUTTON_LEAVE_DAY := preload("res://art/ui/generated/fixed_pause_buttons/pause_leave_day.png")
const PAUSE_BUTTON_LEAVE_NIGHT := preload("res://art/ui/generated/fixed_pause_buttons/pause_leave_night.png")
const PAUSE_BOOK_DAY := preload("res://art/ui/generated/book_menu_day.png")
const PAUSE_BOOK_NIGHT := preload("res://art/ui/generated/book_menu_night.png")
const INVENTORY_PANEL_FRAME_TEXTURE := preload("res://art/ui/generated/inventory/necron_inventory_panel_frame.png")
const INVENTORY_SLOT_FRAME_TEXTURE := preload("res://art/ui/generated/inventory/necron_inventory_slot_frame.png")
const PIXEL_CLOCK_FACE_TEXTURE := preload("res://art/ui/generated/pixel_clock_face.png")
const PIXEL_CLOCK_HANDS_SCRIPT := preload("res://scripts/pixel_clock_hands.gd")
const TIME_UI_PALETTE_KEYS := [
	{"hour": 0.0, "background": Color(0.020, 0.030, 0.070, 0.95), "border": Color(0.14, 0.25, 0.44, 0.96), "frame": Color(0.52, 0.66, 0.88, 1.0), "accent": Color(0.68, 0.84, 1.0, 1.0)},
	{"hour": 4.5, "background": Color(0.020, 0.030, 0.070, 0.95), "border": Color(0.14, 0.25, 0.44, 0.96), "frame": Color(0.52, 0.66, 0.88, 1.0), "accent": Color(0.68, 0.84, 1.0, 1.0)},
	{"hour": 6.5, "background": Color(0.095, 0.042, 0.065, 0.95), "border": Color(0.46, 0.23, 0.28, 0.96), "frame": Color(0.88, 0.56, 0.46, 1.0), "accent": Color(1.0, 0.74, 0.58, 1.0)},
	{"hour": 9.0, "background": Color(0.032, 0.060, 0.038, 0.94), "border": Color(0.24, 0.18, 0.075, 0.96), "frame": Color(0.94, 0.82, 0.48, 1.0), "accent": Color(1.0, 0.90, 0.62, 1.0)},
	{"hour": 16.5, "background": Color(0.032, 0.060, 0.038, 0.94), "border": Color(0.24, 0.18, 0.075, 0.96), "frame": Color(0.94, 0.82, 0.48, 1.0), "accent": Color(1.0, 0.90, 0.62, 1.0)},
	{"hour": 19.0, "background": Color(0.090, 0.040, 0.032, 0.95), "border": Color(0.50, 0.25, 0.08, 0.97), "frame": Color(1.0, 0.62, 0.28, 1.0), "accent": Color(1.0, 0.73, 0.38, 1.0)},
	{"hour": 21.0, "background": Color(0.020, 0.030, 0.070, 0.95), "border": Color(0.14, 0.25, 0.44, 0.96), "frame": Color(0.52, 0.66, 0.88, 1.0), "accent": Color(0.68, 0.84, 1.0, 1.0)},
	{"hour": 24.0, "background": Color(0.020, 0.030, 0.070, 0.95), "border": Color(0.14, 0.25, 0.44, 0.96), "frame": Color(0.52, 0.66, 0.88, 1.0), "accent": Color(0.68, 0.84, 1.0, 1.0)},
]
const MATH_CANVAS_SCRIPT := preload("res://scripts/math_canvas.gd")
const DAY_CYCLE_MODE_IDS := ["auto", "day", "night"]
const DAY_CYCLE_MODE_LABELS := ["Auto", "Day", "Night"]
const WEATHER_MODE_IDS := ["auto", "clear", "fog", "heatwave", "rain", "thunderstorm", "windy"]
const WEATHER_MODE_LABELS := ["Automatic", "Clear", "Fog", "Heat Wave", "Rain", "Thunderstorm", "Windy"]
const TARO_NIGHT_STUN_META_KEY := "taro_night_stun_until"
const DUNGEON_LEVEL_MAX := 50
const DUNGEON_DAMAGE_BONUS_PER_LEVEL := 0.05
const DUNGEON_RNG_BONUS_PER_LEVEL := 1
const DOMAIN_ORB_ITEM_ID := "eye_of_the_one"
const DEVASTATION_BRACELET_ITEM_ID := "bracelet_of_devastation"
const BRACELET_POWER_SHADER_PATH := "res://shaders/bracelet_wraith_fog.gdshader"
const BRACELET_POWER_FADE_SPEED := 2.8
const BRACELET_AMBIENT_FOG_EYE_INITIAL_COUNT := 8
const BRACELET_AMBIENT_FOG_EYE_MAX_COUNT := 42
const BRACELET_AMBIENT_FOG_EYE_MARGIN := 20.0
const BRACELET_AMBIENT_FOG_EYE_SORT_OFFSET := -30000.0
const BRACELET_AMBIENT_FOG_EYE_GROW_INTERVAL := 0.48
const BRACELET_AMBIENT_FOG_EYE_RELOCATE_INTERVAL := 1.15
const BRACELET_FOG_HITS_PER_TARGET := 10
const BRACELET_POWER_COOLDOWN_SECONDS := 18.0
const KARMA_DEFAULT := 0
const KARMA_MIN := 0
const KARMA_MAX := 1000000
const FOG_KARMA_ACTIVATION_GAIN := 5
const FOG_KARMA_GAIN_PER_SECOND := 1
const MONSTER_RING_KARMA_ACTIVATION_GAIN := 5
const MONSTER_RING_KARMA_GAIN_PER_SECOND := 1
const GOOD_DEED_KARMA_REDUCTION := 25
const UNHOLY_ITEM_KARMA_GAIN := 100
const KARMA_POWER_PEAK := 1000.0
const KARMA_ATTACK_BONUS_AT_PEAK := 1.0
const KARMA_ATTACK_DECAY_PER_POINT := 0.001
const KARMA_MIN_ATTACK_MULTIPLIER := 0.25
const KARMA_LOW_MANA_BONUS_AT_ZERO := 1.0
const DOMAIN_ORB_DURATION := 120.0
const DOMAIN_ORB_COOLDOWN := 20.0
const DOMAIN_ORB_RADIUS := 180.0
const DOMAIN_ORB_PLACE_OFFSET := 54.0
const DOMAIN_ORB_ATTACK_MULTIPLIER := 0.35
const DOMAIN_ORB_DEFENSE_MULTIPLIER := 0.22
const DOMAIN_ORB_SPEED_BONUS := 24.0
const DOMAIN_ORB_CRIT_BONUS := 0.10
const DOMAIN_ORB_DAMAGE_INTERVAL := 1.0
const DOMAIN_ORB_DAMAGE_MAX_HEALTH_RATIO := 0.005
@export_range(0.0, 0.9, 0.05) var green_sector_damage_reduction: float = 0.5
@export var sprite_visual_offset: Vector2 = Vector2.ZERO
@export var healer_back_attack_sprite_offset: Vector2 = Vector2(0, -3)
@export var healer_front_attack_sprite_offset: Vector2 = Vector2(0, -4)
@export var healer_side_attack_sprite_offset: Vector2 = Vector2(0, -3)

var current_dir: String = "down"
var attack_in_progress: bool = false
var attack_window_open: bool = false
var can_dash: bool = true
var is_dashing: bool = false
var dash_velocity: Vector2 = Vector2.ZERO
var _boat_mode := false
var _boat_controller: Node
var _land_fishing_rod: Node
var _mobile_selected_item_slot := 1
var _mobile_tool_id := "fishing_rod"

var _dash_duration_timer: Timer
var _dash_cooldown_timer: Timer
var _attack_cooldown: Timer
var _attack_window_timer: Timer
var _regen_timer: Timer
var _big_heal_potion_regen_expires: Array[float] = []
var _big_heal_potion_regen_tick_accumulator: float = 0.0
var _player_hitbox: Area2D
var _player_hitbox_base_circle_radius: float = -1.0
var _player_hitbox_base_rect_size: Vector2 = Vector2.ZERO
var _player_hitbox_base_capsule_radius: float = -1.0
var _player_hitbox_base_capsule_height: float = -1.0
var _player_sprite_base_position: Vector2 = Vector2.ZERO
var _attacked_in_swing: Dictionary = {}
var _healer_attack_next_tick_at: float = -1.0
var _active_banana_rangs: Array[BananaRang] = []

var _hud_root: CanvasLayer
var _hud_panel: PanelContainer
var _spirit_hud_panel: PanelContainer
var _spirit_hud_content: Control
var _spirit_hud_name_label: Label
var _clock_panel: PanelContainer
var _clock_label: Label
var _rift_timer_label: Label
var _clock_hands: Control
var _quick_select_wheel: Control
var _quick_select_category_index: int = 1
var _quick_select_item_indices: Dictionary = {}
var _time_display_accumulator: float = 0.0
var _hp_bar: ProgressBar
var _ancient_monster_ring_hud_icon: TextureRect
var _stamina_bar: ProgressBar
var _mana_bar: ProgressBar
var _hp_label: Label
var _school_mode_hint_label: Label
var _xp_bar: ProgressBar
var _xp_text_label: Label
var _class_skill_button: Button
var _level_label: Label
var _stats_label: Label
var _cooldowns_label: Label
var _feedback_label: Label
var _top_right_hud: HBoxContainer
var _top_right_coins_label: Label
var _top_right_creator_button: Button
var _creator_support_menu_open: bool = false
var _creator_support_overlay: ColorRect
var _creator_support_panel: PanelContainer
var _creator_support_status_label: Label
var _creator_support_claim_button: Button
var _creator_support_opened_channel: bool = false
var _environment_tutorial_open: bool = false
var _environment_tutorial: Control
var _edge_nav_panel: PanelContainer
var _edge_skill_button: Button
var _edge_slayer_button: Button
var _edge_inventory_button: Button
var _edge_settings_button: Button
var _edge_tutorial_button: Button
var _edge_math_button: Button
var _edge_nav_selected: int = 0
var _chat_has_unread: bool = false
var _torch_place_cooldown_until: float = -1.0
var dungeon_level: int = 1
var dungeon_xp: float = 0.0
var dungeon_xp_to_next_level: float = 300.0
var dungeon_enemy_capacity_level: int = 0
var _domain_orb_cooldown_until: float = -1.0
var _active_domain_orb: Node2D
var _domain_orb_buff_active: bool = false
var _domain_orb_damage_tick_accumulator: float = 0.0
var _dynamic_dungeon_bonus_active: bool = false
var _eye_of_the_one_awarded: bool = false
var coins: int = 0
var karma: int = KARMA_DEFAULT
var rebirth_count: int = 0
var high_level_rebirth_count: int = 0
var lucky_roll_bad_luck_streak: int = 0
var fishing_successful_catches: int = 0
var fishing_treasure_misses: int = 0
var fishing_legendary_misses: int = 0
var fishing_level: int = 1
var fishing_xp: int = 0
var active_fishing_bait_id := ""
var _disable_save_for_tests := false
var humble_king_unlocked: bool = false
var creator_support_bonus_claimed: bool = false
## One free five-card Ultra roll, shown in the dungeon shop for every profile.
var starter_ultra_roll_claimed: bool = false
var unholy_upgrade_levels: Dictionary = {}

const SKILL_MAX_LEVEL := 20
const MAX_CORE_STAGE := 5
const CORE_STAGE_COSTS := [10, 1000000, 50000000, 200000000, 1000000000]
const CORE_STAGE_NAMES := ["Dormant Shard", "Crystal Seed", "Twin Prism", "Crystal Cluster", "Runic Nexus", "Prismatic Nexus"]
const SKILL_IDS := ["HEALTH", "ATTACK", "DEFENSE", "SPEED", "CRIT"]
const SKILL_TREE_ICON_ATLAS := preload("res://art/ui/generated/skill_tree/skill_tree_rune_atlas_transparent_v2.png")
const CORE_STAGE_ICON_ATLAS := preload("res://art/ui/generated/skill_tree/core_crystal_and_lifebloom_atlas.png")
const SKILL_TREE_UI_FRAME_ATLAS := preload("res://art/ui/generated/skill_tree/skill_tree_ui_frame_atlas.png")
const SKILL_TREE_GRAPH_BASE_SIZE := Vector2(4800.0, 4500.0)
const SKILL_TREE_NODE_STEP := 106.0
const SKILL_TREE_BRANCH_HALF_SIZE := 27.0
const SKILL_TREE_FRUIT_HALF_SIZE := 54.0
const SKILL_TREE_CORE_CONNECTION_RADIUS := 36.0
const SKILL_TREE_ICON_CELLS := {
	"CORE": Vector2i(0, 0),
	"HEALTH": Vector2i(1, 0),
	"ATTACK": Vector2i(2, 0),
	"DEFENSE": Vector2i(3, 0),
	"SPEED": Vector2i(0, 1),
	"CRIT": Vector2i(1, 1),
	"ATTACK_SPEED": Vector2i(2, 1),
	"CRIT_DAMAGE": Vector2i(3, 1),
	"TRUE_DEFENSE": Vector2i(0, 2),
	"STAMINA": Vector2i(1, 2),
	"REGENERATION": Vector2i(2, 2),
}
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
const TORCH_SCENE := preload("res://scenes/World/torches.tscn")
const PLACEABLE_TREE_SCENE := preload("res://scenes/World/map_tree.tscn")
const PLACEABLE_STONE_SCENE := preload("res://scenes/World/stone_obstacle.tscn")
const PLACEABLE_LOG_SCENE := preload("res://scenes/World/permanent_log.tscn")
const PLACEABLE_TREE_FRAMES := preload("res://art/MapItems/tree_frames.tres")
const PLACEABLE_STONE_ATLAS := preload("res://art/MapItems/stones_atlas.png")
const PLACEABLE_LOG_ICON := preload("res://art/MapItems/log_back.png")
const TORCH_PLACE_COOLDOWN := 3.0
const TORCH_PLACE_NIGHT_THRESHOLD := 0.55
const TORCH_PLACE_OFFSET := 24.0
const DUNGEON_TORCH_UPGRADE_COST := 12000
const TORCH_UNLOCK_ITEM_IDS := [
	"torch_small_unlock",
	"torch_medium_unlock",
	"torch_medium_big_unlock",
	"torch_big_unlock",
	"torch_dungeon_unlock",
]
const TORCH_SHOP_ITEM_IDS := [
	"torch_small_unlock",
	"torch_medium_unlock",
	"torch_medium_big_unlock",
	"torch_big_unlock",
]
const TORCH_SHOP_PRICES := {
	"torch_small_unlock": 450,
	"torch_medium_unlock": 1100,
	"torch_medium_big_unlock": 2600,
	"torch_big_unlock": 6200,
}
const TORCH_ITEM_TIERS := {
	"torch_small_unlock": "small",
	"torch_medium_unlock": "medium",
	"torch_medium_big_unlock": "medium_big",
	"torch_big_unlock": "big",
	"torch_dungeon_unlock": "dungeon",
}
const TORCH_UNLOCK_REQUIREMENTS := {
	"torch_medium_unlock": "torch_small_unlock",
	"torch_medium_big_unlock": "torch_medium_unlock",
	"torch_big_unlock": "torch_medium_big_unlock",
	"torch_dungeon_unlock": "torch_big_unlock",
}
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
	"eye_of_the_one",
	"wither_shield_rune",
	"wither_explosion_rune",
	"wither_warp_rune",
	"wither_heal_rune",
	LIFEBLOOM_PRISM_ID,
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
var core_stage: int = 0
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
var _skill_tree_content: Control
var _skill_tree_margins: MarginContainer
var _center_node_button: Button
var _core_caption_label: Label
var _core_visual_root: Node2D
var _core_visual_aura: Polygon2D
var _core_visual_outer: Polygon2D
var _core_visual_inner: Polygon2D
var _core_visual_ring: Line2D
var _skill_nodes_by_id: Dictionary = {}
var _skill_lines_by_id: Dictionary = {}
var _skill_path_title_labels: Dictionary = {}
var _skill_path_root_labels: Dictionary = {}
var _skill_outer_ring_bark: Line2D
var _skill_outer_ring_vine: Line2D
var _hybrid_skill_nodes: Dictionary = {}
var _hybrid_skill_lines: Dictionary = {}
var _core_center: Vector2 = Vector2.ZERO
var _skill_tree_stats_panel: PanelContainer
var _skill_tree_stats_label: Label
var _skill_tree_xp_label: Label
var _skill_tree_zoom_label: Label
var _skill_tree_show_stats: bool = false
var _dragging_tree: bool = false
var _drag_last_mouse: Vector2 = Vector2.ZERO
var _skill_tree_pan_position: Vector2 = Vector2.ZERO
var _skill_tree_icon_cache: Dictionary = {}
var _core_stage_icon_cache: Dictionary = {}
var _skill_tree_ui_frame_cache: Dictionary = {}
var _skill_tree_zoom: float = 1.0
var _skill_tree_hidden_hud_visibility: Dictionary = {}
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
var _crafting_menu_open := false
var _crafting_table: Control
var _inventory_overlay: ColorRect
var _inventory_panel: PanelContainer
var _inventory_grid: GridContainer
var _inventory_page_buttons: Dictionary = {}
var _inventory_slot_buttons: Array[Button] = []
var _inventory_torch_preview_frames: SpriteFrames
var _inventory_taro_sword_preview_texture: Texture2D
var _inventory_slime_ring_preview_texture: Texture2D
var _inventory_slime_ring_preview_frames: SpriteFrames
var _inventory_potion_preview_texture: Texture2D
var _inventory_unholy_preview_texture: Texture2D
var _inventory_unholy_preview_frames: Dictionary = {}
var _inventory_devastation_bracelet_preview_frames: Dictionary = {}
var _inventory_eye_preview_frames: SpriteFrames
var _inventory_war_banner_preview_frames: SpriteFrames
var _inventory_fox_pet_preview_frames: SpriteFrames
var _inventory_deer_pet_preview_frames: SpriteFrames
var _inventory_turkey_pet_preview_frames: SpriteFrames
var _inventory_spirit_preview_frames: Dictionary = {}
var _inventory_page: StringName = INVENTORY_PAGE_ITEMS
var _inventory_view_indices: Array[int] = []
var _inventory_shop_item_ids: Array[String] = []
var _inventory_rng_item_ids: Array[String] = []
var _inventory_pet_entries: Array[Dictionary] = []
var _inventory_spirit_entries: Array[Dictionary] = []
var _inventory_title: Label
var _inventory_coins_label: Label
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
var _dungeon_accessory_run_active: bool = false
var _dungeon_pre_run_equipped_items: Dictionary = {}
var _dungeon_run_earned_accessory_ids: Array[String] = []
var _collected_spirit_ids: Array[String] = []
var sword_rarity_tier: int = 0
var _inventory_attack_bonus: int = 0
var _inventory_defense_bonus: int = 0
var _inventory_health_bonus: int = 0
var _inventory_speed_bonus: float = 0.0
var _inventory_crit_bonus: float = 0.0
var _inventory_range_bonus: float = 0.0
var _inventory_intelligence_bonus: int = 0
var _inventory_consumed_attack_bonus: int = 0
var _last_weather_stat_type: String = ""
var _wither_rng_target_id: String = "wither_shield_rune"
var _rift_rng_target_id: String = "rift_echo_sigil"
var _wither_rng_progress := {
	"wither_shield_rune": 0,
	"wither_explosion_rune": 0,
	"wither_warp_rune": 0,
	"wither_heal_rune": 0,
}
var _rift_rng_progress := {
	"rift_echo_sigil": 0,
}
var _wither_shield_current: int = 0
var _wither_shield_max: int = 0
var _wither_shield_recharge_until: float = -1.0
var _wither_heal_window_started_at: float = -1.0
var _wither_heal_accumulated_this_window: int = 0
var _wither_explosion_cooldown_until: float = -1.0
var _wither_teleport_trail_segments: Array[Dictionary] = []
var _wither_trail_damage_next_at: float = -1.0
var _wither_heal_poisoned_targets: Dictionary = {}
var _wither_shield_contact_cooldown_until: Dictionary = {}
var _floor_reward_overlay: ColorRect
var _floor_reward_card: PanelContainer
var _floor_reward_gambling_panel: Control
var _floor_reward_gambling_machine: PanelContainer
var _floor_reward_gambling_title: Label
var _floor_reward_gambling_odds: Label
var _floor_reward_gambling_slot_panels: Array[PanelContainer] = []
var _floor_reward_gambling_slots: Array[TextureRect] = []
var _floor_reward_gambling_card_backs: Array[TextureRect] = []
var _floor_reward_gambling_card_back_frames: Array[AtlasTexture] = []
var _floor_reward_gambling_textures: Array[Texture2D] = []
var _floor_reward_gambling_visible_card_count: int = FLOOR_GAMBLING_SYMBOL_COUNT
var _floor_reward_icon_panel: PanelContainer
var _floor_reward_icon_label: Label
var _floor_reward_label: Label
var _floor_reward_subtitle: Label
var _floor_reward_description: Label
var _floor_reward_description_scroll: ScrollContainer
var _floor_reward_continue_button: Button
var _floor_reward_roll_active: bool = false
var _floor_reward_paused_game: bool = false
var _floor_reward_safety_timer: Timer
var _floor_reward_queue: Array[Dictionary] = []
var _floor_reward_rng := RandomNumberGenerator.new()
var _floor_reward_sound_player: AudioStreamPlayer
var _floor_reward_fanfare_player: AudioStreamPlayer
var _sword_slash_sound_player: AudioStreamPlayer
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
var _settings_day_cycle_label: Label
var _settings_day_cycle_select: OptionButton
var _settings_day_cycle_status_label: Label
var _settings_weather_label: Label
var _settings_weather_select: OptionButton
var _settings_weather_status_label: Label
var _settings_dungeon_autoclear_button: CheckButton
var _settings_dungeon_status_label: Label
var _settings_display_status_label: Label
var _settings_rebind_hint_label: Label
var _difficulty_prompt_open: bool = false
var _difficulty_prompt_overlay: ColorRect
var _difficulty_prompt_panel: PanelContainer
var _difficulty_prompt_status_label: Label
var _game_system_menu_open: bool = false
var _game_system_overlay: ColorRect
var _game_system_panel: PanelContainer
var _game_system_meta_label: Label
var _game_system_social_label: Label
var _game_system_coin_status: Label
var _game_system_quest_title_label: Label
var _game_system_quest_progress_label: Label
var _game_system_quest_reward_label: Label
var _game_system_quest_status_label: Label
var _game_system_claim_button: Button
var _game_system_reroll_button: Button
var _game_system_xp_upgrade_button: Button
var _game_system_stats_upgrade_button: Button
var _game_system_inventory_list: ItemList
var _game_system_tab: String = "inventory"
var _game_system_quests_tab_button: Button
var _game_system_inventory_tab_button: Button
var _game_system_shop_tab_button: Button
var _game_system_quests_box: VBoxContainer
var _game_system_inventory_box: VBoxContainer
var _game_system_shop_box: VBoxContainer
var _game_system_shop_hub_box: VBoxContainer
var _game_system_premium_box: VBoxContainer
var _game_system_dungeon_tab_button: Button
var _game_system_premium_tab_button: Button
var _game_system_hub_background: TextureRect
var _game_system_dungeon_background: TextureRect
var _game_system_premium_background: TextureRect
var _game_system_content_style: StyleBoxFlat
var _premium_shop_notice: Label
var _dungeon_shop_attack_upgrade_button: Button
var _dungeon_shop_health_upgrade_button: Button
var _dungeon_shop_speed_upgrade_button: Button
var _dungeon_shop_enemy_capacity_upgrade_button: Button
var _dungeon_shop_starter_ultra_button: Button
var _dungeon_shop_mystery_loot_button: Button
var _pause_menu_open: bool = false
var _pause_menu_overlay: ColorRect
var _pause_menu_background_image: TextureRect
var _pause_menu_background_night_image: TextureRect
var _pause_menu_environment_tint: ColorRect
var _pause_menu_weather_canvas: ColorRect
var _pause_menu_weather_material: ShaderMaterial
var _pause_book_day_rain_material: ShaderMaterial
var _pause_book_night_rain_material: ShaderMaterial
var _pause_menu_background_dimmer: ColorRect
var _pause_menu_center: CenterContainer
var _pause_menu_root: Control
var _pause_menu_book_day: TextureRect
var _pause_menu_book_night: TextureRect
var _pause_book_pages: Array[Control] = []
var _pause_book_page_index: int = 0
var _pause_book_page_indicator: Label
var _pause_book_previous_button: Button
var _pause_book_next_button: Button
var _pause_menu_environment_label: Label
var _pause_menu_title_back: PanelContainer
var _pause_menu_title: Label
var _pause_menu_hint_back: PanelContainer
var _pause_menu_hint: Label
var _pause_menu_resume_panel: PanelContainer
var _pause_menu_save_button: Button
var _pause_menu_skill_tree_button: Button
var _pause_menu_slayer_button: Button
var _pause_menu_inventory_button: Button
var _pause_menu_warp_button: Button
var _pause_menu_tutorial_button: Button
var _pause_menu_math_button: Button
var _pause_menu_system_button: Button
var _pause_menu_leave_button: Button
var _brightness_overlay: ColorRect
var _brightness_value: float = 50.0
var _master_volume_value: float = 100.0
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

const MATH_VULGAR_FRACTIONS := {
	"½": "(1.0/2.0)",
	"⅓": "(1.0/3.0)",
	"⅔": "(2.0/3.0)",
	"¼": "(1.0/4.0)",
	"¾": "(3.0/4.0)",
	"⅕": "(1.0/5.0)",
	"⅖": "(2.0/5.0)",
	"⅗": "(3.0/5.0)",
	"⅘": "(4.0/5.0)",
	"⅙": "(1.0/6.0)",
	"⅚": "(5.0/6.0)",
	"⅛": "(1.0/8.0)",
	"⅜": "(3.0/8.0)",
	"⅝": "(5.0/8.0)",
	"⅞": "(7.0/8.0)"
}
const MATH_SUPERSCRIPT_TO_NORMAL := {
	"⁰": "0",
	"¹": "1",
	"²": "2",
	"³": "3",
	"⁴": "4",
	"⁵": "5",
	"⁶": "6",
	"⁷": "7",
	"⁸": "8",
	"⁹": "9",
	"⁺": "+",
	"⁻": "-",
	"⁽": "(",
	"⁾": ")"
}
var dungeon_autoclear_enabled: bool = false
var _system_profile_name_input: LineEdit
var _system_profile_class_select: OptionButton
var _system_profile_design_select: OptionButton
var _system_profile_status: Label
var _system_coin_status: Label
var _system_quest_title_label: Label
var _system_quest_progress_label: Label
var _system_quest_reward_label: Label
var _system_quest_status_label: Label
var _quest_hud_panel: PanelContainer
var _quest_hud_toggle_button: Button
var _quest_hud_details: VBoxContainer
var _quest_hud_title_label: Label
var _quest_hud_description_label: Label
var _quest_hud_progress_label: Label
var _quest_hud_reward_label: Label
var _quest_hud_status_label: Label
var _quest_hud_expanded: bool = false
var _system_claim_button: Button
var _system_reroll_button: Button
var _system_xp_upgrade_button: Button
var _system_stats_upgrade_button: Button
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
var _warp_menu_open: bool = false
var _warp_overlay: ColorRect
var _warp_panel: PanelContainer
var _deer_cook_finish_at: float = -1.0
var _deer_cook_batch_count: int = 0
var _deer_tame_armed: bool = false
var _armed_tame_item_id: String = ""
var _armed_tame_target_kind: StringName = &""
var _armed_tame_radius: float = 0.0
var _system_coins: int = 0
var _system_xp_overdrive_owned: bool = false
var _system_better_stats_level: int = 0
var _system_active_quest: Dictionary = {}
var _system_quest_claim_ready: bool = false
var _system_quest_finish_at: float = -1.0
var _system_forced_death_active: bool = false
var _class_spirit: Node2D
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
var _tutorial_prompt_image: TextureRect
var _tutorial_prompt_showing_image: bool = false
var _tutorial_prompt_image_only: bool = false
var _tutorial_prompt_is_core_mechanics: bool = false
var _core_mechanics_tutorial_queue: Array[Dictionary] = []
var _core_mechanics_tutorial_history: Array[Dictionary] = []
var _core_mechanics_tutorial_history_index: int = -1
var _tutorial_swipe_start: Vector2 = Vector2.ZERO
var _tutorial_swipe_tracking: bool = false
var _core_stage_prompt_layer: CanvasLayer
var _core_stage_prompt_panel: PanelContainer
var _core_stage_prompt_label: Label
var _core_stage_prompt_active: bool = false
var _core_stage_prompt_can_advance: bool = false
var _core_stage_prompt_stage: int = 0
var _core_stage_prompt_step: int = 0
var _core_stage_prompt_reopen_skill_tree: bool = false
var _core_stage_prompt_delay_timer: Timer
var _tutorial_prompt_active: bool = false
var _tutorial_prompt_can_close: bool = false
var _tutorial_prompt_base_text: String = ""
var _tutorial_prompt_callback: Callable = Callable()
var _tutorial_prompt_delay_timer: Timer
var _respawn_prompt_delay_until: float = -1.0
var _last_combat_timestamp: float = -1000.0
var _rimuru_trial_potions: int = 0
var current_stamina: float = STAMINA_MAX
var current_mana: float = float(BASE_INTELLIGENCE_MIN)
var current_intelligence: int = BASE_INTELLIGENCE_MIN
var _great_fog_stat_multiplier: float = 1.0
var _is_sprinting: bool = false
var _stamina_regen_block_until: float = -1.0
var _last_direction_tap_times: Dictionary = {}
var _double_tap_sprint_action: StringName = &""
var _mana_regen_tick_accumulator: float = 0.0
var player_class_id: String = "berserk"
var _classic_player_sprite_frames: SpriteFrames
var _classic_player_sprite_scale: Vector2 = Vector2.ONE
var _classic_player_sprite_offset: Vector2 = Vector2.ZERO
var _classic_player_texture_filter: int = CanvasItem.TEXTURE_FILTER_NEAREST
var _bracelet_player_sprite_frames: SpriteFrames
var _bracelet_power_sprite_frames: SpriteFrames
var _bracelet_power_active: bool = false
var _bracelet_power_effect_strength: float = 0.0
var _bracelet_power_layer: CanvasLayer
var _bracelet_power_rect: ColorRect
var _bracelet_power_material: ShaderMaterial
var _bracelet_fog_aura: Node2D
var _bracelet_ambient_fog_eye_field: Node2D
var _bracelet_world_stop_active: bool = false
var _bracelet_previous_pause_state: bool = false
var _bracelet_fog_eye_growth_accumulator: float = 0.0
var _bracelet_fog_eye_relocation_accumulator: float = 0.0
var _bracelet_fog_hits_by_target: Dictionary = {}
var _bracelet_power_cooldown_until: float = -1.0
var _fog_karma_tick_accumulator: float = 0.0
var _monster_ring_karma_tick_accumulator: float = 0.0
var _monster_ring_state_initialized: bool = false
var _monster_ring_was_active: bool = false
var _mobile_heal_cooldown_until: float = -1.0
var _lore_awakened: bool = false
var _lore_awakening_boss: String = ""
var _lore_awakening_phase: int = 0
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
var _pet_collection: Dictionary = {}
var _equipped_pet_id: String = ""
var _active_pet_instance: Node2D
var _pet_spawn_retry_until: float = 0.0
var _deer_pet_last_stand_until: float = -1.0
var _deer_pet_last_stand_cooldown_until: float = -1.0
var _deer_pet_last_stand_shield_current: int = 0
var _deer_pet_toss_hits: int = 0
var _deer_pet_toss_cooldown_until: float = -1.0
var _turkey_pet_camouflage_until: float = -1.0
var _rng_local := RandomNumberGenerator.new()
var _mage_projectiles: Array[Dictionary] = []
var _phoenix_whip_missiles: Array[Dictionary] = []
var _phoenix_whip_frames: SpriteFrames
var _phoenix_whip_attack_frames: SpriteFrames
var _phoenix_whip_ready_at: float = -1.0
var _ancient_monster_ring_frames: SpriteFrames
var _monster_ring_provoked_ids: Dictionary = {}
var _mage_spell_cycle_index: int = 0
var _mage_projectile_polygon := PackedVector2Array()
var _mage_projectile_node_pool: Array[Node2D] = []
var _mage_special_summon_cooldown_until: float = -1.0
var _mage_special_summons: Array[Node2D] = []
var _ui_palette_phase: float = 0.0
var _visual_ui_update_accumulator: float = VISUAL_UI_UPDATE_INTERVAL
var _pet_profile_sync_accumulator: float = PET_PROFILE_SYNC_INTERVAL
var _ui_animated_styles: Array[Dictionary] = []
var _time_tinted_panel_styles: Array[StyleBoxFlat] = []
var _time_tinted_pixel_frames: Array[NinePatchRect] = []
var _adaptive_pixel_frames: Array[Dictionary] = []
var _adaptive_fixed_button_frames: Array[Dictionary] = []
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

const SKILL_TREE_ZOOM_MIN := 0.25
const SKILL_TREE_ZOOM_MAX := 1.35
const SKILL_TREE_ZOOM_STEP := 0.10
const SLAYER_LEVEL_MAX := 5
const SLAYER_COIN_START_COST := 30
const SLIME_SLAYER_TIER_MAX := 6
const SLIME_SLAYER_DUNGEON_SCENE := "res://scenes/dungeon_1_etage_x.tscn"
const FRIENDLY_SLIME_SCENE := preload("res://scenes/enemy.tscn")
const FRIENDLY_SLIME_SCRIPT := preload("res://scripts/friendly_slime.gd")
const FRIENDLY_WILDLIFE_SCENE := preload("res://scenes/Wildlife/wildlife_animal.tscn")
const FLOOR_REWARD_GAMBLE_SOUND := preload("res://music/button-click.mp3")
const FLOOR_REWARD_ITEM_FANFARE := preload("res://music/sfx/item_reveal_fanfare.wav")
const SWORD_SLASH_SOUND := preload("res://music/sfx/player_swoosh.wav")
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
	&"place_torch",
	&"domain_orb",
	&"bracelet_power",
	&"menu_skill_tree",
	&"menu_slayer",
	&"menu_inventory",
	&"menu_system",
	&"menu_tutorial",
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
	_apply_time_of_day_ui_palette()

func _sample_time_ui_palette(hour_value: float) -> Dictionary:
	var safe_hour := fposmod(hour_value, 24.0)
	for index in range(TIME_UI_PALETTE_KEYS.size() - 1):
		var current_key: Dictionary = TIME_UI_PALETTE_KEYS[index]
		var next_key: Dictionary = TIME_UI_PALETTE_KEYS[index + 1]
		var start_hour := float(current_key.get("hour", 0.0))
		var end_hour := float(next_key.get("hour", 24.0))
		if safe_hour < start_hour or safe_hour > end_hour:
			continue
		var blend := smoothstep(0.0, 1.0, inverse_lerp(start_hour, end_hour, safe_hour))
		return {
			"background": (current_key.get("background", Color.BLACK) as Color).lerp(next_key.get("background", Color.BLACK) as Color, blend),
			"border": (current_key.get("border", Color.WHITE) as Color).lerp(next_key.get("border", Color.WHITE) as Color, blend),
			"frame": (current_key.get("frame", Color.WHITE) as Color).lerp(next_key.get("frame", Color.WHITE) as Color, blend),
			"accent": (current_key.get("accent", Color.WHITE) as Color).lerp(next_key.get("accent", Color.WHITE) as Color, blend),
		}
	return TIME_UI_PALETTE_KEYS[0]

func _apply_time_of_day_ui_palette() -> void:
	var hour_value := float(global.get_world_clock_hour())
	var palette := _sample_time_ui_palette(hour_value)
	var background := palette.get("background", Color(0.03, 0.06, 0.04, 0.94)) as Color
	var border := palette.get("border", Color(0.24, 0.18, 0.08, 0.96)) as Color
	var frame_color := palette.get("frame", Color(0.94, 0.82, 0.48, 1.0)) as Color
	var accent := palette.get("accent", Color(1.0, 0.90, 0.62, 1.0)) as Color
	var pulse := 0.5 + 0.5 * sin(_ui_palette_phase * 0.8)
	frame_color = frame_color.lightened(0.02 + (pulse * 0.035))
	for style in _time_tinted_panel_styles:
		if style == null:
			continue
		style.bg_color = background
		style.border_color = border
	for pixel_frame in _time_tinted_pixel_frames:
		if pixel_frame == null or not is_instance_valid(pixel_frame):
			continue
		pixel_frame.modulate = frame_color
	var night_mix := smoothstep(0.10, 0.90, clampf(global.get_active_night_factor(), 0.0, 1.0))
	var frame_brightness := 1.0 + pulse * 0.035
	for adaptive_entry_variant: Variant in _adaptive_pixel_frames:
		var adaptive_entry := adaptive_entry_variant as Dictionary
		var day_frame := adaptive_entry.get("day", null) as NinePatchRect
		var night_frame := adaptive_entry.get("night", null) as NinePatchRect
		var base_tint := adaptive_entry.get("tint", Color.WHITE) as Color
		if day_frame != null and is_instance_valid(day_frame):
			day_frame.modulate = Color(
				base_tint.r * frame_brightness,
				base_tint.g * frame_brightness,
				base_tint.b * frame_brightness,
				base_tint.a * (1.0 - night_mix)
			)
		if night_frame != null and is_instance_valid(night_frame):
			night_frame.modulate = Color(
				base_tint.r * frame_brightness,
				base_tint.g * frame_brightness,
				base_tint.b * frame_brightness,
				base_tint.a * night_mix
			)
	for fixed_entry_variant: Variant in _adaptive_fixed_button_frames:
		var fixed_entry := fixed_entry_variant as Dictionary
		var day_texture := fixed_entry.get("day", null) as TextureRect
		var night_texture := fixed_entry.get("night", null) as TextureRect
		if day_texture != null and is_instance_valid(day_texture):
			day_texture.modulate = Color(frame_brightness, frame_brightness, frame_brightness, 1.0 - night_mix)
		if night_texture != null and is_instance_valid(night_texture):
			night_texture.modulate = Color(frame_brightness, frame_brightness, frame_brightness, night_mix)
	if _clock_label != null:
		_clock_label.add_theme_color_override("font_color", accent)
	if _level_label != null:
		_level_label.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.28))
	if _school_mode_hint_label != null:
		_school_mode_hint_label.add_theme_color_override("font_color", accent.lerp(Color(0.58, 0.66, 0.78, 0.62), 0.62))
	if _rift_timer_label != null:
		_rift_timer_label.add_theme_color_override("font_color", accent.lerp(Color(0.56, 0.90, 1.0, 1.0), 0.64))
	if _quest_hud_toggle_button != null:
		_quest_hud_toggle_button.add_theme_color_override("font_color", accent.darkened(0.10))
		_quest_hud_toggle_button.add_theme_color_override("font_hover_color", accent.lightened(0.16))
	if _clock_hands != null and _clock_hands.has_method("set_clock_palette"):
		_clock_hands.call("set_clock_palette", accent, background.darkened(0.58))

func _get_adaptive_frame_textures(frame_kind: String) -> Array[Texture2D]:
	match frame_kind:
		"status":
			return [UI_FRAME_STATUS_DAY, UI_FRAME_STATUS_NIGHT]
		"spirit":
			return [UI_FRAME_SPIRIT_DAY, UI_FRAME_SPIRIT_NIGHT]
		"book":
			return [UI_FRAME_BOOK_DAY, UI_FRAME_BOOK_NIGHT]
		"clock":
			return [UI_FRAME_CLOCK_DAY, UI_FRAME_CLOCK_NIGHT]
		"menu":
			return [UI_FRAME_MENU_DAY, UI_FRAME_MENU_NIGHT]
		"button":
			return [UI_FRAME_BUTTON_DAY, UI_FRAME_BUTTON_NIGHT]
		_:
			return []

func _get_fixed_pause_button_textures(frame_id: String) -> Array[Texture2D]:
	match frame_id:
		"resume":
			return [PAUSE_BUTTON_RESUME_DAY, PAUSE_BUTTON_RESUME_NIGHT]
		"skill_tree":
			return [PAUSE_BUTTON_SKILL_TREE_DAY, PAUSE_BUTTON_SKILL_TREE_NIGHT]
		"inventory":
			return [PAUSE_BUTTON_INVENTORY_DAY, PAUSE_BUTTON_INVENTORY_NIGHT]
		"slayer":
			return [PAUSE_BUTTON_SLAYER_DAY, PAUSE_BUTTON_SLAYER_NIGHT]
		"warp":
			return [PAUSE_BUTTON_WARP_DAY, PAUSE_BUTTON_WARP_NIGHT]
		"tutorial":
			return [PAUSE_BUTTON_TUTORIAL_DAY, PAUSE_BUTTON_TUTORIAL_NIGHT]
		"math":
			return [PAUSE_BUTTON_MATH_DAY, PAUSE_BUTTON_MATH_NIGHT]
		"system":
			return [PAUSE_BUTTON_SYSTEM_DAY, PAUSE_BUTTON_SYSTEM_NIGHT]
		"save":
			return [PAUSE_BUTTON_SAVE_DAY, PAUSE_BUTTON_SAVE_NIGHT]
		"leave":
			return [PAUSE_BUTTON_LEAVE_DAY, PAUSE_BUTTON_LEAVE_NIGHT]
		_:
			return []

func _get_adaptive_frame_margins(frame_kind: String) -> Vector4:
	match frame_kind:
		"status":
			return Vector4(34.0, 30.0, 34.0, 30.0)
		"spirit":
			return Vector4(28.0, 25.0, 28.0, 25.0)
		"book":
			return Vector4(27.0, 22.0, 27.0, 22.0)
		"clock":
			return Vector4(24.0, 22.0, 24.0, 22.0)
		"menu":
			return Vector4(38.0, 31.0, 38.0, 31.0)
		"button":
			return Vector4(22.0, 17.0, 22.0, 17.0)
		_:
			return Vector4(40.0, 24.0, 40.0, 24.0)

func _create_adaptive_frame_layer(
	layer_name: String,
	texture: Texture2D,
	margins: Vector4,
	alpha: float,
	frame_kind: String
) -> NinePatchRect:
	var pixel_frame := NinePatchRect.new()
	pixel_frame.name = layer_name
	pixel_frame.texture = texture
	pixel_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pixel_frame.set_patch_margin(SIDE_LEFT, int(margins.x))
	pixel_frame.set_patch_margin(SIDE_TOP, int(margins.y))
	pixel_frame.set_patch_margin(SIDE_RIGHT, int(margins.z))
	pixel_frame.set_patch_margin(SIDE_BOTTOM, int(margins.w))
	if frame_kind == "menu":
		# The menu frame uses clean, repeatable rails instead of enlarging pixel clusters.
		pixel_frame.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
		pixel_frame.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	elif frame_kind == "button":
		# Wide menu actions repeat their wood rail at native pixel size.
		pixel_frame.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	pixel_frame.draw_center = true
	pixel_frame.modulate = Color(1.0, 1.0, 1.0, alpha)
	pixel_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return pixel_frame

func _register_adaptive_frame(
	parent: Control,
	frame_kind: String,
	tint: Color = Color.WHITE,
	move_behind_content: bool = true
) -> void:
	var textures := _get_adaptive_frame_textures(frame_kind)
	if parent == null or textures.size() < 2:
		return
	var margins := _get_adaptive_frame_margins(frame_kind)
	var night_mix := smoothstep(0.10, 0.90, clampf(global.get_active_night_factor(), 0.0, 1.0))
	var day_frame := _create_adaptive_frame_layer("PixelFrameDay", textures[0], margins, 1.0 - night_mix, frame_kind)
	var night_frame := _create_adaptive_frame_layer("PixelFrameNight", textures[1], margins, night_mix, frame_kind)
	if frame_kind == "button":
		# Keep the thin rails outside the label's content area so two-line labels stay clear.
		for frame in [day_frame, night_frame]:
			frame.offset_left = -4.0
			frame.offset_top = -4.0
			frame.offset_right = 4.0
			frame.offset_bottom = 4.0
	parent.add_child(day_frame)
	parent.add_child(night_frame)
	if move_behind_content:
		parent.move_child(day_frame, 0)
		parent.move_child(night_frame, 1)
	_adaptive_pixel_frames.append({"day": day_frame, "night": night_frame, "tint": tint})

func _decorate_pixel_panel(panel: PanelContainer, tint: Color = Color.WHITE, frame_kind: String = "generic") -> void:
	if panel == null:
		return
	if frame_kind != "generic":
		_register_adaptive_frame(panel, frame_kind, tint, true)
		return
	var pixel_frame := NinePatchRect.new()
	pixel_frame.name = "PixelArtFrame"
	pixel_frame.texture = PIXEL_HUD_FRAME_TEXTURE
	pixel_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pixel_frame.set_patch_margin(SIDE_LEFT, 40)
	pixel_frame.set_patch_margin(SIDE_TOP, 24)
	pixel_frame.set_patch_margin(SIDE_RIGHT, 40)
	pixel_frame.set_patch_margin(SIDE_BOTTOM, 24)
	pixel_frame.draw_center = true
	pixel_frame.modulate = tint
	pixel_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(pixel_frame)
	panel.move_child(pixel_frame, 0)
	_time_tinted_pixel_frames.append(pixel_frame)

func _decorate_pixel_button(button: Button) -> void:
	if button == null or button.has_meta("adaptive_pixel_frame"):
		return
	button.set_meta("adaptive_pixel_frame", true)
	_register_adaptive_frame(button, "button", Color.WHITE, false)

func _decorate_fixed_pause_menu_button(button: Button, frame_id: String) -> void:
	if button == null or button.has_meta("fixed_pause_button_frame"):
		return
	var textures := _get_fixed_pause_button_textures(frame_id)
	if textures.size() < 2:
		return
	button.set_meta("fixed_pause_button_frame", true)
	var night_mix := smoothstep(0.10, 0.90, clampf(global.get_active_night_factor(), 0.0, 1.0))
	var frames: Array[TextureRect] = []
	for index in range(2):
		var frame := TextureRect.new()
		frame.name = "FixedPauseFrameDay" if index == 0 else "FixedPauseFrameNight"
		frame.texture = textures[index]
		frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.modulate = Color(1.0, 1.0, 1.0, 1.0 - night_mix) if index == 0 else Color(1.0, 1.0, 1.0, night_mix)
		button.add_child(frame)
		frames.append(frame)
	_adaptive_fixed_button_frames.append({"day": frames[0], "night": frames[1]})

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng_local.randomize()
	_ensure_input_actions()
	_setup_mobile_controls()
	if not is_in_group("player"):
		add_to_group("player")
	team_tag = &"player"
	base_max_health = 140
	base_attack = 10
	base_defense = 7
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
	collision_layer = PHYSICS_LAYERS.PLAYER
	collision_mask = PHYSICS_LAYERS.PLAYER_MOVEMENT_MASK
	safe_margin = 0.12
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = false
	_capture_classic_player_design()
	_restore_persistent_state()
	if not (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()):
		_reserve_hotbar_arrow_keys()
	_monster_ring_was_active = is_ancient_monster_ring_active()
	_monster_ring_state_initialized = true
	player_class_id = global.class_id
	_apply_class_player_design()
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
		_player_hitbox.collision_layer = 0
		_player_hitbox.collision_mask = PHYSICS_LAYERS.ACTORS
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
		var anim_sprite := $AnimatedSprite2D as AnimatedSprite2D
		_player_sprite_base_position = anim_sprite.position
		var animation_changed_call := Callable(self, "_on_player_sprite_animation_changed")
		if not anim_sprite.animation_changed.is_connected(animation_changed_call):
			anim_sprite.animation_changed.connect(animation_changed_call)
		_play_player_animation_candidates(_get_idle_animation_candidates("front"), false, 1.0)
	_setup_atmosphere_overlay()
	_setup_bracelet_power_overlay()
	var current_scene := get_tree().current_scene
	if current_scene != null:
		global.mark_scene_visited(String(current_scene.scene_file_path))
	_setup_hud()
	_setup_class_spirit()
	_setup_lobby_chat_ui()
	_setup_tutorial_prompt_ui()
	_setup_core_stage_prompt_ui()
	_queue_initial_tutorial_messages()
	_update_hud_stats()
	_update_cooldown_ui()
	_maybe_open_difficulty_prompt()
	call_deferred("_ensure_active_camera")
	if global.pending_respawn_death_prompt:
		global.pending_respawn_death_prompt = false
		_respawn_prompt_delay_until = (Time.get_ticks_msec() / 1000.0) + 0.8
	call_deferred("_consume_queued_tutorial_prompt")

func _ensure_active_camera() -> void:
	var active_camera := get_node_or_null("forrest_camera2") as Camera2D
	if active_camera == null:
		active_camera = get_node_or_null("path1_camera2") as Camera2D
	if active_camera == null:
		var cameras := find_children("*", "Camera2D", true, false)
		if not cameras.is_empty():
			active_camera = cameras[0] as Camera2D
	if active_camera == null:
		return
	active_camera.enabled = true
	active_camera.make_current()
	active_camera.reset_smoothing()

func _setup_class_spirit() -> void:
	if _class_spirit != null and is_instance_valid(_class_spirit):
		if _class_spirit.get_parent() != self:
			_class_spirit.reparent(self)
		_class_spirit.call("configure", player_class_id)
		_class_spirit.visible = false
		return
	if _spirit_hud_panel != null and is_instance_valid(_spirit_hud_panel):
		_spirit_hud_panel.queue_free()
		_spirit_hud_panel = null
		_spirit_hud_content = null
		_spirit_hud_name_label = null
	_class_spirit = CLASS_SPIRIT_SCRIPT.new() as Node2D
	if _class_spirit == null:
		return
	_class_spirit.call("configure", player_class_id)
	_class_spirit.call("set_hud_mode", false, Vector2.ZERO)
	add_child(_class_spirit)
	_class_spirit.visible = false


func _setup_spirit_hud_slot() -> void:
	if _spirit_hud_panel != null and is_instance_valid(_spirit_hud_panel):
		return
	_spirit_hud_panel = PanelContainer.new()
	_spirit_hud_panel.name = "BoundSpiritHUD"
	_spirit_hud_panel.custom_minimum_size = Vector2(178.0, 58.0)
	_spirit_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_spirit_hud_panel)
	var spirit_style := StyleBoxFlat.new()
	spirit_style.bg_color = Color(0.035, 0.055, 0.04, 0.94)
	spirit_style.border_color = Color(0.40, 0.72, 0.62, 0.90)
	spirit_style.set_border_width_all(2)
	spirit_style.set_corner_radius_all(2)
	spirit_style.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
	spirit_style.shadow_size = 5
	_spirit_hud_panel.add_theme_stylebox_override("panel", spirit_style)
	_time_tinted_panel_styles.append(spirit_style)
	_register_ui_style(
		spirit_style,
		Color(0.035, 0.055, 0.04, 0.94),
		Color(0.05, 0.09, 0.07, 0.94),
		Color(0.40, 0.72, 0.62, 0.90),
		Color(0.56, 0.84, 0.70, 0.94)
	)
	_spirit_hud_content = Control.new()
	_spirit_hud_content.name = "SpiritContent"
	_spirit_hud_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spirit_hud_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_spirit_hud_panel.add_child(_spirit_hud_content)
	var title := Label.new()
	title.text = "BOUND SPIRIT"
	title.position = Vector2(57.0, 7.0)
	title.size = Vector2(112.0, 14.0)
	title.add_theme_font_size_override("font_size", 8)
	title.add_theme_color_override("font_color", Color(0.68, 0.94, 0.78, 0.96))
	_spirit_hud_content.add_child(title)
	_spirit_hud_name_label = Label.new()
	_spirit_hud_name_label.position = Vector2(57.0, 23.0)
	_spirit_hud_name_label.size = Vector2(112.0, 24.0)
	_spirit_hud_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_spirit_hud_name_label.add_theme_font_size_override("font_size", 10)
	_spirit_hud_name_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.84, 1.0))
	_spirit_hud_content.add_child(_spirit_hud_name_label)
	_decorate_pixel_panel(_spirit_hud_panel, Color.WHITE, "spirit")


func _update_spirit_hud_label() -> void:
	if _spirit_hud_name_label == null or _class_spirit == null or not is_instance_valid(_class_spirit):
		return
	var spirit_name := String(_class_spirit.call("get_spirit_name"))
	_spirit_hud_name_label.text = spirit_name
	_spirit_hud_panel.tooltip_text = "%s\nYour bound class spirit." % spirit_name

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
	_refresh_mouse_mode()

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
	_refresh_mouse_mode()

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
	_restore_bracelet_world_stop()
	_clear_bracelet_fog_eyes()
	_clear_mage_projectile_runtime()
	_clear_phoenix_whip_missiles()
	_clear_active_banana_rangs()
	if not OS.get_cmdline_user_args().has("--trailer-capture"):
		_save_persistent_state()

func _physics_process(delta: float) -> void:
	if _top_right_hud != null:
		_top_right_hud.visible = not _has_modal_menu_open() and not _tutorial_prompt_active and not _core_stage_prompt_active and not _death_cutscene_active and not _lobby_chat_focus_locked and not _is_lobby_chat_open()
	var player_delta := delta
	if _bracelet_world_stop_active:
		get_tree().paused = true
	_update_time_displays(delta)
	_update_windy_unholy_weather_bonus()
	_visual_ui_update_accumulator += delta
	if _visual_ui_update_accumulator >= VISUAL_UI_UPDATE_INTERVAL:
		_update_ui_palette_motion(_visual_ui_update_accumulator)
		_visual_ui_update_accumulator = 0.0
	_update_pause_menu_environment()
	_update_atmosphere_overlay()
	_update_bracelet_power_effect(player_delta)
	_update_karma_costs(player_delta)
	_update_bracelet_fog_eye_population(player_delta)
	_update_class_timers(player_delta)
	_update_mana_state(player_delta)
	_update_deer_cooking()
	_update_system_quest_state()
	_update_pet_ability_states()
	_update_big_heal_potion_regen(player_delta)
	_update_wither_rune_effects()
	_update_ancient_monster_ring_presence()
	_update_domain_orb_lifecycle(player_delta)
	_pet_profile_sync_accumulator += delta
	if _pet_profile_sync_accumulator >= PET_PROFILE_SYNC_INTERVAL:
		_pet_profile_sync_accumulator = 0.0
		_ensure_active_pet_instance()
		_sync_active_pet_profile()
	_check_level4_tutorial_unlock()
	if not _tutorial_prompt_active and not _death_cutscene_active:
		_consume_queued_tutorial_prompt()
	if not alive:
		return
	_try_finish_armed_tame_capture()
	if _has_modal_menu_open() or _lobby_chat_focus_locked:
		velocity = Vector2.ZERO
		return

	_update_ult_buffs()
	if _has_active_meta_timer(TARO_NIGHT_STUN_META_KEY):
		is_dashing = false
		dash_velocity = Vector2.ZERO
		_is_sprinting = false
		velocity = Vector2.ZERO
		move_and_slide()
		_update_mage_projectiles(player_delta)
		_update_phoenix_whip_missiles(player_delta)
		_update_cooldown_ui()
		return

	if not _boat_mode:
		_handle_dash_input()
	if is_dashing:
		velocity = dash_velocity
		_is_sprinting = false
	else:
		_handle_player_movement(player_delta)

	move_and_slide()
	_refresh_dynamic_combat_context()
	_update_mage_projectiles(player_delta)
	_update_phoenix_whip_missiles(player_delta)

	if attack_window_open:
		process_active_attack_hits()

	_handle_attack_input()
	if attack_window_open:
		# Allow hit registration in the exact frame attack starts.
		process_active_attack_hits(true)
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

func _make_joypad_button_event(button_index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button_index
	return event

func _make_joypad_motion_event(axis: JoyAxis, axis_value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = axis_value
	return event

func _get_default_action_events(action: StringName) -> Array[InputEvent]:
	match String(action):
		"move_left":
			return [_make_key_event(KEY_A), _make_joypad_motion_event(JOY_AXIS_LEFT_X, -1.0)]
		"move_right":
			return [_make_key_event(KEY_D), _make_joypad_motion_event(JOY_AXIS_LEFT_X, 1.0)]
		"move_up":
			return [_make_key_event(KEY_W), _make_joypad_motion_event(JOY_AXIS_LEFT_Y, -1.0)]
		"move_down":
			return [_make_key_event(KEY_S), _make_joypad_motion_event(JOY_AXIS_LEFT_Y, 1.0)]
		"attack":
			return [_make_mouse_button_event(MOUSE_BUTTON_LEFT), _make_key_event(KEY_SPACE), _make_joypad_button_event(JOY_BUTTON_A)]
		"sprint":
			return [_make_key_event(KEY_CTRL), _make_joypad_button_event(JOY_BUTTON_LEFT_STICK)]
		"dash":
			return [_make_key_event(KEY_SHIFT), _make_joypad_button_event(JOY_BUTTON_B)]
		"class_skill":
			return [_make_key_event(KEY_H), _make_joypad_button_event(JOY_BUTTON_Y)]
		"lock_ability":
			return [_make_key_event(KEY_L), _make_joypad_button_event(JOY_BUTTON_RIGHT_SHOULDER)]
		"spin_attack":
			return [_make_key_event(KEY_Q), _make_joypad_button_event(JOY_BUTTON_X)]
		"slime_army":
			return [_make_key_event(KEY_J)]
		"trial_potion":
			return [_make_key_event(KEY_P)]
		"place_torch":
			return [_make_key_event(KEY_T)]
		"domain_orb":
			return [_make_key_event(KEY_G)]
		"bracelet_power":
			return [_make_key_event(KEY_F), _make_joypad_button_event(JOY_BUTTON_LEFT_SHOULDER)]
		"menu_skill_tree":
			return []
		"menu_slayer":
			return []
		"menu_inventory":
			return []
		"menu_system":
			return []
		"menu_tutorial":
			return []
		"menu_close":
			return [_make_key_event(KEY_ESCAPE)]
		"hud_nav_prev":
			return [_make_joypad_button_event(JOY_BUTTON_DPAD_LEFT), _make_joypad_button_event(JOY_BUTTON_DPAD_UP)]
		"hud_nav_next":
			return [_make_joypad_button_event(JOY_BUTTON_DPAD_RIGHT), _make_joypad_button_event(JOY_BUTTON_DPAD_DOWN)]
		"hud_nav_activate":
			return [_make_key_event(KEY_ENTER), _make_key_event(KEY_KP_ENTER), _make_joypad_button_event(JOY_BUTTON_A)]
		"skilltree_toggle_stats":
			return [_make_key_event(KEY_T)]
		_:
			return []

func _enforce_fixed_menu_close_binding() -> void:
	if not InputMap.has_action(&"menu_close"):
		InputMap.add_action(&"menu_close")
	InputMap.action_erase_events(&"menu_close")
	InputMap.action_add_event(&"menu_close", _make_key_event(KEY_ESCAPE))

func _ensure_input_actions() -> void:
	for action in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		if InputMap.action_get_events(action).is_empty():
			var defaults := _get_default_action_events(action)
			for event in defaults:
				InputMap.action_add_event(action, event)
	_enforce_fixed_menu_close_binding()

func _reserve_hotbar_arrow_keys() -> void:
	# Old saves may still bind the arrows to movement or HUD navigation.
	# Remove those bindings so a hotbar press never moves the player as well.
	for action in [&"move_left", &"move_right", &"move_up", &"move_down", &"hud_nav_prev", &"hud_nav_next"]:
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				var key_event := event as InputEventKey
				if [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN].has(key_event.keycode) or [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN].has(key_event.physical_keycode):
					InputMap.action_erase_event(action, event)

func _setup_mobile_controls() -> void:
	if get_node_or_null("MobileControlsLayer") != null:
		return
	var layer := CanvasLayer.new()
	layer.name = "MobileControlsLayer"
	# Keep touch controls below the HUD and every modal menu.  Their own
	# visibility guard is still used during gameplay, but layer order makes sure
	# a paused book can never be obscured by a leftover touch sprite.
	layer.layer = 5
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var controls := MOBILE_CONTROLS_SCRIPT.new()
	layer.add_child(controls)
	controls.call("setup", self)

func _handle_player_movement(delta: float) -> void:
	if _boat_mode:
		_handle_boat_movement(delta)
		return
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

	var wants_double_tap_sprint := _double_tap_sprint_action != &"" and Input.is_action_pressed(_double_tap_sprint_action)
	if not wants_double_tap_sprint:
		_double_tap_sprint_action = &""
	var wants_sprint := Input.is_action_pressed(&"sprint") or wants_double_tap_sprint
	_update_stamina_state(delta, wants_sprint, true)
	var sprint_multiplier := SPRINT_SPEED_MULTIPLIER if _is_sprinting else 1.0
	var target_speed := minf(PLAYER_MAX_SPEED * _get_unholy_relic_speed_multiplier(), _get_effective_speed() * sprint_multiplier)
	velocity = direction.normalized() * target_speed
	_play_anim(1)

func set_boat_mode(active: bool, controller: Node) -> void:
	if _boat_mode == active:
		return
	if active and _land_fishing_rod != null and is_instance_valid(_land_fishing_rod):
		_land_fishing_rod.call("cancel_cast")
	_boat_mode = active
	_boat_controller = controller if active else null
	_mobile_selected_item_slot = 0 if active else 1
	velocity = Vector2.ZERO
	is_dashing = false
	dash_velocity = Vector2.ZERO
	attack_in_progress = false
	attack_window_open = false
	_is_sprinting = false
	collision_mask = PHYSICS_LAYERS.PLAYER_MOVEMENT_MASK & ~PHYSICS_LAYERS.WATER if active else PHYSICS_LAYERS.PLAYER_MOVEMENT_MASK
	var controls := get_node_or_null("MobileControlsLayer/MobileControls") as CanvasItem
	if controls != null:
		controls.queue_redraw()

func is_in_boat() -> bool:
	return _boat_mode

var _drowned_in_caryptis := false

func drown_in_caryptis() -> void:
	if not alive or _death_cutscene_active:
		return
	_drowned_in_caryptis = true
	_system_forced_death_active = true
	_die(null)

func _handle_boat_movement(delta: float) -> void:
	var direction := _get_movement_input()
	var is_steering := direction.length_squared() > 0.01
	if is_steering:
		if absf(direction.x) > absf(direction.y):
			current_dir = "right" if direction.x > 0.0 else "left"
		else:
			current_dir = "down" if direction.y > 0.0 else "up"
	velocity = velocity.move_toward(direction.normalized() * 95.0, (260.0 if is_steering else 210.0) * delta)
	var whirlpool_stamina_drain := 0.0
	if _boat_controller != null and is_instance_valid(_boat_controller):
		velocity = _boat_controller.call("apply_water_grass_bounce", global_position, velocity, delta)
		velocity = _boat_controller.call("apply_hotspot_current", global_position, velocity, delta)
		if is_steering:
			whirlpool_stamina_drain = float(_boat_controller.call("get_hotspot_stamina_drain_at", global_position))
	_update_stamina_state(delta, false, false, whirlpool_stamina_drain)

func _update_stamina_state(delta: float, wants_sprint: bool, has_movement: bool, environmental_drain_per_second: float = 0.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var stamina_max := _get_effective_stamina_max()
	var can_sprint := wants_sprint and has_movement and not is_dashing and not attack_in_progress and current_stamina > 0.0
	_is_sprinting = can_sprint
	if _is_sprinting or environmental_drain_per_second > 0.0:
		var drain_per_second := (STAMINA_DRAIN_PER_SECOND if _is_sprinting else 0.0) + environmental_drain_per_second
		current_stamina = maxf(0.0, current_stamina - drain_per_second * delta)
		_stamina_regen_block_until = now + STAMINA_REGEN_DELAY
		if current_stamina <= 0.01:
			current_stamina = 0.0
			_is_sprinting = false
	else:
		if now >= _stamina_regen_block_until:
			current_stamina = minf(stamina_max, current_stamina + (STAMINA_REGEN_PER_SECOND * delta))
	_update_stamina_bar()

func _update_mana_state(delta: float) -> void:
	var mana_max := _get_effective_max_mana()
	if mana_max <= 0.0:
		current_mana = 0.0
		_update_mana_bar()
		return
	var regen_rate := _get_current_mana_regen_per_second()
	current_mana = clampf(current_mana + (regen_rate * delta), 0.0, mana_max)
	_update_mana_bar()

func _get_current_mana_regen_per_second() -> float:
	var regen_bonus := float(_get_effective_regen_amount()) * MANA_REGEN_FROM_BASE_REGEN_RATIO
	regen_bonus += _get_lifebloom_mana_regen_per_second()
	if attack_in_progress or attack_window_open:
		return MANA_REGEN_ATTACKING + regen_bonus
	return MANA_REGEN_OUT_OF_ATTACK + regen_bonus

func _has_lifebloom_prism_equipped() -> bool:
	return String(equipped_items.get("lifebloom_prism_slot", "")) == LIFEBLOOM_PRISM_ID

func _get_lifebloom_mana_regen_per_second() -> float:
	if not _has_lifebloom_prism_equipped():
		return 0.0
	var health_regen_per_second := float(_get_effective_regen_amount()) / REGEN_INTERVAL
	return health_regen_per_second * LIFEBLOOM_MANA_FROM_HEALTH_REGEN_RATIO

func _get_effective_max_mana() -> float:
	return maxf(0.0, float(current_intelligence) * _get_karma_mana_multiplier())

func _consume_mage_attack_mana() -> bool:
	if not _is_class("mage"):
		return true
	if current_mana + 0.0001 < MAGE_ATTACK_MANA_COST:
		return false
	if _rng.randf() < _get_active_turkey_pet_mana_save_chance():
		return true
	current_mana = maxf(0.0, current_mana - MAGE_ATTACK_MANA_COST)
	_update_mana_bar()
	return true

func _handle_dash_input() -> void:
	if not Input.is_action_just_pressed(&"dash"):
		return
	_start_dash()


func request_mobile_dash() -> void:
	if not _can_accept_world_input():
		return
	_start_dash()


func _start_dash() -> void:
	if _boat_mode:
		return
	if not can_dash or is_dashing or attack_in_progress:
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
		_trigger_wither_dash_visuals()
		_apply_dash_ult_buffs()
		return

	is_dashing = true
	can_dash = false
	dash_velocity = direction.normalized() * minf(PLAYER_MAX_SPEED * _get_unholy_relic_speed_multiplier(), _get_effective_speed() * 2.35)
	_dash_duration_timer.start()
	_dash_cooldown_timer.wait_time = DASH_COOLDOWN * _get_active_ability_cooldown_multiplier()
	_dash_cooldown_timer.start()
	_trigger_wither_dash_visuals(true)
	_apply_dash_ult_buffs()

func _handle_attack_input() -> void:
	if not Input.is_action_just_pressed(&"attack"):
		return
	_start_primary_attack()

func request_mobile_attack() -> void:
	# A touch can begin and end between two physics ticks. Starting it directly
	# from the touch button makes every tap responsive on iPhone and iPad.
	if not _can_accept_world_input():
		return
	_start_primary_attack(true)

func get_mobile_selected_item_slot() -> int:
	return _mobile_selected_item_slot

func get_mobile_item_slots() -> Array[Dictionary]:
	var tool_choices := get_mobile_equipment_choices(0)
	var tool_entry: Dictionary = tool_choices[0]
	for entry in tool_choices:
		if String(entry.get("id", "")) == _mobile_tool_id:
			tool_entry = entry
			break
	var weapon_choices := get_mobile_equipment_choices(1)
	var weapon_entry: Dictionary = weapon_choices[0]
	for entry in weapon_choices:
		if String(entry.get("id", "")) == String(equipped_items.get("weapon", "")):
			weapon_entry = entry
			break
	return [
		tool_entry,
		weapon_entry,
	]

func get_mobile_bait_slot() -> Dictionary:
	var bait_id := get_active_fishing_bait_id()
	var active := not bait_id.is_empty()
	if not active:
		for bait in FISHING_BAIT.BAITS:
			if _get_inventory_item_count(String(bait["id"])) > 0:
				bait_id = String(bait["id"])
				break
	if bait_id.is_empty():
		return {"id": "", "name": "Köder", "count": 0, "icon": FISHING_BAIT.get_icon("bait_nebelmade"), "active": false}
	var data := FISHING_BAIT.get_data(bait_id)
	return {"id": bait_id, "name": String(data.get("name", "Köder")), "count": _get_inventory_item_count(bait_id), "icon": FISHING_BAIT.get_icon(bait_id), "active": active}

func get_mobile_equipment_choices(slot: int) -> Array[Dictionary]:
	var choices: Array[Dictionary] = []
	if slot == 0:
		choices.append({"id": "fishing_rod", "name": "Braune Angel", "count": 1, "icon": FISHING_ROD_BROWN_ICON, "kind": "rod"})
		choices.append({"id": "fishing_rod_silver", "name": "Silberne Angel", "count": 1, "icon": FISHING_ROD_SILVER_ICON, "kind": "rod"})
		for item in inventory_items:
			if String(item.get("type", "")) != "tool" or int(item.get("count", 0)) <= 0:
				continue
			var category := String(item.get("tool_category", item.get("category", ""))).to_lower()
			if not ["farming", "fishing", "mining", "foraging"].has(category):
				continue
			choices.append({"id": String(item.get("id", "")), "name": _get_item_display_name(item), "count": int(item.get("count", 0)), "icon": _get_quick_select_entry_icon_texture(item), "kind": "tool"})
	elif slot == 1:
		for item in inventory_items:
			if _is_weapon_item(item) and int(item.get("count", 0)) > 0:
				var icon := _get_quick_select_entry_icon_texture(item)
				choices.append({"id": String(item.get("id", "")), "name": _get_item_display_name(item), "count": int(item.get("count", 0)), "icon": icon if icon != null else NORMAL_SWORD_ICON_TEXTURE, "kind": "weapon"})
		if choices.is_empty():
			choices.append({"id": NORMAL_SWORD_ID, "name": "Schwert", "count": 1, "icon": NORMAL_SWORD_ICON_TEXTURE})
	elif slot == 8:
		choices.append({"id": "", "name": "Ohne Köder", "count": 0, "kind": "bait"})
		for bait in FISHING_BAIT.BAITS:
			var bait_id := String(bait["id"])
			var count := _get_inventory_item_count(bait_id)
			if count > 0:
				choices.append({"id": bait_id, "name": String(bait["name"]), "count": count, "icon": FISHING_BAIT.get_icon(bait_id), "kind": "bait"})
	return choices

func choose_mobile_equipment(slot: int, item_id: String) -> void:
	var available := false
	for entry in get_mobile_equipment_choices(slot):
		if String(entry.get("id", "")) == item_id:
			available = true
			break
	if not available:
		return
	if slot == 8:
		active_fishing_bait_id = item_id
		_mobile_selected_item_slot = 8
		if _feedback_label != null:
			_feedback_label.text = "Angelköder abgelegt" if item_id.is_empty() else "%s ausgewählt (%d übrig)" % [String(FISHING_BAIT.get_data(item_id)["name"]), _get_inventory_item_count(item_id)]
		_save_persistent_state()
	elif slot == 0:
		_mobile_tool_id = item_id
	elif slot == 1 and String(equipped_items.get("weapon", "")) != item_id:
		var weapon_index := _find_inventory_item_index(item_id)
		if weapon_index >= 0:
			_equip_inventory_item(weapon_index)
	else:
		return
	_mobile_selected_item_slot = slot
	var controls := get_node_or_null("MobileControlsLayer/MobileControls") as CanvasItem
	if controls != null:
		controls.queue_redraw()

func select_mobile_item_slot(slot: int) -> void:
	if slot == 9:
		if not _has_modal_menu_open():
			_open_legacy_inventory_menu()
		return
	if slot >= 2 and slot <= 7:
		request_crafting_menu(slot - 2)
		return
	if slot < 0 or (slot != 8 and (slot >= 8 or slot >= get_mobile_item_slots().size())):
		return
	_mobile_selected_item_slot = slot
	var controls := get_node_or_null("MobileControlsLayer/MobileControls") as CanvasItem
	if controls != null:
		controls.queue_redraw()

func request_mobile_use_item() -> void:
	if not _can_accept_world_input():
		return
	if _mobile_selected_item_slot == 8:
		_toggle_hotbar_bait()
		return
	var slots := get_mobile_item_slots()
	if _mobile_selected_item_slot >= slots.size():
		_mobile_selected_item_slot = 0
	var selected := slots[_mobile_selected_item_slot]
	match _mobile_selected_item_slot:
		1:
			if _boat_mode:
				if _boat_controller != null and is_instance_valid(_boat_controller):
					_boat_controller.call("attack_fished_enemy")
			else:
				_start_primary_attack(true)
		0:
			if String(selected.get("kind", "")) == "rod":
				if _boat_mode and _boat_controller != null and is_instance_valid(_boat_controller):
					_boat_controller.call("cast_line")
				elif _land_fishing_rod != null and is_instance_valid(_land_fishing_rod):
					_land_fishing_rod.call("cast_line")
			else:
				var tool_index := _find_inventory_item_index(String(selected.get("id", "")))
				if tool_index >= 0 and bool(inventory_items[tool_index].get("usable", false)):
					_use_inventory_item(tool_index)
				elif _feedback_label != null:
					_feedback_label.text = "Dieses Werkzeug ist hier nicht benutzbar"
		_:
			var item_index := _find_inventory_item_index(String(selected.get("id", "")))
			if item_index >= 0:
				_use_inventory_item(item_index)
				var controls := get_node_or_null("MobileControlsLayer/MobileControls") as CanvasItem
				if controls != null:
					controls.queue_redraw()

func _toggle_hotbar_bait() -> void:
	var active_id := get_active_fishing_bait_id()
	if not active_id.is_empty():
		choose_mobile_equipment(8, "")
		return
	for choice in get_mobile_equipment_choices(8):
		var bait_id := String(choice.get("id", ""))
		if not bait_id.is_empty():
			choose_mobile_equipment(8, bait_id)
			return
	if _feedback_label != null:
		_feedback_label.text = "Kein Angelköder im Inventar"


func request_mobile_spin_attack() -> void:
	# Trigger directly because a very short touch can otherwise end before the
	# normal input handler gets its frame.
	if not _can_accept_world_input():
		return
	_trigger_spin_attack()


func request_mobile_class_skill() -> void:
	if not _can_accept_world_input():
		return
	_trigger_class_skill()


func request_mobile_heal() -> void:
	# The mobile heal key always prefers the strongest available healing potion.
	# Rimuru's trial has its own limited potion pool, so keep that mode intact.
	if not _can_accept_world_input():
		return
	if global.in_rimuru_trial:
		_try_use_trial_potion()
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _mobile_heal_cooldown_until:
		if _feedback_label != null:
			_feedback_label.text = "Heal cooldown: %ds" % maxi(1, int(ceil(_mobile_heal_cooldown_until - now)))
		return
	if _has_active_meta_timer("slime_slayer_heal_block_until"):
		if _feedback_label != null:
			_feedback_label.text = "Healing is blocked"
		return
	if current_health >= current_max_health:
		if _feedback_label != null:
			_feedback_label.text = "Health already full"
		return
	for potion_id in [BIG_HEAL_POTION_ID, MEDIUM_HEAL_POTION_ID, SMALL_HEAL_POTION_ID]:
		var potion_index := _find_inventory_item_index(potion_id)
		if potion_index >= 0 and int(inventory_items[potion_index].get("count", 0)) > 0:
			_use_inventory_item(potion_index)
			_mobile_heal_cooldown_until = now + MOBILE_HEAL_COOLDOWN_SECONDS * _get_active_ability_cooldown_multiplier()
			_update_cooldown_ui()
			return
	if _feedback_label != null:
		_feedback_label.text = "No healing potions — buy more in the Shop"


func request_mobile_bracelet_power() -> void:
	if not _can_accept_world_input():
		return
	_toggle_bracelet_power()


func request_mobile_menu() -> void:
	# This opens the actual pause menu instead of merely sending an Escape key.
	if _pause_menu_open:
		_close_pause_menu()
	elif not _has_modal_menu_open():
		_open_pause_menu()

func _start_primary_attack(skip_quick_select: bool = false) -> void:
	if _mobile_selected_item_slot == 8:
		_toggle_hotbar_bait()
		return
	if _boat_mode:
		if _boat_controller != null and is_instance_valid(_boat_controller):
			if _mobile_selected_item_slot == 1:
				_boat_controller.call("attack_fished_enemy")
			else:
				_boat_controller.call("cast_line")
		return
	if _mobile_selected_item_slot == 0:
		if _mobile_tool_id.begins_with("fishing_rod") and _land_fishing_rod != null and is_instance_valid(_land_fishing_rod):
			_land_fishing_rod.call("cast_line")
			return
		var tool_index := _find_inventory_item_index(_mobile_tool_id)
		if tool_index >= 0 and bool(inventory_items[tool_index].get("usable", false)):
			_use_inventory_item(tool_index)
		elif _feedback_label != null:
			_feedback_label.text = "Dieses Werkzeug ist hier nicht benutzbar"
		return
	if attack_in_progress or is_dashing:
		return
	# Wraith World is an offensive fog stance: attacks are allowed while its
	# concealment and world-stop effect remain active.
	if not skip_quick_select and _try_use_quick_selected_item_from_attack_hotkey():
		return
	if not _attack_cooldown.is_stopped():
		return
	if _is_class("mage") and not _consume_mage_attack_mana():
		if _feedback_label != null:
			_feedback_label.text = "Not enough mana"
		return
	_cut_touching_mushrooms()
	_try_fire_phoenix_whip_volley()
	if _is_banana_rang_equipped():
		if _throw_banana_rang():
			_attack_cooldown.wait_time = _get_effective_attack_cooldown()
			_attack_cooldown.start()
			return
		# Every owned Rang is in flight: the attack button falls back to the sword.
	attack_in_progress = true
	attack_window_open = true
	_attacked_in_swing.clear()
	_healer_attack_next_tick_at = (Time.get_ticks_msec() / 1000.0) if _is_class("healer") else -1.0
	_play_sword_slash_sound()
	_play_attack_anim()
	_attack_window_timer.wait_time = _get_effective_attack_window()
	_attack_cooldown.wait_time = _get_effective_attack_cooldown()
	_attack_window_timer.start()
	_attack_cooldown.start()
	_on_primary_attack_started()

func _is_banana_rang_equipped() -> bool:
	return String(equipped_items.get("weapon", "")) == BANANA_RANG_ID

func _is_phoenix_whip_equipped() -> bool:
	return String(equipped_items.get("weapon", "")) == PHOENIX_WHIP_ID

func grant_prime_taro_phoenix_whip() -> bool:
	var was_missing := _get_inventory_item_count(PHOENIX_WHIP_ID) <= 0
	if was_missing:
		add_inventory_loot(PHOENIX_WHIP_ID, 1, false)
	if String(equipped_items.get("weapon", NORMAL_SWORD_ID)) == NORMAL_SWORD_ID:
		equipped_items["weapon"] = PHOENIX_WHIP_ID
		_apply_inventory_equip_bonuses()
		_refresh_skill_derived_stats()
		_update_hud_stats()
		_save_persistent_state()
	if _feedback_label != null and was_missing:
		_feedback_label.text = "Phönixpeitsche erhalten: alle 5 Sek. 5 Schuppen, einmalig bis 45° zielsuchend"
	return was_missing

func has_ancient_monster_ring() -> bool:
	return _get_inventory_item_count(ANCIENT_MONSTER_RING_ID) > 0

func is_ancient_monster_ring_active() -> bool:
	return has_ancient_monster_ring() and String(equipped_items.get("ancient_monster_ring_slot", "")) == ANCIENT_MONSTER_RING_ID

func provoke_monster_with_ring(monster: Node) -> void:
	if monster == null or not is_instance_valid(monster):
		return
	_monster_ring_provoked_ids[monster.get_instance_id()] = true

func has_monster_ring_provoked(monster: Node) -> bool:
	return monster != null and is_instance_valid(monster) and bool(_monster_ring_provoked_ids.get(monster.get_instance_id(), false))

func makes_humans_uneasy() -> bool:
	return is_ancient_monster_ring_active()

func get_karma() -> int:
	return karma

func change_karma(amount: int) -> int:
	if amount == 0:
		return karma
	karma = clampi(karma + amount, KARMA_MIN, KARMA_MAX)
	_refresh_skill_derived_stats()
	_update_hud_stats()
	return karma

func register_good_deed(amount: int = GOOD_DEED_KARMA_REDUCTION) -> int:
	return change_karma(-absi(amount))

func register_bad_deed(amount: int) -> int:
	return change_karma(absi(amount))

func reset_karma_at_church() -> bool:
	if karma == 0:
		if _feedback_label != null:
			_feedback_label.text = "Your Karma is already pure"
		return false
	karma = 0
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "The church has cleansed your Karma"
	return true

func _get_karma_attack_multiplier() -> float:
	var karma_value := float(maxi(0, karma))
	if karma_value <= KARMA_POWER_PEAK:
		return 1.0 + ((karma_value / KARMA_POWER_PEAK) * KARMA_ATTACK_BONUS_AT_PEAK)
	var peak_multiplier := 1.0 + KARMA_ATTACK_BONUS_AT_PEAK
	return maxf(KARMA_MIN_ATTACK_MULTIPLIER, peak_multiplier - ((karma_value - KARMA_POWER_PEAK) * KARMA_ATTACK_DECAY_PER_POINT))

func _get_karma_mana_multiplier() -> float:
	var low_karma_ratio := 1.0 - clampf(float(maxi(0, karma)) / KARMA_POWER_PEAK, 0.0, 1.0)
	return 1.0 + (low_karma_ratio * KARMA_LOW_MANA_BONUS_AT_ZERO)

func _update_karma_costs(delta: float) -> void:
	var safe_delta := maxf(0.0, delta)
	if _bracelet_power_active:
		_fog_karma_tick_accumulator += safe_delta
		while _fog_karma_tick_accumulator >= 1.0:
			_fog_karma_tick_accumulator -= 1.0
			register_bad_deed(FOG_KARMA_GAIN_PER_SECOND)
	else:
		_fog_karma_tick_accumulator = 0.0

	var ring_active := is_ancient_monster_ring_active()
	if not _monster_ring_state_initialized:
		_monster_ring_state_initialized = true
		_monster_ring_was_active = ring_active
	elif ring_active and not _monster_ring_was_active:
		register_bad_deed(MONSTER_RING_KARMA_ACTIVATION_GAIN)
	if ring_active:
		_monster_ring_karma_tick_accumulator += safe_delta
		while _monster_ring_karma_tick_accumulator >= 1.0:
			_monster_ring_karma_tick_accumulator -= 1.0
			register_bad_deed(MONSTER_RING_KARMA_GAIN_PER_SECOND)
	else:
		_monster_ring_karma_tick_accumulator = 0.0
	_monster_ring_was_active = ring_active

func _update_ancient_monster_ring_presence() -> void:
	var active := is_ancient_monster_ring_active()
	if not active:
		_monster_ring_provoked_ids.clear()
	if _ancient_monster_ring_hud_icon == null:
		return
	_ancient_monster_ring_hud_icon.visible = active
	if active:
		var frames := _get_ancient_monster_ring_frames()
		var frame_count := frames.get_frame_count(&"pulse")
		var frame_index := int(Time.get_ticks_msec() * 0.01) % frame_count
		_ancient_monster_ring_hud_icon.texture = frames.get_frame_texture(&"pulse", frame_index)

func _get_ancient_monster_ring_frames() -> SpriteFrames:
	if _ancient_monster_ring_frames != null:
		return _ancient_monster_ring_frames
	_ancient_monster_ring_frames = SpriteFrames.new()
	_ancient_monster_ring_frames.add_animation(&"pulse")
	_ancient_monster_ring_frames.set_animation_speed(&"pulse", 10.0)
	_ancient_monster_ring_frames.set_animation_loop(&"pulse", true)
	for frame_index in range(ANCIENT_MONSTER_RING_FRAME_COUNT):
		var frame := AtlasTexture.new()
		frame.atlas = ANCIENT_MONSTER_RING_TEXTURE
		frame.region = Rect2(Vector2(float(frame_index) * ANCIENT_MONSTER_RING_FRAME_SIZE.x, 0.0), ANCIENT_MONSTER_RING_FRAME_SIZE)
		frame.filter_clip = true
		_ancient_monster_ring_frames.add_frame(&"pulse", frame)
	return _ancient_monster_ring_frames

func _try_fire_phoenix_whip_volley(now_seconds: float = -1.0) -> bool:
	if _get_inventory_item_count(PHOENIX_WHIP_ID) <= 0:
		return false
	var now := now_seconds if now_seconds >= 0.0 else Time.get_ticks_msec() / 1000.0
	if now < _phoenix_whip_ready_at:
		return false
	_phoenix_whip_ready_at = now + PHOENIX_WHIP_COOLDOWN_SECONDS
	_fire_phoenix_whip_volley()
	return true

func _fire_phoenix_whip_volley() -> void:
	_play_phoenix_whip_attack_visual()
	var projectile_parent := get_tree().current_scene
	if projectile_parent == null:
		projectile_parent = get_parent()
	if projectile_parent == null:
		return
	var forward := _get_facing_direction()
	for missile_index in range(PHOENIX_WHIP_VOLLEY_COUNT):
		var centered_index := float(missile_index) - (float(PHOENIX_WHIP_VOLLEY_COUNT - 1) * 0.5)
		var direction := forward.rotated(deg_to_rad(centered_index * PHOENIX_WHIP_SPREAD_DEGREES)).normalized()
		var node := AnimatedSprite2D.new()
		node.name = "PhoenixWhipMissile"
		node.sprite_frames = _get_phoenix_whip_frames()
		node.animation = &"fly"
		node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.rotation = direction.angle() + (PI * 0.5)
		node.scale = Vector2.ONE * 1.15
		projectile_parent.add_child(node)
		node.global_position = global_position + (direction * 20.0)
		node.play(&"fly")
		_phoenix_whip_missiles.append({
			"node": node,
			"direction": direction,
			"age": 0.0,
			"corrected": false,
		})

func _play_phoenix_whip_attack_visual() -> void:
	var visual := AnimatedSprite2D.new()
	visual.name = "PhoenixWhipAttack"
	visual.sprite_frames = _get_phoenix_whip_attack_frames()
	visual.animation = &"attack"
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.position = _get_facing_direction() * 18.0
	visual.rotation = _get_facing_direction().angle()
	visual.scale = Vector2.ONE * 1.35
	visual.z_index = 2
	add_child(visual)
	visual.animation_finished.connect(visual.queue_free)
	visual.play(&"attack")

func _get_phoenix_whip_attack_frames() -> SpriteFrames:
	if _phoenix_whip_attack_frames != null:
		return _phoenix_whip_attack_frames
	_phoenix_whip_attack_frames = SpriteFrames.new()
	_phoenix_whip_attack_frames.add_animation(&"attack")
	_phoenix_whip_attack_frames.set_animation_speed(&"attack", 10.0)
	_phoenix_whip_attack_frames.set_animation_loop(&"attack", false)
	for frame_index in range(PHOENIX_WHIP_ATTACK_FRAME_COUNT):
		var frame := AtlasTexture.new()
		frame.atlas = PHOENIX_WHIP_ATTACK_TEXTURE
		frame.region = Rect2(Vector2(float(frame_index) * PHOENIX_WHIP_ATTACK_FRAME_SIZE.x, 0.0), PHOENIX_WHIP_ATTACK_FRAME_SIZE)
		frame.filter_clip = true
		_phoenix_whip_attack_frames.add_frame(&"attack", frame)
	return _phoenix_whip_attack_frames

func _get_phoenix_whip_frames() -> SpriteFrames:
	if _phoenix_whip_frames != null:
		return _phoenix_whip_frames
	_phoenix_whip_frames = SpriteFrames.new()
	_phoenix_whip_frames.add_animation(&"fly")
	_phoenix_whip_frames.set_animation_speed(&"fly", 18.0)
	_phoenix_whip_frames.set_animation_loop(&"fly", true)
	for frame_index in range(PHOENIX_WHIP_FRAME_COUNT):
		var frame := AtlasTexture.new()
		frame.atlas = PHOENIX_WHIP_TEXTURE
		frame.region = Rect2(Vector2(float(frame_index) * PHOENIX_WHIP_FRAME_SIZE.x, 0.0), PHOENIX_WHIP_FRAME_SIZE)
		frame.filter_clip = true
		_phoenix_whip_frames.add_frame(&"fly", frame)
	return _phoenix_whip_frames

func _get_phoenix_whip_correction(direction: Vector2, origin: Vector2, target_position: Vector2) -> Vector2:
	var desired := (target_position - origin).normalized()
	if desired == Vector2.ZERO:
		return direction.normalized()
	var turn := clampf(angle_difference(direction.angle(), desired.angle()), -PHOENIX_WHIP_MAX_TURN_RADIANS, PHOENIX_WHIP_MAX_TURN_RADIANS)
	return direction.rotated(turn).normalized()

func _find_nearest_phoenix_whip_target(origin: Vector2) -> Node2D:
	var nearest: Node2D = null
	var nearest_distance_squared := PHOENIX_WHIP_CORRECTION_RANGE * PHOENIX_WHIP_CORRECTION_RANGE
	for target in _iter_enemy_targets():
		if target == null or not is_instance_valid(target) or target.is_queued_for_deletion():
			continue
		var distance_squared := target.global_position.distance_squared_to(origin)
		if distance_squared < nearest_distance_squared:
			nearest = target
			nearest_distance_squared = distance_squared
	return nearest

func _update_phoenix_whip_missiles(delta: float) -> void:
	for index in range(_phoenix_whip_missiles.size() - 1, -1, -1):
		var missile := _phoenix_whip_missiles[index]
		var node := missile.get("node", null) as AnimatedSprite2D
		if node == null or not is_instance_valid(node):
			_phoenix_whip_missiles.remove_at(index)
			continue
		missile["age"] = float(missile.get("age", 0.0)) + delta
		var direction := (missile.get("direction", Vector2.RIGHT) as Vector2).normalized()
		if not bool(missile.get("corrected", false)) and float(missile["age"]) >= PHOENIX_WHIP_CORRECTION_DELAY:
			var target := _find_nearest_phoenix_whip_target(node.global_position)
			if target != null:
				direction = _get_phoenix_whip_correction(direction, node.global_position, target.global_position)
			missile["direction"] = direction
			missile["corrected"] = true
			node.rotation = direction.angle() + (PI * 0.5)
		var start := node.global_position
		var travel_end := start + (direction * PHOENIX_WHIP_SPEED * delta)
		node.global_position = travel_end
		var hit_target: Node2D = null
		for target in _iter_enemy_targets():
			if target == null or not is_instance_valid(target) or target.is_queued_for_deletion():
				continue
			var closest := Geometry2D.get_closest_point_to_segment(target.global_position, start, travel_end)
			if closest.distance_squared_to(target.global_position) <= PHOENIX_WHIP_HIT_RADIUS * PHOENIX_WHIP_HIT_RADIUS:
				hit_target = target
				break
		if hit_target != null:
			var payload := make_damage_payload(hit_target, 0, 0.0)
			payload["base_damage"] = maxi(1, int(round(float(payload["base_damage"]) * PHOENIX_WHIP_DAMAGE_MULTIPLIER)))
			payload["allow_ferocity"] = false
			_apply_damage_payload_with_ferocity(hit_target, payload)
			node.queue_free()
			_phoenix_whip_missiles.remove_at(index)
			continue
		if float(missile["age"]) >= PHOENIX_WHIP_LIFETIME:
			node.queue_free()
			_phoenix_whip_missiles.remove_at(index)
			continue
		_phoenix_whip_missiles[index] = missile

func _clear_phoenix_whip_missiles() -> void:
	for missile in _phoenix_whip_missiles:
		var node := missile.get("node", null) as Node2D
		if node != null and is_instance_valid(node):
			node.queue_free()
	_phoenix_whip_missiles.clear()

func _throw_banana_rang() -> bool:
	_cleanup_active_banana_rangs()
	var owned_count := _get_inventory_item_count(BANANA_RANG_ID)
	if owned_count <= 0 or _active_banana_rangs.size() >= owned_count:
		if _feedback_label != null and owned_count > 0:
			_feedback_label.text = "All %d Banana Rang%s are already flying" % [owned_count, "" if owned_count == 1 else "s"]
		return false
	var projectile_parent := get_parent()
	if projectile_parent == null:
		return false
	var rang := BANANA_RANG_SCENE.instantiate() as BananaRang
	if rang == null:
		return false
	projectile_parent.add_child(rang)
	rang.global_position = global_position + (_get_facing_direction() * 18.0)
	rang.returned.connect(_on_banana_rang_returned.bind(rang))
	rang.target_hit.connect(_on_banana_rang_target_hit)
	rang.launch(self, _get_facing_direction(), current_attack)
	_active_banana_rangs.append(rang)
	if _feedback_label != null:
		_feedback_label.text = "Banana Rang %d/%d unterwegs" % [_active_banana_rangs.size(), owned_count]
	return true

func _cleanup_active_banana_rangs() -> void:
	var live_rangs: Array[BananaRang] = []
	for rang in _active_banana_rangs:
		if rang != null and is_instance_valid(rang) and not rang.is_queued_for_deletion():
			live_rangs.append(rang)
	_active_banana_rangs = live_rangs

func _on_banana_rang_returned(rang: BananaRang) -> void:
	_active_banana_rangs.erase(rang)

func _on_banana_rang_target_hit(_target: Node, dealt_damage: int, returning: bool) -> void:
	if returning and dealt_damage > 0:
		global.unlock_achievement("banana_fate")

func _clear_active_banana_rangs() -> void:
	for rang in _active_banana_rangs:
		if rang != null and is_instance_valid(rang):
			rang.queue_free()
	_active_banana_rangs.clear()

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

func _setup_bracelet_power_overlay() -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	_bracelet_power_layer = CanvasLayer.new()
	_bracelet_power_layer.name = "BraceletWraithWorld"
	_bracelet_power_layer.layer = 0
	_bracelet_power_rect = ColorRect.new()
	_bracelet_power_rect.name = "WraithFog"
	_bracelet_power_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bracelet_power_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bracelet_power_rect.color = Color.WHITE
	_bracelet_power_rect.visible = false
	_bracelet_power_layer.add_child(_bracelet_power_rect)
	call_deferred("_attach_bracelet_power_layer", scene_root)

	var shader := load(BRACELET_POWER_SHADER_PATH) as Shader
	if shader == null:
		return
	_bracelet_power_material = ShaderMaterial.new()
	_bracelet_power_material.shader = shader
	_bracelet_power_material.set_shader_parameter("effect_strength", 0.0)
	_bracelet_power_rect.material = _bracelet_power_material

func _attach_bracelet_power_layer(scene_root: Node) -> void:
	if scene_root == null or not is_instance_valid(scene_root):
		return
	if _bracelet_power_layer == null or not is_instance_valid(_bracelet_power_layer):
		return
	if _bracelet_power_layer.get_parent() == null:
		scene_root.add_child(_bracelet_power_layer)

func _update_bracelet_power_effect(delta: float) -> void:
	if _bracelet_power_active and (not alive or not has_bracelet_of_devastation_equipped()):
		_set_bracelet_power_active(false, false)
	var target_strength := 1.0 if _bracelet_power_active else 0.0
	_bracelet_power_effect_strength = move_toward(
		_bracelet_power_effect_strength,
		target_strength,
		maxf(0.0, delta) * BRACELET_POWER_FADE_SPEED
	)
	_update_bracelet_fog_aura()
	if _bracelet_power_rect == null or _bracelet_power_material == null:
		return
	_bracelet_power_rect.visible = _bracelet_power_effect_strength > 0.001
	if not _bracelet_power_rect.visible:
		return
	var viewport_node := get_viewport()
	if viewport_node == null:
		return
	var viewport_size := viewport_node.get_visible_rect().size
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		return
	var visual_world_position := global_position
	var player_sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if player_sprite != null:
		visual_world_position = player_sprite.global_position
	var canvas_position := viewport_node.get_canvas_transform() * visual_world_position
	var player_uv := Vector2(canvas_position.x / viewport_size.x, canvas_position.y / viewport_size.y)
	_bracelet_power_material.set_shader_parameter("effect_strength", _bracelet_power_effect_strength)
	_bracelet_power_material.set_shader_parameter("player_screen_uv", player_uv)

func _ensure_bracelet_fog_aura() -> void:
	if _bracelet_fog_aura != null and is_instance_valid(_bracelet_fog_aura):
		return
	var aura_instance := BRACELET_FOG_AURA_SCENE.instantiate() as Node2D
	if aura_instance == null:
		return
	_bracelet_fog_aura = aura_instance
	_bracelet_fog_aura.name = "BraceletFogAura"
	var player_sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_bracelet_fog_aura.position = player_sprite.position if player_sprite != null else Vector2.ZERO
	_bracelet_fog_aura.scale = Vector2.ONE * 2.35
	_bracelet_fog_aura.z_index = 2
	_bracelet_fog_aura.modulate = Color(0.64, 0.91, 1.0, 0.0)
	_bracelet_fog_aura.visible = false
	add_child(_bracelet_fog_aura)
	var aura_sprite := _bracelet_fog_aura.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if aura_sprite != null:
		aura_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		aura_sprite.play(&"default")

func _update_bracelet_fog_aura() -> void:
	if _bracelet_power_effect_strength > 0.001:
		_ensure_bracelet_fog_aura()
	if _bracelet_fog_aura == null or not is_instance_valid(_bracelet_fog_aura):
		return
	_bracelet_fog_aura.visible = _bracelet_power_effect_strength > 0.001
	_bracelet_fog_aura.modulate.a = clampf(_bracelet_power_effect_strength * 0.98, 0.0, 0.98)
	var player_sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if player_sprite != null:
		_bracelet_fog_aura.position = player_sprite.position
	var aura_sprite := _bracelet_fog_aura.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if aura_sprite != null:
		aura_sprite.speed_scale = 1.0

func _update_bracelet_fog_eye_population(delta: float) -> void:
	if not _bracelet_power_active:
		_bracelet_fog_eye_growth_accumulator = 0.0
		_bracelet_fog_eye_relocation_accumulator = 0.0
		return
	_ensure_bracelet_ambient_fog_eye_field()
	if _bracelet_ambient_fog_eye_field == null or not is_instance_valid(_bracelet_ambient_fog_eye_field):
		return
	var safe_delta := maxf(0.0, delta)
	_bracelet_fog_eye_growth_accumulator += safe_delta
	_bracelet_fog_eye_relocation_accumulator += safe_delta
	while (
		_bracelet_fog_eye_growth_accumulator >= BRACELET_AMBIENT_FOG_EYE_GROW_INTERVAL
		and _bracelet_ambient_fog_eye_field.get_child_count() < BRACELET_AMBIENT_FOG_EYE_MAX_COUNT
	):
		_bracelet_fog_eye_growth_accumulator -= BRACELET_AMBIENT_FOG_EYE_GROW_INTERVAL
		_spawn_bracelet_ambient_fog_eye()
	if _bracelet_ambient_fog_eye_field.get_child_count() >= BRACELET_AMBIENT_FOG_EYE_MAX_COUNT:
		_bracelet_fog_eye_growth_accumulator = 0.0
	while _bracelet_fog_eye_relocation_accumulator >= BRACELET_AMBIENT_FOG_EYE_RELOCATE_INTERVAL:
		_bracelet_fog_eye_relocation_accumulator -= BRACELET_AMBIENT_FOG_EYE_RELOCATE_INTERVAL
		_relocate_oldest_bracelet_fog_eye()

func _spawn_bracelet_fog_eyes() -> void:
	_ensure_bracelet_ambient_fog_eye_field()

func _ensure_bracelet_ambient_fog_eye_field() -> void:
	if _bracelet_ambient_fog_eye_field != null and is_instance_valid(_bracelet_ambient_fog_eye_field) and not _bracelet_ambient_fog_eye_field.is_queued_for_deletion():
		return
	var viewport_node := get_viewport()
	var actor_parent := get_parent()
	if viewport_node == null or actor_parent == null:
		return
	var viewport_size := viewport_node.get_visible_rect().size
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		return
	var holder := Node2D.new()
	holder.name = "BraceletFogEyeField"
	holder.process_mode = Node.PROCESS_MODE_ALWAYS
	holder.add_to_group("bracelet_fog_eye_holder")
	actor_parent.add_child(holder)
	actor_parent.move_child(holder, get_index())
	holder.global_position = global_position + Vector2(0.0, BRACELET_AMBIENT_FOG_EYE_SORT_OFFSET)
	_bracelet_ambient_fog_eye_field = holder
	for _eye_index in range(BRACELET_AMBIENT_FOG_EYE_INITIAL_COUNT):
		_spawn_bracelet_ambient_fog_eye()

func _spawn_bracelet_ambient_fog_eye() -> void:
	if _bracelet_ambient_fog_eye_field == null or not is_instance_valid(_bracelet_ambient_fog_eye_field):
		return
	var viewport_node := get_viewport()
	if viewport_node == null:
		return
	var viewport_size := viewport_node.get_visible_rect().size
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		return
	var screen_position := Vector2(
		_rng_local.randf_range(-BRACELET_AMBIENT_FOG_EYE_MARGIN, viewport_size.x + BRACELET_AMBIENT_FOG_EYE_MARGIN),
		_rng_local.randf_range(-BRACELET_AMBIENT_FOG_EYE_MARGIN, viewport_size.y + BRACELET_AMBIENT_FOG_EYE_MARGIN)
	)
	var world_position := viewport_node.get_canvas_transform().affine_inverse() * screen_position
	var eye_position := _bracelet_ambient_fog_eye_field.to_local(world_position)
	_add_bracelet_fog_eye(_bracelet_ambient_fog_eye_field, eye_position, 0.24, 0.92, 0.38, 0.74)

func _relocate_oldest_bracelet_fog_eye() -> void:
	if _bracelet_ambient_fog_eye_field == null or not is_instance_valid(_bracelet_ambient_fog_eye_field):
		return
	if _bracelet_ambient_fog_eye_field.get_child_count() <= 0:
		return
	var oldest_eye := _bracelet_ambient_fog_eye_field.get_child(0)
	_bracelet_ambient_fog_eye_field.remove_child(oldest_eye)
	oldest_eye.queue_free()
	_spawn_bracelet_ambient_fog_eye()

func _add_bracelet_fog_eye(
		holder: Node2D,
		eye_position: Vector2,
		minimum_scale: float,
		maximum_scale: float,
		minimum_alpha: float,
		maximum_alpha: float
) -> void:
	var eye := BRACELET_FOG_EYE_SCENE.instantiate() as Node2D
	if eye == null:
		return
	eye.position = eye_position
	eye.scale = Vector2.ONE * _rng_local.randf_range(minimum_scale, maximum_scale)
	eye.modulate = Color(0.72, 0.90, 0.96, _rng_local.randf_range(minimum_alpha, maximum_alpha))
	eye.process_mode = Node.PROCESS_MODE_ALWAYS
	holder.add_child(eye)
	var eye_sprite := eye.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if eye_sprite != null:
		eye_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		eye_sprite.speed_scale = _rng_local.randf_range(0.52, 1.02)
		eye_sprite.play(&"default")
		var frame_count := eye_sprite.sprite_frames.get_frame_count(&"default")
		if frame_count > 0:
			eye_sprite.frame = _rng_local.randi_range(0, frame_count - 1)

func _clear_bracelet_fog_eyes() -> void:
	if get_tree() == null:
		return
	for holder_variant in get_tree().get_nodes_in_group("bracelet_fog_eye_holder"):
		var holder := holder_variant as Node
		if holder != null and is_instance_valid(holder):
			holder.queue_free()
	_bracelet_ambient_fog_eye_field = null
	_bracelet_fog_eye_growth_accumulator = 0.0
	_bracelet_fog_eye_relocation_accumulator = 0.0

func _apply_bracelet_world_stop() -> void:
	if _bracelet_world_stop_active:
		return
	_bracelet_previous_pause_state = get_tree().paused
	get_tree().paused = true
	_bracelet_world_stop_active = true

func _restore_bracelet_world_stop() -> void:
	if not _bracelet_world_stop_active:
		return
	get_tree().paused = _bracelet_previous_pause_state
	_bracelet_world_stop_active = false

func is_bracelet_power_active() -> bool:
	return _bracelet_power_active

func is_hidden_by_bracelet() -> bool:
	return _bracelet_power_active and has_bracelet_of_devastation_equipped()

func set_bracelet_power_active(active: bool) -> void:
	_set_bracelet_power_active(active, true)

func prepare_for_scene_transition() -> void:
	# The Fog Bracelet pauses the scene.  A portal must always be able to finish
	# its transfer, so release that local pause before the scene is exchanged.
	_set_bracelet_power_active(false, false)

func _set_bracelet_power_active(active: bool, show_feedback: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if active and not _bracelet_power_active and now < _bracelet_power_cooldown_until:
		if show_feedback and _feedback_label != null:
			_feedback_label.text = "Fog cooldown: %ds" % maxi(1, int(ceil(_bracelet_power_cooldown_until - now)))
		_update_cooldown_ui()
		return
	var next_active := active and alive and has_bracelet_of_devastation_equipped()
	if _bracelet_power_active == next_active:
		if show_feedback and active and not has_bracelet_of_devastation_equipped() and _feedback_label != null:
			_feedback_label.text = "Equip the Bracelet of Devastation first"
		return
	_bracelet_power_active = next_active
	if next_active:
		register_bad_deed(FOG_KARMA_ACTIVATION_GAIN)
		_bracelet_fog_hits_by_target.clear()
		_apply_bracelet_world_stop()
		_spawn_bracelet_fog_eyes()
	else:
		if active != next_active or _bracelet_world_stop_active:
			_bracelet_power_cooldown_until = now + (BRACELET_POWER_COOLDOWN_SECONDS * _get_active_ability_cooldown_multiplier())
		_bracelet_fog_hits_by_target.clear()
		_restore_bracelet_world_stop()
		_clear_bracelet_fog_eyes()
	_apply_class_player_design()
	_play_anim(0)
	_update_cooldown_ui()
	if show_feedback and _feedback_label != null:
		_feedback_label.text = "BRACELET POWER — WRAITH WORLD" if next_active else "Bracelet power released"

func _toggle_bracelet_power() -> void:
	_set_bracelet_power_active(not _bracelet_power_active, true)

func _is_class(class_id_text: String) -> bool:
	return player_class_id == class_id_text

func _is_in_combat_now() -> bool:
	return (Time.get_ticks_msec() / 1000.0) - _last_combat_timestamp < 3.0

func _get_berserk_damage_multiplier() -> float:
	var level_float := float(level)
	var five_bonus: float = 1.0 + (0.10 * floor(level_float / 5.0))
	return BERSERK_BASE_MULT * (1.0 + (0.01 * level_float)) * five_bonus

func _on_primary_attack_started() -> void:
	_trigger_class_spirit_salto(clampf(_get_effective_attack_window() * 1.25, 0.24, 0.42))
	_trigger_wither_runes_on_attack(_get_facing_direction())
	if _is_class("mage"):
		_spawn_mage_attack_pattern()

func _cut_touching_mushrooms() -> void:
	for mushroom in get_tree().get_nodes_in_group("cuttable_mushrooms"):
		if is_instance_valid(mushroom) and mushroom.has_method("try_cut"):
			mushroom.try_cut(self)

func _trigger_class_spirit_salto(duration: float = 0.34) -> void:
	if _class_spirit == null or not is_instance_valid(_class_spirit):
		return
	_class_spirit.call("play_attack_salto", duration, _get_facing_direction())

func _spawn_mage_attack_pattern() -> void:
	var direction := _get_facing_direction()
	var spell_id: StringName = MAGE_SPELL_ORDER[_mage_spell_cycle_index % MAGE_SPELL_ORDER.size()]
	_mage_spell_cycle_index = (_mage_spell_cycle_index + 1) % MAGE_SPELL_ORDER.size()
	match spell_id:
		&"rift_bolt":
			_spawn_mage_projectile(spell_id, direction, 1.18, 540.0)
		&"ember_sigil":
			_spawn_mage_projectile(spell_id, direction, 0.92, 350.0)
		&"frost_lance":
			for angle_offset in [-0.16, 0.0, 0.16]:
				_spawn_mage_projectile(spell_id, direction.rotated(angle_offset), 0.52, 470.0)
		&"astral_echo":
			_spawn_mage_projectile(spell_id, direction, 0.84, 400.0)
	if _feedback_label != null:
		_feedback_label.text = String(MAGE_SPELL_NAMES.get(spell_id, "Elemental spell"))

func _spawn_mage_projectile(spell_id: StringName, direction: Vector2, damage_mult: float, projectile_speed: float) -> void:
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return
	var node := _acquire_mage_projectile_node(current_scene)
	if node == null:
		return
	var normalized_direction := direction.normalized()
	node.position = global_position + (normalized_direction * 20.0)
	var visual := node.get_node_or_null("Visual") as Polygon2D
	if visual != null:
		visual.color = MAGE_SPELL_COLORS.get(spell_id, Color.WHITE) as Color
		visual.rotation = normalized_direction.angle()
		match spell_id:
			&"rift_bolt":
				visual.scale = Vector2(1.35, 0.58)
			&"frost_lance":
				visual.scale = Vector2(1.55, 0.34)
			&"astral_echo":
				visual.scale = Vector2(1.16, 1.16)
			_:
				visual.scale = Vector2.ONE
	_mage_projectiles.append({
		"node": node,
		"dir": normalized_direction,
		"spell_id": spell_id,
		"damage_mult": damage_mult,
		"speed": projectile_speed,
		"life": 1.05,
	})

func _acquire_mage_projectile_node(current_scene: Node) -> Node2D:
	var node: Node2D = null
	while not _mage_projectile_node_pool.is_empty():
		var pooled: Node2D = _mage_projectile_node_pool.pop_back()
		if pooled != null and is_instance_valid(pooled) and not pooled.is_queued_for_deletion():
			node = pooled
			break
	if node == null:
		node = Node2D.new()
		node.name = "MageProjectile"
		var visual := Polygon2D.new()
		visual.name = "Visual"
		visual.polygon = _get_mage_projectile_polygon()
		node.add_child(visual)
	if node.get_parent() != current_scene:
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		current_scene.add_child(node)
	node.visible = true
	return node

func _release_mage_projectile_node(node: Node2D) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.visible = false
	if _mage_projectile_node_pool.size() < MAGE_PROJECTILE_NODE_POOL_LIMIT:
		_mage_projectile_node_pool.append(node)
	else:
		node.queue_free()

func _get_mage_projectile_polygon() -> PackedVector2Array:
	if _mage_projectile_polygon.is_empty():
		_mage_projectile_polygon = _make_circle_polygon(MAGE_PROJECTILE_RADIUS, 20)
	return _mage_projectile_polygon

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
		if node == null or not is_instance_valid(node) or not node.has_method("take_damage"):
			continue
		var enemy_node := node as Node2D
		if enemy_node != null:
			_enemy_targets_cache.append(enemy_node)

func _update_mage_projectiles(delta: float) -> void:
	if _mage_projectiles.is_empty():
		return
	var targets := _iter_enemy_targets()
	var target_grid: Dictionary = {}
	if _mage_projectiles.size() * targets.size() >= MAGE_PROJECTILE_GRID_WORK_THRESHOLD:
		target_grid = _build_mage_projectile_target_grid(targets)
	for i in range(_mage_projectiles.size() - 1, -1, -1):
		var proj := _mage_projectiles[i]
		var node := proj["node"] as Node2D
		if node == null or not is_instance_valid(node):
			_mage_projectiles.remove_at(i)
			continue
		proj["life"] = float(proj["life"]) - delta
		node.position += (proj["dir"] as Vector2) * float(proj.get("speed", MAGE_PROJECTILE_SPEED)) * delta
		var hit_target := _find_mage_projectile_hit(node.global_position, target_grid, targets)
		if hit_target != null:
			var payload := make_damage_payload(hit_target, 0, 0.0)
			payload["base_damage"] = maxi(1, int(round(float(payload["base_damage"]) * float(proj["damage_mult"]))))
			payload["allow_ferocity"] = false
			_apply_damage_payload_with_ferocity(hit_target, payload)
			var spell_id := StringName(proj.get("spell_id", &"rift_bolt"))
			if spell_id == &"ember_sigil":
				_apply_mage_ember_burst(node.global_position, int(payload["base_damage"]), hit_target)
			elif spell_id == &"astral_echo":
				_apply_mage_astral_chain(hit_target, int(payload["base_damage"]))
			_release_mage_projectile_node(node)
			_mage_projectiles.remove_at(i)
			continue
		if float(proj["life"]) <= 0.0:
			_release_mage_projectile_node(node)
			_mage_projectiles.remove_at(i)
			continue
		_mage_projectiles[i] = proj

func _apply_mage_ember_burst(origin: Vector2, base_damage: int, direct_target: Node2D) -> void:
	var radius_squared := MAGE_EMBER_RADIUS * MAGE_EMBER_RADIUS
	for target in _iter_enemy_targets():
		if target == null or not is_instance_valid(target) or target == direct_target:
			continue
		if target.global_position.distance_squared_to(origin) > radius_squared:
			continue
		var payload := make_damage_payload(target, 0, 90.0)
		payload["base_damage"] = maxi(1, int(round(float(base_damage) * 0.68)))
		payload["allow_ferocity"] = false
		_apply_damage_payload_with_ferocity(target, payload)

func _apply_mage_astral_chain(direct_target: Node2D, base_damage: int) -> void:
	var candidates: Array[Node2D] = []
	var chain_radius_squared := MAGE_ASTRAL_CHAIN_RADIUS * MAGE_ASTRAL_CHAIN_RADIUS
	for target in _iter_enemy_targets():
		if target == null or not is_instance_valid(target) or target == direct_target:
			continue
		if target.global_position.distance_squared_to(direct_target.global_position) <= chain_radius_squared:
			candidates.append(target)
	candidates.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_squared_to(direct_target.global_position) < b.global_position.distance_squared_to(direct_target.global_position)
	)
	for index in range(mini(MAGE_ASTRAL_CHAIN_COUNT, candidates.size())):
		var chained_target := candidates[index]
		var payload := make_damage_payload(chained_target, 0, 0.0)
		payload["base_damage"] = maxi(1, int(round(float(base_damage) * 0.58)))
		payload["allow_ferocity"] = false
		_apply_damage_payload_with_ferocity(chained_target, payload)

func _build_mage_projectile_target_grid(targets: Array[Node2D]) -> Dictionary:
	var grid: Dictionary = {}
	for target in targets:
		if target == null or not is_instance_valid(target):
			continue
		var cell := _mage_projectile_grid_cell(target.global_position)
		var bucket: Array = grid.get(cell, [])
		bucket.append(target)
		grid[cell] = bucket
	return grid

func _mage_projectile_grid_cell(world_position: Vector2) -> Vector2i:
	return Vector2i(
		floori(world_position.x / MAGE_PROJECTILE_GRID_CELL_SIZE),
		floori(world_position.y / MAGE_PROJECTILE_GRID_CELL_SIZE)
	)

func _find_mage_projectile_hit(world_position: Vector2, target_grid: Dictionary, targets: Array[Node2D]) -> Node2D:
	var hit_radius_squared := MAGE_PROJECTILE_HIT_RADIUS * MAGE_PROJECTILE_HIT_RADIUS
	if target_grid.is_empty():
		for target in targets:
			if target == null or not is_instance_valid(target):
				continue
			if target.global_position.distance_squared_to(world_position) <= hit_radius_squared:
				return target
		return null
	var center_cell := _mage_projectile_grid_cell(world_position)
	for y_offset in range(-1, 2):
		for x_offset in range(-1, 2):
			var cell := center_cell + Vector2i(x_offset, y_offset)
			var bucket: Array = target_grid.get(cell, [])
			for target_variant in bucket:
				var target := target_variant as Node2D
				if target == null or not is_instance_valid(target):
					continue
				if target.global_position.distance_squared_to(world_position) <= hit_radius_squared:
					return target
	return null

func _clear_mage_projectile_runtime() -> void:
	for projectile in _mage_projectiles:
		var node: Node2D = projectile.get("node", null) as Node2D
		if node != null and is_instance_valid(node):
			node.queue_free()
	_mage_projectiles.clear()
	for pooled_node in _mage_projectile_node_pool:
		if pooled_node != null and is_instance_valid(pooled_node):
			pooled_node.queue_free()
	_mage_projectile_node_pool.clear()
	_mage_projectile_polygon = PackedVector2Array()

func _apply_mage_yellow_cone(origin: Vector2, direction: Vector2, base_damage: int) -> void:
	var range_squared := MAGE_YELLOW_CONE_RANGE * MAGE_YELLOW_CONE_RANGE
	var half_angle_cosine := cos(deg_to_rad(MAGE_YELLOW_CONE_DEGREES * 0.5))
	var half_angle_cosine_squared := half_angle_cosine * half_angle_cosine
	for target in _iter_enemy_targets():
		if target == null or not is_instance_valid(target):
			continue
		var to_target := target.global_position - origin
		var target_distance_squared := to_target.length_squared()
		if target_distance_squared > range_squared:
			continue
		var forward_distance := direction.dot(to_target)
		if forward_distance < 0.0 or forward_distance * forward_distance < target_distance_squared * half_angle_cosine_squared:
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
		_class_skill_cooldown_until = now + (CLASS_SKILL_COOLDOWN * _get_active_ability_cooldown_multiplier())
		_trigger_turkey_pet_camouflage()
	elif _is_class("tank"):
		_tank_aura_active = not _tank_aura_active
		_class_skill_cooldown_until = now + (0.5 * _get_active_ability_cooldown_multiplier())
		_trigger_turkey_pet_camouflage()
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
		_lock_ability_cooldown_until = now + (LOCK_ABILITY_COOLDOWN * _get_active_ability_cooldown_multiplier())
		_trigger_turkey_pet_camouflage()
		_update_cooldown_ui()

func _has_lock_ability_unlocked() -> bool:
	return defense_skill_level >= SKILL_MAX_LEVEL

func _node_has_property(node: Object, property_name: String) -> bool:
	for entry in node.get_property_list():
		if String(entry.get("name", "")) == property_name:
			return true
	return false

func _has_modal_menu_open() -> bool:
	return _environment_tutorial_open or _creator_support_menu_open or _difficulty_prompt_open or _pause_menu_open or _skill_tree_open or _slayer_menu_open or _inventory_menu_open or _crafting_menu_open or _settings_menu_open or _game_system_menu_open or _warp_menu_open or _tutorial_menu_open or _math_menu_open or _swordsmaster_trade_open or _slime_army_cutscene_active

func _can_accept_world_input() -> bool:
	return alive and not _has_modal_menu_open() and not _tutorial_prompt_active and not _core_stage_prompt_active and not _death_cutscene_active and not _lobby_chat_focus_locked and not _is_lobby_chat_open()

func _should_capture_mouse() -> bool:
	return not _has_modal_menu_open() and not _tutorial_prompt_active and not _death_cutscene_active and not _lobby_chat_focus_locked and not _is_lobby_chat_open()

func _refresh_mouse_mode() -> void:
	if not is_inside_tree():
		return
	var desired_mode: Input.MouseMode = Input.MOUSE_MODE_CAPTURED if _should_capture_mouse() else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != desired_mode:
		Input.mouse_mode = desired_mode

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
	return clampf(_inventory_range_bonus + _get_active_deer_pet_range_bonus(), 0.0, max_bonus)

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
	_spin_attack_cooldown_until = now + (SPIN_ATTACK_COOLDOWN * _get_active_ability_cooldown_multiplier())
	_trigger_turkey_pet_camouflage()
	_play_attack_anim()
	_trigger_class_spirit_salto(0.46)
	_trigger_wither_runes_on_attack(_get_facing_direction())
	var radius := _get_spin_attack_radius()
	var hits := 0
	for target in _iter_enemy_targets():
		if target == null or not is_instance_valid(target):
			continue
		var target_node := target
		var effective_radius := radius + _get_target_hit_radius(target_node) + 6.0
		if target_node.global_position.distance_to(global_position) > effective_radius:
			continue
		var payload := make_damage_payload(target_node, 0, 0.0)
		_apply_healer_attack_damage_bonus(payload)
		payload["allow_ferocity"] = false
		var dealt: int = _apply_damage_payload_with_ferocity_and_get_dealt(target_node, payload)
		_apply_healer_attack_self_heal(dealt)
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
	if is_lore_awakening_active():
		var pulse := sin(Time.get_ticks_msec() / 180.0) * 3.0
		draw_circle(Vector2.ZERO, 34.0 + pulse, Color(0.96, 0.73, 0.24, 0.12))
		draw_arc(Vector2.ZERO, 30.0 + pulse, 0.0, TAU, 72, Color(1.0, 0.82, 0.34, 0.86), 2.5, true)
		draw_arc(Vector2.ZERO, 40.0 - pulse, 0.25, TAU + 0.25, 72, Color(0.38, 0.82, 1.0, 0.68), 1.5, true)
	if _is_class("tank") and _tank_aura_active:
		draw_arc(Vector2.ZERO, CLASS_TANK_AURA_RADIUS, 0.0, TAU, 96, Color(0.28, 0.76, 1.0, 0.65), 3.0, true)
	if _is_class("healer") and _healer_circle_active_until > (Time.get_ticks_msec() / 1000.0):
		draw_circle(Vector2.ZERO, CLASS_HEAL_RADIUS, Color(0.18, 0.86, 0.26, 0.16))
		draw_arc(Vector2.ZERO, CLASS_HEAL_RADIUS, 0.0, TAU, 96, Color(0.34, 1.0, 0.44, 0.78), 4.0, true)
	if not _armed_tame_item_id.is_empty() and _armed_tame_radius > 0.0:
		var tame_ring_color := Color(0.90, 0.84, 0.46, 0.72)
		match _armed_tame_target_kind:
			&"fox":
				tame_ring_color = Color(1.0, 0.62, 0.32, 0.74)
			&"turkey":
				tame_ring_color = Color(0.62, 0.88, 1.0, 0.74)
		draw_circle(Vector2.ZERO, _armed_tame_radius, Color(tame_ring_color.r, tame_ring_color.g, tame_ring_color.b, 0.08))
		draw_arc(Vector2.ZERO, _armed_tame_radius, 0.0, TAU, 112, tame_ring_color, 4.0, true)

func _iter_allied_players() -> Array[Node2D]:
	var players: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("player"):
		if node == null or not is_instance_valid(node):
			continue
		var player_node := node as Node2D
		if player_node == null:
			continue
		if not node.has_method("get_team") or node.get_team() != &"player":
			continue
		players.append(player_node)
	return players

func _iter_allied_summons() -> Array[Node2D]:
	var summons: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("friendly_summon"):
		if node == null or not is_instance_valid(node):
			continue
		var summon_node := node as Node2D
		if summon_node == null:
			continue
		if not node.has_method("get_team") or node.get_team() != &"player":
			continue
		summons.append(summon_node)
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
	var summon_kind := _get_mage_special_summon_kind()
	if summon_kind == &"slime":
		var slime_instance := FRIENDLY_SLIME_SCENE.instantiate()
		var slime := slime_instance as Node2D
		if slime == null:
			return
		slime.set_script(FRIENDLY_SLIME_SCRIPT)
		var slime_spawn_direction := (target.global_position - global_position).normalized()
		if slime_spawn_direction.length_squared() <= 0.0001:
			slime_spawn_direction = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
		slime.global_position = global_position + (slime_spawn_direction * 22.0)
		current_scene.add_child(slime)
		if slime.has_method("configure_friendly_slime"):
			slime.configure_friendly_slime(self, level, _mage_special_summons.size(), 1, &"mage_special")
		_mage_special_summons.append(slime)
	else:
		_spawn_mage_special_wildlife(current_scene, target, summon_kind)
	_mage_special_summon_cooldown_until = now + MAGE_SPECIAL_SUMMON_COOLDOWN

func _get_mage_special_summon_kind() -> StringName:
	var options: Array[StringName] = [&"slime"]
	if level >= 20:
		options.append(&"fox")
	if level >= 1000:
		options.append(&"deer")
	if level >= 1000000:
		options.append(&"turkey")
	return options[randi() % options.size()]

func _spawn_mage_special_wildlife(current_scene: Node, target: Node2D, kind_value: StringName) -> void:
	if FRIENDLY_WILDLIFE_SCENE == null or current_scene == null:
		return
	var wildlife_instance := FRIENDLY_WILDLIFE_SCENE.instantiate()
	var wildlife := wildlife_instance as Node2D
	if wildlife == null:
		return
	var spawn_direction := (target.global_position - global_position).normalized()
	if spawn_direction.length_squared() <= 0.0001:
		spawn_direction = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
	wildlife.global_position = global_position + (spawn_direction * 26.0)
	current_scene.add_child(wildlife)
	if wildlife.has_method("configure_animal"):
		wildlife.call("configure_animal", kind_value, self)
	if wildlife.has_method("become_friendly"):
		wildlife.call("become_friendly", self, kind_value == &"fox")
	_mage_special_summons.append(wildlife)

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

func process_active_attack_hits(force_tick: bool = false) -> void:
	if not attack_window_open:
		return
	if not _is_class("healer"):
		_apply_attack_hits()
		return
	var now := Time.get_ticks_msec() / 1000.0
	if _healer_attack_next_tick_at < 0.0:
		_healer_attack_next_tick_at = now
	if not force_tick and now + 0.0001 < _healer_attack_next_tick_at:
		return
	_attacked_in_swing.clear()
	_apply_attack_hits()
	_healer_attack_next_tick_at = now + HEALER_ATTACK_TICK_INTERVAL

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
	# Wraith Fog is offensive: each enemy can be struck ten times while this
	# particular fog activation lasts. Afterwards it remains protected until the
	# player leaves the fog, preventing an infinite paused-world damage loop.
	if _bracelet_power_active:
		var fog_hits := int(_bracelet_fog_hits_by_target.get(target_id, 0))
		if fog_hits >= BRACELET_FOG_HITS_PER_TARGET:
			return

	var payload := make_damage_payload(target, ATTACK_BONUS_DAMAGE, 0.0)
	_apply_healer_attack_damage_bonus(payload)
	if _equipped_pet_id == DEER_PET_ID:
		_deer_pet_toss_hits += 1
		var now := Time.get_ticks_msec() / 1000.0
		if _deer_pet_toss_hits >= DEER_PET_TOSS_HIT_COUNT and now >= _deer_pet_toss_cooldown_until:
			_deer_pet_toss_hits = 0
			_deer_pet_toss_cooldown_until = now + DEER_PET_TOSS_COOLDOWN
			payload["base_damage"] = _clamp_positive_combat_int(float(int(payload.get("base_damage", 1))) * DEER_PET_TOSS_DAMAGE_MULTIPLIER, 1)
			payload["knockback"] = 220.0
	var dealt: int = _apply_damage_payload_with_ferocity_and_get_dealt(target, payload)
	_apply_healer_attack_self_heal(dealt)
	if _bracelet_power_active:
		_bracelet_fog_hits_by_target[target_id] = int(_bracelet_fog_hits_by_target.get(target_id, 0)) + 1
	_attacked_in_swing[target_id] = true

func _apply_healer_attack_damage_bonus(payload: Dictionary) -> void:
	if not _is_class("healer"):
		return
	var base_damage := _coerce_combat_int(payload.get("base_damage", 1), 1)
	payload["base_damage"] = _clamp_positive_combat_int(float(base_damage) * HEALER_ATTACK_DAMAGE_MULTIPLIER, 1)

func _apply_healer_attack_self_heal(dealt_damage: int) -> void:
	if not _is_class("healer"):
		return
	if dealt_damage <= 0:
		return
	var heal_amount := maxi(1, int(round(float(dealt_damage) * HEALER_ATTACK_SELF_HEAL_RATIO)))
	heal(heal_amount)

func _input(event: InputEvent) -> void:
	if _controls_waiting_action != &"":
		if _handle_controls_rebind_capture(event):
			get_viewport().set_input_as_handled()
		return

	if _skill_tree_open and _handle_skill_tree_navigation_input(event):
		get_viewport().set_input_as_handled()
		return

	if _difficulty_prompt_open:
		return

	if _core_stage_prompt_active:
		var advance := false
		if event is InputEventKey:
			var core_key_event := event as InputEventKey
			advance = core_key_event.pressed and not core_key_event.echo
		elif event is InputEventMouseButton:
			var core_mouse_event := event as InputEventMouseButton
			advance = core_mouse_event.pressed
		if advance and _core_stage_prompt_can_advance:
			_advance_core_stage_prompt()
			get_viewport().set_input_as_handled()
			return

	if _tutorial_prompt_active:
		if event is InputEventScreenTouch:
			var touch_event := event as InputEventScreenTouch
			if touch_event.pressed:
				_tutorial_swipe_start = touch_event.position
				_tutorial_swipe_tracking = true
				get_viewport().set_input_as_handled()
				return
			if _tutorial_swipe_tracking:
				var swipe_delta := touch_event.position - _tutorial_swipe_start
				_tutorial_swipe_tracking = false
				if _tutorial_prompt_is_core_mechanics and absf(swipe_delta.x) >= 64.0 and absf(swipe_delta.x) > absf(swipe_delta.y):
					# Requested mobile convention: swipe right advances, swipe left returns.
					_navigate_core_mechanics_tutorial(swipe_delta.x > 0.0)
					get_viewport().set_input_as_handled()
					return
				if _tutorial_prompt_can_close:
					_dismiss_tutorial_prompt()
					get_viewport().set_input_as_handled()
					return
			get_viewport().set_input_as_handled()
			return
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
		if global_key_event.pressed and not global_key_event.echo and global_key_event.keycode == KEY_C:
			if _crafting_menu_open:
				_close_crafting_menu()
				get_viewport().set_input_as_handled()
				return
			if _can_accept_world_input():
				request_crafting_menu()
				get_viewport().set_input_as_handled()
				return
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

	if _handle_quick_select_input(event):
		get_viewport().set_input_as_handled()
		return

	if not _is_pressed_non_echo_input(event):
		return

	if not _has_modal_menu_open() and _try_activate_double_tap_sprint(event):
		get_viewport().set_input_as_handled()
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
		if _try_use_quick_selected_item_from_attack_hotkey():
			get_viewport().set_input_as_handled()
			return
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

	if event.is_action_pressed(&"place_torch") and not _has_modal_menu_open():
		_try_place_torch()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"domain_orb") and not _has_modal_menu_open():
		_try_use_domain_orb()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"bracelet_power") and not _has_modal_menu_open():
		_toggle_bracelet_power()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_close"):
		if _creator_support_menu_open:
			_close_creator_support_menu()
			get_viewport().set_input_as_handled()
			return
		if _swordsmaster_trade_open:
			_close_swordsmaster_trade_menu()
			get_viewport().set_input_as_handled()
			return
		if _game_system_menu_open:
			_close_game_system_menu()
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
		if _warp_menu_open:
			_close_warp_menu()
			get_viewport().set_input_as_handled()
			return
		if _inventory_menu_open:
			_close_inventory_menu()
			get_viewport().set_input_as_handled()
			return
		if _crafting_menu_open:
			_close_crafting_menu()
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
		if _pause_menu_open:
			_close_pause_menu()
			get_viewport().set_input_as_handled()
			return
		_open_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_skill_tree"):
		if _swordsmaster_trade_open:
			_close_swordsmaster_trade_menu()
		if _game_system_menu_open:
			_close_game_system_menu()
		if _settings_menu_open:
			_close_settings_menu()
		if _warp_menu_open:
			_close_warp_menu()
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
		if _game_system_menu_open:
			_close_game_system_menu()
		if _settings_menu_open:
			_close_settings_menu()
		if _warp_menu_open:
			_close_warp_menu()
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
		if _game_system_menu_open:
			_close_game_system_menu()
		if _settings_menu_open:
			_close_settings_menu()
		if _warp_menu_open:
			_close_warp_menu()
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
		if _game_system_menu_open:
			_close_game_system_menu()
		if _tutorial_menu_open:
			_close_tutorial_menu()
		if _skill_tree_open:
			_close_skill_tree()
		if _slayer_menu_open:
			_close_slayer_menu()
		if _inventory_menu_open:
			_close_inventory_menu()
		if _pause_menu_open:
			_close_pause_menu()
		if _warp_menu_open:
			_close_warp_menu()
		if _settings_menu_open:
			_close_settings_menu()
		else:
			_open_settings_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_tutorial"):
		if _swordsmaster_trade_open:
			_close_swordsmaster_trade_menu()
		if _game_system_menu_open:
			_close_game_system_menu()
		if _settings_menu_open:
			_close_settings_menu()
		if _warp_menu_open:
			_close_warp_menu()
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

	if _skill_tree_open and event is InputEventKey:
		var skill_tree_key := event as InputEventKey
		if skill_tree_key.pressed and not skill_tree_key.echo:
			if skill_tree_key.keycode == KEY_R:
				_center_skill_tree_view()
				get_viewport().set_input_as_handled()
				return
			var keyboard_pan := Vector2.ZERO
			match skill_tree_key.keycode:
				KEY_LEFT:
					keyboard_pan.x = -120.0
				KEY_RIGHT:
					keyboard_pan.x = 120.0
				KEY_UP:
					keyboard_pan.y = -120.0
				KEY_DOWN:
					keyboard_pan.y = 120.0
			if keyboard_pan != Vector2.ZERO and _skill_tree_scroll != null:
				_skill_tree_scroll.scroll_horizontal = maxi(0, _skill_tree_scroll.scroll_horizontal + int(keyboard_pan.x))
				_skill_tree_scroll.scroll_vertical = maxi(0, _skill_tree_scroll.scroll_vertical + int(keyboard_pan.y))
				_sync_skill_tree_pan_position()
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


func _try_activate_double_tap_sprint(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var now := Time.get_ticks_msec() / 1000.0
	for action in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		if not event.is_action_pressed(action):
			continue
		var previous_tap := float(_last_direction_tap_times.get(action, -10.0))
		_last_direction_tap_times[action] = now
		if now - previous_tap <= SPRINT_DOUBLE_TAP_WINDOW:
			_double_tap_sprint_action = action
			return true
	return false

func _get_player_anim_sprite() -> AnimatedSprite2D:
	return get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

func _capture_classic_player_design() -> void:
	var anim := _get_player_anim_sprite()
	if anim == null or _classic_player_sprite_frames != null:
		return
	_classic_player_sprite_frames = anim.sprite_frames
	_classic_player_sprite_scale = anim.scale
	_classic_player_sprite_offset = anim.offset
	_classic_player_texture_filter = int(anim.texture_filter)

func _apply_class_player_design() -> void:
	var anim := _get_player_anim_sprite()
	if anim == null:
		return
	var bracelet_frames: SpriteFrames = null
	if has_bracelet_of_devastation_equipped():
		bracelet_frames = _get_bracelet_power_sprite_frames() if _bracelet_power_active else _get_bracelet_player_sprite_frames()
	if bracelet_frames != null:
		anim.sprite_frames = bracelet_frames
		anim.scale = _classic_player_sprite_scale
		anim.offset = _classic_player_sprite_offset
		anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	elif global.player_design_mode == global.PLAYER_DESIGN_CLASSIC and _classic_player_sprite_frames != null:
		anim.sprite_frames = _classic_player_sprite_frames
		anim.scale = _classic_player_sprite_scale
		anim.offset = _classic_player_sprite_offset
		anim.texture_filter = _classic_player_texture_filter
	else:
		anim.sprite_frames = CLASS_PLAYER_DESIGNS.build_sprite_frames(player_class_id)
		var design_scale: float = CLASS_PLAYER_DESIGNS.get_visual_scale(player_class_id)
		anim.scale = Vector2.ONE * design_scale
		anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		anim.offset = Vector2.ZERO
	anim.centered = true
	if is_lore_awakening_active():
		anim.scale *= LORE_AWAKENING_VISUAL_SCALE

func _get_bracelet_player_sprite_frames() -> SpriteFrames:
	if _bracelet_player_sprite_frames != null:
		return _bracelet_player_sprite_frames
	if _classic_player_sprite_frames == null:
		return null
	var bracelet_frames := _classic_player_sprite_frames.duplicate(true) as SpriteFrames
	if bracelet_frames == null:
		return null
	for animation_name in bracelet_frames.get_animation_names():
		for frame_index in range(bracelet_frames.get_frame_count(animation_name)):
			var frame_texture := bracelet_frames.get_frame_texture(animation_name, frame_index)
			if frame_texture is AtlasTexture:
				(frame_texture as AtlasTexture).atlas = PLAYER_BRACELET_REDESIGN_SHEET
	_bracelet_player_sprite_frames = bracelet_frames
	return _bracelet_player_sprite_frames

func _get_bracelet_power_sprite_frames() -> SpriteFrames:
	if _bracelet_power_sprite_frames != null:
		return _bracelet_power_sprite_frames
	var base_frames := _get_bracelet_player_sprite_frames()
	if base_frames == null:
		return null
	var power_frames := base_frames.duplicate(true) as SpriteFrames
	if power_frames == null:
		return null
	for animation_name in power_frames.get_animation_names():
		for frame_index in range(power_frames.get_frame_count(animation_name)):
			var frame_texture := power_frames.get_frame_texture(animation_name, frame_index)
			if frame_texture is AtlasTexture:
				(frame_texture as AtlasTexture).atlas = PLAYER_BRACELET_POWER_SHEET
	_bracelet_power_sprite_frames = power_frames
	return _bracelet_power_sprite_frames

func is_lore_awakening_active() -> bool:
	return _lore_awakened and global.player_design_mode == global.PLAYER_DESIGN_LORE

func activate_lore_awakening(boss_name: String, phase_value: int) -> bool:
	if global.player_design_mode != global.PLAYER_DESIGN_LORE:
		return false
	var normalized_phase := maxi(2, phase_value)
	if _lore_awakened and _lore_awakening_boss == boss_name and normalized_phase <= _lore_awakening_phase:
		return false
	_lore_awakened = true
	_lore_awakening_boss = boss_name
	_lore_awakening_phase = normalized_phase
	_apply_class_player_design()
	_refresh_skill_derived_stats()
	current_health = current_max_health
	current_mana = _get_effective_max_mana()
	queue_redraw()
	_update_hud_stats()
	if _feedback_label != null:
		_feedback_label.text = "LORE AWAKENING — %s PHASE %d" % [boss_name.to_upper(), normalized_phase]
	return true

func clear_lore_awakening() -> void:
	if not _lore_awakened:
		return
	_lore_awakened = false
	_lore_awakening_boss = ""
	_lore_awakening_phase = 0
	_apply_class_player_design()
	_refresh_skill_derived_stats()
	queue_redraw()

func _get_player_sprite_alignment_offset(anim: AnimatedSprite2D) -> Vector2:
	if anim == null:
		return Vector2.ZERO
	var offset := sprite_visual_offset
	if not _is_class("healer"):
		return offset
	match String(anim.animation):
		"healer_back_attack":
			offset += healer_back_attack_sprite_offset
		"healer_front_attack":
			offset += healer_front_attack_sprite_offset
		"healer_side_attack":
			offset += healer_side_attack_sprite_offset
	return offset

func _apply_player_sprite_alignment() -> void:
	var anim := _get_player_anim_sprite()
	if anim == null:
		return
	anim.position = _player_sprite_base_position + _get_player_sprite_alignment_offset(anim)

func _play_player_animation_candidates(candidates: Array[String], flip_h: bool, speed_scale: float) -> void:
	var anim := _get_player_anim_sprite()
	if anim == null or anim.sprite_frames == null:
		return
	anim.flip_h = flip_h
	anim.speed_scale = speed_scale
	for candidate in candidates:
		if anim.sprite_frames.has_animation(StringName(candidate)):
			anim.play(StringName(candidate))
			_apply_player_sprite_alignment()
			return

func _on_player_sprite_animation_changed() -> void:
	_apply_player_sprite_alignment()

func _get_idle_animation_candidates(direction: String) -> Array[String]:
	if has_bracelet_of_devastation_equipped():
		match direction:
			"side":
				return ["side_idle"]
			"back":
				return ["back_idle"]
			_:
				return ["front_idle"]
	var candidates: Array[String] = []
	match direction:
		"side":
			if _is_class("healer"):
				candidates = [
					"healer_side_idle",
					"Healer_side_idle",
					"healer_side_Idle",
					"Healer_side_Idle",
					"healer_idle",
					"Healer_idle",
					"side_idle",
				]
			else:
				candidates = ["side_idle"]
		"back":
			if _is_class("healer"):
				candidates = [
					"healer_back_idle",
					"Healer_back_idle",
					"healer_back_Idle",
					"Healer_back_Idle",
					"healer_idle",
					"Healer_idle",
					"back_idle",
				]
			else:
				candidates = ["back_idle"]
		_:
			if _is_class("healer"):
				candidates = [
					"healer_front_idle",
					"Healer_front_idle",
					"healer_front_Idle",
					"Healer_front_Idle",
					"healer_idle",
					"Healer_idle",
					"front_idle",
				]
			else:
				candidates = ["front_idle"]
	return candidates

func _get_walk_animation_candidates(direction: String) -> Array[String]:
	if has_bracelet_of_devastation_equipped():
		match direction:
			"side":
				return ["side_walk"]
			"back":
				return ["back_walk"]
			_:
				return ["front_walk"]
	var candidates: Array[String] = []
	match direction:
		"side":
			if _is_class("healer"):
				candidates = [
					"healer_side_walk",
					"Healer_side_walk",
					"healer_walk",
					"Healer_walk",
					"side_walk",
				]
			else:
				candidates = ["side_walk"]
		"back":
			if _is_class("healer"):
				candidates = [
					"healer_back_walk",
					"Healer_back_walk",
					"healer_walk",
					"Healer_walk",
					"back_walk",
				]
			else:
				candidates = ["back_walk"]
		_:
			if _is_class("healer"):
				candidates = [
					"healer_front_walk",
					"Healer_front_walk",
					"healer_walk",
					"Healer_walk",
					"front_walk",
				]
			else:
				candidates = ["front_walk"]
	return candidates

func _get_attack_animation_candidates(direction: String) -> Array[String]:
	if has_bracelet_of_devastation_equipped():
		match direction:
			"side":
				return ["side_attack"]
			"back":
				return ["back_attack"]
			_:
				return ["front_attack"]
	var candidates: Array[String] = []
	var taro_sword_equipped := String(equipped_items.get("weapon", "")) == "taro_sword" and not _is_class("healer")
	match direction:
		"side":
			if taro_sword_equipped:
				candidates = ["Taro_sword_side", "taro_sword_side", "side_attack"]
			elif _is_class("healer"):
				candidates = [
					"healer_side_attack",
					"Healer_side_attack",
					"healer_attack",
					"Healer_attack",
					"side_attack",
				]
			else:
				candidates = ["side_attack"]
		"back":
			if taro_sword_equipped:
				candidates = ["Taro_sword_back", "taro_sword_back", "back_attack"]
			elif _is_class("healer"):
				candidates = [
					"healer_back_attack",
					"Healer_back_attack",
					"healer_attack",
					"Healer_attack",
					"back_attack",
				]
			else:
				candidates = ["back_attack"]
		_:
			if taro_sword_equipped:
				candidates = ["Taro_sword_front", "taro_sword_front", "front_attack"]
			elif _is_class("healer"):
				candidates = [
					"healer_front_attack",
					"Healer_front_attack",
					"healer_attack",
					"Healer_attack",
					"front_attack",
				]
			else:
				candidates = ["front_attack"]
	return candidates

func _play_anim(movement: int) -> void:
	if current_dir == "right":
		_play_player_animation_candidates(_get_walk_animation_candidates("side") if movement == 1 else _get_idle_animation_candidates("side"), false, 1.0)
	elif current_dir == "left":
		_play_player_animation_candidates(_get_walk_animation_candidates("side") if movement == 1 else _get_idle_animation_candidates("side"), true, 1.0)
	elif current_dir == "down":
		_play_player_animation_candidates(_get_walk_animation_candidates("front") if movement == 1 else _get_idle_animation_candidates("front"), false, 1.0)
	else:
		_play_player_animation_candidates(_get_walk_animation_candidates("back") if movement == 1 else _get_idle_animation_candidates("back"), false, 1.0)

func _play_attack_anim() -> void:
	if current_dir == "right":
		_play_player_animation_candidates(_get_attack_animation_candidates("side"), false, _get_effective_attack_speed_multiplier())
	elif current_dir == "left":
		_play_player_animation_candidates(_get_attack_animation_candidates("side"), true, _get_effective_attack_speed_multiplier())
	elif current_dir == "down":
		_play_player_animation_candidates(_get_attack_animation_candidates("front"), false, _get_effective_attack_speed_multiplier())
	else:
		_play_player_animation_candidates(_get_attack_animation_candidates("back"), false, _get_effective_attack_speed_multiplier())

func _on_dash_duration_timeout() -> void:
	is_dashing = false
	dash_velocity = Vector2.ZERO

func _on_dash_cooldown_timeout() -> void:
	can_dash = true

func _on_attack_window_timeout() -> void:
	attack_window_open = false
	attack_in_progress = false
	_healer_attack_next_tick_at = -1.0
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

func _update_big_heal_potion_regen(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_big_heal_potion_regen_expires = _big_heal_potion_regen_expires.filter(func(expires_at: float): return expires_at > now)
	if _big_heal_potion_regen_expires.is_empty():
		_big_heal_potion_regen_tick_accumulator = 0.0
		return
	_big_heal_potion_regen_tick_accumulator += delta
	while _big_heal_potion_regen_tick_accumulator >= BIG_HEAL_POTION_REGEN_TICK_INTERVAL:
		_big_heal_potion_regen_tick_accumulator -= BIG_HEAL_POTION_REGEN_TICK_INTERVAL
		if not alive or current_health <= 0:
			continue
		var stack_count := mini(_big_heal_potion_regen_expires.size(), BIG_HEAL_POTION_REGEN_MAX_STACKS)
		var heal_amount := maxi(1, int(round(float(current_max_health) * BIG_HEAL_POTION_REGEN_RATIO_PER_STACK * float(stack_count))))
		heal(heal_amount)

func _apply_big_heal_potion_regen_stack() -> int:
	var now := Time.get_ticks_msec() / 1000.0
	_big_heal_potion_regen_expires = _big_heal_potion_regen_expires.filter(func(expires_at: float): return expires_at > now)
	if _big_heal_potion_regen_expires.size() >= BIG_HEAL_POTION_REGEN_MAX_STACKS:
		_big_heal_potion_regen_expires.sort()
		_big_heal_potion_regen_expires.remove_at(0)
	_big_heal_potion_regen_expires.append(now + BIG_HEAL_POTION_REGEN_DURATION)
	return mini(_big_heal_potion_regen_expires.size(), BIG_HEAL_POTION_REGEN_MAX_STACKS)

func _is_deer_cooking_active() -> bool:
	return _deer_cook_finish_at > (Time.get_ticks_msec() / 1000.0)

func _get_deer_cook_remaining() -> float:
	if not _is_deer_cooking_active():
		return 0.0
	return maxf(0.0, _deer_cook_finish_at - (Time.get_ticks_msec() / 1000.0))

func _start_deer_cooking(batch_count: int = 1) -> void:
	_deer_cook_batch_count = maxi(1, batch_count)
	_deer_cook_finish_at = (Time.get_ticks_msec() / 1000.0) + DEER_MEAT_COOK_DURATION
	_save_persistent_state()
	if _inventory_menu_open:
		_update_inventory_ui()

func _update_deer_cooking() -> void:
	if _deer_cook_finish_at <= 0.0:
		return
	if _is_deer_cooking_active():
		if _inventory_menu_open and _inventory_selected_index >= 0:
			var selected_item_id := ""
			if _inventory_page == INVENTORY_PAGE_SHOP:
				if _inventory_selected_index < _inventory_shop_item_ids.size():
					selected_item_id = String(_inventory_shop_item_ids[_inventory_selected_index])
			elif _inventory_page == INVENTORY_PAGE_RNG:
				if _inventory_selected_index < _inventory_rng_item_ids.size():
					selected_item_id = String(_inventory_rng_item_ids[_inventory_selected_index])
			elif _inventory_page == INVENTORY_PAGE_PETS:
				if _inventory_selected_index < _inventory_pet_entries.size():
					selected_item_id = String(_inventory_pet_entries[_inventory_selected_index].get("id", ""))
			elif _inventory_selected_index < _inventory_view_indices.size():
				selected_item_id = String(inventory_items[_inventory_view_indices[_inventory_selected_index]].get("id", ""))
			if selected_item_id == "deer_meat":
				_update_inventory_ui()
		return
	var cooked_count := maxi(1, _deer_cook_batch_count)
	_deer_cook_finish_at = -1.0
	_deer_cook_batch_count = 0
	add_inventory_loot("cooked_deer", cooked_count, false)
	_save_persistent_state()
	if _inventory_menu_open:
		_update_inventory_ui()
	if _feedback_label != null:
		_feedback_label.text = "Cooked Deer x%d is ready" % cooked_count

func _on_died(_killer: Node) -> void:
	if await _try_slime_ring_revive():
		return
	if _death_cutscene_active:
		return
	_drowned_in_caryptis = _drowned_in_caryptis or _boat_mode
	if global.slime_slayer_in_progress or global.slime_slayer_pending_spawn:
		global.fail_slime_slayer_run()
	_death_cutscene_active = true
	if _skill_tree_open:
		_close_skill_tree()
	if _slayer_menu_open:
		_close_slayer_menu()
	if _inventory_menu_open:
		_close_inventory_menu()
	if _pause_menu_open:
		_close_pause_menu()
	if _settings_menu_open:
		_close_settings_menu()
	if _warp_menu_open:
		_close_warp_menu()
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
	if _drowned_in_caryptis:
		cutscene.death_message = "You died by the same stuff, that people drink"
	_death_cutscene = cutscene
	if cutscene.has_signal("finished"):
		cutscene.finished.connect(_on_death_cutscene_finished)
	get_tree().root.add_child(cutscene)

func _try_slime_ring_revive() -> bool:
	if _system_forced_death_active:
		return false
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
		global.queue_tutorial_text("You died by the same stuff, that people drink" if _drowned_in_caryptis else "You died, but if your dead, how can you read this!?")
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
	# Menus and HUD must always draw above touch controls and world shaders.
	_hud_root.layer = 10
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
	_setup_top_right_hud()

	_hud_panel = PanelContainer.new()
	_hud_root.add_child(_hud_panel)
	# The ornamental pixel frame is the HUD's only container; do not place a dark box behind it.
	_hud_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	var frame := MarginContainer.new()
	# Keep all labels inside the ornamental status frame rather than on its rails.
	frame.add_theme_constant_override("margin_left", 50)
	frame.add_theme_constant_override("margin_right", 50)
	frame.add_theme_constant_override("margin_top", 27)
	frame.add_theme_constant_override("margin_bottom", 27)
	_hud_panel.add_child(frame)
	_decorate_pixel_panel(_hud_panel, Color.WHITE, "status")
	var liquid_glass := ColorRect.new()
	liquid_glass.name = "LiquidGlassBackdrop"
	liquid_glass.anchor_right = 1.0
	liquid_glass.anchor_bottom = 1.0
	liquid_glass.offset_left = 42.0
	liquid_glass.offset_top = 31.0
	liquid_glass.offset_right = -42.0
	liquid_glass.offset_bottom = -31.0
	liquid_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var liquid_glass_material := ShaderMaterial.new()
	liquid_glass_material.shader = HUD_LIQUID_GLASS_SHADER
	liquid_glass.material = liquid_glass_material
	_hud_panel.add_child(liquid_glass)
	# Keep the glass above the transparent center but below the HUD content.
	_hud_panel.move_child(liquid_glass, 2)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	frame.add_child(vbox)

	var level_row := HBoxContainer.new()
	level_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_row.add_theme_constant_override("separation", 8)
	vbox.add_child(level_row)

	_level_label = Label.new()
	_level_label.clip_text = true
	_level_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_label.custom_minimum_size = Vector2(0, 24)
	_level_label.add_theme_font_size_override("font_size", 11)
	_level_label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
	level_row.add_child(_level_label)

	var xp_widget := VBoxContainer.new()
	xp_widget.custom_minimum_size = Vector2(104, 24)
	xp_widget.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_widget.add_theme_constant_override("separation", 1)
	level_row.add_child(xp_widget)
	_xp_text_label = Label.new()
	_xp_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_xp_text_label.clip_text = true
	_xp_text_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_xp_text_label.custom_minimum_size = Vector2(104, 10)
	_xp_text_label.add_theme_font_size_override("font_size", 7)
	_xp_text_label.add_theme_color_override("font_color", Color(0.78, 0.94, 0.72, 1.0))
	xp_widget.add_child(_xp_text_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.name = "ExperienceBar"
	_xp_bar.show_percentage = false
	_xp_bar.custom_minimum_size = Vector2(104, 7)
	_xp_bar.tooltip_text = "Experience to next level"
	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.035, 0.09, 0.055, 0.92)
	xp_bg.border_color = Color(0.43, 0.36, 0.16, 0.96)
	xp_bg.set_border_width_all(1)
	_xp_bar.add_theme_stylebox_override("background", xp_bg)
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color(0.27, 0.84, 0.36, 1.0)
	xp_fill.border_color = Color(0.65, 1.0, 0.55, 0.88)
	xp_fill.set_border_width_all(1)
	_xp_bar.add_theme_stylebox_override("fill", xp_fill)
	xp_widget.add_child(_xp_bar)

	var hp_row := HBoxContainer.new()
	hp_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_theme_constant_override("separation", 6)
	vbox.add_child(hp_row)

	var hp_tag := Label.new()
	hp_tag.text = "HP"
	hp_tag.custom_minimum_size = Vector2(22, 0)
	hp_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_tag.add_theme_font_size_override("font_size", 10)
	hp_tag.add_theme_color_override("font_color", Color(0.97, 0.76, 0.76, 0.98))
	hp_row.add_child(hp_tag)

	_hp_bar = ProgressBar.new()
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(126, 9)
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.11, 0.05, 0.06, 0.96)
	hp_bg.set_corner_radius_all(0)
	hp_bg.set_border_width_all(2)
	hp_bg.border_color = Color(0.42, 0.18, 0.20, 0.84)
	_hp_bar.add_theme_stylebox_override("background", hp_bg)
	_register_ui_style(
		hp_bg,
		Color(0.11, 0.05, 0.06, 0.96),
		Color(0.14, 0.06, 0.07, 0.96),
		Color(0.42, 0.18, 0.20, 0.84),
		Color(0.50, 0.22, 0.24, 0.88)
	)
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.89, 0.18, 0.22, 1.0)
	hp_fill.set_corner_radius_all(0)
	_hp_bar.add_theme_stylebox_override("fill", hp_fill)
	_register_ui_style(
		hp_fill,
		Color(0.89, 0.18, 0.22, 1.0),
		Color(0.95, 0.24, 0.28, 1.0),
		Color(0.89, 0.18, 0.22, 1.0),
		Color(0.95, 0.24, 0.28, 1.0)
	)
	hp_row.add_child(_hp_bar)
	_ancient_monster_ring_hud_icon = TextureRect.new()
	_ancient_monster_ring_hud_icon.name = "AncientMonsterRingStatus"
	_ancient_monster_ring_hud_icon.custom_minimum_size = Vector2(20, 20)
	_ancient_monster_ring_hud_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ancient_monster_ring_hud_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ancient_monster_ring_hud_icon.mouse_filter = Control.MOUSE_FILTER_PASS
	_ancient_monster_ring_hud_icon.tooltip_text = "Monster Ring active"
	_ancient_monster_ring_hud_icon.visible = false
	hp_row.add_child(_ancient_monster_ring_hud_icon)

	var stamina_row := HBoxContainer.new()
	stamina_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stamina_row.add_theme_constant_override("separation", 6)
	vbox.add_child(stamina_row)

	var stamina_tag := Label.new()
	stamina_tag.text = "STA"
	stamina_tag.custom_minimum_size = Vector2(22, 0)
	stamina_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamina_tag.add_theme_font_size_override("font_size", 10)
	stamina_tag.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62, 0.98))
	stamina_row.add_child(stamina_tag)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stamina_bar.show_percentage = false
	_stamina_bar.custom_minimum_size = Vector2(126, 9)
	var stamina_bg := StyleBoxFlat.new()
	stamina_bg.bg_color = Color(0.10, 0.10, 0.08, 0.96)
	stamina_bg.set_corner_radius_all(0)
	stamina_bg.set_border_width_all(2)
	stamina_bg.border_color = Color(0.50, 0.41, 0.22, 0.82)
	_stamina_bar.add_theme_stylebox_override("background", stamina_bg)
	_register_ui_style(
		stamina_bg,
		Color(0.10, 0.10, 0.08, 0.96),
		Color(0.12, 0.12, 0.09, 0.96),
		Color(0.50, 0.41, 0.22, 0.82),
		Color(0.58, 0.48, 0.26, 0.86)
	)
	var stamina_fill := StyleBoxFlat.new()
	stamina_fill.bg_color = Color(0.90, 0.69, 0.20, 1.0)
	stamina_fill.set_corner_radius_all(0)
	_stamina_bar.add_theme_stylebox_override("fill", stamina_fill)
	_register_ui_style(
		stamina_fill,
		Color(0.90, 0.69, 0.20, 1.0),
		Color(0.96, 0.75, 0.26, 1.0),
		Color(0.90, 0.69, 0.20, 1.0),
		Color(0.96, 0.75, 0.26, 1.0)
	)
	stamina_row.add_child(_stamina_bar)

	var mana_row := HBoxContainer.new()
	mana_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mana_row.add_theme_constant_override("separation", 6)
	vbox.add_child(mana_row)

	var mana_tag := Label.new()
	mana_tag.text = "MANA"
	mana_tag.custom_minimum_size = Vector2(38, 0)
	mana_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mana_tag.add_theme_font_size_override("font_size", 10)
	mana_tag.add_theme_color_override("font_color", Color(0.58, 0.82, 1.0, 0.98))
	mana_row.add_child(mana_tag)

	_mana_bar = ProgressBar.new()
	_mana_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mana_bar.show_percentage = false
	_mana_bar.custom_minimum_size = Vector2(126, 9)
	var mana_bg := StyleBoxFlat.new()
	mana_bg.bg_color = Color(0.06, 0.08, 0.12, 0.96)
	mana_bg.set_corner_radius_all(0)
	mana_bg.set_border_width_all(2)
	mana_bg.border_color = Color(0.20, 0.34, 0.56, 0.82)
	_mana_bar.add_theme_stylebox_override("background", mana_bg)
	_register_ui_style(
		mana_bg,
		Color(0.06, 0.08, 0.12, 0.96),
		Color(0.08, 0.10, 0.16, 0.96),
		Color(0.20, 0.34, 0.56, 0.82),
		Color(0.24, 0.40, 0.64, 0.86)
	)
	var mana_fill := StyleBoxFlat.new()
	mana_fill.bg_color = Color(0.20, 0.54, 0.98, 1.0)
	mana_fill.set_corner_radius_all(0)
	_mana_bar.add_theme_stylebox_override("fill", mana_fill)
	_register_ui_style(
		mana_fill,
		Color(0.20, 0.54, 0.98, 1.0),
		Color(0.28, 0.62, 1.0, 1.0),
		Color(0.20, 0.54, 0.98, 1.0),
		Color(0.28, 0.62, 1.0, 1.0)
	)
	mana_row.add_child(_mana_bar)

	var info_row := HBoxContainer.new()
	info_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_row.add_theme_constant_override("separation", 8)
	vbox.add_child(info_row)

	_hp_label = Label.new()
	_hp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_label.custom_minimum_size = Vector2(94, 22)
	_hp_label.clip_text = true
	_hp_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_label.add_theme_font_size_override("font_size", 9)
	_hp_label.add_theme_color_override("font_color", Color(0.84, 0.90, 0.84, 0.92))
	info_row.add_child(_hp_label)

	_class_skill_button = Button.new()
	_class_skill_button.text = "Skill"
	_class_skill_button.custom_minimum_size = Vector2(126, 24)
	var class_btn_style := StyleBoxFlat.new()
	class_btn_style.bg_color = Color(0.13, 0.20, 0.15, 0.88)
	class_btn_style.border_color = Color(0.56, 0.44, 0.31, 0.72)
	class_btn_style.set_border_width_all(2)
	class_btn_style.set_corner_radius_all(1)
	_class_skill_button.add_theme_stylebox_override("normal", class_btn_style)
	_class_skill_button.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
	_class_skill_button.add_theme_font_size_override("font_size", 10)
	_class_skill_button.pressed.connect(_trigger_class_skill)
	info_row.add_child(_class_skill_button)

	_school_mode_hint_label = Label.new()
	_school_mode_hint_label.text = "Press \"M\" for Fokus Mode"
	_school_mode_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_school_mode_hint_label.clip_text = true
	_school_mode_hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_school_mode_hint_label.add_theme_font_size_override("font_size", 7)
	_school_mode_hint_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96, 0.56))
	vbox.add_child(_school_mode_hint_label)

	_stats_label = Label.new()
	vbox.add_child(_stats_label)

	_cooldowns_label = Label.new()
	vbox.add_child(_cooldowns_label)

	_feedback_label = Label.new()
	_feedback_label.text = "Combat: Ready"
	vbox.add_child(_feedback_label)

	_clock_panel = PanelContainer.new()
	_clock_panel.name = "PixelClock"
	_hud_root.add_child(_clock_panel)
	var clock_style := StyleBoxFlat.new()
	clock_style.bg_color = Color(0.035, 0.055, 0.04, 0.94)
	clock_style.border_color = Color(0.20, 0.12, 0.07, 0.96)
	clock_style.set_corner_radius_all(1)
	clock_style.set_border_width_all(3)
	clock_style.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	clock_style.shadow_size = 5
	_clock_panel.add_theme_stylebox_override("panel", clock_style)
	_time_tinted_panel_styles.append(clock_style)
	_register_ui_style(
		clock_style,
		Color(0.035, 0.055, 0.04, 0.94),
		Color(0.055, 0.085, 0.06, 0.94),
		Color(0.20, 0.12, 0.07, 0.96),
		Color(0.27, 0.17, 0.09, 0.98)
	)
	_clock_panel.custom_minimum_size = Vector2(188, 58)

	var clock_margin := MarginContainer.new()
	clock_margin.add_theme_constant_override("margin_left", 42)
	clock_margin.add_theme_constant_override("margin_right", 18)
	clock_margin.add_theme_constant_override("margin_top", 10)
	clock_margin.add_theme_constant_override("margin_bottom", 10)
	_clock_panel.add_child(clock_margin)

	var clock_row := HBoxContainer.new()
	clock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	clock_row.add_theme_constant_override("separation", 8)
	clock_margin.add_child(clock_row)

	var clock_face_root := Control.new()
	clock_face_root.custom_minimum_size = Vector2(28, 28)
	clock_face_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_row.add_child(clock_face_root)

	var clock_icon := TextureRect.new()
	clock_icon.texture = PIXEL_CLOCK_FACE_TEXTURE
	clock_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	clock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_face_root.add_child(clock_icon)
	clock_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_clock_hands = PIXEL_CLOCK_HANDS_SCRIPT.new() as Control
	_clock_hands.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_face_root.add_child(_clock_hands)
	_clock_hands.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var clock_text_root := VBoxContainer.new()
	clock_text_root.add_theme_constant_override("separation", -2)
	clock_row.add_child(clock_text_root)

	_clock_label = Label.new()
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clock_label.add_theme_font_size_override("font_size", 17)
	_clock_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62, 1.0))
	clock_text_root.add_child(_clock_label)

	_rift_timer_label = Label.new()
	_rift_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rift_timer_label.add_theme_font_size_override("font_size", 9)
	_rift_timer_label.add_theme_color_override("font_color", Color(0.72, 0.92, 1.0, 0.95))
	clock_text_root.add_child(_rift_timer_label)
	_decorate_pixel_panel(_clock_panel, Color.WHITE, "clock")
	_update_clock_label()
	# The clock remains available to menus, but is intentionally not duplicated in the world HUD.
	_clock_panel.visible = false

	_quest_hud_panel = PanelContainer.new()
	_hud_root.add_child(_quest_hud_panel)
	var quest_hud_style := StyleBoxFlat.new()
	quest_hud_style.bg_color = Color(0.035, 0.055, 0.04, 0.92)
	quest_hud_style.border_color = Color(0.20, 0.12, 0.07, 0.96)
	quest_hud_style.set_corner_radius_all(2)
	quest_hud_style.set_border_width_all(3)
	quest_hud_style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	quest_hud_style.shadow_size = 6
	_quest_hud_panel.add_theme_stylebox_override("panel", quest_hud_style)
	_time_tinted_panel_styles.append(quest_hud_style)
	_register_ui_style(
		quest_hud_style,
		Color(0.035, 0.055, 0.04, 0.92),
		Color(0.055, 0.085, 0.06, 0.92),
		Color(0.20, 0.12, 0.07, 0.96),
		Color(0.27, 0.17, 0.09, 0.98)
	)
	_quest_hud_panel.custom_minimum_size = Vector2(360, 52)
	_quest_hud_panel.size = Vector2(360, 52)
	_quest_hud_panel.visible = VOLKLORE_ENABLED

	var quest_margin := MarginContainer.new()
	quest_margin.add_theme_constant_override("margin_left", 14)
	quest_margin.add_theme_constant_override("margin_right", 14)
	quest_margin.add_theme_constant_override("margin_top", 10)
	quest_margin.add_theme_constant_override("margin_bottom", 10)
	_quest_hud_panel.add_child(quest_margin)

	var quest_root := VBoxContainer.new()
	quest_root.add_theme_constant_override("separation", 4)
	quest_margin.add_child(quest_root)

	_quest_hud_toggle_button = Button.new()
	_quest_hud_toggle_button.text = "▸  The Volklore"
	_quest_hud_toggle_button.tooltip_text = "Open or close The Volklore.  [Right Arrow]"
	_quest_hud_toggle_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quest_hud_toggle_button.flat = true
	_quest_hud_toggle_button.custom_minimum_size = Vector2(0, 30)
	_quest_hud_toggle_button.add_theme_font_override("font", NECRON_BOOK_FONT)
	_quest_hud_toggle_button.add_theme_font_size_override("font_size", 18)
	_quest_hud_toggle_button.add_theme_color_override("font_color", Color(0.86, 0.80, 0.65, 1.0))
	_quest_hud_toggle_button.add_theme_color_override("font_hover_color", Color(0.66, 0.88, 0.54, 1.0))
	_quest_hud_toggle_button.add_theme_color_override("font_focus_color", Color(0.66, 0.88, 0.54, 1.0))
	_quest_hud_toggle_button.pressed.connect(_toggle_necron_book)
	quest_root.add_child(_quest_hud_toggle_button)

	_quest_hud_details = VBoxContainer.new()
	_quest_hud_details.visible = false
	_quest_hud_details.add_theme_constant_override("separation", 4)
	quest_root.add_child(_quest_hud_details)

	_quest_hud_title_label = Label.new()
	_quest_hud_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quest_hud_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_hud_title_label.add_theme_font_override("font", NECRON_BOOK_FONT)
	_quest_hud_title_label.add_theme_font_size_override("font_size", 13)
	_quest_hud_title_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86, 0.98))
	_quest_hud_details.add_child(_quest_hud_title_label)

	_quest_hud_description_label = Label.new()
	_quest_hud_description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quest_hud_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_hud_description_label.add_theme_font_size_override("font_size", 11)
	_quest_hud_description_label.add_theme_color_override("font_color", Color(0.72, 0.70, 0.62, 0.96))
	_quest_hud_details.add_child(_quest_hud_description_label)

	_quest_hud_progress_label = Label.new()
	_quest_hud_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quest_hud_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_hud_progress_label.add_theme_font_size_override("font_size", 12)
	_quest_hud_progress_label.add_theme_color_override("font_color", Color(0.82, 0.90, 0.98, 0.92))
	_quest_hud_details.add_child(_quest_hud_progress_label)

	_quest_hud_reward_label = Label.new()
	_quest_hud_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quest_hud_reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_hud_reward_label.add_theme_font_size_override("font_size", 12)
	_quest_hud_reward_label.add_theme_color_override("font_color", Color(0.94, 0.84, 0.56, 0.96))
	_quest_hud_details.add_child(_quest_hud_reward_label)

	_quest_hud_status_label = Label.new()
	_quest_hud_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quest_hud_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_hud_status_label.add_theme_font_size_override("font_size", 12)
	_quest_hud_status_label.add_theme_color_override("font_color", Color(0.92, 0.78, 0.62, 0.95))
	_quest_hud_details.add_child(_quest_hud_status_label)

	_floor_reward_sound_player = AudioStreamPlayer.new()
	_floor_reward_sound_player.stream = FLOOR_REWARD_GAMBLE_SOUND
	_floor_reward_sound_player.bus = "Master"
	_floor_reward_sound_player.volume_db = -6.0
	_floor_reward_sound_player.max_polyphony = 2
	_floor_reward_sound_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_floor_reward_sound_player)
	_floor_reward_fanfare_player = AudioStreamPlayer.new()
	_floor_reward_fanfare_player.stream = FLOOR_REWARD_ITEM_FANFARE
	_floor_reward_fanfare_player.bus = "Master"
	_floor_reward_fanfare_player.volume_db = -5.0
	_floor_reward_fanfare_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_floor_reward_fanfare_player)
	_sword_slash_sound_player = AudioStreamPlayer.new()
	_sword_slash_sound_player.stream = SWORD_SLASH_SOUND
	_sword_slash_sound_player.bus = "Master"
	_sword_slash_sound_player.volume_db = -7.0
	_sword_slash_sound_player.max_polyphony = 3
	_sword_slash_sound_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_sword_slash_sound_player)

	_setup_floor_reward_overlay()
	_setup_slime_army_cutscene_overlay()
	_setup_creator_support_menu()

	if global.in_rimuru_trial:
		_hud_panel.custom_minimum_size = Vector2(350, 174)
		_stats_label.visible = false
		_cooldowns_label.visible = false
		_feedback_label.visible = false
		_level_label.add_theme_font_size_override("font_size", 11)
		_hp_bar.custom_minimum_size = Vector2(126, 9)
		_stamina_bar.custom_minimum_size = Vector2(126, 9)
		_xp_bar.custom_minimum_size = Vector2(104, 7)
	else:
		_hud_panel.custom_minimum_size = Vector2(350, 174)
		_stats_label.visible = false
		_cooldowns_label.visible = false
		_feedback_label.visible = false
		_level_label.add_theme_font_size_override("font_size", 11)
		_hp_bar.custom_minimum_size = Vector2(126, 9)
		_stamina_bar.custom_minimum_size = Vector2(126, 9)
		_xp_bar.custom_minimum_size = Vector2(104, 7)

	var viewport := get_viewport()
	if viewport != null:
		var resize_call := Callable(self, "_on_viewport_resized")
		if not viewport.size_changed.is_connected(resize_call):
			viewport.size_changed.connect(resize_call)
	_on_viewport_resized()

	_setup_skill_tree_ui()
	_setup_slayer_menu_ui()
	_setup_inventory_defaults()
	_grant_inventory_item_if_missing("tree_kit")
	_grant_inventory_item_if_missing("stone_kit")
	_grant_inventory_item_if_missing("log_kit")
	_setup_quick_select_wheel()
	_setup_inventory_ui()
	_setup_crafting_ui()
	_setup_settings_menu_ui()
	_setup_game_system_menu_ui()
	_setup_warp_menu_ui()
	_setup_pause_menu_ui()
	_setup_tutorial_menu_ui()
	_setup_math_menu_ui()
	_on_viewport_resized()

	_on_health_changed(current_health, current_max_health)
	_on_xp_changed(current_xp, xp_to_next_level, level)
	_update_skill_tree_ui()
	_update_slayer_menu_ui()
	_update_inventory_ui()
	_update_stamina_bar()
	_update_mana_bar()
	_update_class_skill_button_text()
	_on_viewport_resized()
	_refresh_mouse_mode()


func _setup_top_right_hud() -> void:
	if _hud_root == null or _top_right_hud != null:
		return
	_top_right_hud = HBoxContainer.new()
	_top_right_hud.name = "TopRightActions"
	_top_right_hud.z_index = 30
	_top_right_hud.mouse_filter = Control.MOUSE_FILTER_PASS
	# Keep the coins and creator actions large enough to tap on mobile.
	_top_right_hud.add_theme_constant_override("separation", 8)
	_hud_root.add_child(_top_right_hud)

	var coins_badge := PanelContainer.new()
	coins_badge.name = "CoinsBadge"
	coins_badge.custom_minimum_size = Vector2(118, 50)
	coins_badge.tooltip_text = "Dungeon Coins"
	coins_badge.add_theme_stylebox_override("panel", _make_top_right_hud_style(Color(1.0, 0.63, 0.14, 1.0), true))
	_top_right_hud.add_child(coins_badge)
	var coins_content := HBoxContainer.new()
	coins_content.add_theme_constant_override("separation", 2)
	coins_content.alignment = BoxContainer.ALIGNMENT_CENTER
	coins_badge.add_child(coins_content)
	var coins_icon := TextureRect.new()
	coins_icon.texture = TOP_RIGHT_COINS_PIXELART
	coins_icon.custom_minimum_size = Vector2(38, 38)
	coins_icon.texture_filter = Control.TEXTURE_FILTER_NEAREST
	coins_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coins_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coins_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coins_content.add_child(coins_icon)
	_top_right_coins_label = Label.new()
	_top_right_coins_label.name = "Coins"
	_top_right_coins_label.custom_minimum_size = Vector2(68, 44)
	_top_right_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_right_coins_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_top_right_coins_label.add_theme_font_size_override("font_size", 14)
	_top_right_coins_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52, 1.0))
	_top_right_coins_label.add_theme_color_override("font_outline_color", Color(0.08, 0.045, 0.01, 1.0))
	_top_right_coins_label.add_theme_constant_override("outline_size", 2)
	coins_content.add_child(_top_right_coins_label)

	_top_right_creator_button = _make_top_right_hud_button(TOP_RIGHT_CREATOR_PIXELART, "Support a featured creator for a one-time +10% all-stats bonus.", Color(1.0, 0.20, 0.23, 1.0))
	_add_top_right_hud_caption(_top_right_creator_button, "YT")
	_top_right_creator_button.pressed.connect(_open_creator_support_menu)
	_top_right_hud.add_child(_top_right_creator_button)

	_refresh_top_right_hud()


func _make_top_right_hud_style(accent: Color, filled: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent.r * 0.24, accent.g * 0.24, accent.b * 0.24, 0.94) if filled else Color(0.025, 0.045, 0.075, 0.86)
	style.border_color = accent
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	style.corner_detail = 8
	style.content_margin_left = 7.0
	style.content_margin_right = 7.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.56)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 3)
	return style


func _make_top_right_hud_button(icon_texture: Texture2D, tooltip: String, accent: Color) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(64, 50)
	button.tooltip_text = tooltip
	button.icon = icon_texture
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 40)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var normal := _make_top_right_hud_style(accent, true)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(accent.r * 0.52, accent.g * 0.52, accent.b * 0.52, 0.98)
	hover.set_border_width_all(3)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(accent.r * 0.72, accent.g * 0.72, accent.b * 0.72, 1.0)
	pressed.shadow_size = 1
	pressed.shadow_offset = Vector2(0, 1)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	return button

func _add_top_right_hud_caption(button: Button, caption: String) -> void:
	if button == null:
		return
	var label := Label.new()
	label.text = caption
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.anchor_top = 1.0
	label.anchor_bottom = 1.0
	label.offset_top = -15.0
	label.offset_bottom = -1.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.84, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 1.0))
	label.add_theme_constant_override("outline_size", 2)
	button.add_child(label)


func _refresh_top_right_hud() -> void:
	if _top_right_coins_label != null:
		_top_right_coins_label.text = "COINS\n%d" % coins
	if _top_right_creator_button != null:
		_top_right_creator_button.tooltip_text = "Creator bonus active: +10% all stats." if creator_support_bonus_claimed else "Support a featured creator for a one-time +10% all-stats bonus."

func _show_environment_tutorial_after_first_rebirth() -> void:
	if _environment_tutorial_open or global.environment_tutorial_shown or _hud_root == null:
		return
	global.environment_tutorial_shown = true
	global.save_to_disk()
	if _settings_menu_open:
		_close_settings_menu()
	_environment_tutorial_open = true
	_environment_tutorial = REBIRTH_ENVIRONMENT_TUTORIAL_SCRIPT.new() as Control
	_environment_tutorial.z_index = 100
	_environment_tutorial.dismissed.connect(_on_environment_tutorial_dismissed)
	_hud_root.add_child(_environment_tutorial)

func _on_environment_tutorial_dismissed() -> void:
	_environment_tutorial_open = false
	_environment_tutorial = null
	_refresh_mouse_mode()


func _setup_creator_support_menu() -> void:
	if _hud_root == null or _creator_support_overlay != null:
		return
	_creator_support_overlay = ColorRect.new()
	_creator_support_overlay.name = "CreatorSupportOverlay"
	_creator_support_overlay.color = Color(0.0, 0.0, 0.0, 0.82)
	_creator_support_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_creator_support_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_creator_support_overlay.visible = false
	_creator_support_overlay.z_index = 80
	_hud_root.add_child(_creator_support_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_creator_support_overlay.add_child(center)
	_creator_support_panel = PanelContainer.new()
	_creator_support_panel.custom_minimum_size = Vector2(440, 330)
	_creator_support_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_creator_support_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_creator_support_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	center.add_child(_creator_support_panel)
	_decorate_pixel_panel(_creator_support_panel, Color(1.0, 0.92, 0.74, 1.0), "menu")

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 46)
	margin.add_theme_constant_override("margin_right", 46)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 30)
	_creator_support_panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	margin.add_child(content)

	var title := Label.new()
	title.text = "CREATOR SUPPORT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.52, 1.0))
	content.add_child(title)
	var description := Label.new()
	description.text = "First open Spotlight on Bluelight. Only then can you claim the permanent +10% bonus to all player stats. The game cannot verify an external YouTube subscription, so this is an honour-based reward."
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 13)
	description.add_theme_color_override("font_color", Color(0.85, 0.90, 1.0, 0.96))
	content.add_child(description)

	for channel_variant in CREATOR_CHANNELS:
		var channel := channel_variant as Dictionary
		var channel_name := String(channel.get("name", "YouTube Creator"))
		var channel_url := String(channel.get("url", ""))
		var channel_button := Button.new()
		channel_button.text = "OPEN  %s" % channel_name.to_upper()
		channel_button.custom_minimum_size = Vector2(0, 44)
		channel_button.add_theme_font_size_override("font_size", 14)
		channel_button.add_theme_stylebox_override("normal", _make_top_right_hud_style(Color(0.90, 0.25, 0.25, 0.96)))
		channel_button.pressed.connect(_open_creator_channel.bind(channel_url, channel_name))
		content.add_child(channel_button)

	_creator_support_status_label = Label.new()
	_creator_support_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_creator_support_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_creator_support_status_label.add_theme_font_size_override("font_size", 12)
	_creator_support_status_label.add_theme_color_override("font_color", Color(0.90, 0.83, 0.62, 0.98))
	content.add_child(_creator_support_status_label)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	_creator_support_claim_button = Button.new()
	_creator_support_claim_button.custom_minimum_size = Vector2(166, 40)
	_creator_support_claim_button.add_theme_font_size_override("font_size", 13)
	_creator_support_claim_button.add_theme_stylebox_override("normal", _make_top_right_hud_style(Color(0.36, 0.82, 0.48, 0.96)))
	_creator_support_claim_button.pressed.connect(_claim_creator_support_bonus)
	actions.add_child(_creator_support_claim_button)
	var close_button := Button.new()
	close_button.text = "BACK"
	close_button.custom_minimum_size = Vector2(94, 40)
	close_button.add_theme_font_size_override("font_size", 13)
	close_button.add_theme_stylebox_override("normal", _make_top_right_hud_style(Color(0.50, 0.58, 0.75, 0.92)))
	close_button.pressed.connect(_close_creator_support_menu)
	actions.add_child(close_button)


func request_mobile_creator_support() -> void:
	if not _has_modal_menu_open():
		_open_creator_support_menu()


func _open_creator_support_menu() -> void:
	if _creator_support_overlay == null or _has_modal_menu_open():
		return
	_creator_support_menu_open = true
	_creator_support_opened_channel = false
	_creator_support_overlay.visible = true
	_creator_support_overlay.move_to_front()
	_refresh_creator_support_menu()
	_refresh_mouse_mode()
	get_tree().paused = true


func _close_creator_support_menu() -> void:
	if _creator_support_overlay == null:
		return
	_creator_support_menu_open = false
	_creator_support_overlay.visible = false
	get_tree().paused = false
	_refresh_mouse_mode()


func _open_creator_channel(channel_url: String, channel_name: String) -> void:
	if channel_url.is_empty():
		return
	OS.shell_open(channel_url)
	_creator_support_opened_channel = true
	if _creator_support_status_label != null:
		_creator_support_status_label.text = "%s opened. Return after subscribing, then claim your bonus." % channel_name
	_refresh_creator_support_menu()


func _claim_creator_support_bonus() -> void:
	if creator_support_bonus_claimed:
		return
	if not _creator_support_opened_channel:
		if _creator_support_status_label != null:
			_creator_support_status_label.text = "Open one featured channel first."
		return
	creator_support_bonus_claimed = true
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_refresh_top_right_hud()
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "CREATOR SUPPORT — +10% ALL STATS"
	_close_creator_support_menu()


func _refresh_creator_support_menu() -> void:
	if _creator_support_status_label != null:
		if creator_support_bonus_claimed:
			_creator_support_status_label.text = "Creator Support is active: +10% all stats. Thank you!"
		elif _creator_support_opened_channel:
			_creator_support_status_label.text = "Returned from YouTube? Claim the one-time bonus below."
		else:
			_creator_support_status_label.text = "Open Spotlight on Bluelight to reveal the claim button."
	if _creator_support_claim_button != null:
		# Do not tease a locked claim action. It appears only after the featured
		# Spotlight on Bluelight link has actually been opened in this visit.
		_creator_support_claim_button.visible = creator_support_bonus_claimed or _creator_support_opened_channel
		_creator_support_claim_button.disabled = creator_support_bonus_claimed
		_creator_support_claim_button.text = "BONUS ACTIVE" if creator_support_bonus_claimed else "CLAIM +10%"


func _setup_quick_select_wheel() -> void:
	if not SHOW_QUICK_SELECT_WHEEL or _hud_root == null or _quick_select_wheel != null:
		return
	_quick_select_wheel = QUICK_SELECT_WHEEL_SCRIPT.new() as Control
	_quick_select_wheel.name = "QuickSelectWheel"
	_quick_select_wheel.size = Vector2(196.0, 126.0)
	_quick_select_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_quick_select_wheel)
	_refresh_quick_select_wheel()

func _get_quick_select_categories() -> Array[StringName]:
	return [&"potions", &"weapons", &"gear", &"pets"]

func _get_quick_select_category_labels() -> Array[String]:
	return ["Potion", "Weapon", "Gear", "Pet"]

func _get_quick_select_entries(category_id: StringName) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	match category_id:
		&"potions":
			for potion_id in [SMALL_HEAL_POTION_ID, MEDIUM_HEAL_POTION_ID, BIG_HEAL_POTION_ID, MANA_POTION_ID]:
				var potion_template := _get_inventory_item_template(potion_id)
				entries.append({
					"id": potion_id,
					"name": String(potion_template.get("name", "Potion")),
					"count": _get_inventory_item_count(potion_id),
				})
		&"weapons":
			for item in inventory_items:
				if _is_weapon_item(item) and int(item.get("count", 0)) > 0:
					entries.append({"id": String(item.get("id", "")), "name": _get_item_display_name(item), "count": int(item.get("count", 0))})
		&"gear":
			for item in inventory_items:
				if _is_accessory_item(item) and int(item.get("count", 0)) > 0:
					entries.append({"id": String(item.get("id", "")), "name": _get_item_display_name(item), "count": int(item.get("count", 0))})
		&"pets":
			for pet_entry in _get_inventory_pet_entries():
				entries.append({"id": String(pet_entry.get("id", "")), "name": String(pet_entry.get("name", "Pet")), "count": 1})
	if entries.is_empty():
		entries.append({"id": "", "name": "No item", "count": 0})
	return entries

func _get_quick_select_sprite_frame(frames: SpriteFrames, animation_name: StringName = &"default") -> Texture2D:
	if frames == null or not frames.has_animation(animation_name) or frames.get_frame_count(animation_name) <= 0:
		return null
	return frames.get_frame_texture(animation_name, 0)

func _get_quick_select_entry_icon_texture(entry: Dictionary) -> Texture2D:
	var item_id := String(entry.get("id", ""))
	var custom_icon := _get_custom_inventory_item_icon_texture(item_id)
	if custom_icon != null:
		return custom_icon
	match item_id:
		SMALL_HEAL_POTION_ID, MEDIUM_HEAL_POTION_ID, BIG_HEAL_POTION_ID:
			return _get_inventory_potion_preview_texture(item_id)
		"taro_sword":
			var item_index := _find_inventory_item_index(item_id)
			var sword_item := inventory_items[item_index] if item_index >= 0 else _get_inventory_item_template(item_id)
			return _get_inventory_taro_sword_preview_texture(sword_item)
		"slime_summon_ring":
			return _get_quick_select_sprite_frame(_get_inventory_slime_ring_preview_frames())
		DEVASTATION_BRACELET_ITEM_ID:
			return _get_quick_select_sprite_frame(_get_inventory_devastation_bracelet_preview_frames(has_bracelet_of_devastation_equipped()))
		LIFEBLOOM_PRISM_ID:
			return _get_lifebloom_prism_icon_texture()
		DOMAIN_ORB_ITEM_ID:
			return _get_quick_select_sprite_frame(_get_inventory_eye_preview_frames(), &"new_animation")
		"war_banner":
			return _get_quick_select_sprite_frame(_get_inventory_war_banner_preview_frames(), &"anim1")
		FOX_PET_ID:
			return _get_quick_select_sprite_frame(_get_inventory_fox_pet_preview_frames())
		DEER_PET_ID:
			return _get_quick_select_sprite_frame(_get_inventory_deer_pet_preview_frames())
		TURKEY_PET_ID:
			return _get_quick_select_sprite_frame(_get_inventory_turkey_pet_preview_frames())
		_:
			return null

func _get_quick_select_category_icon_textures(categories: Array[StringName]) -> Array[Texture2D]:
	var icon_textures: Array[Texture2D] = []
	for category_id in categories:
		var entries := _get_quick_select_entries(category_id)
		var selected_index := wrapi(int(_quick_select_item_indices.get(String(category_id), 0)), 0, entries.size())
		icon_textures.append(_get_quick_select_entry_icon_texture(entries[selected_index]))
	return icon_textures

func _refresh_quick_select_wheel(slide_direction: int = 0) -> void:
	if _quick_select_wheel == null or not is_instance_valid(_quick_select_wheel):
		return
	var categories := _get_quick_select_categories()
	if categories.is_empty():
		return
	_quick_select_category_index = wrapi(_quick_select_category_index, 0, categories.size())
	var category_id := categories[_quick_select_category_index]
	var entries := _get_quick_select_entries(category_id)
	var stored_index := int(_quick_select_item_indices.get(String(category_id), 0))
	stored_index = wrapi(stored_index, 0, entries.size())
	_quick_select_item_indices[String(category_id)] = stored_index
	var selected_entry := entries[stored_index]
	var count := maxi(0, int(selected_entry.get("count", 0)))
	_quick_select_wheel.call(
		"set_selection",
		_get_quick_select_category_labels(),
		_get_quick_select_category_icon_textures(categories),
		_quick_select_category_index,
		String(selected_entry.get("name", "No item")),
		count,
		count > 0,
		slide_direction
	)

func _change_quick_select_category(direction: int) -> void:
	var categories := _get_quick_select_categories()
	if categories.is_empty():
		return
	_quick_select_category_index = wrapi(_quick_select_category_index + direction, 0, categories.size())
	_refresh_quick_select_wheel(direction)

func _change_quick_select_item(direction: int) -> void:
	var categories := _get_quick_select_categories()
	if categories.is_empty():
		return
	_quick_select_category_index = wrapi(_quick_select_category_index, 0, categories.size())
	var category_id := categories[_quick_select_category_index]
	var entries := _get_quick_select_entries(category_id)
	var next_index := wrapi(int(_quick_select_item_indices.get(String(category_id), 0)) + direction, 0, entries.size())
	_quick_select_item_indices[String(category_id)] = next_index
	_refresh_quick_select_wheel()

func _get_quick_selected_entry() -> Dictionary:
	var categories := _get_quick_select_categories()
	if categories.is_empty():
		return {}
	_quick_select_category_index = wrapi(_quick_select_category_index, 0, categories.size())
	var category_id := categories[_quick_select_category_index]
	var entries := _get_quick_select_entries(category_id)
	if entries.is_empty():
		return {}
	var selected_index := wrapi(int(_quick_select_item_indices.get(String(category_id), 0)), 0, entries.size())
	return entries[selected_index]

func _toggle_quick_selected_pet(pet_id: String) -> bool:
	var pet_state := _get_pet_state(pet_id)
	if pet_state.is_empty():
		return false
	var pet_name := String(pet_state.get("name", pet_id.capitalize()))
	if _equipped_pet_id == pet_id:
		_equipped_pet_id = ""
		if _active_pet_instance != null and is_instance_valid(_active_pet_instance) and _active_pet_instance.has_method("set_unequipped_idle_back"):
			_active_pet_instance.call("set_unequipped_idle_back")
		if _feedback_label != null:
			_feedback_label.text = "%s unequipped" % pet_name
	else:
		_clear_owned_pet_instances()
		_active_pet_instance = null
		_equipped_pet_id = pet_id
		if _feedback_label != null:
			_feedback_label.text = "%s equipped" % pet_name
	_ensure_active_pet_instance()
	_sync_active_pet_profile()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()
	return true

func _try_use_quick_selected_item_from_attack_hotkey() -> bool:
	var categories := _get_quick_select_categories()
	if categories.is_empty():
		return false
	var category_id := categories[wrapi(_quick_select_category_index, 0, categories.size())]
	var entry := _get_quick_selected_entry()
	var item_id := String(entry.get("id", ""))
	if item_id.is_empty():
		if _feedback_label != null:
			_feedback_label.text = "No %s selected" % String(category_id)
		return true
	match category_id:
		&"pets":
			if not _toggle_quick_selected_pet(item_id) and _feedback_label != null:
				_feedback_label.text = "Pet is not available"
			return true
		&"potions":
			var usable_index := _find_inventory_item_index(item_id)
			if usable_index < 0:
				if _feedback_label != null:
					_feedback_label.text = "No %s available" % String(entry.get("name", "item"))
				return true
			_use_inventory_item(usable_index)
			return true
		&"weapons":
			var weapon_index := _find_inventory_item_index(item_id)
			if weapon_index < 0:
				if _feedback_label != null:
					_feedback_label.text = "No %s available" % String(entry.get("name", "item"))
				return true
			if String(equipped_items.get("weapon", "")) == item_id:
				return false
			_equip_inventory_item(weapon_index)
			_refresh_quick_select_wheel()
			return true
		&"gear":
			var gear_index := _find_inventory_item_index(item_id)
			if gear_index < 0:
				if _feedback_label != null:
					_feedback_label.text = "No %s available" % String(entry.get("name", "item"))
				return true
			_equip_inventory_item(gear_index)
			_refresh_quick_select_wheel()
			return true
	return false

func _handle_quick_select_input(event: InputEvent) -> bool:
	if _has_modal_menu_open() or not (event is InputEventKey):
		return false
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo or not key_event.shift_pressed:
		return false
	match key_event.keycode:
		KEY_LEFT:
			_change_quick_select_category(-1)
			return true
		KEY_RIGHT:
			_change_quick_select_category(1)
			return true
		KEY_UP:
			_change_quick_select_item(-1)
			return true
		KEY_DOWN:
			_change_quick_select_item(1)
			return true
	return false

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
	_floor_reward_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_floor_reward_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_hud_root.add_child(_floor_reward_overlay)

	var reward_center := CenterContainer.new()
	reward_center.anchor_left = 0.0
	reward_center.anchor_top = 0.0
	reward_center.anchor_right = 1.0
	reward_center.anchor_bottom = 1.0
	_floor_reward_overlay.add_child(reward_center)

	var reward_box := VBoxContainer.new()
	reward_box.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_box.add_theme_constant_override("separation", 14)
	reward_center.add_child(reward_box)

	_floor_reward_subtitle = Label.new()
	_floor_reward_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_floor_reward_subtitle.add_theme_font_size_override("font_size", 22)
	_floor_reward_subtitle.add_theme_color_override("font_color", Color(0.97, 0.92, 0.74, 0.96))
	_floor_reward_subtitle.text = "FLOOR CLEAR REWARD"
	reward_box.add_child(_floor_reward_subtitle)

	_floor_reward_gambling_panel = Control.new()
	_floor_reward_gambling_panel.visible = false
	_floor_reward_gambling_panel.anchor_right = 1.0
	_floor_reward_gambling_panel.anchor_bottom = 1.0
	_floor_reward_gambling_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_reward_overlay.add_child(_floor_reward_gambling_panel)
	_floor_reward_gambling_machine = PanelContainer.new()
	_floor_reward_gambling_machine.anchor_left = 0.5
	_floor_reward_gambling_machine.anchor_top = 0.5
	_floor_reward_gambling_machine.anchor_right = 0.5
	_floor_reward_gambling_machine.anchor_bottom = 0.5
	_floor_reward_gambling_machine.offset_left = -500.0
	_floor_reward_gambling_machine.offset_top = -205.0
	_floor_reward_gambling_machine.offset_right = 500.0
	_floor_reward_gambling_machine.offset_bottom = 205.0
	_floor_reward_gambling_machine.pivot_offset = Vector2(500.0, 205.0)
	var machine_style := StyleBoxFlat.new()
	machine_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	machine_style.border_color = Color(0.0, 0.0, 0.0, 0.0)
	machine_style.set_border_width_all(0)
	machine_style.set_corner_radius_all(0)
	machine_style.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	machine_style.shadow_size = 0
	_floor_reward_gambling_machine.add_theme_stylebox_override("panel", machine_style)
	_floor_reward_gambling_panel.add_child(_floor_reward_gambling_machine)
	var mystery_fog := TextureRect.new()
	mystery_fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mystery_fog.texture = GAME_OF_MYSTERIES_FOG
	mystery_fog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mystery_fog.stretch_mode = TextureRect.STRETCH_SCALE
	mystery_fog.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mystery_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_reward_gambling_machine.add_child(mystery_fog)

	var machine_margin := MarginContainer.new()
	machine_margin.add_theme_constant_override("margin_left", 28)
	machine_margin.add_theme_constant_override("margin_top", 20)
	machine_margin.add_theme_constant_override("margin_right", 28)
	machine_margin.add_theme_constant_override("margin_bottom", 20)
	_floor_reward_gambling_machine.add_child(machine_margin)
	var machine_box := VBoxContainer.new()
	machine_box.alignment = BoxContainer.ALIGNMENT_CENTER
	machine_box.add_theme_constant_override("separation", 16)
	machine_margin.add_child(machine_box)
	_floor_reward_gambling_title = Label.new()
	_floor_reward_gambling_title.text = "GAME OF MYSTERIES"
	_floor_reward_gambling_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_floor_reward_gambling_title.add_theme_font_size_override("font_size", 42)
	_floor_reward_gambling_title.add_theme_constant_override("outline_size", 8)
	_floor_reward_gambling_title.add_theme_color_override("font_color", Color(0.72, 0.96, 1.0, 1.0))
	_floor_reward_gambling_title.add_theme_color_override("font_outline_color", Color(0.01, 0.035, 0.09, 1.0))
	machine_box.add_child(_floor_reward_gambling_title)
	_floor_reward_gambling_odds = Label.new()
	_floor_reward_gambling_odds.text = "PUBLIC ODDS  •  2× 40%   3× 20%   4× 10%   NONE 29%   ULTRA 1%"
	_floor_reward_gambling_odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_floor_reward_gambling_odds.add_theme_font_size_override("font_size", 13)
	_floor_reward_gambling_odds.add_theme_color_override("font_color", Color(0.76, 0.88, 1.0, 0.92))
	_floor_reward_gambling_odds.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.06, 1.0))
	_floor_reward_gambling_odds.add_theme_constant_override("outline_size", 3)
	machine_box.add_child(_floor_reward_gambling_odds)
	var reels := HBoxContainer.new()
	reels.alignment = BoxContainer.ALIGNMENT_CENTER
	reels.add_theme_constant_override("separation", 14)
	machine_box.add_child(reels)
	_floor_reward_gambling_card_back_frames.clear()
	for card_back_index in range(FLOOR_GAMBLING_SYMBOL_COUNT):
		var card_back_frame := AtlasTexture.new()
		card_back_frame.atlas = GAME_OF_MYSTERIES_CARD_BACK_SHEET
		card_back_frame.region = Rect2(Vector2(float(card_back_index) * FLOOR_GAMBLING_SYMBOL_SIZE.x, 0.0), FLOOR_GAMBLING_SYMBOL_SIZE)
		_floor_reward_gambling_card_back_frames.append(card_back_frame)
	for _slot_index in range(FLOOR_GAMBLING_MAX_CARD_COUNT):
		var slot_panel := PanelContainer.new()
		slot_panel.custom_minimum_size = Vector2(144.0, 204.0)
		slot_panel.pivot_offset = Vector2(72.0, 102.0)
		var slot_style := StyleBoxFlat.new()
		slot_style.bg_color = Color(0.018, 0.028, 0.075, 0.88)
		slot_style.border_color = Color(0.46, 0.34, 0.92, 0.88)
		slot_style.set_border_width_all(3)
		slot_style.set_corner_radius_all(12)
		slot_panel.add_theme_stylebox_override("panel", slot_style)
		reels.add_child(slot_panel)
		_floor_reward_gambling_slot_panels.append(slot_panel)
		var golden_joker_light := PanelContainer.new()
		golden_joker_light.name = "GoldenJokerLight"
		golden_joker_light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		golden_joker_light.offset_left = -20.0
		golden_joker_light.offset_top = -20.0
		golden_joker_light.offset_right = 20.0
		golden_joker_light.offset_bottom = 20.0
		golden_joker_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
		golden_joker_light.visible = false
		var golden_light_style := StyleBoxFlat.new()
		golden_light_style.bg_color = Color(1.0, 0.88, 0.22, 0.32)
		golden_light_style.border_color = Color(1.0, 0.97, 0.70, 0.96)
		golden_light_style.set_border_width_all(2)
		golden_light_style.set_corner_radius_all(18)
		golden_light_style.shadow_color = Color(1.0, 0.73, 0.06, 0.96)
		golden_light_style.shadow_size = 24
		golden_joker_light.add_theme_stylebox_override("panel", golden_light_style)
		slot_panel.add_child(golden_joker_light)
		var card_back := TextureRect.new()
		card_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card_back.offset_left = 20.0
		card_back.offset_top = 38.0
		card_back.offset_right = -20.0
		card_back.offset_bottom = -24.0
		card_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card_back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card_back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		card_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_back.texture = _floor_reward_gambling_card_back_frames[wrapi(_slot_index, 0, _floor_reward_gambling_card_back_frames.size())]
		slot_panel.add_child(card_back)
		_floor_reward_gambling_card_backs.append(card_back)
		var card_number := Label.new()
		card_number.text = str(_slot_index + 1)
		card_number.position = Vector2(12.0, 8.0)
		card_number.add_theme_font_size_override("font_size", 18)
		card_number.add_theme_color_override("font_color", Color(0.76, 0.72, 1.0, 0.96))
		card_number.add_theme_color_override("font_outline_color", Color(0.01, 0.01, 0.05, 1.0))
		card_number.add_theme_constant_override("outline_size", 3)
		card_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_panel.add_child(card_number)
		var symbol := TextureRect.new()
		symbol.visible = false
		symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		symbol.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_panel.add_child(symbol)
		_floor_reward_gambling_slots.append(symbol)
	_set_floor_reward_gambling_card_count(FLOOR_GAMBLING_SYMBOL_COUNT)

	_floor_reward_card = PanelContainer.new()
	_floor_reward_card.custom_minimum_size = Vector2(500.0, 0.0)
	reward_box.add_child(_floor_reward_card)

	var reward_card_style := StyleBoxFlat.new()
	reward_card_style.bg_color = Color(0.08, 0.12, 0.10, 0.94)
	reward_card_style.border_color = Color(0.72, 0.84, 0.76, 0.72)
	reward_card_style.set_border_width_all(2)
	reward_card_style.set_corner_radius_all(18)
	_floor_reward_card.add_theme_stylebox_override("panel", reward_card_style)

	var reward_margin := MarginContainer.new()
	reward_margin.add_theme_constant_override("margin_left", 18)
	reward_margin.add_theme_constant_override("margin_top", 18)
	reward_margin.add_theme_constant_override("margin_right", 18)
	reward_margin.add_theme_constant_override("margin_bottom", 18)
	_floor_reward_card.add_child(reward_margin)

	var reward_row := HBoxContainer.new()
	reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_row.add_theme_constant_override("separation", 18)
	reward_margin.add_child(reward_row)

	_floor_reward_icon_panel = PanelContainer.new()
	_floor_reward_icon_panel.custom_minimum_size = Vector2(116.0, 116.0)
	_floor_reward_icon_panel.visible = false
	reward_row.add_child(_floor_reward_icon_panel)

	var reward_icon_style := StyleBoxFlat.new()
	reward_icon_style.bg_color = Color(0.13, 0.17, 0.15, 0.98)
	reward_icon_style.border_color = Color(0.95, 0.90, 0.72, 0.78)
	reward_icon_style.set_border_width_all(2)
	reward_icon_style.set_corner_radius_all(20)
	_floor_reward_icon_panel.add_theme_stylebox_override("panel", reward_icon_style)

	var reward_icon_center := CenterContainer.new()
	_floor_reward_icon_panel.add_child(reward_icon_center)

	_floor_reward_icon_label = Label.new()
	_floor_reward_icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_floor_reward_icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_floor_reward_icon_label.add_theme_font_size_override("font_size", 26)
	_floor_reward_icon_label.text = ""
	reward_icon_center.add_child(_floor_reward_icon_label)

	var reward_info := VBoxContainer.new()
	reward_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward_info.add_theme_constant_override("separation", 8)
	reward_row.add_child(reward_info)

	_floor_reward_label = Label.new()
	_floor_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_floor_reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_floor_reward_label.add_theme_font_size_override("font_size", 34)
	_floor_reward_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	_floor_reward_label.text = ""
	reward_info.add_child(_floor_reward_label)

	_floor_reward_description_scroll = ScrollContainer.new()
	_floor_reward_description_scroll.custom_minimum_size = Vector2(455.0, 150.0)
	_floor_reward_description_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_floor_reward_description_scroll.visible = false
	reward_info.add_child(_floor_reward_description_scroll)
	_floor_reward_description = Label.new()
	_floor_reward_description.custom_minimum_size.x = 455.0
	_floor_reward_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_floor_reward_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_floor_reward_description.add_theme_font_size_override("font_size", 18)
	_floor_reward_description.add_theme_color_override("font_color", Color(0.92, 0.94, 0.90, 0.94))
	_floor_reward_description.text = ""
	_floor_reward_description_scroll.add_child(_floor_reward_description)
	_floor_reward_continue_button = Button.new()
	_floor_reward_continue_button.text = "CONTINUE"
	_floor_reward_continue_button.custom_minimum_size = Vector2(230.0, 52.0)
	_floor_reward_continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_floor_reward_continue_button.add_theme_font_size_override("font_size", 22)
	_floor_reward_continue_button.visible = false
	reward_box.add_child(_floor_reward_continue_button)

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
	_edge_settings_button.text = "Menu"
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
	_open_dungeon_shop_menu()

func _on_edge_settings_pressed() -> void:
	if _has_modal_menu_open():
		return
	_edge_nav_selected = 3
	_update_edge_nav_selection()
	_open_pause_menu()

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

func _apply_menu_button_style(button: Button, variant: String = "normal") -> void:
	if button == null:
		return
	var base_bg := Color(0.055, 0.085, 0.065, 0.98)
	var base_border := Color(0.48, 0.38, 0.22, 0.92)
	var hover_bg := Color(0.09, 0.15, 0.10, 0.99)
	var hover_border := Color(0.82, 0.66, 0.34, 1.0)
	var font_color := Color(0.94, 0.93, 0.82, 1.0)
	var fixed_pause_frame_id := String(button.get_meta("fixed_pause_frame_id", ""))
	match variant:
		"primary":
			base_bg = Color(0.10, 0.25, 0.14, 0.99)
			base_border = Color(0.54, 0.78, 0.38, 1.0)
			hover_bg = Color(0.14, 0.34, 0.18, 1.0)
			hover_border = Color(0.72, 0.94, 0.52, 1.0)
			font_color = Color(0.94, 1.0, 0.88, 1.0)
		"danger":
			base_bg = Color(0.20, 0.055, 0.045, 0.98)
			base_border = Color(0.62, 0.24, 0.17, 0.96)
			hover_bg = Color(0.30, 0.075, 0.055, 1.0)
			hover_border = Color(0.92, 0.38, 0.24, 1.0)
			font_color = Color(1.0, 0.84, 0.76, 1.0)
	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = base_bg
	normal_style.border_color = Color.TRANSPARENT if not fixed_pause_frame_id.is_empty() else base_border
	normal_style.set_border_width_all(0 if not fixed_pause_frame_id.is_empty() else 2)
	normal_style.set_corner_radius_all(0 if not fixed_pause_frame_id.is_empty() else 4)
	normal_style.content_margin_left = 14.0
	normal_style.content_margin_right = 14.0
	normal_style.content_margin_top = 9.0
	normal_style.content_margin_bottom = 9.0
	var hover_style := normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = hover_bg
	hover_style.border_color = hover_border
	var pressed_style := hover_style.duplicate() as StyleBoxFlat
	pressed_style.bg_color = hover_bg.darkened(0.12)
	pressed_style.content_margin_top = 11.0
	pressed_style.content_margin_bottom = 7.0
	var focus_style := hover_style.duplicate() as StyleBoxFlat
	focus_style.border_color = Color.TRANSPARENT if not fixed_pause_frame_id.is_empty() else hover_border.lightened(0.16)
	focus_style.set_border_width_all(0 if not fixed_pause_frame_id.is_empty() else 3)
	button.add_theme_stylebox_override("normal", normal_style)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.add_theme_stylebox_override("focus", focus_style)
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_hover_color", font_color.lightened(0.10))
	button.add_theme_color_override("font_pressed_color", font_color)
	if fixed_pause_frame_id.is_empty():
		_decorate_pixel_button(button)
	else:
		_decorate_fixed_pause_menu_button(button, fixed_pause_frame_id)

func _make_pause_menu_button(label_text: String, _position: Vector2, size: Vector2, pressed_callback: Callable, frame_id: String) -> Button:
	var button := Button.new()
	button.text = label_text
	button.set_meta("fixed_pause_frame_id", frame_id)
	button.custom_minimum_size = size
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 16)
	_apply_menu_button_style(button)
	button.pressed.connect(pressed_callback)
	return button

func _set_pause_menu_button_layout(button: Button, position: Vector2, size: Vector2) -> void:
	if button == null:
		return
	button.position = position
	button.custom_minimum_size = size
	button.size = size

func _setup_pause_menu_ui_legacy() -> void:
	if _hud_root == null:
		return
	_pause_menu_overlay = ColorRect.new()
	_pause_menu_overlay.visible = false
	_pause_menu_overlay.color = Color(0.0, 0.015, 0.025, 0.94)
	_pause_menu_overlay.anchor_left = 0.0
	_pause_menu_overlay.anchor_top = 0.0
	_pause_menu_overlay.anchor_right = 1.0
	_pause_menu_overlay.anchor_bottom = 1.0
	_pause_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_pause_menu_overlay)

	_pause_menu_background_image = TextureRect.new()
	_pause_menu_background_image.anchor_right = 1.0
	_pause_menu_background_image.anchor_bottom = 1.0
	_pause_menu_background_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pause_menu_background_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pause_menu_background_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pause_menu_overlay.add_child(_pause_menu_background_image)

	_pause_menu_background_night_image = TextureRect.new()
	_pause_menu_background_night_image.anchor_right = 1.0
	_pause_menu_background_night_image.anchor_bottom = 1.0
	_pause_menu_background_night_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pause_menu_background_night_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pause_menu_background_night_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pause_menu_background_night_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_menu_overlay.add_child(_pause_menu_background_night_image)

	_pause_menu_environment_tint = ColorRect.new()
	_pause_menu_environment_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_menu_environment_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_menu_overlay.add_child(_pause_menu_environment_tint)

	_pause_menu_weather_canvas = ColorRect.new()
	_pause_menu_weather_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_menu_weather_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_menu_weather_material = ShaderMaterial.new()
	_pause_menu_weather_material.shader = PAUSE_MENU_WEATHER_SHADER
	_pause_menu_weather_canvas.material = _pause_menu_weather_material
	_pause_menu_overlay.add_child(_pause_menu_weather_canvas)
	_refresh_pause_menu_background_image()

	_pause_menu_background_dimmer = ColorRect.new()
	_pause_menu_background_dimmer.anchor_right = 1.0
	_pause_menu_background_dimmer.anchor_bottom = 1.0
	_pause_menu_background_dimmer.color = Color(0.01, 0.025, 0.02, 0.46)
	_pause_menu_background_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_menu_overlay.add_child(_pause_menu_background_dimmer)

	_pause_menu_center = CenterContainer.new()
	_pause_menu_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_menu_overlay.add_child(_pause_menu_center)

	var menu_panel := PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2(760.0, 560.0)
	var menu_style := StyleBoxFlat.new()
	menu_style.bg_color = Color(0.025, 0.045, 0.032, 0.97)
	menu_style.border_color = Color(0.38, 0.28, 0.14, 0.98)
	menu_style.set_border_width_all(3)
	menu_style.set_corner_radius_all(3)
	menu_style.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	menu_style.shadow_size = 28
	menu_panel.add_theme_stylebox_override("panel", menu_style)
	_time_tinted_panel_styles.append(menu_style)
	_pause_menu_center.add_child(menu_panel)
	_pause_menu_root = menu_panel
	_decorate_pixel_panel(menu_panel, Color.WHITE, "menu")

	var menu_margin := MarginContainer.new()
	menu_margin.add_theme_constant_override("margin_left", 46)
	menu_margin.add_theme_constant_override("margin_right", 46)
	menu_margin.add_theme_constant_override("margin_top", 32)
	menu_margin.add_theme_constant_override("margin_bottom", 30)
	menu_panel.add_child(menu_margin)

	var menu_content := VBoxContainer.new()
	menu_content.add_theme_constant_override("separation", 14)
	menu_margin.add_child(menu_content)

	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 2)
	menu_content.add_child(header)

	_pause_menu_environment_label = Label.new()
	_pause_menu_environment_label.text = "GAME PAUSED"
	_pause_menu_environment_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_menu_environment_label.add_theme_font_size_override("font_size", 12)
	_pause_menu_environment_label.add_theme_color_override("font_color", Color(0.66, 0.82, 0.58, 0.92))
	header.add_child(_pause_menu_environment_label)

	_pause_menu_title = Label.new()
	_pause_menu_title.text = "Game Menu"
	_pause_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_menu_title.add_theme_font_override("font", NECRON_BOOK_FONT)
	_pause_menu_title.add_theme_font_size_override("font_size", 30)
	_pause_menu_title.add_theme_color_override("font_color", Color(0.96, 0.92, 0.76, 1.0))
	header.add_child(_pause_menu_title)

	var subtitle := Label.new()
	subtitle.text = "Continue playing or open one of the game systems."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.76, 0.68, 0.92))
	header.add_child(subtitle)

	_pause_menu_resume_panel = PanelContainer.new()
	menu_content.add_child(_pause_menu_resume_panel)
	var resume_panel_style := StyleBoxEmpty.new()
	_pause_menu_resume_panel.add_theme_stylebox_override("panel", resume_panel_style)
	var resume_button := Button.new()
	resume_button.text = "Resume Game"
	resume_button.set_meta("fixed_pause_frame_id", "resume")
	resume_button.custom_minimum_size = Vector2(0, 54)
	resume_button.add_theme_font_size_override("font_size", 20)
	_apply_menu_button_style(resume_button, "primary")
	resume_button.pressed.connect(_close_pause_menu)
	_pause_menu_resume_panel.add_child(resume_button)

	var section_label := Label.new()
	section_label.text = "GAME SYSTEMS"
	section_label.add_theme_font_size_override("font_size", 12)
	section_label.add_theme_color_override("font_color", Color(0.74, 0.68, 0.48, 0.92))
	menu_content.add_child(section_label)

	var actions_grid := GridContainer.new()
	actions_grid.columns = 2
	actions_grid.add_theme_constant_override("h_separation", 12)
	actions_grid.add_theme_constant_override("v_separation", 10)
	actions_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_content.add_child(actions_grid)

	_pause_menu_skill_tree_button = _make_pause_menu_button("Skill Tree\nUpgrade your abilities", Vector2.ZERO, Vector2(0, 58), Callable(self, "_on_pause_menu_skill_tree_pressed"), "skill_tree")
	actions_grid.add_child(_pause_menu_skill_tree_button)
	_pause_menu_inventory_button = _make_pause_menu_button("Inventory\nItems and equipment", Vector2.ZERO, Vector2(0, 58), Callable(self, "_on_pause_menu_inventory_pressed"), "inventory")
	actions_grid.add_child(_pause_menu_inventory_button)
	_pause_menu_slayer_button = _make_pause_menu_button("Slayer\nChallenges and rewards", Vector2.ZERO, Vector2(0, 58), Callable(self, "_on_pause_menu_slayer_pressed"), "slayer")
	actions_grid.add_child(_pause_menu_slayer_button)
	_pause_menu_warp_button = _make_pause_menu_button("Warp\nFast travel", Vector2.ZERO, Vector2(0, 58), Callable(self, "_on_pause_menu_warp_pressed"), "warp")
	actions_grid.add_child(_pause_menu_warp_button)
	_pause_menu_tutorial_button = _make_pause_menu_button("Tutorial\nHelp and instructions", Vector2.ZERO, Vector2(0, 58), Callable(self, "_on_pause_menu_tutorial_pressed"), "tutorial")
	actions_grid.add_child(_pause_menu_tutorial_button)
	_pause_menu_math_button = _make_pause_menu_button("Math\nNotes and calculator", Vector2.ZERO, Vector2(0, 58), Callable(self, "_on_pause_menu_math_pressed"), "math")
	actions_grid.add_child(_pause_menu_math_button)
	_pause_menu_system_button = _make_pause_menu_button("System\nSettings and profile", Vector2.ZERO, Vector2(0, 58), Callable(self, "_on_pause_menu_system_pressed"), "system")
	actions_grid.add_child(_pause_menu_system_button)
	_pause_menu_save_button = _make_pause_menu_button("Save Game\nSave current progress", Vector2.ZERO, Vector2(0, 58), Callable(self, "_on_pause_menu_save_pressed"), "save")
	actions_grid.add_child(_pause_menu_save_button)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	menu_content.add_child(footer)

	_pause_menu_leave_button = _make_pause_menu_button("Leave Game", Vector2.ZERO, Vector2(190, 46), Callable(self, "_on_pause_menu_leave_game_pressed"), "leave")
	_pause_menu_leave_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_apply_menu_button_style(_pause_menu_leave_button, "danger")
	footer.add_child(_pause_menu_leave_button)

	_pause_menu_hint = Label.new()
	_pause_menu_hint.text = "Esc  Resume game"
	_pause_menu_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_menu_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pause_menu_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pause_menu_hint.add_theme_font_size_override("font_size", 13)
	_pause_menu_hint.add_theme_color_override("font_color", Color(0.72, 0.76, 0.68, 0.88))
	footer.add_child(_pause_menu_hint)

func _apply_book_menu_button_style(button: Button, variant: String = "normal") -> void:
	var text_color := Color(0.20, 0.105, 0.038, 1.0)
	if variant == "primary":
		text_color = Color(0.17, 0.34, 0.13, 1.0)
	elif variant == "danger":
		text_color = Color(0.38, 0.07, 0.045, 1.0)
	# Journal actions read like handwritten links, not modern boxed controls.
	button.flat = true
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color.lightened(0.28))
	button.add_theme_color_override("font_pressed_color", text_color.darkened(0.12))
	button.add_theme_font_override("font", NECRON_BOOK_FONT)
	button.add_theme_font_size_override("font_size", 14)

func _make_book_menu_button(label_text: String, callback: Callable, variant: String = "normal", height: float = 44.0) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(0.0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	_apply_book_menu_button_style(button, variant)
	button.pressed.connect(callback)
	return button

func _make_book_page(title_text: String, blurb: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 9)
	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", NECRON_BOOK_FONT)
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color(0.20, 0.105, 0.038, 1.0))
	page.add_child(title)
	var divider := HSeparator.new()
	divider.modulate = Color(0.38, 0.22, 0.09, 0.55)
	page.add_child(divider)
	var description := Label.new()
	description.text = blurb
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_override("font", NECRON_BOOK_FONT)
	description.add_theme_font_size_override("font_size", 13)
	description.add_theme_color_override("font_color", Color(0.29, 0.17, 0.075, 0.92))
	page.add_child(description)
	return page

func _set_pause_book_page(page_index: int) -> void:
	if _pause_book_pages.is_empty():
		return
	_pause_book_page_index = clampi(page_index, 0, _pause_book_pages.size() - 1)
	for index in range(_pause_book_pages.size()):
		_pause_book_pages[index].visible = index == _pause_book_page_index
	if _pause_book_page_indicator != null:
		_pause_book_page_indicator.text = "Page %d / %d" % [_pause_book_page_index + 1, _pause_book_pages.size()]
	if _pause_book_previous_button != null:
		_pause_book_previous_button.disabled = _pause_book_page_index == 0
	if _pause_book_next_button != null:
		_pause_book_next_button.disabled = _pause_book_page_index >= _pause_book_pages.size() - 1

func _previous_pause_book_page() -> void:
	_set_pause_book_page(_pause_book_page_index - 1)

func _next_pause_book_page() -> void:
	_set_pause_book_page(_pause_book_page_index + 1)

func _apply_pixel_liquid_button(button: Button, accent: Color = Color(0.38, 0.78, 1.0, 1.0), frame_texture: Texture2D = SHOP_PIXEL_LIQUID_BUTTON_FRAME) -> void:
	# Flat square corners and nearest-neighbour text keep the retro pixel look;
	# the shader beneath the transparent panel supplies the iOS-like glass sheen.
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.add_theme_font_override("font", NECRON_BOOK_FONT)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0, 1.0))
	button.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.10, 0.96))
	button.add_theme_constant_override("outline_size", 2)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.08, 0.16, 0.34)
	style.border_color = accent
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.46)
	style.shadow_size = 3
	style.shadow_offset = Vector2(2, 3)
	button.add_theme_stylebox_override("normal", style)
	var hover_style := style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(accent.r, accent.g, accent.b, 0.26)
	button.add_theme_stylebox_override("hover", hover_style)
	var pressed_style := style.duplicate() as StyleBoxFlat
	pressed_style.bg_color = Color(accent.r, accent.g, accent.b, 0.42)
	button.add_theme_stylebox_override("pressed", pressed_style)
	var pixel_frame := TextureRect.new()
	pixel_frame.texture = frame_texture
	pixel_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pixel_frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pixel_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pixel_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_frame.show_behind_parent = true
	pixel_frame.modulate = Color(1.0, 1.0, 1.0, 0.82)
	button.add_child(pixel_frame)
	var glass := ColorRect.new()
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.show_behind_parent = true
	var material := ShaderMaterial.new()
	material.shader = MENU_BUTTON_LIQUID_GLASS_SHADER
	glass.material = material
	glass.modulate = Color(accent.r, accent.g, accent.b, 0.9)
	button.add_child(glass)

func _apply_shop_field_pixel_art(button: Button, icon_texture: Texture2D) -> void:
	button.icon = icon_texture
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override("h_separation", 12)

func _apply_shop_card_background(button: Button, card_texture: Texture2D, tint: Color) -> void:
	button.clip_contents = true
	var card_text := button.text
	button.text = ""
	var card_art := TextureRect.new()
	card_art.texture = card_texture
	card_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	card_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_art.offset_left = 3.0
	card_art.offset_top = 3.0
	card_art.offset_right = -3.0
	card_art.offset_bottom = -3.0
	card_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_art.modulate = tint
	button.add_child(card_art)
	var readability_tint := ColorRect.new()
	readability_tint.color = Color(0.01, 0.025, 0.07, 0.50)
	readability_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	readability_tint.offset_left = 3.0
	readability_tint.offset_top = 3.0
	readability_tint.offset_right = -3.0
	readability_tint.offset_bottom = -3.0
	readability_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	readability_tint.z_index = 1
	button.add_child(readability_tint)
	var card_label := Label.new()
	card_label.text = card_text
	card_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_label.z_index = 2
	card_label.add_theme_font_override("font", NECRON_BOOK_FONT)
	card_label.add_theme_font_size_override("font_size", 14)
	card_label.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0, 1.0))
	card_label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 1.0))
	card_label.add_theme_constant_override("outline_size", 3)
	button.add_child(card_label)

func _make_dungeon_pause_button(label_text: String, pressed_callback: Callable, danger: bool = false) -> Button:
	var button := Button.new()
	button.text = ""
	button.custom_minimum_size = Vector2(0.0, 54.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	var touch_style := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", touch_style)
	button.add_theme_stylebox_override("hover", touch_style)
	button.add_theme_stylebox_override("pressed", touch_style)
	button.add_theme_stylebox_override("focus", touch_style)
	var glass := ColorRect.new()
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass_material := ShaderMaterial.new()
	glass_material.shader = MENU_BUTTON_LIQUID_GLASS_SHADER
	glass.material = glass_material
	if danger:
		glass.modulate = Color(1.0, 0.72, 0.78, 1.0)
	button.add_child(glass)
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", -2)
	button.add_child(content)
	var copy_lines := label_text.split("\n")
	var title := Label.new()
	title.text = copy_lines[0]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", NECRON_BOOK_FONT)
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(0.95, 0.94, 1.0, 1.0) if not danger else Color(1.0, 0.86, 0.88, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.07, 0.025, 0.12, 0.88))
	title.add_theme_constant_override("outline_size", 2)
	content.add_child(title)
	if copy_lines.size() > 1:
		var subtitle := Label.new()
		subtitle.text = copy_lines[1]
		subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		subtitle.add_theme_font_override("font", NECRON_BOOK_FONT)
		subtitle.add_theme_font_size_override("font_size", 13)
		subtitle.add_theme_color_override("font_color", Color(0.78, 0.85, 1.0, 0.96) if not danger else Color(1.0, 0.72, 0.76, 0.96))
		content.add_child(subtitle)
	button.mouse_entered.connect(func() -> void: glass.modulate = Color(1.10, 1.10, 1.18, 1.0) if not danger else Color(1.10, 0.78, 0.86, 1.0))
	button.mouse_exited.connect(func() -> void: glass.modulate = Color.WHITE if not danger else Color(1.0, 0.72, 0.78, 1.0))
	button.pressed.connect(pressed_callback)
	return button

func _setup_pause_menu_ui() -> void:
	if _hud_root == null:
		return
	_pause_menu_overlay = ColorRect.new()
	_pause_menu_overlay.visible = false
	_pause_menu_overlay.color = Color(0.0, 0.015, 0.025, 0.94)
	_pause_menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_menu_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_hud_root.add_child(_pause_menu_overlay)

	_pause_menu_background_image = TextureRect.new()
	_pause_menu_background_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_menu_background_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pause_menu_background_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pause_menu_background_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pause_menu_background_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_menu_overlay.add_child(_pause_menu_background_image)
	_pause_menu_background_night_image = TextureRect.new()
	_pause_menu_background_night_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_menu_background_night_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pause_menu_background_night_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pause_menu_background_night_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pause_menu_background_night_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_menu_overlay.add_child(_pause_menu_background_night_image)

	_refresh_pause_menu_background_image()

	_pause_menu_center = CenterContainer.new()
	_pause_menu_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_menu_overlay.add_child(_pause_menu_center)

	# The game menu intentionally keeps the full artwork unobstructed: only its
	# touch buttons sit above the background on iPhone.
	var menu_panel := PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2(620.0, 620.0)
	var panel_style := StyleBoxEmpty.new()
	menu_panel.add_theme_stylebox_override("panel", panel_style)
	_pause_menu_center.add_child(menu_panel)
	_pause_menu_root = menu_panel
	var menu_margin := MarginContainer.new()
	menu_margin.add_theme_constant_override("margin_left", 90)
	menu_margin.add_theme_constant_override("margin_right", 90)
	menu_margin.add_theme_constant_override("margin_top", 46)
	menu_margin.add_theme_constant_override("margin_bottom", 38)
	menu_panel.add_child(menu_margin)
	var menu_content := VBoxContainer.new()
	menu_content.add_theme_constant_override("separation", 7)
	menu_margin.add_child(menu_content)

	var play_button := _make_dungeon_pause_button("PLAY\nContinue Dungeon 1", Callable(self, "_close_pause_menu"))
	menu_content.add_child(play_button)
	_pause_menu_inventory_button = _make_dungeon_pause_button("SHOP\nDungeon upgrades and offline runs", Callable(self, "_on_pause_menu_inventory_pressed"))
	menu_content.add_child(_pause_menu_inventory_button)
	_pause_menu_skill_tree_button = _make_dungeon_pause_button("SKILL TREE\nStrengthen your dungeon hero", Callable(self, "_on_pause_menu_skill_tree_pressed"))
	menu_content.add_child(_pause_menu_skill_tree_button)
	_pause_menu_system_button = _make_dungeon_pause_button("SETTINGS\nDisplay and gameplay", Callable(self, "_on_pause_menu_system_pressed"))
	menu_content.add_child(_pause_menu_system_button)
	_pause_menu_warp_button = _make_dungeon_pause_button("WARP\nDungeon 1 Entrance", Callable(self, "_on_pause_menu_warp_pressed"))
	menu_content.add_child(_pause_menu_warp_button)
	_pause_menu_leave_button = _make_dungeon_pause_button("EXIT\nReturn to the title screen", Callable(self, "_on_pause_menu_leave_game_pressed"), true)
	menu_content.add_child(_pause_menu_leave_button)
	_pause_book_pages.clear()

func _open_pause_menu() -> void:
	if _pause_menu_overlay == null:
		return
	# Never leave a shop UI underneath the pause menu. The visibility reset is
	# deliberate: on iOS an interrupted shop transition can leave its overlay on
	# screen even after its state flag has already been cleared.
	_game_system_menu_open = false
	if _game_system_overlay != null:
		_game_system_overlay.visible = false
	# The shop is created after the pause UI, so it normally has a higher canvas
	# order. Bring the pause screen forward as a final safeguard even if another
	# UI path accidentally makes the shop visible again.
	_pause_menu_overlay.move_to_front()
	_on_viewport_resized()
	_refresh_pause_menu_background_image()
	_pause_menu_open = true
	_pause_menu_overlay.visible = true
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	_refresh_mouse_mode()
	get_tree().paused = true

func _close_pause_menu() -> void:
	if _pause_menu_overlay == null:
		return
	_pause_menu_open = false
	_pause_menu_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	_refresh_mouse_mode()
	get_tree().paused = false

func _refresh_pause_menu_background_image() -> void:
	if _pause_menu_background_image == null or _pause_menu_background_night_image == null:
		return
	# Use an imported resource rather than Image.load, which can return an empty
	# image from an exported iOS pack. The forest art is therefore always visible.
	_pause_menu_background_image.texture = PAUSE_MENU_BACKGROUND
	_pause_menu_background_night_image.texture = PAUSE_MENU_BACKGROUND
	_update_pause_menu_environment(true)

func _update_pause_menu_environment(force: bool = false) -> void:
	if not force and (not _pause_menu_open or _pause_menu_overlay == null or not _pause_menu_overlay.visible):
		return
	if _pause_menu_background_image == null or _pause_menu_background_night_image == null:
		return
	var day_state: Dictionary = global.get_current_world_day_cycle_state()
	var weather_state: Dictionary = global.get_current_world_weather_state()
	var night := clampf(global.get_active_night_factor(), 0.0, 1.0)
	var night_blend := smoothstep(0.04, 0.96, night)
	var dawn := clampf(float(day_state.get("dawn", 0.0)), 0.0, 1.0)
	var dusk := clampf(float(day_state.get("dusk", 0.0)), 0.0, 1.0)
	var cloud := clampf(float(weather_state.get("cloud", 0.0)), 0.0, 1.0)
	var rain := clampf(float(weather_state.get("rain", 0.0)), 0.0, 1.0)
	var mist := clampf(float(weather_state.get("mist", 0.0)), 0.0, 1.0)
	var heat := clampf(float(weather_state.get("heat", 0.0)), 0.0, 1.0)
	var storm := clampf(float(weather_state.get("storm", 0.0)), 0.0, 1.0)
	var windy := clampf(float(weather_state.get("windy", 0.0)), 0.0, 1.0)
	if _pause_menu_environment_label != null:
		var world_hour := float(global.get_world_clock_hour())
		var hour_value := int(floor(world_hour)) % 24
		var minute_value := int(floor(fposmod(world_hour * 60.0, 60.0)))
		var weather_name := String(weather_state.get("type", "clear")).replace("_", " ").capitalize()
		_pause_menu_environment_label.text = "GAME PAUSED  •  %02d:%02d  •  %s" % [hour_value, minute_value, weather_name]

	var day_color := Color.WHITE.lerp(Color(0.64, 0.72, 0.82, 1.0), cloud * 0.30)
	day_color = day_color.lerp(Color(1.0, 0.80, 0.54, 1.0), heat * 0.16)
	day_color.a = 1.0 - night_blend
	_pause_menu_background_image.modulate = day_color
	var night_color := Color(0.94, 0.97, 1.0, 1.0).lerp(Color(0.58, 0.66, 0.82, 1.0), cloud * 0.28)
	night_color.a = night_blend
	_pause_menu_background_night_image.modulate = night_color
	if _pause_menu_book_day != null:
		_pause_menu_book_day.modulate = Color(1.0, 1.0, 1.0, 1.0 - night_blend)
	if _pause_menu_book_night != null:
		_pause_menu_book_night.modulate = Color(1.0, 1.0, 1.0, night_blend)

	if _pause_menu_environment_tint != null:
		var environment_tint := Color(0.0, 0.0, 0.0, 0.0)
		if storm > 0.08:
			environment_tint = Color(0.055, 0.09, 0.18, storm * 0.24)
		elif windy > 0.08:
			environment_tint = Color(0.22, 0.32, 0.38, windy * 0.08)
		elif rain > 0.08:
			environment_tint = Color(0.08, 0.20, 0.32, rain * 0.16)
		elif mist > 0.08:
			environment_tint = Color(0.48, 0.52, 0.68, mist * 0.10)
		elif heat > 0.08:
			environment_tint = Color(0.96, 0.36, 0.09, heat * 0.10)
		elif dusk > 0.02:
			environment_tint = Color(0.94, 0.30, 0.10, dusk * 0.14)
		elif dawn > 0.02:
			environment_tint = Color(0.82, 0.40, 0.52, dawn * 0.12)
		_pause_menu_environment_tint.color = environment_tint
	if _pause_menu_weather_material != null:
		# The pause menu remains clean; weather continues in the live world behind it.
		_pause_menu_weather_material.set_shader_parameter("rain", 0.0)
		_pause_menu_weather_material.set_shader_parameter("mist", mist)
		_pause_menu_weather_material.set_shader_parameter("wind", clampf(float(weather_state.get("wind", 0.0)), 0.0, 1.0))
		_pause_menu_weather_material.set_shader_parameter("heat", heat)
		_pause_menu_weather_material.set_shader_parameter("storm", storm)
		_pause_menu_weather_material.set_shader_parameter("lightning", clampf(float(weather_state.get("lightning", 0.0)), 0.0, 1.0))
	if _pause_book_day_rain_material != null:
		_pause_book_day_rain_material.set_shader_parameter("rain", 0.0)
	if _pause_book_night_rain_material != null:
		_pause_book_night_rain_material.set_shader_parameter("rain", 0.0)
	if _pause_menu_background_dimmer != null:
		var weather_darkening := cloud * 0.035 + rain * 0.025 + storm * 0.055 + windy * 0.018
		_pause_menu_background_dimmer.color = Color(
			0.008,
			0.018 + night * 0.012,
			0.014 + night * 0.025,
			clampf(0.40 + night * 0.07 + weather_darkening, 0.40, 0.58)
		)

func _load_unimported_menu_texture(path: String) -> Texture2D:
	var image := Image.new()
	var err := image.load(ProjectSettings.globalize_path(path))
	if err != OK:
		return null
	return ImageTexture.create_from_image(image)

func _open_pause_target(target_id: String) -> void:
	_close_pause_menu()
	match target_id:
		"skill_tree":
			_open_skill_tree()
		"slayer":
			_open_slayer_menu()
		"inventory":
			_open_dungeon_shop_menu()
		"warp":
			_open_warp_menu()
		"tutorial":
			_open_tutorial_menu()
		"math":
			_open_math_menu()
		"system":
			_open_settings_menu()

func _on_pause_menu_save_pressed() -> void:
	_save_persistent_state()
	global.save_to_disk()
	if _feedback_label != null:
		_feedback_label.text = "Game saved."
	_close_pause_menu()

func _on_pause_menu_skill_tree_pressed() -> void:
	_open_pause_target("skill_tree")

func _on_pause_menu_slayer_pressed() -> void:
	_open_pause_target("slayer")

func _on_pause_menu_inventory_pressed() -> void:
	_open_pause_target("inventory")

func _on_pause_menu_warp_pressed() -> void:
	_open_pause_target("warp")

func _on_pause_menu_tutorial_pressed() -> void:
	_open_pause_target("tutorial")

func _on_pause_menu_math_pressed() -> void:
	_open_pause_target("math")

func _on_pause_menu_system_pressed() -> void:
	_open_pause_target("system")

func _on_pause_menu_leave_game_pressed() -> void:
	_save_persistent_state()
	global.save_to_disk()
	get_tree().paused = false
	get_tree().change_scene_to_file(START_GATE_SCENE_PATH)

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
		var clock_clearance := 216.0 if _quick_select_wheel != null and _quick_select_wheel.visible else 16.0
		_hud_panel.position = Vector2(12, vp_size.y - _hud_panel.custom_minimum_size.y - clock_clearance)
	else:
		_hud_panel.position = Vector2(12, 12)
	if _clock_panel != null:
		_clock_panel.visible = false
	if _quick_select_wheel != null:
		_quick_select_wheel.position = Vector2(12.0, vp_size.y - _quick_select_wheel.size.y - 12.0)
	if _spirit_hud_panel != null:
		_spirit_hud_panel.position = Vector2(
			round((vp_size.x - _spirit_hud_panel.custom_minimum_size.x) * 0.5),
			12.0
		)
	if _quest_hud_panel != null:
		_quest_hud_panel.position = Vector2(
			vp_size.x - _quest_hud_panel.custom_minimum_size.x - 12.0,
			12.0
		)
	if _top_right_hud != null:
		_top_right_hud.position = Vector2(vp_size.x - maxf(_top_right_hud.size.x, _top_right_hud.get_combined_minimum_size().x) - 12.0, 12.0)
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
		var inventory_width := clampf(vp_size.x * 0.76, 640.0, 800.0)
		var inventory_height := clampf(vp_size.y * 0.80, 470.0, 600.0)
		_inventory_panel.offset_left = -0.5 * inventory_width
		_inventory_panel.offset_right = 0.5 * inventory_width
		_inventory_panel.offset_top = -0.5 * inventory_height
		_inventory_panel.offset_bottom = 0.5 * inventory_height

	if _settings_panel != null:
		var settings_width := clampf(vp_size.x * 0.72, 760.0, 940.0)
		var settings_height := clampf(vp_size.y * 0.82, 560.0, 680.0)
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
			if _tutorial_prompt_showing_image:
				# Visual guides occupy the upper half of a large centred card. The
				# selected-language explanation is kept below, rather than squeezed
				# beside the image as it was before.
				var tutorial_width := clampf(vp_size.x * 0.86, 520.0, 1600.0)
				var panel_height := clampf(vp_size.y * (0.70 if _tutorial_prompt_image_only else 0.90), 420.0, 880.0)
				_tutorial_prompt_panel.anchor_top = 0.5
				_tutorial_prompt_panel.anchor_bottom = 0.5
				_tutorial_prompt_panel.offset_left = -0.5 * tutorial_width
				_tutorial_prompt_panel.offset_right = 0.5 * tutorial_width
				_tutorial_prompt_panel.offset_top = -0.5 * panel_height
				_tutorial_prompt_panel.offset_bottom = 0.5 * panel_height
				if _tutorial_prompt_image != null:
					_tutorial_prompt_image.custom_minimum_size = Vector2(
						maxf(360.0, tutorial_width - 52.0),
						clampf(vp_size.y * (0.54 if _tutorial_prompt_image_only else 0.46), 230.0, 510.0)
					)
			else:
				var tutorial_width := clampf(vp_size.x * 0.40, 380.0, 560.0)
				var bottom_margin := clampf(vp_size.y * 0.04, 18.0, 42.0)
				var panel_height := clampf(vp_size.y * 0.125, 86.0, 116.0)
				_tutorial_prompt_panel.anchor_top = 1.0
				_tutorial_prompt_panel.anchor_bottom = 1.0
				_tutorial_prompt_panel.offset_left = -0.5 * tutorial_width
				_tutorial_prompt_panel.offset_right = 0.5 * tutorial_width
				_tutorial_prompt_panel.offset_bottom = -bottom_margin
				_tutorial_prompt_panel.offset_top = _tutorial_prompt_panel.offset_bottom - panel_height
				if _tutorial_prompt_image != null:
					_tutorial_prompt_image.custom_minimum_size = Vector2(420.0, 236.0)
			if _tutorial_prompt_label != null:
				_tutorial_prompt_label.add_theme_font_size_override("font_size", 18 if _tutorial_prompt_showing_image else 14)

	if _pause_menu_root != null:
		var pause_width := clampf(vp_size.x * 0.56, 700.0, 820.0)
		var pause_height := clampf(vp_size.y * 0.78, 540.0, 620.0)
		_pause_menu_root.custom_minimum_size = Vector2(pause_width, pause_height)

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

func _update_mana_bar() -> void:
	if _mana_bar == null:
		return
	_mana_bar.max_value = _get_effective_max_mana()
	_mana_bar.value = current_mana
	_mana_bar.tooltip_text = "Mana"

func _update_level_label() -> void:
	if _level_label == null:
		return
	var tag_text := global.gamertag.strip_edges()
	var dungeon_text := "DLV %d" % dungeon_level
	if tag_text.is_empty():
		_level_label.text = "LEVEL %d  •  %s\nSKILL XP %d" % [level, dungeon_text, skill_xp]
	else:
		_level_label.text = "%s  •  LEVEL %d\n%s  •  SKILL XP %d" % [tag_text, level, dungeon_text, skill_xp]
	_level_label.add_theme_color_override("font_color", Color(0.92, 0.20, 0.20, 1.0) if global.special_gamertag_unlocked else Color(0.93, 0.95, 0.89, 1.0))

func _on_xp_changed(current_value: int, required_value: int, level_value: int) -> void:
	if _xp_bar == null or _level_label == null:
		return
	var safe_required := maxi(1, required_value)
	_xp_bar.max_value = safe_required
	_xp_bar.value = clampi(current_value, 0, safe_required)
	_xp_bar.tooltip_text = "%d / %d XP to LEVEL %d" % [current_value, safe_required, level_value + 1]
	if _xp_text_label != null:
		_xp_text_label.text = "XP %d / %d" % [current_value, safe_required]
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
	var target_node := _target as Node2D
	if target_node != null and is_instance_valid(target_node):
		_try_spawn_mage_special_summon(target_node)

func _update_hud_stats() -> void:
	if _stats_label != null:
		_stats_label.text = "ATK %d  FER %d%%  DEF %d  TDEF %d  SPD %.0f  CRIT %.0f%%  INT %d  KARMA %d" % [
			current_attack,
			current_ferocity,
			current_defense,
			current_true_defense,
			_get_effective_speed(),
			_get_effective_crit_chance() * 100.0,
			current_intelligence,
			karma,
		]
	_refresh_top_right_hud()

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
	if not _get_highest_unlocked_torch_item_id().is_empty():
		var torch_ready := "Ready" if now >= _torch_place_cooldown_until else "%ds" % maxi(1, int(ceil(_torch_place_cooldown_until - now)))
		text += " | Torch: %s %s" % [_get_action_bindings_text(&"place_torch"), torch_ready]
	if _has_eye_of_the_one_equipped() or (_active_domain_orb != null and is_instance_valid(_active_domain_orb)):
		var domain_text := "Return" if _active_domain_orb != null and is_instance_valid(_active_domain_orb) else ("Ready" if now >= _domain_orb_cooldown_until else "%ds" % maxi(1, int(ceil(_domain_orb_cooldown_until - now))))
		text += " | Domain: %s %s" % [_get_action_bindings_text(&"domain_orb"), domain_text]
	if has_bracelet_of_devastation_equipped():
		var fog_state := "ACTIVE" if _bracelet_power_active else ("%ds" % maxi(1, int(ceil(_bracelet_power_cooldown_until - now))) if now < _bracelet_power_cooldown_until else "Ready")
		text += " | Bracelet: %s %s" % [_get_action_bindings_text(&"bracelet_power"), fog_state]
	text += " | STA: %d%%" % int(round((current_stamina / maxf(1.0, _get_effective_stamina_max())) * 100.0))
	text += " | MANA: %d / %d" % [int(round(current_mana)), int(round(_get_effective_max_mana()))]
	if global.in_rimuru_trial:
		text += " | Potions: %d" % _rimuru_trial_potions
	_cooldowns_label.text = text

func get_mobile_cooldown_state(button_id: String) -> Dictionary:
	var now := Time.get_ticks_msec() / 1000.0
	match button_id:
		"attack":
			if _attack_cooldown != null and not _attack_cooldown.is_stopped():
				return {"remaining": _attack_cooldown.time_left, "duration": _attack_cooldown.wait_time}
		"dash":
			if _dash_cooldown_timer != null and not _dash_cooldown_timer.is_stopped():
				return {"remaining": _dash_cooldown_timer.time_left, "duration": _dash_cooldown_timer.wait_time}
		"skill":
			var remaining := maxf(0.0, _class_skill_cooldown_until - now)
			if remaining > 0.0:
				return {"remaining": remaining, "duration": CLASS_SKILL_COOLDOWN * _get_active_ability_cooldown_multiplier()}
		"heal":
			var heal_remaining := maxf(0.0, _mobile_heal_cooldown_until - now)
			if heal_remaining > 0.0:
				return {"remaining": heal_remaining, "duration": MOBILE_HEAL_COOLDOWN_SECONDS * _get_active_ability_cooldown_multiplier()}
		"bracelet":
			var fog_remaining := maxf(0.0, _bracelet_power_cooldown_until - now)
			if fog_remaining > 0.0:
				return {"remaining": fog_remaining, "duration": BRACELET_POWER_COOLDOWN_SECONDS * _get_active_ability_cooldown_multiplier()}
	return {"remaining": 0.0, "duration": 1.0}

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
	_refresh_top_right_hud()
	_update_inventory_ui()
	_update_slayer_menu_ui()
	_update_swordsmaster_trade_ui()
	_refresh_dungeon_shop_ui()
	_save_persistent_state()

func spend_coins(amount: int) -> bool:
	if amount <= 0:
		return true
	if coins < amount:
		return false
	coins -= amount
	global.coins = coins
	_refresh_top_right_hud()
	_update_inventory_ui()
	_update_slayer_menu_ui()
	_update_swordsmaster_trade_ui()
	_refresh_dungeon_shop_ui()
	_save_persistent_state()
	return true

func _get_dungeon_player_upgrade_level(upgrade_id: String) -> int:
	match upgrade_id:
		"attack":
			return attack_skill_level
		"health":
			return health_skill_level
		"speed":
			return speed_skill_level
		_:
			return 0

func _get_dungeon_player_upgrade_cost(upgrade_id: String) -> int:
	return DUNGEON_PLAYER_UPGRADE_BASE_COST + (_get_dungeon_player_upgrade_level(upgrade_id) * DUNGEON_PLAYER_UPGRADE_COST_STEP)

func get_dungeon_enemy_capacity() -> int:
	return DUNGEON_ENEMY_CAPACITY_BASE + clampi(dungeon_enemy_capacity_level, 0, DUNGEON_ENEMY_CAPACITY_MAX_LEVEL)

func _get_dungeon_enemy_capacity_upgrade_cost() -> int:
	return int(ceil(float(DUNGEON_ENEMY_CAPACITY_BASE_COST) * pow(DUNGEON_ENEMY_CAPACITY_COST_MULTIPLIER, float(dungeon_enemy_capacity_level))))

func _refresh_dungeon_shop_ui() -> void:
	if _game_system_coin_status != null:
		_game_system_coin_status.text = "Dungeon Coins: %d  •  Every cleared floor pays coins." % coins
	var upgrades := {
		"attack": _dungeon_shop_attack_upgrade_button,
		"health": _dungeon_shop_health_upgrade_button,
		"speed": _dungeon_shop_speed_upgrade_button,
	}
	for upgrade_id_variant in upgrades.keys():
		var upgrade_id := String(upgrade_id_variant)
		var button := upgrades[upgrade_id] as Button
		if button == null:
			continue
		var upgrade_level := _get_dungeon_player_upgrade_level(upgrade_id)
		var upgrade_cost := _get_dungeon_player_upgrade_cost(upgrade_id)
		match upgrade_id:
			"attack":
				button.text = "ATTACK +1%%  •  Lv %d  •  %d Coins" % [upgrade_level, upgrade_cost]
			"health":
				button.text = "MAX HP +1%%  •  Lv %d  •  %d Coins" % [upgrade_level, upgrade_cost]
			"speed":
				button.text = "SPEED +1%%  •  Lv %d  •  %d Coins" % [upgrade_level, upgrade_cost]
		button.disabled = upgrade_level >= SKILL_MAX_LEVEL or coins < upgrade_cost
	if _dungeon_shop_enemy_capacity_upgrade_button != null:
		var capacity_cost := _get_dungeon_enemy_capacity_upgrade_cost()
		_dungeon_shop_enemy_capacity_upgrade_button.text = "ENEMY CAPACITY  •  %d AT ONCE  •  %d COINS" % [get_dungeon_enemy_capacity(), capacity_cost]
		_dungeon_shop_enemy_capacity_upgrade_button.disabled = dungeon_enemy_capacity_level >= DUNGEON_ENEMY_CAPACITY_MAX_LEVEL or coins < capacity_cost
	if _dungeon_shop_starter_ultra_button != null:
		_dungeon_shop_starter_ultra_button.visible = not starter_ultra_roll_claimed
		_dungeon_shop_starter_ultra_button.disabled = starter_ultra_roll_claimed or _floor_reward_roll_active
		_dungeon_shop_starter_ultra_button.text = "STARTER GIFT  •  FREE\n100%% ULTRA DROP  •  5 OF A KIND"
	if _dungeon_shop_mystery_loot_button != null:
		_dungeon_shop_mystery_loot_button.text = "MYSTERY LOOT  •  %d COINS\nULTRA 5%%  •  4× 25%%  •  3× 55%%  •  2× 14.99%%  •  COIN SPECIAL 0.01%%" % MYSTERY_LOOT_ROLL_COST
		_dungeon_shop_mystery_loot_button.disabled = coins < MYSTERY_LOOT_ROLL_COST or _floor_reward_roll_active

func _on_dungeon_player_upgrade_pressed(upgrade_id: String) -> void:
	var upgrade_level := _get_dungeon_player_upgrade_level(upgrade_id)
	if upgrade_level >= SKILL_MAX_LEVEL:
		return
	var upgrade_cost := _get_dungeon_player_upgrade_cost(upgrade_id)
	if not spend_coins(upgrade_cost):
		return
	match upgrade_id:
		"attack":
			attack_skill_level += 1
		"health":
			health_skill_level += 1
		"speed":
			speed_skill_level += 1
		_:
			return
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_refresh_dungeon_shop_ui()
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "%s upgraded to Lv %d" % [upgrade_id.capitalize(), _get_dungeon_player_upgrade_level(upgrade_id)]

func _on_dungeon_enemy_capacity_upgrade_pressed() -> void:
	if dungeon_enemy_capacity_level >= DUNGEON_ENEMY_CAPACITY_MAX_LEVEL:
		return
	var upgrade_cost := _get_dungeon_enemy_capacity_upgrade_cost()
	if not spend_coins(upgrade_cost):
		return
	dungeon_enemy_capacity_level += 1
	_refresh_dungeon_shop_ui()
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "Dungeon capacity upgraded: %d enemies at once" % get_dungeon_enemy_capacity()

func _on_dungeon_mystery_loot_pressed() -> void:
	if _floor_reward_roll_active or not spend_coins(MYSTERY_LOOT_ROLL_COST):
		return
	var outcome := _roll_mystery_loot_outcome()
	var reward := _build_mystery_loot_reward(outcome)
	_save_persistent_state()
	_refresh_dungeon_shop_ui()
	# The reveal owns the whole screen, so leave the shop before it starts.
	_close_game_system_menu()
	_play_floor_reward_roll(reward)

func _on_dungeon_starter_ultra_pressed() -> void:
	if starter_ultra_roll_claimed or _floor_reward_roll_active:
		return
	# Claim before the reveal so closing or reloading during the animation
	# cannot duplicate this one-time reward.
	starter_ultra_roll_claimed = true
	var reward := _build_mystery_loot_reward(GameOfMysteriesOutcome.ULTRA_RARE)
	reward["starter_ultra"] = true
	reward["subtitle"] = "STARTER GIFT  •  100% ULTRA  •  5 OF A KIND"
	_save_persistent_state()
	_refresh_dungeon_shop_ui()
	_close_game_system_menu()
	_play_floor_reward_roll(reward)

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
	_refresh_mouse_mode()
	get_tree().paused = true
	_update_slayer_menu_ui()

func _close_slayer_menu() -> void:
	if _slayer_menu_overlay == null:
		return
	_slayer_menu_open = false
	_slayer_menu_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	_refresh_mouse_mode()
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
		_grant_inventory_item_if_missing(NORMAL_SWORD_ID)
		return
	_inventory_consumed_attack_bonus = 0
	inventory_items = [
		{
			"id": NORMAL_SWORD_ID,
			"name": "Normal Sword",
			"type": "weapon",
			"description": "A reliable iron sword. Equip it to use normal attacks.",
			"count": 1,
			"usable": false,
			"equippable": true,
			"equip_slot": "weapon",
			"accessory_rarity_tier": 0,
			"attack_bonus": 0,
		},
		{
			"id": SMALL_HEAL_POTION_ID,
			"name": "Small Heal Potion",
			"type": "consumable",
			"description": "Restores 5% of your max HP.",
			"count": 2,
			"usable": true,
			"equippable": false,
			"equip_slot": "",
		},
		{
			"id": MEDIUM_HEAL_POTION_ID,
			"name": "Medium Heal Potion",
			"type": "consumable",
			"description": "Restores 15% of your max HP.",
			"count": 1,
			"usable": true,
			"equippable": false,
			"equip_slot": "",
		},
		{
			"id": BIG_HEAL_POTION_ID,
			"name": "Big Heal Potion",
			"type": "consumable",
			"description": "Restores 25% of your max HP and grants +2% max HP regen per second for 3s. Stacks up to 3 times.",
			"count": 1,
			"usable": true,
			"equippable": false,
			"equip_slot": "",
		},
		{
			"id": MANA_POTION_ID,
			"name": "Mana Potion",
			"type": "consumable",
			"description": "Restores 35% of your maximum mana.",
			"count": 1,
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

func _has_all_accessories_starter() -> bool:
	var tag := global.gamertag.strip_edges()
	return tag == "ValiWahlfish" or tag == "Marlon"

func _has_vali_all_accessories_starter() -> bool:
	return global.gamertag.strip_edges() == "ValiWahlfish"

func _has_marlon_system_starter() -> bool:
	return global.gamertag.strip_edges() == "Marlon"

func _has_named_coin_starter() -> bool:
	var tag := global.gamertag.strip_edges()
	return tag == "ValiWahlfish" or tag == "Marlon"

func _grant_inventory_item_if_missing(item_id: String) -> void:
	if _get_inventory_item_count(item_id) > 0:
		return
	var template := _get_inventory_item_template(item_id)
	if template.is_empty():
		return
	template["count"] = maxi(1, int(template.get("count", 1)))
	inventory_items.append(_normalize_inventory_item(template))

func _ensure_game_system_access() -> void:
	_grant_inventory_item_if_missing(SYSTEM_DEBUG_ITEM_ID)

func _grant_named_starter_accessories_if_needed() -> void:
	_ensure_game_system_access()
	_ensure_starter_weapon_equipped()
	_grant_starter_fog_bracelet_if_needed()
	if _has_all_accessories_starter():
		for item_id in VALI_ALL_ACCESSORY_IDS:
			_grant_inventory_item_if_missing(String(item_id))
	if _has_vali_all_accessories_starter():
		_grant_inventory_item_if_missing("taro_sword")
	elif _has_named_starter_slime_ring():
		_grant_inventory_item_if_missing("slime_summon_ring")
	if _has_named_coin_starter() and coins < 100000:
		coins = 100000
		global.coins = coins
	_auto_equip_owned_accessories()
	_ensure_system_quest_state()


func _auto_equip_owned_accessories() -> void:
	# Mobile dungeon mode has no manual accessory loadout: every owned accessory
	# occupies its dedicated slot everywhere, including all dungeon floors.
	for item in inventory_items:
		if not _is_accessory_item(item) or int(item.get("count", 0)) <= 0:
			continue
		var slot := String(item.get("equip_slot", ""))
		var item_id := String(item.get("id", ""))
		if slot.is_empty() or item_id.is_empty():
			continue
		equipped_items[slot] = item_id


func _ensure_starter_weapon_equipped() -> void:
	_grant_inventory_item_if_missing(NORMAL_SWORD_ID)
	if String(equipped_items.get("weapon", "")).is_empty():
		equipped_items["weapon"] = NORMAL_SWORD_ID


func _grant_starter_fog_bracelet_if_needed() -> void:
	# Fog Bracelet is the player's starting ability and has a dedicated slot, so
	# granting/equipping it cannot displace any other accessory.
	_grant_inventory_item_if_missing(DEVASTATION_BRACELET_ITEM_ID)
	equipped_items["devastation_bracelet"] = DEVASTATION_BRACELET_ITEM_ID

func _get_inventory_item_template(item_id: String) -> Dictionary:
	var bait_template := FISHING_BAIT.get_item_template(item_id)
	if not bait_template.is_empty():
		return bait_template
	var fishing_template := FISHING_LOOT.get_item_template(item_id)
	if not fishing_template.is_empty():
		return fishing_template
	var mushroom_template := MUSHROOM_CATALOG.get_item_template(item_id)
	if not mushroom_template.is_empty():
		return mushroom_template
	match item_id:
		"tree_kit":
			return {"id": item_id, "name": "Baumsetzling", "type": "tool", "tool_category": "foraging", "description": "Setzt einen Baum vor dir. Benutzen, um ihn zu platzieren.", "count": 5, "usable": true, "equippable": false, "equip_slot": ""}
		"stone_kit":
			return {"id": item_id, "name": "Stein", "type": "tool", "tool_category": "foraging", "description": "Platziert einen Stein als Deko und Hindernis.", "count": 5, "usable": true, "equippable": false, "equip_slot": ""}
		"log_kit":
			return {"id": item_id, "name": "Baumstamm", "type": "tool", "tool_category": "foraging", "description": "Platziert einen kollidierenden Baumstamm.", "count": 5, "usable": true, "equippable": false, "equip_slot": ""}
		NORMAL_SWORD_ID:
			return {
				"id": NORMAL_SWORD_ID,
				"name": "Normal Sword",
				"type": "weapon",
				"description": "A reliable iron sword. Equip it to use normal attacks.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "weapon",
				"accessory_rarity_tier": 0,
				"attack_bonus": 0,
			}
		BANANA_RANG_ID:
			return {
				"id": BANANA_RANG_ID,
				"name": "Banana Rang",
				"type": "weapon",
				"description": "Ultra-rare returning weapon. Flies straight out, deals DPS for 4 seconds at the endpoint, then returns for double damage. Every copy allows one more Banana Rang in the air at once.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "weapon",
				"accessory_rarity_tier": ACCESSORY_RARITY_NAMES.size() - 1,
				"attack_bonus": 0,
			}
		PHOENIX_WHIP_ID:
			return {
				"id": PHOENIX_WHIP_ID,
				"name": "Phönixpeitsche",
				"type": "weapon",
				"description": "Feuert fünf goldene Phönixschuppen. Jede Schuppe korrigiert ihre Flugbahn genau einmal um höchstens 45° zum nächsten Gegner.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "weapon",
				"accessory_rarity_tier": ACCESSORY_RARITY_NAMES.size() - 1,
				"attack_bonus": 0,
			}
		ANCIENT_MONSTER_RING_ID:
			return {
				"id": ANCIENT_MONSTER_RING_ID,
				"name": "Monster Ring",
				"type": "accessory",
				"category": "Dwarfen Treasure",
				"description": "Dwarfen Treasure\n\n\"Monsters do not fear their own kind.\"\n\nAn ancient ring of unknown origin, said to blur the fragile boundary between man and monster.\n\nWhile worn, creatures that once hungered for your demise will gaze upon you as one of their own. They shall not raise claw nor fang against you, unless you give them reason to.\n\nBut such a gift does not come without a price.\n\nThose who once called you friend will feel an inexplicable dread in your presence. Familiar faces will turn away, conversations will fall silent, and even the bravest souls will sense that something within you is terribly, terribly wrong.\n\nFor the ring does not merely deceive monsters into believing you are one of them.\n\nPerhaps it simply allows them to recognize what everyone else has failed to see.\n\nAfter all... perhaps the real monster was you from the very beginning.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "ancient_monster_ring_slot",
				"accessory_rarity_tier": ACCESSORY_RARITY_NAMES.size() - 1,
			}
		"heal_potion", BIG_HEAL_POTION_ID:
			return {
				"id": BIG_HEAL_POTION_ID,
				"name": "Big Heal Potion",
				"type": "consumable",
				"description": "Restores 25% of your max HP and grants +2% max HP regen per second for 3s. Stacks up to 3 times.",
				"count": 0,
				"usable": true,
				"equippable": false,
				"equip_slot": "",
			}
		MANA_POTION_ID:
			return {
				"id": MANA_POTION_ID,
				"name": "Mana Potion",
				"type": "consumable",
				"description": "Restores 35% of your maximum mana.",
				"count": 0,
				"usable": true,
				"equippable": false,
				"equip_slot": "",
			}
		SMALL_HEAL_POTION_ID:
			return {
				"id": SMALL_HEAL_POTION_ID,
				"name": "Small Heal Potion",
				"type": "consumable",
				"description": "Restores 5% of your max HP.",
				"count": 0,
				"usable": true,
				"equippable": false,
				"equip_slot": "",
			}
		MEDIUM_HEAL_POTION_ID:
			return {
				"id": MEDIUM_HEAL_POTION_ID,
				"name": "Medium Heal Potion",
				"type": "consumable",
				"description": "Restores 15% of your max HP.",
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
		WHEAT_ITEM_ID:
			return {
				"id": WHEAT_ITEM_ID,
				"name": "Wheat",
				"type": "consumable",
				"description": "Use 20 Wheat to craft one Tame Deer item.",
				"count": 0,
				"usable": true,
				"equippable": false,
				"equip_slot": "",
			}
		TAME_DEER_ITEM_ID:
			return {
				"id": TAME_DEER_ITEM_ID,
				"name": "Tame Deer",
				"type": "consumable",
				"description": "Press Use and let the taming circle touch a deer in Forrest or Foggy Valley to unlock the Deer Pet.",
				"count": 0,
				"usable": true,
				"equippable": false,
				"equip_slot": "",
			}
		TAME_FOX_ITEM_ID:
			return {
				"id": TAME_FOX_ITEM_ID,
				"name": "Tame Fox",
				"type": "consumable",
				"description": "Press Use and let the taming circle touch a fox in Forrest or Foggy Valley to unlock the Fox Pet.",
				"count": 0,
				"usable": true,
				"equippable": false,
				"equip_slot": "",
			}
		TURKEY_TAMER_ITEM_ID:
			return {
				"id": TURKEY_TAMER_ITEM_ID,
				"name": "Turkey Tamer",
				"type": "tool",
				"description": "A permanent taming permit. Press Use and let the taming circle touch a turkey to unlock the Turkey Pet.",
				"count": 0,
				"usable": true,
				"equippable": false,
				"equip_slot": "",
			}
		SYSTEM_DEBUG_ITEM_ID:
			return {
				"id": SYSTEM_DEBUG_ITEM_ID,
				"name": "The Volklore",
				"type": "chronicle",
				"description": "A living folklore bound to Necron's memory. Its pages reveal only deeds that belong to his path.",
				"count": 0,
				"usable": true,
				"equippable": false,
				"equip_slot": "",
			}
		"deer_meat":
			return {
				"id": "deer_meat",
				"name": "Deer Meat",
				"type": "consumable",
				"description": "Fresh deer meat. Cooking it takes 60 seconds before it becomes cooked deer.",
				"count": 0,
				"usable": true,
				"equippable": false,
				"equip_slot": "",
			}
		"fox_pelt":
			return {
				"id": "fox_pelt",
				"name": "Fox Pelt",
				"type": "material",
				"description": "Soft fur dropped by foxes.",
				"count": 0,
				"usable": false,
				"equippable": false,
				"equip_slot": "",
			}
		"turkey_drumstick":
			return {
				"id": "turkey_drumstick",
				"name": "Turkey Drumstick",
				"type": "material",
				"description": "A drumstick dropped by turkeys.",
				"count": 0,
				"usable": false,
				"equippable": false,
				"equip_slot": "",
			}
		"cooked_deer":
			return {
				"id": "cooked_deer",
				"name": "Cooked Deer",
				"type": "consumable",
				"description": "Use 10 Cooked Deer to craft one Tame Fox item.",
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
		"taro_sword":
			return {
				"id": "taro_sword",
				"name": "Taro Sword",
				"type": "weapon",
				"description": "A blade stolen from Taro. It grants a strong attack bonus when equipped.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "weapon",
				"accessory_rarity_tier": 5,
				"attack_bonus": 12,
				"night_attack_bonus": 10,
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
		DEVASTATION_BRACELET_ITEM_ID:
			return {
				"id": DEVASTATION_BRACELET_ITEM_ID,
				"name": "Bracelet of Devastation",
				"type": "accessory",
				"description": "A silver bracelet taken from the Slime King. Equip it, then press the Bracelet Power key to enter the mist-shrouded Wraith World, cloak nearby beings in watching fog-eyes, stop the outside world and vanish from enemy sight. Attack freely from within the fog.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "devastation_bracelet",
				"accessory_rarity_tier": 5,
				"base_attack_bonus": 8,
				"attack_bonus": 8,
				"base_crit_bonus": 0.10,
				"crit_bonus": 0.10,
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
				"description": "A sharpened lens that grants +8% crit chance and boosts intelligence.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "lens",
				"accessory_rarity_tier": 1,
				"base_crit_bonus": 0.08,
				"crit_bonus": 0.08,
				"base_intelligence_bonus": 40,
				"intelligence_bonus": 40,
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
				"description": "A burning badge that grants +6 attack, +4% crit chance, and intelligence.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "badge",
				"accessory_rarity_tier": 4,
				"base_attack_bonus": 6,
				"attack_bonus": 6,
				"base_crit_bonus": 0.04,
				"crit_bonus": 0.04,
				"base_intelligence_bonus": 60,
				"intelligence_bonus": 60,
			}
		LIFEBLOOM_PRISM_ID:
			return {
				"id": LIFEBLOOM_PRISM_ID,
				"name": "Lifebloom Prism",
				"type": "accessory",
				"description": "A living crystal that channels 5% of your health regeneration into additional mana regeneration.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "lifebloom_prism_slot",
				"accessory_rarity_tier": 4,
				"mana_from_health_regen_ratio": LIFEBLOOM_MANA_FROM_HEALTH_REGEN_RATIO,
			}
		"eye_of_the_one":
			return {
				"id": "eye_of_the_one",
				"name": "The eye of the ONE",
				"type": "accessory",
				"description": "At Dungeon Level 50 this awakens. Equip it to place a domain orb that buffs you, burns nearby enemies for 0.5% max HP per second, lets you recall back to it, and sharpens your intelligence.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "one_eye",
				"accessory_rarity_tier": 5,
				"base_intelligence_bonus": 120,
				"intelligence_bonus": 120,
			}
		"wither_shield_rune":
			return {
				"id": "wither_shield_rune",
				"name": "Unholy Shield Rune",
				"type": "accessory",
				"description": "Creates an 18% bonus HP shield. It can save lethal hits, then recharges after 6 seconds.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "wither_shield_rune_slot",
				"accessory_rarity_tier": 5,
			}
		"wither_explosion_rune":
			return {
				"id": "wither_explosion_rune",
				"name": "Unholy Explosion Rune",
				"type": "accessory",
				"description": "Creates a close-range explosion every 2.4 seconds that deals 1.25% max HP to nearby enemies. Dash explosions deal the damage of one normal hit.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "wither_explosion_rune_slot",
				"accessory_rarity_tier": 5,
			}
		"wither_warp_rune":
			return {
				"id": "wither_warp_rune",
				"name": "Unholy Warp Rune",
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
				"name": "Unholy Heal Rune",
				"type": "accessory",
				"description": "Heals 0.8% max HP per attack, or 1.4% as Healer, with an 8% max-HP-per-second cap.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "wither_heal_rune_slot",
				"accessory_rarity_tier": 5,
				"base_intelligence_bonus": 90,
				"intelligence_bonus": 90,
			}
		"rift_echo_sigil":
			return {
				"id": "rift_echo_sigil",
				"name": "Foggy Echo Sigil",
				"type": "accessory",
				"description": "An unstable sigil fed by Foggy kills. Equip it to gain +12 attack, +8 defense, +15 speed, and intelligence.",
				"count": 0,
				"usable": false,
				"equippable": true,
				"equip_slot": "rift_echo_sigil_slot",
				"accessory_rarity_tier": 5,
				"base_attack_bonus": 12,
				"attack_bonus": 12,
				"base_defense_bonus": 8,
				"defense_bonus": 8,
				"base_speed_bonus": 15.0,
				"speed_bonus": 15.0,
				"base_intelligence_bonus": 80,
				"intelligence_bonus": 80,
			}
		"torch_small_unlock":
			return {
				"id": "torch_small_unlock",
				"name": "Small Torch",
				"type": "torch_unlock",
				"description": "Unlocks small torches for night placement with T. Small area, 30s burn time, 50 HP.",
				"count": 0,
				"usable": false,
				"equippable": false,
				"equip_slot": "",
			}
		"torch_medium_unlock":
			return {
				"id": "torch_medium_unlock",
				"name": "Medium Torch",
				"type": "torch_unlock",
				"description": "Unlocks medium torches for night placement with T. Better range, 45s burn time, 80 HP.",
				"count": 0,
				"usable": false,
				"equippable": false,
				"equip_slot": "",
			}
		"torch_medium_big_unlock":
			return {
				"id": "torch_medium_big_unlock",
				"name": "Medium Big Torch",
				"type": "torch_unlock",
				"description": "Unlocks medium-big torches for night placement with T. Large range, 60s burn time, 110 HP.",
				"count": 0,
				"usable": false,
				"equippable": false,
				"equip_slot": "",
			}
		"torch_big_unlock":
			return {
				"id": "torch_big_unlock",
				"name": "Big Torch",
				"type": "torch_unlock",
				"description": "Unlocks big torches for night placement with T. Very large range, 75s burn time, 140 HP.",
				"count": 0,
				"usable": false,
				"equippable": false,
				"equip_slot": "",
			}
		"torch_dungeon_unlock":
			return {
				"id": "torch_dungeon_unlock",
				"name": "Dungeon Torch",
				"type": "torch_unlock",
				"description": "An upgraded big torch. Same look, double light radius, and placing it grants 10s immunity against damage.",
				"count": 0,
				"usable": false,
				"equippable": false,
				"equip_slot": "",
			}
		_:
			return {}

func _is_torch_unlock_item_id(item_id: String) -> bool:
	return TORCH_UNLOCK_ITEM_IDS.has(item_id)

func _get_torch_unlock_requirement(item_id: String) -> String:
	return String(TORCH_UNLOCK_REQUIREMENTS.get(item_id, ""))

func _get_shop_item_price(item_id: String, item_template: Dictionary) -> int:
	var bait := FISHING_BAIT.get_data(item_id)
	if not bait.is_empty():
		return int(bait["price"])
	match item_id:
		SMALL_HEAL_POTION_ID:
			return SMALL_HEAL_POTION_COST
		MEDIUM_HEAL_POTION_ID:
			return MEDIUM_HEAL_POTION_COST
		BIG_HEAL_POTION_ID:
			return BIG_HEAL_POTION_COST
		WHEAT_ITEM_ID:
			return WHEAT_PRICE
		TURKEY_TAMER_ITEM_ID:
			return TURKEY_TAMER_PRICE
	if _is_torch_unlock_item_id(item_id):
		return int(TORCH_SHOP_PRICES.get(item_id, 0))
	return _get_accessory_shop_price(item_template)

func _get_shop_item_block_reason(item_id: String) -> String:
	if item_id == TURKEY_TAMER_ITEM_ID:
		if _has_inventory_item(TURKEY_TAMER_ITEM_ID) or not _get_pet_state(TURKEY_PET_ID).is_empty():
			return "Owned"
	if not _is_torch_unlock_item_id(item_id):
		return ""
	if _has_inventory_item(item_id):
		return "Owned"
	var requirement_id := _get_torch_unlock_requirement(item_id)
	if not requirement_id.is_empty() and not _has_inventory_item(requirement_id):
		var required_item := _get_inventory_item_template(requirement_id)
		return "Need %s first" % String(required_item.get("name", requirement_id))
	return ""

func _can_buy_inventory_shop_item(item_id: String, item_template: Dictionary, show_feedback: bool = false) -> bool:
	item_id = _get_legacy_inventory_item_id(item_id)
	if item_template.is_empty():
		return false
	var block_reason := _get_shop_item_block_reason(item_id)
	if not block_reason.is_empty():
		if show_feedback and _feedback_label != null:
			_feedback_label.text = block_reason
		return false
	var price := _get_shop_item_price(item_id, item_template)
	if coins < price:
		if show_feedback and _feedback_label != null:
			_feedback_label.text = "Not enough coins"
		return false
	return true

func _get_visible_shop_torch_item_ids() -> Array[String]:
	var visible: Array[String] = []
	if _has_inventory_item("torch_dungeon_unlock"):
		return visible
	var highest_owned_index := -1
	for i in range(TORCH_SHOP_ITEM_IDS.size()):
		if _has_inventory_item(String(TORCH_SHOP_ITEM_IDS[i])):
			highest_owned_index = i
	var next_index := highest_owned_index + 1
	if next_index >= 0 and next_index < TORCH_SHOP_ITEM_IDS.size():
		visible.append(String(TORCH_SHOP_ITEM_IDS[next_index]))
	return visible

func _get_highest_unlocked_torch_item_id() -> String:
	for i in range(TORCH_UNLOCK_ITEM_IDS.size() - 1, -1, -1):
		var item_id := String(TORCH_UNLOCK_ITEM_IDS[i])
		if _has_inventory_item(item_id):
			return item_id
	return ""

func _set_owned_torch_unlock(item_id: String) -> void:
	if not _is_torch_unlock_item_id(item_id):
		return
	var found := false
	for i in range(inventory_items.size()):
		var item := inventory_items[i]
		var existing_id := String(item.get("id", ""))
		if not _is_torch_unlock_item_id(existing_id):
			continue
		if existing_id == item_id:
			item["count"] = 1
			inventory_items[i] = _normalize_inventory_item(item)
			found = true
		else:
			item["count"] = 0
			inventory_items[i] = item
	if not found:
		var template := _get_inventory_item_template(item_id)
		if template.is_empty():
			return
		template["count"] = 1
		inventory_items.append(_normalize_inventory_item(template))
	_compact_inventory_items()

func _get_highest_unlocked_torch_tier_id() -> String:
	var item_id := _get_highest_unlocked_torch_item_id()
	if item_id.is_empty():
		return ""
	return String(TORCH_ITEM_TIERS.get(item_id, "small"))

func _get_torch_parent_node() -> Node2D:
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return null
	var ysort_root := current_scene.get_node_or_null("ground/cliff/ysort") as Node2D
	if ysort_root == null:
		return current_scene as Node2D
	var torch_root := ysort_root.get_node_or_null("TorchInstances") as Node2D
	if torch_root != null:
		return torch_root
	torch_root = Node2D.new()
	torch_root.name = "TorchInstances"
	ysort_root.add_child(torch_root)
	return torch_root

func _get_torch_place_direction() -> Vector2:
	var direction := _get_movement_input()
	if direction != Vector2.ZERO:
		return direction.normalized()
	match current_dir:
		"left":
			return Vector2.LEFT
		"right":
			return Vector2.RIGHT
		"up":
			return Vector2.UP
		_:
			return Vector2.DOWN

func _try_place_map_item(item_id: String) -> bool:
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return false
	var placement_parent := current_scene.get_node_or_null("ground/cliff/ysort") as Node2D
	if placement_parent == null:
		placement_parent = current_scene.get_node_or_null("ysort") as Node2D
	if placement_parent == null:
		if _feedback_label != null:
			_feedback_label.text = "Hier kannst du keine Map-Objekte platzieren"
		return false
	var packed_scene: PackedScene
	var offset_distance := 76.0
	match item_id:
		"tree_kit":
			packed_scene = PLACEABLE_TREE_SCENE
			offset_distance = 104.0
		"stone_kit":
			packed_scene = PLACEABLE_STONE_SCENE
		"log_kit":
			packed_scene = PLACEABLE_LOG_SCENE
			offset_distance = 86.0
		_:
			return false
	var place_position := global_position + _get_torch_place_direction() * offset_distance
	var tile_layers := current_scene.find_children("*", "TileMapLayer", true, false)
	for tile_layer_variant in tile_layers:
		var tile_layer := tile_layer_variant as TileMapLayer
		if tile_layer == null:
			continue
		var layer_name := String(tile_layer.name).to_lower()
		if layer_name.contains("water") or layer_name.contains("cliff"):
			var cell := tile_layer.local_to_map(tile_layer.to_local(place_position))
			if tile_layer.get_cell_source_id(cell) >= 0:
				if _feedback_label != null:
					_feedback_label.text = "Du kannst nicht auf Wasser oder Felsen bauen"
				return false
	var shape := CircleShape2D.new()
	shape.radius = 30.0 if item_id != "stone_kit" else 16.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, place_position)
	query.collision_mask = 1
	query.exclude = [get_rid()]
	for tile_layer_variant in tile_layers:
		var tile_layer := tile_layer_variant as TileMapLayer
		if tile_layer != null and tile_layer.is_inside_tree():
			query.exclude.append(tile_layer.get_rid())
	var space_state := get_world_2d().direct_space_state
	if not space_state.intersect_shape(query, 1).is_empty():
		if _feedback_label != null:
			_feedback_label.text = "Dort ist kein Platz"
		return false
	var placed := packed_scene.instantiate() as Node2D
	if placed == null:
		return false
	placed.add_to_group("player_placed_map_item")
	placement_parent.add_child(placed)
	placed.global_position = place_position
	if _feedback_label != null:
		_feedback_label.text = "%s platziert" % String(_get_inventory_item_template(item_id).get("name", "Objekt"))
	return true

func _try_place_torch() -> void:
	if not alive:
		return
	if global.get_active_night_factor() < TORCH_PLACE_NIGHT_THRESHOLD:
		if _feedback_label != null:
			_feedback_label.text = "Torches can only be placed at night"
		return
	var unlocked_torch_item := _get_highest_unlocked_torch_item_id()
	if unlocked_torch_item.is_empty():
		if _feedback_label != null:
			_feedback_label.text = "Buy a torch in the shop first"
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _torch_place_cooldown_until:
		if _feedback_label != null:
			_feedback_label.text = "Torch cooldown: %.1fs" % (_torch_place_cooldown_until - now)
		return
	var torch_parent := _get_torch_parent_node()
	if torch_parent == null or TORCH_SCENE == null:
		return
	var place_position := global_position + (_get_torch_place_direction() * TORCH_PLACE_OFFSET)
	for torch_variant in get_tree().get_nodes_in_group("placed_torch"):
		var torch_node := torch_variant as Node2D
		if torch_node == null or not is_instance_valid(torch_node):
			continue
		if torch_node.global_position.distance_to(place_position) < 28.0:
			if _feedback_label != null:
				_feedback_label.text = "Too close to another torch"
			return
	var torch_instance := TORCH_SCENE.instantiate()
	if torch_instance == null:
		return
	torch_parent.add_child(torch_instance)
	var torch_node_2d := torch_instance as Node2D
	if torch_node_2d != null:
		torch_node_2d.global_position = place_position
	if torch_instance.has_method("configure_torch"):
		torch_instance.call("configure_torch", _get_highest_unlocked_torch_tier_id())
	_torch_place_cooldown_until = now + TORCH_PLACE_COOLDOWN
	if _feedback_label != null:
		var torch_template := _get_inventory_item_template(unlocked_torch_item)
		_feedback_label.text = "%s placed" % String(torch_template.get("name", "Torch"))

func _has_eye_of_the_one_equipped() -> bool:
	return String(equipped_items.get("one_eye", "")) == DOMAIN_ORB_ITEM_ID

func has_bracelet_of_devastation_equipped() -> bool:
	return String(equipped_items.get("devastation_bracelet", "")) == DEVASTATION_BRACELET_ITEM_ID

func grant_bracelet_of_devastation() -> void:
	if _has_inventory_item(DEVASTATION_BRACELET_ITEM_ID):
		return
	add_inventory_loot(DEVASTATION_BRACELET_ITEM_ID, 1, true, {
		"source": "slime_king",
		"title": "SLIME KING'S TROPHY",
	})

func _try_use_domain_orb() -> void:
	if not alive:
		return
	if _active_domain_orb != null and is_instance_valid(_active_domain_orb):
		var return_position := _active_domain_orb.global_position
		_destroy_domain_orb(false)
		global_position = return_position
		velocity = Vector2.ZERO
		dash_velocity = Vector2.ZERO
		is_dashing = false
		_refresh_dynamic_combat_context(true)
		if _feedback_label != null:
			_feedback_label.text = "Returned to your Domain"
		return
	if not _has_eye_of_the_one_equipped():
		if _feedback_label != null:
			_feedback_label.text = "Equip The eye of the ONE first"
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _domain_orb_cooldown_until:
		if _feedback_label != null:
			_feedback_label.text = "Domain cooldown: %.1fs" % (_domain_orb_cooldown_until - now)
		return
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	for orb_variant in get_tree().get_nodes_in_group("domain_orb"):
		if orb_variant is Node and orb_variant != _active_domain_orb:
			(orb_variant as Node).queue_free()
	var orb_node := _create_domain_orb_node()
	scene_root.add_child(orb_node)
	orb_node.global_position = global_position + (_get_torch_place_direction() * DOMAIN_ORB_PLACE_OFFSET)
	orb_node.set_meta("placed_at", now)
	_active_domain_orb = orb_node
	_domain_orb_cooldown_until = now + (DOMAIN_ORB_COOLDOWN * _get_active_ability_cooldown_multiplier())
	_trigger_turkey_pet_camouflage()
	_refresh_dynamic_combat_context(true)
	_update_cooldown_ui()
	if _feedback_label != null:
		_feedback_label.text = "Domain Orb placed"

func _create_domain_orb_node() -> Node2D:
	var orb_root := Node2D.new()
	orb_root.name = "DomainOrb"
	orb_root.z_as_relative = false
	orb_root.z_index = 175
	orb_root.add_to_group("domain_orb")

	var outer_halo := Polygon2D.new()
	outer_halo.name = "OuterHalo"
	outer_halo.polygon = _make_circle_polygon(DOMAIN_ORB_RADIUS, 48)
	outer_halo.color = Color(0.70, 0.88, 1.0, 0.08)
	orb_root.add_child(outer_halo)

	var ring := Line2D.new()
	ring.name = "Ring"
	ring.width = 4.0
	ring.antialiased = true
	ring.closed = true
	ring.default_color = Color(0.92, 0.97, 1.0, 0.66)
	ring.points = _make_circle_polygon(DOMAIN_ORB_RADIUS, 48)
	orb_root.add_child(ring)

	var inner_halo := Polygon2D.new()
	inner_halo.name = "InnerHalo"
	inner_halo.polygon = _make_circle_polygon(42.0, 30)
	inner_halo.color = Color(0.84, 0.92, 1.0, 0.20)
	orb_root.add_child(inner_halo)

	var core := _create_eye_of_the_one_visual()
	if core != null:
		core.name = "Core"
		core.scale = Vector2(4.9, 4.9)
		orb_root.add_child(core)

	return orb_root

func _create_eye_of_the_one_visual() -> Node2D:
	var eye_instance := EYE_OF_THE_ONE_SCENE.instantiate() as Node2D
	if eye_instance == null:
		return null
	var eye_sprite := eye_instance.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if eye_sprite != null:
		eye_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if eye_sprite.sprite_frames != null:
			eye_sprite.play(eye_sprite.animation)
	return eye_instance

func _update_domain_orb_lifecycle(delta: float) -> void:
	if _active_domain_orb == null or not is_instance_valid(_active_domain_orb):
		_domain_orb_damage_tick_accumulator = 0.0
		if _domain_orb_buff_active:
			_domain_orb_buff_active = false
			_refresh_dynamic_combat_context(true)
		_active_domain_orb = null
		return
	var placed_at := float(_active_domain_orb.get_meta("placed_at", Time.get_ticks_msec() / 1000.0))
	var now := Time.get_ticks_msec() / 1000.0
	var age := now - placed_at
	if age >= DOMAIN_ORB_DURATION:
		_destroy_domain_orb(true)
		return
	_domain_orb_damage_tick_accumulator += maxf(0.0, delta)
	while _domain_orb_damage_tick_accumulator >= DOMAIN_ORB_DAMAGE_INTERVAL:
		_domain_orb_damage_tick_accumulator -= DOMAIN_ORB_DAMAGE_INTERVAL
		_apply_domain_orb_damage_tick()
	var pulse := 0.94 + (0.08 * sin((age * 3.2) + 0.4))
	var outer_halo := _active_domain_orb.get_node_or_null("OuterHalo") as Polygon2D
	if outer_halo != null:
		outer_halo.color.a = 0.06 + (0.02 * pulse)
	var ring := _active_domain_orb.get_node_or_null("Ring") as Line2D
	if ring != null:
		ring.width = 3.4 + (0.6 * pulse)
		ring.default_color = Color(0.92, 0.97, 1.0, 0.58 + (0.10 * pulse))
	var inner_halo := _active_domain_orb.get_node_or_null("InnerHalo") as Polygon2D
	if inner_halo != null:
		inner_halo.scale = Vector2.ONE * (0.96 + (0.08 * pulse))
		inner_halo.color.a = 0.18 + (0.05 * pulse)
	var core := _active_domain_orb.get_node_or_null("Core") as Node2D
	if core != null:
		core.scale = Vector2.ONE * (4.55 + (0.55 * pulse))

func _apply_domain_orb_damage_tick() -> void:
	if _active_domain_orb == null or not is_instance_valid(_active_domain_orb):
		return
	var orb_position := _active_domain_orb.global_position
	for enemy_variant in get_tree().get_nodes_in_group("damageable_enemy"):
		if enemy_variant == null or not is_instance_valid(enemy_variant):
			continue
		var enemy := enemy_variant as Node2D
		if enemy == self or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not enemy.is_alive():
			continue
		if enemy.global_position.distance_to(orb_position) > DOMAIN_ORB_RADIUS:
			continue
		if not enemy.has_method("take_damage"):
			continue
		if not _node_has_property(enemy, "current_max_health"):
			continue
		var enemy_max_health := maxi(1, int(enemy.get("current_max_health")))
		var percent_damage := maxi(1, _clamp_positive_combat_int(float(enemy_max_health) * DOMAIN_ORB_DAMAGE_MAX_HEALTH_RATIO, 1))
		var payload := {
			"source": self,
			"base_damage": percent_damage,
			"crit_bonus": 1.0,
			"is_crit": false,
			"knockback": 0.0,
			"team_tag": team_tag,
			"allow_ferocity": false,
		}
		enemy.take_damage(payload)

func _destroy_domain_orb(expired: bool) -> void:
	if _active_domain_orb != null and is_instance_valid(_active_domain_orb):
		_active_domain_orb.queue_free()
	_active_domain_orb = null
	_domain_orb_damage_tick_accumulator = 0.0
	_domain_orb_buff_active = false
	_refresh_dynamic_combat_context(true)
	_update_cooldown_ui()
	if expired and _feedback_label != null:
		_feedback_label.text = "Your Domain faded"

func _is_domain_orb_buff_zone_active() -> bool:
	return _active_domain_orb != null and is_instance_valid(_active_domain_orb) and global_position.distance_to(_active_domain_orb.global_position) <= DOMAIN_ORB_RADIUS

func _refresh_dynamic_combat_context(force_refresh: bool = false) -> void:
	var dungeon_active := _is_dungeon_scene_active()
	var orb_active := _is_domain_orb_buff_zone_active()
	if not force_refresh and dungeon_active == _dynamic_dungeon_bonus_active and orb_active == _domain_orb_buff_active:
		return
	_dynamic_dungeon_bonus_active = dungeon_active
	_domain_orb_buff_active = orb_active
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_update_level_label()
	_update_cooldown_ui()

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
	var base_intelligence := int(item.get("base_intelligence_bonus", 0))
	item["attack_bonus"] = int(round(float(base_attack) * total_multiplier))
	item["defense_bonus"] = int(round(float(base_defense) * total_multiplier))
	item["health_bonus"] = int(round(float(base_health) * total_multiplier))
	item["speed_bonus"] = base_speed * total_multiplier
	item["crit_bonus"] = base_crit * total_multiplier
	item["range_bonus"] = base_range * total_multiplier
	item["intelligence_bonus"] = int(round(float(base_intelligence) * total_multiplier))
	item["accessory_rarity_tier"] = rarity_tier
	return item

func _get_legacy_inventory_item_id(item_id: String) -> String:
	if item_id == "heal_potion":
		return BIG_HEAL_POTION_ID
	return item_id

func _normalize_inventory_item(item: Dictionary) -> Dictionary:
	var item_id := _get_legacy_inventory_item_id(String(item.get("id", "")))
	var template := _get_inventory_item_template(item_id)
	if template.is_empty():
		return item.duplicate(true)
	var normalized := template.duplicate(true)
	normalized["id"] = item_id
	for key in item.keys():
		normalized[key] = item[key]
	normalized["id"] = item_id
	if template.has("name"):
		normalized["name"] = template.get("name", normalized.get("name", "Item"))
	if template.has("description"):
		normalized["description"] = template.get("description", normalized.get("description", ""))
	if template.has("type"):
		normalized["type"] = template.get("type", normalized.get("type", "unknown"))
	if template.has("usable"):
		normalized["usable"] = template.get("usable", normalized.get("usable", false))
	if template.has("equippable"):
		normalized["equippable"] = template.get("equippable", normalized.get("equippable", false))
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
	var item_type := String(item.get("type", ""))
	if item_type == "pet" or item_type == "weapon":
		return false
	return bool(item.get("equippable", false)) and not String(item.get("equip_slot", "")).is_empty()

func _is_weapon_item(item: Dictionary) -> bool:
	return String(item.get("type", "")) == "weapon" or String(item.get("equip_slot", "")) == "weapon"

func _is_special_inventory_item(item: Dictionary) -> bool:
	if not _is_accessory_item(item):
		return false
	return int(item.get("accessory_rarity_tier", 0)) >= ACCESSORY_RARITY_NAMES.size() - 1

func _get_item_display_name(item: Dictionary) -> String:
	var template := _get_inventory_item_template(String(item.get("id", "")))
	var item_name := String(template.get("name", item.get("name", "Item"))) if not template.is_empty() else String(item.get("name", "Item"))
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
	var intelligence_bonus := int(item.get("intelligence_bonus", 0))
	if intelligence_bonus != 0:
		lines.append("Intelligence +%d" % intelligence_bonus)
	var mana_conversion_ratio := float(item.get("mana_from_health_regen_ratio", 0.0))
	if mana_conversion_ratio > 0.0:
		lines.append("Health Regen -> Mana Regen: %.0f%%" % (mana_conversion_ratio * 100.0))
	return lines

func _get_inventory_item_description(item: Dictionary) -> String:
	var description := String(item.get("description", ""))
	var item_id := String(item.get("id", ""))
	if String(item.get("type", "")) == "pet":
		var pet_level := int(item.get("pet_level", 1))
		var current_xp_value := int(item.get("pet_xp", 0))
		var next_xp_value := int(item.get("pet_next_xp", 0))
		var pet_display_name := _get_pet_display_name(item_id)
		var status_text := "Equipped" if bool(item.get("pet_equipped", false)) else "Not equipped"
		description = "A loyal companion. Only one pet can be equipped at once."
		description += "\n\nStatus: %s" % status_text
		description += "\nPet: %s" % pet_display_name
		description += "\nLevel: %d / %d" % [pet_level, FOX_PET_LEVEL_MAX]
		description += "\nXP: %d" % current_xp_value
		if next_xp_value > 0:
			description += "\nNext level cost: %d XP" % next_xp_value
		else:
			description += "\nNext level cost: MAX"
		description += "\n\nAbilities:"
		match item_id:
			FOX_PET_ID:
				var attack_bonus_pct := _get_active_fox_pet_attack_bonus_ratio_for_level(pet_level) * 100.0
				var crit_damage_bonus_pct := _get_active_fox_pet_crit_damage_bonus_ratio_for_level(pet_level) * 100.0
				var intelligence_bonus_value := _get_active_fox_pet_intelligence_bonus_for_level(pet_level)
				var fox_damage_bonus_pct := _get_fox_pet_companion_damage_bonus_ratio_for_level(pet_level) * 100.0
				var fox_speed_bonus_pct := _get_fox_pet_companion_speed_bonus_ratio_for_level(pet_level) * 100.0
				description += "\nForest Instinct"
				description += "\nAttack +%.1f%% and Crit Damage +%.1f%%" % [attack_bonus_pct, crit_damage_bonus_pct]
				description += "\n\nArcane Tail"
				description += "\nIntelligence +%d" % intelligence_bonus_value
				description += "\n\nPredator's Pounce"
				description += "\nFox Damage +%.1f%% and Fox Speed +%.1f%%" % [fox_damage_bonus_pct, fox_speed_bonus_pct]
				description += "\n\nGuardian Escape"
				description += "\nDrops to 1%% HP, hides behind you, and returns after healing to 20%%."
			DEER_PET_ID:
				description += "\nStone Antlers"
				description += "\nAttack +%.1f%%, HP +%.1f%%, Range +%.0f" % [
					_get_active_deer_pet_attack_bonus_ratio_for_level(pet_level) * 100.0,
					_get_active_deer_pet_health_bonus_ratio_for_level(pet_level) * 100.0,
					_get_active_deer_pet_range_bonus_for_level(pet_level)
				]
				description += "\n\nLast Stand"
				description += "\nBelow 20%% HP: 20%% damage reduction, 40%% max-HP shield, and +40%% damage for 12s."
				description += "\n\nRicochet"
				description += "\nUp to %.1f%% chance to reflect incoming hits." % (_get_active_deer_pet_ricochet_chance_for_level(pet_level) * 100.0)
				description += "\n\nToss"
				description += "\nEvery %d hits, launch a target and deal %.0fx damage." % [DEER_PET_TOSS_HIT_COUNT, DEER_PET_TOSS_DAMAGE_MULTIPLIER]
			TURKEY_PET_ID:
				description += "\nQuick Hands"
				description += "\nAbility cooldowns reduced by %.1f%%." % (_get_active_turkey_pet_cooldown_reduction_for_level(pet_level) * 100.0)
				description += "\n\nCamouflage"
				description += "\nAfter using an ability, gain up to %d bonus defense for 20s." % _get_active_turkey_pet_camouflage_defense_bonus_for_level(pet_level)
				description += "\n\nInsightful"
				description += "\nIntelligence +%d and up to %.1f%% chance to not consume mana." % [
					_get_active_turkey_pet_intelligence_bonus_for_level(pet_level),
					_get_active_turkey_pet_mana_save_chance_for_level(pet_level) * 100.0
				]
		description += "\n\nThis pet scales its own combat stats with your power."
		return description
	if _is_torch_unlock_item_id(item_id):
		var requirement_id := _get_torch_unlock_requirement(item_id)
		if not requirement_id.is_empty():
			var requirement_name := String(_get_inventory_item_template(requirement_id).get("name", requirement_id))
			description += "\n\nUnlock requirement: %s" % requirement_name
		description += "\n\nPlace with T at night. Cooldown: 3s. Torches weaken nearby slimes and Taro."
		if item_id == "torch_big_unlock":
			description += "\n\nUpgrade: %d coins -> Dungeon Torch" % DUNGEON_TORCH_UPGRADE_COST
		elif item_id == "torch_dungeon_unlock":
			description += "\n\nDungeon bonus: the torch itself is immune to damage for 10s after placement. Light and reveal radius are doubled."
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
	if item_id == "deer_meat":
		if _is_deer_cooking_active():
			description += "\n\nCooking %d Deer Meat: %ds remaining" % [
				maxi(1, _deer_cook_batch_count),
				int(ceil(_get_deer_cook_remaining()))
			]
		else:
			description += "\n\nPress Cook to cook your full Deer Meat stack in 60 seconds."
	if item_id == WHEAT_ITEM_ID:
		description += "\n\nUse 20 Wheat to craft one Tame Deer item."
	if item_id == "cooked_deer":
		description += "\n\nUse %d Cooked Deer to craft one Tame Fox item." % COOKED_DEER_NEEDED_FOR_FOX_TAME
	if item_id == TAME_DEER_ITEM_ID:
		description += "\n\nPress Use and let the circle touch a deer to tame it."
		if _armed_tame_item_id == TAME_DEER_ITEM_ID:
			description += "\nTaming mode armed. Walk until the ring touches a deer."
	if item_id == TAME_FOX_ITEM_ID:
		description += "\n\nPress Use and let the circle touch a fox to tame it."
		if _armed_tame_item_id == TAME_FOX_ITEM_ID:
			description += "\nTaming mode armed. Walk until the ring touches a fox."
	if item_id == TURKEY_TAMER_ITEM_ID:
		description += "\n\nPress Use and let the circle touch a turkey to tame it."
		if _armed_tame_item_id == TURKEY_TAMER_ITEM_ID:
			description += "\nTaming mode armed. Walk until the ring touches a turkey."
	if item_id == SYSTEM_DEBUG_ITEM_ID:
		description += "\n\nCurrent Necron Seals: %d" % _system_coins
		description += "\nDifficulty: %s" % _get_system_difficulty_label()
		description += "\nSocial Rank: %s (%d XP)" % [global.get_social_rank_name(), global.social_xp]
		description += "\nXP Overdrive: %s" % ("ACTIVE (2x XP)" if _system_xp_overdrive_owned else "Locked")
		description += "\nBetter Stats: Lv %d / %d" % [_system_better_stats_level, SYSTEM_BETTER_STATS_MAX_LEVEL]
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
	var highest_torch_item_id := _get_highest_unlocked_torch_item_id()
	for i in range(inventory_items.size()):
		var item := inventory_items[i]
		var item_id := String(item.get("id", ""))
		var count := int(item.get("count", 0))
		if count <= 0:
			continue
		if _is_torch_unlock_item_id(item_id) and not highest_torch_item_id.is_empty() and item_id != highest_torch_item_id:
			continue
		match _inventory_page:
			INVENTORY_PAGE_ITEMS:
				if _is_accessory_item(item):
					continue
			INVENTORY_PAGE_PETS:
				continue
			INVENTORY_PAGE_SPIRITS:
				continue
			INVENTORY_PAGE_WEAPONS:
				if not _is_weapon_item(item):
					continue
			INVENTORY_PAGE_ACCESSORIES:
				if not _is_accessory_item(item) or _is_weapon_item(item):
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

func _ensure_spirit_collection_defaults() -> void:
	# The four class spirits were freely available before the collection UI existed.
	# Treat them as collected when creating or migrating a profile.
	for class_id in SPIRIT_CLASS_IDS:
		_collect_spirit_internal(class_id)

func _restore_spirit_collection(state: Dictionary) -> void:
	_collected_spirit_ids.clear()
	if state.has("collected_spirit_ids"):
		var saved_spirits: Variant = state.get("collected_spirit_ids", [])
		if saved_spirits is Array:
			for saved_id_variant in (saved_spirits as Array):
				_collect_spirit_internal(String(saved_id_variant))
	else:
		_ensure_spirit_collection_defaults()
	_collect_spirit_internal(player_class_id)

func _collect_spirit_internal(class_id: String) -> bool:
	class_id = class_id.to_lower()
	if not SPIRIT_CLASS_IDS.has(class_id) or _collected_spirit_ids.has(class_id):
		return false
	_collected_spirit_ids.append(class_id)
	return true

func collect_spirit(class_id: String, show_feedback: bool = true) -> bool:
	if not _collect_spirit_internal(class_id):
		return false
	var spirit_data: Dictionary = SPIRIT_COLLECTION_DATA.get(class_id.to_lower(), {})
	if show_feedback and _feedback_label != null:
		_feedback_label.text = "Spirit collected: %s" % String(spirit_data.get("name", class_id.capitalize()))
	_update_inventory_ui()
	_save_persistent_state()
	return true

func has_collected_spirit(class_id: String) -> bool:
	return _collected_spirit_ids.has(class_id.to_lower())

func _get_inventory_spirit_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for class_id in SPIRIT_CLASS_IDS:
		if not has_collected_spirit(class_id):
			continue
		var spirit_data: Dictionary = SPIRIT_COLLECTION_DATA.get(class_id, {})
		entries.append({
			"id": class_id,
			"name": String(spirit_data.get("name", class_id.capitalize())),
			"class_name": String(spirit_data.get("class_name", class_id.capitalize())),
			"type": "spirit",
			"description": String(spirit_data.get("description", "A collected class spirit.")),
			"count": 1,
			"equippable": true,
			"usable": false,
			"equip_slot": "spirit",
			"spirit_class": class_id,
			"spirit_equipped": player_class_id == class_id,
			"spirit_color": spirit_data.get("color", Color.WHITE),
		})
	return entries

func _get_selected_spirit_entry() -> Dictionary:
	if _inventory_page != INVENTORY_PAGE_SPIRITS:
		return {}
	if _inventory_selected_index < 0 or _inventory_selected_index >= _inventory_spirit_entries.size():
		return {}
	return _inventory_spirit_entries[_inventory_selected_index]

func _bind_selected_spirit() -> void:
	var spirit_entry := _get_selected_spirit_entry()
	if spirit_entry.is_empty():
		return
	var class_id := String(spirit_entry.get("spirit_class", ""))
	if class_id == player_class_id:
		return
	if _is_in_combat_now():
		if _feedback_label != null:
			_feedback_label.text = "Spirits can only be bound out of combat"
		return
	if not has_collected_spirit(class_id):
		return
	player_class_id = class_id
	global.set_profile(global.gamertag, class_id)
	_apply_class_player_design()
	if player_class_id != "tank":
		_tank_aura_active = false
	if player_class_id == "healer" and String(equipped_items.get("weapon", "")) == "taro_sword":
		equipped_items.erase("weapon")
	_setup_class_spirit()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_update_cooldown_ui()
	if _system_profile_class_select != null:
		var profile_index := SPIRIT_CLASS_IDS.find(player_class_id)
		_system_profile_class_select.select(profile_index if profile_index >= 0 else 0)
	if _feedback_label != null:
		_feedback_label.text = "%s bound to the %s path" % [
			String(spirit_entry.get("name", "Spirit")),
			String(spirit_entry.get("class_name", class_id.capitalize())),
		]
	_save_persistent_state()

func _get_inventory_pet_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var fox_state := _get_pet_state(FOX_PET_ID)
	if not fox_state.is_empty():
		entries.append(_build_pet_inventory_entry(FOX_PET_ID, fox_state))
	var deer_state := _get_pet_state(DEER_PET_ID)
	if not deer_state.is_empty():
		entries.append(_build_pet_inventory_entry(DEER_PET_ID, deer_state))
	var turkey_state := _get_pet_state(TURKEY_PET_ID)
	if not turkey_state.is_empty():
		entries.append(_build_pet_inventory_entry(TURKEY_PET_ID, turkey_state))
	return entries

func _build_pet_inventory_entry(pet_id: String, pet_state: Dictionary) -> Dictionary:
	var level_value := clampi(int(pet_state.get("level", 1)), 1, FOX_PET_LEVEL_MAX)
	var xp_value := maxi(0, int(pet_state.get("xp", 0)))
	var equipped := _equipped_pet_id == pet_id
	return {
		"id": pet_id,
		"name": _get_pet_display_name(pet_id),
		"type": "pet",
		"count": 1,
		"usable": false,
		"equippable": true,
		"equip_slot": "pet",
		"pet_level": level_value,
		"pet_xp": xp_value,
		"pet_next_xp": _get_pet_level_xp_requirement(level_value),
		"pet_equipped": equipped,
	}

func _get_pet_display_name(pet_id: String) -> String:
	match pet_id:
		FOX_PET_ID:
			return "Fox Pet"
		DEER_PET_ID:
			return "Deer Pet"
		TURKEY_PET_ID:
			return "Turkey Pet"
		_:
			return "Pet"

func _get_pet_animal_kind(pet_id: String) -> StringName:
	match pet_id:
		DEER_PET_ID:
			return &"deer"
		TURKEY_PET_ID:
			return &"turkey"
		_:
			return &"fox"

func _get_selected_pet_entry() -> Dictionary:
	if _inventory_page != INVENTORY_PAGE_PETS:
		return {}
	if _inventory_selected_index < 0 or _inventory_selected_index >= _inventory_pet_entries.size():
		return {}
	return _inventory_pet_entries[_inventory_selected_index]

func _get_pet_state(pet_id: String) -> Dictionary:
	var state: Variant = _pet_collection.get(pet_id, {})
	return (state as Dictionary) if state is Dictionary else {}

func _migrate_legacy_pet_ids() -> void:
	if _pet_collection.has(LEGACY_TURKEY_PET_ID):
		if not _pet_collection.has(TURKEY_PET_ID):
			var legacy_state: Variant = _pet_collection[LEGACY_TURKEY_PET_ID]
			var migrated_state: Dictionary = legacy_state.duplicate(true) if legacy_state is Dictionary else {"level": 1, "xp": 0}
			migrated_state["id"] = TURKEY_PET_ID
			_pet_collection[TURKEY_PET_ID] = migrated_state
		_pet_collection.erase(LEGACY_TURKEY_PET_ID)
	if _equipped_pet_id == LEGACY_TURKEY_PET_ID:
		_equipped_pet_id = TURKEY_PET_ID

func _set_pet_state(pet_id: String, pet_state: Dictionary) -> void:
	_pet_collection[pet_id] = pet_state.duplicate(true)

func _ensure_pet_state(pet_id: String) -> Dictionary:
	var existing := _get_pet_state(pet_id)
	if not existing.is_empty():
		return existing
	var created := {
		"id": pet_id,
		"level": 1,
		"xp": 0,
	}
	_set_pet_state(pet_id, created)
	return created

func _get_pet_level_xp_requirement(level_value: int) -> int:
	if level_value >= FOX_PET_LEVEL_MAX:
		return 0
	var progress := clampf(float(level_value - 1) / float(maxi(1, FOX_PET_LEVEL_MAX - 1)), 0.0, 1.0)
	var start_value := log(float(FOX_PET_XP_COST_START))
	var end_value := log(float(FOX_PET_XP_COST_END))
	return int(round(exp(lerpf(start_value, end_value, progress))))

func _find_active_pet_instance() -> Node2D:
	var group_name := "wildlife_fox"
	match _get_pet_animal_kind(_equipped_pet_id):
		&"deer":
			group_name = "wildlife_deer"
		&"turkey":
			group_name = "wildlife_turkey"
		_:
			group_name = "wildlife_fox"
	for node in get_tree().get_nodes_in_group(group_name):
		var pet_node := node as Node2D
		if pet_node == null or not is_instance_valid(pet_node):
			continue
		if pet_node.has_method("get_summon_owner") and pet_node.call("get_summon_owner") == self:
			return pet_node
	return null

func _clear_owned_pet_instances() -> void:
	for group_name in ["wildlife_fox", "wildlife_deer", "wildlife_turkey"]:
		for node in get_tree().get_nodes_in_group(group_name):
			var pet_node := node as Node2D
			if pet_node == null or not is_instance_valid(pet_node):
				continue
			if pet_node.has_method("get_summon_owner") and pet_node.call("get_summon_owner") == self:
				pet_node.queue_free()

func _ensure_active_pet_instance() -> void:
	if _equipped_pet_id.is_empty() or _get_pet_state(_equipped_pet_id).is_empty():
		return
	if _active_pet_instance != null and is_instance_valid(_active_pet_instance):
		return
	var existing := _find_active_pet_instance()
	if existing != null:
		_active_pet_instance = existing
		if _active_pet_instance.has_method("set_equipped_idle_back"):
			_active_pet_instance.call("set_equipped_idle_back")
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _pet_spawn_retry_until:
		return
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return
	var wildlife := FRIENDLY_WILDLIFE_SCENE.instantiate()
	if wildlife == null:
		_pet_spawn_retry_until = now + 1.0
		return
	current_scene.add_child(wildlife)
	var wildlife_node := wildlife as Node2D
	if wildlife_node != null:
		wildlife_node.global_position = global_position + Vector2(36.0, 18.0)
		var pet_kind := _get_pet_animal_kind(_equipped_pet_id)
		if wildlife_node.has_method("configure_animal"):
			wildlife_node.call("configure_animal", pet_kind, self)
		if wildlife_node.has_method("tame"):
			wildlife_node.call("tame", self)
		elif wildlife_node.has_method("become_friendly"):
			wildlife_node.call("become_friendly", self, true)
		if wildlife_node.has_method("set_equipped_idle_back"):
			wildlife_node.call("set_equipped_idle_back")
		_active_pet_instance = wildlife_node
		_sync_active_pet_profile()
	else:
		_pet_spawn_retry_until = now + 1.0

func _sync_active_pet_profile() -> void:
	if _equipped_pet_id.is_empty():
		return
	if _active_pet_instance == null or not is_instance_valid(_active_pet_instance):
		_active_pet_instance = _find_active_pet_instance()
	if _active_pet_instance == null or not is_instance_valid(_active_pet_instance):
		return
	if not _active_pet_instance.has_method("apply_pet_profile"):
		return
	_active_pet_instance.call("apply_pet_profile", _build_active_pet_profile(_equipped_pet_id))

func _build_active_pet_profile(pet_id: String) -> Dictionary:
	match pet_id:
		DEER_PET_ID:
			return {
				"id": DEER_PET_ID,
				"level": _get_pet_level(DEER_PET_ID),
				"max_health": _get_deer_pet_max_health(),
				"attack": _get_deer_pet_attack_value(),
				"attack_multiplier": 1.0,
				"speed_multiplier": 1.0,
			}
		TURKEY_PET_ID:
			return {
				"id": TURKEY_PET_ID,
				"level": _get_pet_level(TURKEY_PET_ID),
				"max_health": _get_turkey_pet_max_health(),
				"attack": _get_turkey_pet_attack_value(),
				"attack_multiplier": 1.0,
				"speed_multiplier": 1.10,
			}
		_:
			return {
				"id": FOX_PET_ID,
				"level": _get_fox_pet_level(),
				"max_health": _get_fox_pet_max_health(),
				"attack": _get_fox_pet_attack_value(),
				"attack_multiplier": 1.0 + _get_fox_pet_companion_damage_bonus_ratio(),
				"speed_multiplier": 1.0 + _get_fox_pet_companion_speed_bonus_ratio(),
				"hide_ratio": FOX_PET_LOW_HEALTH_RATIO,
				"recover_ratio": FOX_PET_RECOVER_RATIO,
				"hide_regen_ratio": FOX_PET_HIDE_REGEN_RATIO,
			}

func _get_pet_level(pet_id: String) -> int:
	return clampi(int(_get_pet_state(pet_id).get("level", 1)), 1, FOX_PET_LEVEL_MAX)

func _get_fox_pet_level() -> int:
	return _get_pet_level(FOX_PET_ID)

func _get_fox_pet_attack_value() -> int:
	return maxi(8, int(round((float(current_attack) * FOX_PET_PLAYER_ATTACK_RATIO) + (float(_get_fox_pet_level()) * FOX_PET_ATTACK_PER_LEVEL))))

func _get_fox_pet_max_health() -> int:
	return maxi(40, int(round((float(current_max_health) * FOX_PET_PLAYER_HEALTH_RATIO) + (float(_get_fox_pet_level()) * FOX_PET_HEALTH_PER_LEVEL))))

func _get_deer_pet_attack_value() -> int:
	return maxi(10, int(round((float(current_attack) * 0.10) + (float(_get_pet_level(DEER_PET_ID)) * 1.2))))

func _get_deer_pet_max_health() -> int:
	return maxi(80, int(round((float(current_max_health) * 0.30) + (float(_get_pet_level(DEER_PET_ID)) * 18.0))))

func _get_turkey_pet_attack_value() -> int:
	return maxi(8, int(round((float(current_attack) * 0.08) + (float(_get_pet_level(TURKEY_PET_ID)) * 1.1))))

func _get_turkey_pet_max_health() -> int:
	return maxi(48, int(round((float(current_max_health) * 0.16) + (float(_get_pet_level(TURKEY_PET_ID)) * 10.0))))

func _get_selected_rng_item_id() -> String:
	if _inventory_page != INVENTORY_PAGE_RNG:
		return ""
	if _inventory_selected_index < 0 or _inventory_selected_index >= _inventory_rng_item_ids.size():
		return ""
	return _inventory_rng_item_ids[_inventory_selected_index]

func _is_wither_rng_item_id(item_id: String) -> bool:
	return WITHER_RUNE_IDS.has(item_id)

func _is_rift_rng_item_id(item_id: String) -> bool:
	return RIFT_RNG_ITEM_IDS.has(item_id)

func _get_rng_item_cost(item_id: String) -> int:
	if _is_rift_rng_item_id(item_id):
		return RIFT_RELIC_RNG_COST
	return WITHER_RUNE_RNG_COST

func _get_rng_item_progress(item_id: String) -> int:
	if _is_rift_rng_item_id(item_id):
		return int(_rift_rng_progress.get(item_id, 0))
	return _get_wither_rng_progress(item_id)

func _is_rng_item_current_target(item_id: String) -> bool:
	if _is_rift_rng_item_id(item_id):
		return item_id == _rift_rng_target_id
	return item_id == _wither_rng_target_id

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
	if item_id == BANANA_RANG_ID:
		return ACCESSORY_RARITY_NAMES.size() - 1
	if item_id == PHOENIX_WHIP_ID:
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

func _get_rift_rng_progress(item_id: String) -> int:
	return int(_rift_rng_progress.get(item_id, 0))

func _grant_wither_rng_progress(floor_value: int, multiplier: float = 1.0) -> void:
	_ensure_valid_wither_rng_target()
	var target_id := _wither_rng_target_id
	if target_id.is_empty() or _has_inventory_item(target_id):
		return
	var gained := maxi(1, int(round(float(_get_floor_rng_points(floor_value)) * maxf(0.0, multiplier)))) + _get_dungeon_rng_bonus()
	_wither_rng_progress[target_id] = _get_wither_rng_progress(target_id) + gained
	if _get_wither_rng_progress(target_id) >= WITHER_RUNE_RNG_COST:
		add_inventory_loot(target_id, 1, false, {
			"showcase": true,
			"subtitle": "DUNGEON RNG REWARD",
		})
		if _feedback_label != null:
			_feedback_label.text = "RNG drop obtained: %s" % String(_get_inventory_item_template(target_id).get("name", target_id))
	_ensure_valid_wither_rng_target()
	_save_persistent_state()

func _ensure_valid_rift_rng_target() -> void:
	if not RIFT_RNG_ITEM_IDS.has(_rift_rng_target_id):
		_rift_rng_target_id = String(RIFT_RNG_ITEM_IDS[0])

func register_rift_enemy_kill(enemy_node: Node) -> void:
	if enemy_node == null or not is_instance_valid(enemy_node):
		return
	_ensure_valid_rift_rng_target()
	var target_id := _rift_rng_target_id
	if target_id.is_empty() or _has_inventory_item(target_id):
		return
	var rng_points := int(enemy_node.get_meta("rift_rng_points", 0))
	if rng_points <= 0:
		return
	_rift_rng_progress[target_id] = _get_rift_rng_progress(target_id) + rng_points
	if _get_rift_rng_progress(target_id) >= RIFT_RELIC_RNG_COST:
		add_inventory_loot(target_id, 1, false, {
			"showcase": true,
			"subtitle": "RIFT RNG REWARD",
		})
		if _feedback_label != null:
			_feedback_label.text = "Foggy RNG reward obtained: %s" % String(_get_inventory_item_template(target_id).get("name", target_id))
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

func _get_unholy_upgrade_level(rune_id: String) -> int:
	return maxi(0, int(unholy_upgrade_levels.get(rune_id, 0)))

func _get_unholy_upgrade_multiplier(rune_id: String) -> float:
	return 1.0 + (float(_get_unholy_upgrade_level(rune_id)) * UNHOLY_UPGRADE_POWER_PER_LEVEL)

func _get_unholy_upgrade_target() -> String:
	# Prioritise a currently equipped rune so the Coin Special always feels useful
	# immediately, then fall back to any owned Unholy rune.
	for rune_id_variant in WITHER_RUNE_IDS:
		var active_rune_id := String(rune_id_variant)
		if _has_active_wither_rune(active_rune_id):
			return active_rune_id
	for rune_id_variant in WITHER_RUNE_IDS:
		var owned_rune_id := String(rune_id_variant)
		if _has_inventory_item(owned_rune_id):
			return owned_rune_id
	return ""

func _upgrade_unholy_rune_once(rune_id: String) -> int:
	if not WITHER_RUNE_IDS.has(rune_id):
		return 0
	var new_level := _get_unholy_upgrade_level(rune_id) + 1
	unholy_upgrade_levels[rune_id] = new_level
	_refresh_wither_rune_state()
	return new_level

func _has_all_wither_runes_owned() -> bool:
	for rune_id_variant in WITHER_RUNE_IDS:
		if not _has_inventory_item(String(rune_id_variant)):
			return false
	return true

func _refresh_wither_rune_state() -> void:
	var previous_max := _wither_shield_max
	if _has_active_wither_rune("wither_shield_rune"):
		_wither_shield_max = maxi(1, int(round(float(current_max_health) * WITHER_SHIELD_BONUS_RATIO * _get_unholy_upgrade_multiplier("wither_shield_rune"))))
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
	_normalize_wither_heal_shield_visuals()

func _has_wither_heal_shield_combo() -> bool:
	return (
		_has_active_wither_rune("wither_heal_rune")
		and _has_active_wither_rune("wither_shield_rune")
	)

func _normalize_wither_heal_shield_visuals() -> void:
	if _has_wither_heal_shield_combo():
		_clear_wither_rune_visual(&"unholy_heal_anim")
		_clear_wither_rune_visual(&"unholy_protection_anim")
	else:
		_clear_wither_rune_visual(&"heali")

func _update_wither_rune_effects() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var combo_visual := get_node_or_null("heali") as Node2D
	if combo_visual != null:
		combo_visual.position = _get_player_visual_center_offset()
	for child in get_children():
		if not child.has_meta(WITHER_RUNE_VISUAL_EXPIRES_META):
			continue
		if now >= float(child.get_meta(WITHER_RUNE_VISUAL_EXPIRES_META)):
			child.queue_free()
	_update_wither_teleport_trail_damage(now)
	_update_wither_heal_poison(now)
	_update_wither_shield_contact(now)

func _get_wither_damageable_enemies() -> Array[Node2D]:
	var targets: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if node == null or not is_instance_valid(node):
			continue
		var target := node as Node2D
		if target == self or not is_instance_valid(target):
			continue
		if target.has_method("get_team") and target.get_team() == &"player":
			continue
		if target.has_method("is_alive") and not target.is_alive():
			continue
		if target.has_method("take_damage"):
			targets.append(target)
	return targets

func _deal_wither_elemental_damage(target: Node2D, damage_amount: int, damage_type: StringName) -> void:
	if target == null or not is_instance_valid(target) or not target.has_method("take_damage"):
		return
	var payload := make_damage_payload(target, 0, 0.0, false)
	payload["base_damage"] = maxi(1, damage_amount)
	payload["allow_ferocity"] = false
	payload["damage_type"] = damage_type
	target.take_damage(payload)

func _update_wither_teleport_trail_damage(now: float) -> void:
	var active_segments: Array[Dictionary] = []
	for segment in _wither_teleport_trail_segments:
		if now < float(segment.get("expires_at", -1.0)):
			active_segments.append(segment)
	_wither_teleport_trail_segments = active_segments
	if _wither_teleport_trail_segments.is_empty() or now < _wither_trail_damage_next_at:
		return
	_wither_trail_damage_next_at = now + WITHER_TELEPORT_TRAIL_DAMAGE_INTERVAL
	for target in _get_wither_damageable_enemies():
		var touches_trail := false
		for segment in _wither_teleport_trail_segments:
			if target.global_position.distance_to(segment.get("position", Vector2.ZERO)) <= WITHER_TELEPORT_TRAIL_DAMAGE_RADIUS:
				touches_trail = true
				break
		if not touches_trail:
			continue
		var damage_amount := current_attack + WITHER_TELEPORT_TRAIL_DAMAGE_OFFSET
		if target.is_in_group("water_enemy"):
			damage_amount = int(round(float(current_attack) * WITHER_WATER_TRAIL_DAMAGE_MULTIPLIER)) + WITHER_WATER_TRAIL_DAMAGE_OFFSET
		_deal_wither_elemental_damage(target, damage_amount, &"electric")

func _update_wither_heal_poison(now: float) -> void:
	if _has_active_wither_rune("wither_heal_rune") and _has_wither_heal_visual_active():
		for target in _get_wither_damageable_enemies():
			if global_position.distance_to(target.global_position) > WITHER_HEAL_CONTACT_RADIUS:
				continue
			var target_id := target.get_instance_id()
			var poison_entry: Dictionary = _wither_heal_poisoned_targets.get(target_id, {
				"next_tick_at": now,
			})
			poison_entry["expires_at"] = now + WITHER_HEAL_POISON_DURATION
			_wither_heal_poisoned_targets[target_id] = poison_entry
	var active_poison_targets: Dictionary = {}
	for target_id_variant in _wither_heal_poisoned_targets:
		var poison_entry: Dictionary = _wither_heal_poisoned_targets[target_id_variant]
		# Resolve the instance ID each tick. A defeated enemy may have been freed.
		var target_object := instance_from_id(int(target_id_variant))
		if target_object == null:
			continue
		var target := target_object as Node2D
		if target == null or not target.is_inside_tree() or target.is_queued_for_deletion() or now >= float(poison_entry.get("expires_at", -1.0)):
			continue
		poison_entry.erase("target")
		if now >= float(poison_entry.get("next_tick_at", now)):
			_deal_wither_elemental_damage(target, int(round(float(current_attack) * WITHER_HEAL_POISON_DAMAGE_RATIO)), &"poison")
			poison_entry["next_tick_at"] = now + WITHER_HEAL_POISON_TICK_INTERVAL
			if not is_instance_valid(target) or target.is_queued_for_deletion():
				continue
		active_poison_targets[target_id_variant] = poison_entry
	_wither_heal_poisoned_targets = active_poison_targets
#
func _update_wither_shield_contact(now: float) -> void:
	if not _has_active_wither_rune("wither_shield_rune") or not _has_wither_shield_visual_active():
		return
	for target in _get_wither_damageable_enemies():
		if global_position.distance_to(target.global_position) > WITHER_SHIELD_CONTACT_RADIUS:
			continue
		var target_id := target.get_instance_id()
		if now < float(_wither_shield_contact_cooldown_until.get(target_id, -1.0)):
			continue
		_wither_shield_contact_cooldown_until[target_id] = now + WITHER_SHIELD_CONTACT_COOLDOWN
		if target.has_method("get_team") and target.get_team() == &"boss":
			if target.has_method("apply_combat_stun"):
				target.apply_combat_stun(WITHER_SHIELD_BOSS_STUN_DURATION)
			continue
		if target.has_method("apply_external_knockback"):
			target.apply_external_knockback(self, _get_wither_shield_knockback_strength(target))

func _get_wither_shield_knockback_strength(target: Node2D) -> float:
	var is_semiboss := target.has_method("configure_for_miniboss")
	var target_max_health := int(target.get("current_max_health"))
	if is_semiboss or target_max_health >= maxi(5000, current_max_health * 2):
		return WITHER_SHIELD_SEMIBOSS_KNOCKBACK
	return WITHER_SHIELD_NORMAL_KNOCKBACK

func _play_wither_rune_visual(scene: PackedScene, effect_name: StringName, effect_offset: Vector2, effect_z_index: int) -> void:
	var effect := get_node_or_null(NodePath(effect_name)) as Node2D
	if effect == null:
		effect = scene.instantiate() as Node2D
		if effect == null:
			return
		add_child(effect)
		effect.scale = WITHER_RUNE_VISUAL_SCALE
		effect.z_as_relative = false
		var sprite := effect.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if sprite != null:
			sprite.play(&"default")
	effect.position = effect_offset
	effect.z_index = effect_z_index
	effect.set_meta(WITHER_RUNE_VISUAL_EXPIRES_META, (Time.get_ticks_msec() / 1000.0) + WITHER_RUNE_VISUAL_DURATION)

func _clear_wither_rune_visual(effect_name: StringName) -> void:
	var effect := get_node_or_null(NodePath(effect_name)) as Node2D
	if effect != null and not effect.is_queued_for_deletion():
		effect.queue_free()

func _has_wither_heal_visual_active() -> bool:
	return get_node_or_null("unholy_heal_anim") != null or get_node_or_null("heali") != null

func _has_wither_shield_visual_active() -> bool:
	return get_node_or_null("unholy_protection_anim") != null or get_node_or_null("heali") != null

func _get_player_visual_center_offset() -> Vector2:
	var player_sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	return player_sprite.position if player_sprite != null else Vector2.ZERO

func _play_wither_heali_combo_visual() -> void:
	_clear_wither_rune_visual(&"unholy_heal_anim")
	_clear_wither_rune_visual(&"unholy_protection_anim")
	_play_wither_rune_visual(
		WITHER_HEALI_COMBO_ANIMATION_SCENE,
		&"heali",
		_get_player_visual_center_offset(),
		WITHER_EFFECT_Z_INDEX + 1
	)
	var combo_visual := get_node_or_null("heali") as Node2D
	if combo_visual != null:
		combo_visual.scale = WITHER_HEALI_COMBO_VISUAL_SCALE

func _play_wither_heal_visual() -> void:
	if _has_wither_heal_shield_combo():
		_play_wither_heali_combo_visual()
		return
	_clear_wither_rune_visual(&"heali")
	_play_wither_rune_visual(WITHER_HEAL_ANIMATION_SCENE, &"unholy_heal_anim", WITHER_HEAL_VISUAL_OFFSET, WITHER_EFFECT_Z_INDEX + 1)

func _play_wither_shield_visual() -> void:
	if _has_wither_heal_shield_combo():
		_play_wither_heali_combo_visual()
		return
	_clear_wither_rune_visual(&"heali")
	_play_wither_rune_visual(WITHER_PROTECTION_ANIMATION_SCENE, &"unholy_protection_anim", WITHER_PROTECTION_VISUAL_OFFSET, WITHER_EFFECT_Z_INDEX)

func _get_wither_heal_ratio_per_attack() -> float:
	var base_ratio := WITHER_HEAL_PER_ATTACK_HEALER_RATIO if _is_class("healer") else WITHER_HEAL_PER_ATTACK_BASE_RATIO
	return (base_ratio + (float(regeneration_skill_level) * WITHER_HEAL_REGEN_UPGRADE_RATIO)) * _get_unholy_upgrade_multiplier("wither_heal_rune")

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
	var recovered_health := maxi(0, current_health - health_before)
	_wither_heal_accumulated_this_window += recovered_health
	if recovered_health > 0:
		_play_wither_heal_visual()

func _trigger_wither_shield_on_attack() -> void:
	if not _has_active_wither_rune("wither_shield_rune"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _wither_shield_recharge_until:
		return
	if _wither_shield_max <= 0:
		_refresh_wither_rune_state()
	if _wither_shield_max > 0:
		_wither_shield_current = _wither_shield_max
		_wither_shield_recharge_until = now + WITHER_SHIELD_RECHARGE_SECONDS
		_play_wither_shield_visual()

func _trigger_wither_runes_on_attack(direction: Vector2) -> void:
	_trigger_wither_shield_on_attack()
	_trigger_wither_heal_on_attack()
	_trigger_wither_explosion()

func _trigger_wither_dash_visuals(show_explosion: bool = false) -> void:
	if _has_wither_heal_shield_combo():
		_play_wither_heali_combo_visual()
	else:
		if _has_active_wither_rune("wither_heal_rune"):
			_play_wither_heal_visual()
		if _has_active_wither_rune("wither_shield_rune"):
			_play_wither_shield_visual()
	if show_explosion and _has_active_wither_rune("wither_explosion_rune"):
		_spawn_wither_teleport_explosion_visual(global_position)
		_deal_wither_explosion_damage_in_area(global_position, WITHER_TELEPORT_EXPLOSION_HALF_EXTENTS)

func _trigger_wither_explosion() -> void:
	if not _has_active_wither_rune("wither_explosion_rune"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _wither_explosion_cooldown_until:
		return
	_wither_explosion_cooldown_until = now + WITHER_EXPLOSION_COOLDOWN
	_deal_wither_explosion_damage_in_radius(global_position, WITHER_EXPLOSION_RADIUS)

func _trigger_wither_teleport_explosion(landing_position: Vector2) -> void:
	if not _has_active_wither_rune("wither_explosion_rune"):
		return
	_spawn_wither_teleport_explosion_visual(landing_position)
	_deal_wither_explosion_damage_in_area(landing_position, WITHER_TELEPORT_EXPLOSION_HALF_EXTENTS)

func _spawn_wither_teleport_trail(start_position: Vector2, landing_position: Vector2) -> void:
	var distance := start_position.distance_to(landing_position)
	var segment_count := maxi(1, ceili(distance / WITHER_TELEPORT_TRAIL_SPACING))
	for segment_index in range(segment_count + 1):
		var effect := WITHER_TELEPORT_TRAIL_SCENE.instantiate() as Node2D
		if effect == null:
			continue
		var effect_parent := get_parent()
		if effect_parent == null:
			effect_parent = get_tree().current_scene
		if effect_parent == null:
			effect.queue_free()
			continue
		effect_parent.add_child(effect)
		var segment_position := start_position.lerp(landing_position, float(segment_index) / float(segment_count))
		effect.global_position = segment_position
		effect.scale = WITHER_TELEPORT_TRAIL_SCALE
		effect.z_as_relative = false
		effect.z_index = WITHER_EFFECT_Z_INDEX
		var sprite := effect.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if sprite != null:
			sprite.play(&"default")
			sprite.frame = segment_index % maxi(1, sprite.sprite_frames.get_frame_count(&"default"))
		_wither_teleport_trail_segments.append({
			"position": segment_position,
			"expires_at": (Time.get_ticks_msec() / 1000.0) + WITHER_TELEPORT_TRAIL_DURATION,
		})
		get_tree().create_timer(WITHER_TELEPORT_TRAIL_DURATION).timeout.connect(effect.queue_free, CONNECT_ONE_SHOT)

func _spawn_wither_teleport_explosion_visual(landing_position: Vector2) -> void:
	var effect := WITHER_TELEPORT_EXPLOSION_SCENE.instantiate() as Node2D
	if effect == null:
		return
	var effect_parent := get_parent()
	if effect_parent == null:
		effect_parent = get_tree().current_scene
	if effect_parent == null:
		effect.queue_free()
		return
	effect_parent.add_child(effect)
	effect.global_position = landing_position
	effect.scale = WITHER_EXPLOSION_VISUAL_SCALE
	effect.z_as_relative = false
	effect.z_index = WITHER_EFFECT_Z_INDEX
	var sprite := effect.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.play(&"explo_anim")
	var affected_targets := _get_wither_explosion_area_targets(landing_position)
	for target in affected_targets:
		if target.has_method("apply_external_knockback"):
			target.apply_external_knockback(effect, WITHER_EXPLOSION_PUSH_STRENGTH)
	get_tree().create_timer(WITHER_TELEPORT_EXPLOSION_DURATION * 0.5).timeout.connect(
		_pull_wither_explosion_targets.bind(effect, affected_targets),
		CONNECT_ONE_SHOT
	)
	get_tree().create_timer(WITHER_TELEPORT_EXPLOSION_DURATION).timeout.connect(effect.queue_free, CONNECT_ONE_SHOT)

func _deal_wither_explosion_damage_in_radius(center: Vector2, radius: float) -> void:
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if node == null or not is_instance_valid(node):
			continue
		var target := node as Node2D
		if target == null:
			continue
		if center.distance_to(target.global_position) > radius:
			continue
		_apply_wither_explosion_damage(target)

func _deal_wither_explosion_damage_in_area(center: Vector2, half_extents: Vector2) -> void:
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if node == null or not is_instance_valid(node):
			continue
		var target := node as Node2D
		if target == null:
			continue
		var offset := target.global_position - center
		if absf(offset.x) > half_extents.x or absf(offset.y) > half_extents.y:
			continue
		_apply_wither_explosion_damage(target, true)

func _get_wither_explosion_area_targets(center: Vector2) -> Array[Node2D]:
	var targets: Array[Node2D] = []
	for target in _get_wither_damageable_enemies():
		var offset := target.global_position - center
		if absf(offset.x) <= WITHER_TELEPORT_EXPLOSION_HALF_EXTENTS.x and absf(offset.y) <= WITHER_TELEPORT_EXPLOSION_HALF_EXTENTS.y:
			targets.append(target)
	return targets

func _pull_wither_explosion_targets(blast_center: Node2D, targets: Array[Node2D]) -> void:
	if blast_center == null or not is_instance_valid(blast_center):
		return
	for target in targets:
		if target == null or not is_instance_valid(target) or not target.has_method("apply_external_pull"):
			continue
		target.apply_external_pull(blast_center, WITHER_EXPLOSION_PULL_STRENGTH)

func _apply_wither_explosion_damage(target: Node2D, use_attack_damage: bool = false) -> void:
	if target == self or not is_instance_valid(target):
		return
	if target.has_method("get_team") and target.get_team() == &"player":
		return
	if target.has_method("is_alive") and not target.is_alive():
		return
	if not target.has_method("take_damage"):
		return
	var payload := make_damage_payload(target, ATTACK_BONUS_DAMAGE, 16.0, false)
	if use_attack_damage:
		_apply_healer_attack_damage_bonus(payload)
	else:
		var target_max_health := int(target.get("current_max_health"))
		payload["base_damage"] = maxi(1, int(round(float(maxi(1, target_max_health)) * WITHER_EXPLOSION_DAMAGE_RATIO * _get_unholy_upgrade_multiplier("wither_explosion_rune"))))
	payload["allow_ferocity"] = false
	target.take_damage(payload)

func _perform_wither_warp(direction: Vector2) -> bool:
	if not _has_active_wither_rune("wither_warp_rune"):
		return false
	var normalized := direction.normalized()
	var remaining := WITHER_WARP_DISTANCE * _get_unholy_upgrade_multiplier("wither_warp_rune")
	while remaining >= WITHER_WARP_STEP:
		var motion := normalized * remaining
		if not test_move(global_transform, motion):
			var start_position := global_position
			global_position += motion
			_spawn_wither_teleport_trail(start_position, global_position)
			_trigger_wither_teleport_explosion(global_position)
			return true
		remaining -= WITHER_WARP_STEP
	return false

func _play_high_rarity_loot_banner(text_value: String, subtitle_value: String, text_color: Color) -> void:
	_queue_floor_reward_overlay({
		"kind": "banner",
		"text": text_value,
		"subtitle": subtitle_value,
		"color": text_color,
	})

func _run_high_rarity_loot_banner(text_value: String, subtitle_value: String, text_color: Color) -> void:
	_floor_reward_roll_active = true
	if _floor_reward_overlay == null or _floor_reward_label == null or _floor_reward_subtitle == null:
		_floor_reward_roll_active = false
		return
	_floor_reward_overlay.visible = true
	_floor_reward_overlay.color = Color(0.0, 0.0, 0.0, 0.34)
	_set_floor_reward_visual(text_value, subtitle_value, text_color)
	var show_tween := create_tween()
	show_tween.tween_property(_floor_reward_card, "scale", Vector2(1.06, 1.06), 0.10).from(Vector2(0.84, 0.84))
	show_tween.parallel().tween_property(_floor_reward_card, "modulate:a", 1.0, 0.10).from(0.0)
	await show_tween.finished
	await get_tree().create_timer(0.84).timeout
	var hide_tween := create_tween()
	hide_tween.tween_property(_floor_reward_overlay, "color:a", 0.0, 0.20)
	hide_tween.parallel().tween_property(_floor_reward_card, "modulate:a", 0.0, 0.20)
	hide_tween.parallel().tween_property(_floor_reward_subtitle, "modulate:a", 0.0, 0.20)
	await hide_tween.finished
	_reset_floor_reward_visual_state()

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

func add_inventory_loot(item_id: String, amount: int = 1, show_high_rarity: bool = true, reward_context: Dictionary = {}) -> int:
	if amount <= 0:
		return 0
	item_id = _get_legacy_inventory_item_id(item_id)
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
		_refresh_quick_select_wheel()
		if _is_accessory_item(normalized_existing):
			_auto_equip_owned_accessories()
			_apply_inventory_equip_bonuses()
			_refresh_skill_derived_stats()
			_update_hud_stats()
		_save_persistent_state()
		global.record_mushroom_acquired(item_id, amount)
		_maybe_queue_inventory_item_showcase(normalized_existing, amount, reward_context)
		if show_high_rarity:
			_announce_high_rarity_loot(normalized_existing, amount, previous_count <= 0)
		return amount
	template["count"] = amount
	var normalized_template := _normalize_inventory_item(template)
	inventory_items.append(normalized_template)
	if WITHER_RUNE_IDS.has(item_id):
		register_bad_deed(UNHOLY_ITEM_KARMA_GAIN)
	_update_inventory_ui()
	_refresh_quick_select_wheel()
	if _is_accessory_item(normalized_template):
		_auto_equip_owned_accessories()
		_apply_inventory_equip_bonuses()
		_refresh_skill_derived_stats()
		_update_hud_stats()
	_save_persistent_state()
	global.record_mushroom_acquired(item_id, amount)
	_maybe_queue_inventory_item_showcase(normalized_template, amount, reward_context)
	if show_high_rarity:
		_announce_high_rarity_loot(normalized_template, amount, true)
	return amount

func record_fishing_catch(item_id: String, xp_multiplier: float = 1.0) -> bool:
	var catch_data := FISHING_LOOT.get_data(item_id)
	if catch_data.is_empty():
		return false
	if add_inventory_loot(item_id, 1, false) <= 0:
		return false
	fishing_successful_catches += 1
	fishing_treasure_misses = 0 if String(catch_data["kind"]) == "treasure" else fishing_treasure_misses + 1
	fishing_legendary_misses = 0 if int(catch_data["tier"]) >= 4 else fishing_legendary_misses + 1
	var earned_xp: int = maxi(1, int(round(float(FISHING_PROGRESSION.catch_xp(catch_data)) * xp_multiplier)))
	var leveled_up := add_fishing_xp(earned_xp)
	if _feedback_label != null:
		_feedback_label.text = "%s | Fishing Level %d!" % [String(catch_data["name"]), fishing_level] if leveled_up else "Gefangen: %s | +%d Fishing XP (Lv %d)" % [String(catch_data["name"]), earned_xp, fishing_level]
	return true

func record_fishing_enemy(enemy_data: Dictionary, xp_multiplier: float = 1.0) -> bool:
	if enemy_data.is_empty():
		return false
	fishing_successful_catches += 1
	fishing_treasure_misses += 1
	fishing_legendary_misses += 1
	var earned_xp := maxi(1, int(round(float(enemy_data.get("xp", 0)) * xp_multiplier)))
	var leveled_up := add_fishing_xp(earned_xp)
	if _feedback_label != null:
		_feedback_label.text = "%s! Fishing Level %d!" % [String(enemy_data.get("name", "Gegner")), fishing_level] if leveled_up else "%s gefischt! +%d Fishing XP (Lv %d)" % [String(enemy_data.get("name", "Gegner")), earned_xp, fishing_level]
	return true

func get_active_fishing_bait_id() -> String:
	if FISHING_BAIT.get_data(active_fishing_bait_id).is_empty() or _get_inventory_item_count(active_fishing_bait_id) <= 0:
		return ""
	return active_fishing_bait_id

func consume_fishing_bait_for_cast() -> Dictionary:
	var bait_id := get_active_fishing_bait_id()
	if bait_id.is_empty():
		active_fishing_bait_id = ""
		return {}
	var index := _find_inventory_item_index(bait_id)
	if index < 0:
		return {}
	var bait := FISHING_BAIT.get_data(bait_id)
	var item := inventory_items[index]
	item["count"] = int(item.get("count", 0)) - 1
	inventory_items[index] = item
	if int(item["count"]) <= 0:
		active_fishing_bait_id = ""
	_update_inventory_ui()
	var controls := get_node_or_null("MobileControlsLayer/MobileControls") as CanvasItem
	if controls != null:
		controls.queue_redraw()
	_save_persistent_state()
	return bait

func add_fishing_xp(amount: int) -> bool:
	if amount <= 0 or fishing_level >= FISHING_PROGRESSION.MAX_LEVEL:
		_save_persistent_state()
		return false
	fishing_xp += amount
	var leveled_up := false
	while fishing_level < FISHING_PROGRESSION.MAX_LEVEL and fishing_xp >= FISHING_PROGRESSION.xp_required(fishing_level):
		fishing_xp -= FISHING_PROGRESSION.xp_required(fishing_level)
		fishing_level += 1
		leveled_up = true
	if fishing_level >= FISHING_PROGRESSION.MAX_LEVEL:
		fishing_xp = 0
	_save_persistent_state()
	return leveled_up

func _queue_floor_reward_overlay(action: Dictionary) -> void:
	_floor_reward_queue.append(action.duplicate(true))
	if _floor_reward_roll_active:
		return
	call_deferred("_process_floor_reward_overlay_queue")

func _process_floor_reward_overlay_queue() -> void:
	if _floor_reward_roll_active:
		return
	while not _floor_reward_queue.is_empty():
		var next_action: Dictionary = _floor_reward_queue.pop_front()
		match String(next_action.get("kind", "")):
			"banner":
				await _run_high_rarity_loot_banner(
					String(next_action.get("text", "")),
					String(next_action.get("subtitle", "")),
					next_action.get("color", Color.WHITE) as Color
				)
			"showcase":
				await _run_item_reward_showcase(
					String(next_action.get("item_id", "")),
					int(next_action.get("amount", 1)),
					String(next_action.get("subtitle", "ITEM OBTAINED"))
				)
			"floor_roll":
				await _run_floor_reward_roll(next_action.get("reward", {}) as Dictionary)

func _maybe_queue_inventory_item_showcase(item: Dictionary, amount: int, reward_context: Dictionary) -> void:
	if not bool(reward_context.get("showcase", false)):
		return
	var item_id := String(item.get("id", ""))
	if item_id.is_empty():
		return
	_queue_floor_reward_overlay({
		"kind": "showcase",
		"item_id": item_id,
		"amount": amount,
		"subtitle": String(reward_context.get("subtitle", "ITEM OBTAINED")),
	})

func _run_item_reward_showcase(item_id: String, amount: int, subtitle_value: String) -> void:
	_floor_reward_roll_active = true
	if _floor_reward_overlay == null or _floor_reward_label == null or _floor_reward_subtitle == null:
		_floor_reward_roll_active = false
		return
	var item := _get_inventory_item_template(item_id)
	if item.is_empty():
		_floor_reward_roll_active = false
		return
	_floor_reward_overlay.visible = true
	_floor_reward_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_set_floor_reward_item_visual({
		"item": item,
		"amount": amount,
		"subtitle": subtitle_value,
	})
	var show_tween := create_tween()
	show_tween.tween_property(_floor_reward_overlay, "color:a", 0.38, 0.12)
	show_tween.parallel().tween_property(_floor_reward_card, "scale", Vector2(1.06, 1.06), 0.12).from(Vector2(0.84, 0.84))
	show_tween.parallel().tween_property(_floor_reward_card, "modulate:a", 1.0, 0.12).from(0.0)
	await show_tween.finished
	await get_tree().create_timer(1.1).timeout
	var hide_tween := create_tween()
	hide_tween.tween_property(_floor_reward_overlay, "color:a", 0.0, 0.20)
	hide_tween.parallel().tween_property(_floor_reward_card, "modulate:a", 0.0, 0.20)
	hide_tween.parallel().tween_property(_floor_reward_subtitle, "modulate:a", 0.0, 0.20)
	await hide_tween.finished
	_reset_floor_reward_visual_state()

func register_normal_slime_kill(amount: int = 1) -> void:
	if amount <= 0:
		return
	normal_slime_kill_count += amount
	_increment_system_quest_progress("slime_kills", amount)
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
		var slime_node := slime_instance as Node2D
		if slime_node == null:
			continue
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
		_feedback_label.text = "Unholy Swarm summoned: %d" % summon_count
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
	_slime_army_cooldown_until = now + (SLIME_ARMY_COOLDOWN * _get_active_ability_cooldown_multiplier())
	_trigger_turkey_pet_camouflage()
	_update_cooldown_ui()
	if _feedback_label != null:
		_feedback_label.text = "Slime Army summoned: %d" % summon_count

func _has_slime_summon_ring_equipped() -> bool:
	return String(equipped_items.get("summon", "")) == "slime_summon_ring"

func _make_inventory_texture_style(texture: Texture2D, texture_margin: float, content_margin: float) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = texture_margin
	style.texture_margin_top = texture_margin
	style.texture_margin_right = texture_margin
	style.texture_margin_bottom = texture_margin
	style.content_margin_left = content_margin
	style.content_margin_top = content_margin
	style.content_margin_right = content_margin
	style.content_margin_bottom = content_margin
	style.draw_center = true
	return style

func _make_inventory_slot_style() -> StyleBoxTexture:
	return _make_inventory_texture_style(INVENTORY_SLOT_FRAME_TEXTURE, 18, 8)

func _make_inventory_recessed_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.090, 0.060, 0.96)
	style.border_color = Color(0.48, 0.33, 0.14, 0.88)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.content_margin_left = 8
	style.content_margin_top = 8
	style.content_margin_right = 8
	style.content_margin_bottom = 8
	return style

func _apply_inventory_tab_style(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.045, 0.09, 0.075, 0.98)
	normal.border_color = Color(0.50, 0.34, 0.14, 0.92)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(2)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.10, 0.22, 0.15, 0.99)
	hover.border_color = Color(0.96, 0.78, 0.32, 1.0)
	var active := hover.duplicate() as StyleBoxFlat
	active.bg_color = Color(0.12, 0.30, 0.18, 1.0)
	active.border_color = Color(0.40, 1.0, 0.56, 1.0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", active)
	button.add_theme_stylebox_override("disabled", active)
	button.add_theme_color_override("font_color", Color(0.88, 0.82, 0.66, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.76, 1.0))
	button.add_theme_color_override("font_disabled_color", Color(0.62, 1.0, 0.70, 1.0))

func _apply_inventory_action_style(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.055, 0.14, 0.09, 0.98)
	normal.border_color = Color(0.54, 0.38, 0.17, 0.96)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(2)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.12, 0.28, 0.17, 1.0)
	hover.border_color = Color(0.96, 0.78, 0.30, 1.0)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.04, 0.07, 0.05, 0.84)
	disabled.border_color = Color(0.18, 0.25, 0.19, 0.80)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", Color(0.94, 0.90, 0.76, 1.0))
	button.add_theme_color_override("font_disabled_color", Color(0.46, 0.52, 0.46, 1.0))

func _setup_crafting_ui() -> void:
	if _hud_root == null or _crafting_table != null:
		return
	_crafting_table = CRAFTING_TABLE_SCRIPT.new() as Control
	_crafting_table.name = "CraftingTable"
	_hud_root.add_child(_crafting_table)
	_crafting_table.call("configure", self)
	_crafting_table.connect("close_requested", Callable(self, "_close_crafting_menu"))
	_crafting_table.hide()

func request_crafting_menu(focus_slot: int = 0) -> void:
	if _crafting_table == null or not _can_accept_world_input():
		return
	_crafting_menu_open = true
	_crafting_table.call("open_table", focus_slot)
	_hud_panel.hide()
	if _quick_select_wheel != null:
		_quick_select_wheel.hide()
	_set_edge_nav_visible(false)
	_refresh_mouse_mode()
	get_tree().paused = true

func _close_crafting_menu() -> void:
	if not _crafting_menu_open:
		return
	_crafting_menu_open = false
	_crafting_table.hide()
	_hud_panel.show()
	if _quick_select_wheel != null:
		_quick_select_wheel.show()
	_set_edge_nav_visible(true)
	_refresh_mouse_mode()
	get_tree().paused = false
	var controls := get_node_or_null("MobileControlsLayer/MobileControls") as CanvasItem
	if controls != null:
		controls.queue_redraw()

func get_crafting_ingredients() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var usable_ids := {}
	for recipe in CRAFTING_RECIPES.RECIPES:
		for ingredient_id in (recipe["ingredients"] as Dictionary).keys():
			usable_ids[String(ingredient_id)] = true
	for item in inventory_items:
		var item_id := String(item.get("id", ""))
		if int(item.get("count", 0)) <= 0 or not usable_ids.has(item_id):
			continue
		result.append({"id": item_id, "name": _get_item_display_name(item), "count": int(item.get("count", 0)), "icon": _get_custom_inventory_item_icon_texture(item_id)})
	return result

func craft_from_grid(grid: Array) -> bool:
	var recipe := CRAFTING_RECIPES.find_recipe(grid)
	if recipe.is_empty():
		return false
	var requirements: Dictionary = recipe["ingredients"]
	for ingredient_id in requirements.keys():
		if _get_inventory_item_count(String(ingredient_id)) < int(requirements[ingredient_id]):
			return false
	for ingredient_id in requirements.keys():
		var index := _find_inventory_item_index(String(ingredient_id))
		var item := inventory_items[index]
		item["count"] = int(item.get("count", 0)) - int(requirements[ingredient_id])
		inventory_items[index] = item
	if add_inventory_loot(String(recipe["output"]), int(recipe["count"]), false) <= 0:
		return false
	if _feedback_label != null:
		_feedback_label.text = "%s x%d hergestellt" % [String(_get_inventory_item_template(String(recipe["output"])).get("name", recipe["output"])), int(recipe["count"])]
	var controls := get_node_or_null("MobileControlsLayer/MobileControls") as CanvasItem
	if controls != null:
		controls.queue_redraw()
	return true

func get_crafting_hotbar_grid() -> Array:
	if _crafting_table == null:
		return ["", "", "", "", "", ""]
	return _crafting_table.call("get_grid")

func _setup_inventory_ui() -> void:
	if _hud_root == null:
		return
	_inventory_overlay = ColorRect.new()
	_inventory_overlay.visible = false
	_inventory_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	# Inventory interaction must remain live while the world is paused. Without
	# this, iOS taps can select an item but never fire the Equip button.
	_inventory_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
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
	_inventory_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_inventory_overlay.add_child(_inventory_panel)

	var panel_style := _make_inventory_texture_style(INVENTORY_PANEL_FRAME_TEXTURE, 70, 28)
	# The generated top jewel is deliberately tall; keep the title and tabs clear of it.
	panel_style.content_margin_top = 82
	panel_style.content_margin_bottom = 34
	_inventory_panel.add_theme_stylebox_override("panel", panel_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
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
	_inventory_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68, 1.0))
	header_row.add_child(_inventory_title)

	_inventory_coins_label = Label.new()
	_inventory_coins_label.text = "Coins: 0"
	_inventory_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_inventory_coins_label.add_theme_font_size_override("font_size", 15)
	_inventory_coins_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62, 1.0))
	header_row.add_child(_inventory_coins_label)

	var inventory_close_btn := Button.new()
	var inventory_menu_btn := Button.new()
	inventory_menu_btn.name = "InventoryMenuButton"
	inventory_menu_btn.text = "Menu"
	inventory_menu_btn.custom_minimum_size = Vector2(78, 0)
	_apply_inventory_action_style(inventory_menu_btn)
	inventory_menu_btn.pressed.connect(_open_menu_from_inventory)
	header_row.add_child(inventory_menu_btn)
	inventory_close_btn.text = "Close"
	inventory_close_btn.custom_minimum_size = Vector2(78, 0)
	_apply_inventory_action_style(inventory_close_btn)
	inventory_close_btn.pressed.connect(_close_inventory_menu)
	header_row.add_child(inventory_close_btn)

	var tabs_row := HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 6)
	root.add_child(tabs_row)

	_inventory_page_buttons.clear()
	var inventory_pages: Array[Dictionary] = [
		{"id": INVENTORY_PAGE_ITEMS, "label": "Items"},
		{"id": INVENTORY_PAGE_PETS, "label": "Pet's"},
		{"id": INVENTORY_PAGE_SPIRITS, "label": "Spirits"},
		{"id": INVENTORY_PAGE_WEAPONS, "label": "Weapons"},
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
		_apply_inventory_tab_style(tab_button)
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
	var left_style := _make_inventory_recessed_style()
	left_panel.add_theme_stylebox_override("panel", left_style)

	var left_margin := MarginContainer.new()
	left_margin.add_theme_constant_override("margin_left", 8)
	left_margin.add_theme_constant_override("margin_right", 8)
	left_margin.add_theme_constant_override("margin_top", 8)
	left_margin.add_theme_constant_override("margin_bottom", 8)
	left_panel.add_child(left_margin)

	var inventory_scroll := ScrollContainer.new()
	inventory_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inventory_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_margin.add_child(inventory_scroll)
	_inventory_grid = GridContainer.new()
	_inventory_grid.columns = 5
	_inventory_grid.add_theme_constant_override("h_separation", 6)
	_inventory_grid.add_theme_constant_override("v_separation", 6)
	inventory_scroll.add_child(_inventory_grid)

	_inventory_slot_buttons.clear()
	_ensure_inventory_slot_count(20)

	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(320, 320)
	split.add_child(right_panel)
	var right_style := _make_inventory_recessed_style()
	right_panel.add_theme_stylebox_override("panel", right_style)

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
	_apply_inventory_action_style(_inventory_equip_button)
	_inventory_equip_button.pressed.connect(_on_inventory_equip_pressed)
	right_vbox.add_child(_inventory_equip_button)

	_inventory_use_button = Button.new()
	_inventory_use_button.text = "Use"
	_inventory_use_button.custom_minimum_size = Vector2(0, 32)
	_apply_inventory_action_style(_inventory_use_button)
	_inventory_use_button.pressed.connect(_on_inventory_use_pressed)
	right_vbox.add_child(_inventory_use_button)

	_inventory_buy_button = Button.new()
	_inventory_buy_button.text = "Buy Heal Potion (30 coins)"
	_inventory_buy_button.custom_minimum_size = Vector2(0, 32)
	_apply_inventory_action_style(_inventory_buy_button)
	_inventory_buy_button.pressed.connect(_on_inventory_buy_pressed)
	right_vbox.add_child(_inventory_buy_button)

	_inventory_sell_button = Button.new()
	_inventory_sell_button.text = "Sell"
	_inventory_sell_button.custom_minimum_size = Vector2(0, 32)
	_apply_inventory_action_style(_inventory_sell_button)
	_inventory_sell_button.pressed.connect(_on_inventory_sell_pressed)
	right_vbox.add_child(_inventory_sell_button)

	_inventory_sell_stack_button = Button.new()
	_inventory_sell_stack_button.text = "Sell Whole Stack"
	_inventory_sell_stack_button.custom_minimum_size = Vector2(0, 32)
	_apply_inventory_action_style(_inventory_sell_stack_button)
	_inventory_sell_stack_button.pressed.connect(_on_inventory_sell_stack_pressed)
	right_vbox.add_child(_inventory_sell_stack_button)

	_inventory_upgrade_button = Button.new()
	_inventory_upgrade_button.text = "Upgrade Accessory"
	_inventory_upgrade_button.custom_minimum_size = Vector2(0, 32)
	_apply_inventory_action_style(_inventory_upgrade_button)
	_inventory_upgrade_button.pressed.connect(_on_inventory_upgrade_pressed)
	right_vbox.add_child(_inventory_upgrade_button)

	var hint := Label.new()
	hint.text = "Close with Esc."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

func _open_inventory_menu() -> void:
	# The iOS build equips all accessories automatically, so this legacy entry
	# deliberately leads to the Dungeon Shop instead of an inventory screen.
	_open_dungeon_shop_menu()

func _open_dungeon_shop_menu() -> void:
	# The shop is a separate full-screen menu. Always dismiss the pause screen
	# first so its controls can never remain behind or above the shop.
	if _pause_menu_open:
		_close_pause_menu()
	_set_game_system_tab("shop_hub")
	_open_game_system_menu()

func _open_legacy_inventory_menu() -> void:
	if _inventory_overlay == null:
		return
	_inventory_menu_open = true
	_inventory_overlay.visible = true
	_hud_panel.visible = false
	if _quick_select_wheel != null:
		_quick_select_wheel.visible = false
	_set_edge_nav_visible(false)
	_refresh_mouse_mode()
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
	if _quick_select_wheel != null:
		_quick_select_wheel.visible = true
	_set_edge_nav_visible(true)
	_refresh_mouse_mode()
	get_tree().paused = false

func _open_menu_from_inventory() -> void:
	_close_inventory_menu()
	request_mobile_menu()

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
	if _pause_menu_open:
		_close_pause_menu()
	if _settings_menu_open:
		_close_settings_menu()
	if _tutorial_menu_open:
		_close_tutorial_menu()
	_swordsmaster_trade_open = true
	_swordsmaster_trade_overlay.visible = true
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	_refresh_mouse_mode()
	get_tree().paused = true
	_update_swordsmaster_trade_ui()

func _close_swordsmaster_trade_menu() -> void:
	if _swordsmaster_trade_overlay == null:
		return
	_swordsmaster_trade_open = false
	_swordsmaster_trade_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	_refresh_mouse_mode()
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

func _refresh_inventory_consistency() -> void:
	var changed := false
	for i in range(inventory_items.size()):
		var current_item := inventory_items[i]
		var normalized_item := _normalize_inventory_item(current_item)
		if normalized_item != current_item:
			inventory_items[i] = normalized_item
			changed = true
	if changed:
		_compact_inventory_items()
	_sync_armed_tame_state_after_inventory_change()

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

func _get_adjusted_swordsmaster_cost(base_cost: int) -> int:
	var cost := float(base_cost) * global.get_social_trade_discount_multiplier()
	# Khaz Mordain forge-price work: relighting the Heartfurnace makes Borin's
	# sword upgrades cheaper, but only inside the mountain hold.
	var towns_node := get_node_or_null("/root/towns")
	var tree := get_tree()
	var scene_root: Node = tree.current_scene if tree != null else null
	if towns_node != null and towns_node.has_method("get_quest_state") and scene_root != null \
			and String(scene_root.scene_file_path) == "res://scenes/World/khaz_mordain.tscn" \
			and bool((towns_node.call("get_quest_state", "khaz_mordain", "cold_anvil") as Dictionary).get("forge_relit", false)):
		cost *= 0.85
	return maxi(1, int(round(cost)))

func _get_adjusted_swordsmaster_sell_value(base_value: int) -> int:
	return maxi(1, int(round(float(base_value) * global.get_social_sell_bonus_multiplier())))

func _get_swordsmaster_attitude_text() -> String:
	match global.get_social_rank_index():
		7:
			return "The Swordsmaster treats you like royalty."
		6:
			return "The Swordsmaster speaks with deep respect."
		5:
			return "The Swordsmaster trusts your judgment."
		4:
			return "The Swordsmaster clearly honors your name."
		3:
			return "The Swordsmaster is openly warm to you."
		2:
			return "The Swordsmaster is starting to like you."
		1:
			return "The Swordsmaster sees you as neutral company."
		_:
			return "The Swordsmaster keeps some distance."

func _update_swordsmaster_trade_ui() -> void:
	if _swordsmaster_trade_info_label == null or _swordsmaster_trade_sell_label == null:
		return
	var current_name := _get_sword_rarity_name()
	var current_bonus := _get_sword_attack_bonus()
	var upgrade_cost := _get_adjusted_swordsmaster_cost(_get_next_sword_upgrade_cost()) if _get_next_sword_upgrade_cost() >= 0 else -1
	var potion_stock_text := "Stock:\nSmall Heal Potion x1 = %d coins\nMedium Heal Potion x1 = %d coins\nBig Heal Potion x1 = %d coins\n\nSocial Rank: %s\n%s" % [
		_get_adjusted_swordsmaster_cost(SMALL_HEAL_POTION_COST),
		_get_adjusted_swordsmaster_cost(MEDIUM_HEAL_POTION_COST),
		_get_adjusted_swordsmaster_cost(BIG_HEAL_POTION_COST),
		global.get_social_rank_name(),
		_get_swordsmaster_attitude_text(),
	]
	if upgrade_cost < 0:
		_swordsmaster_trade_info_label.text = "Coins: %d\n\nSword rarity: %s\nAttack bonus: +%d\n\nUpgrade service:\nThe Swordsmaster cannot improve your blade any further.\n\n%s" % [coins, current_name, current_bonus, potion_stock_text]
		if _swordsmaster_trade_upgrade_button != null:
			_swordsmaster_trade_upgrade_button.disabled = true
			_swordsmaster_trade_upgrade_button.text = "Sword Maxed"
	else:
		var next_name := String(SWORD_RARITY_NAMES[sword_rarity_tier + 1])
		var next_bonus := int(SWORD_RARITY_ATTACK_BONUSES[sword_rarity_tier + 1])
		_swordsmaster_trade_info_label.text = "Coins: %d\n\nSword rarity: %s\nCurrent attack bonus: +%d\nNext rarity: %s (+%d)\nUpgrade cost: %d coins\n\n%s" % [coins, current_name, current_bonus, next_name, next_bonus, upgrade_cost, potion_stock_text]
		if _swordsmaster_trade_upgrade_button != null:
			_swordsmaster_trade_upgrade_button.disabled = coins < upgrade_cost
			_swordsmaster_trade_upgrade_button.text = "Upgrade to %s" % next_name
	if _swordsmaster_trade_buy_potion_button != null:
		var potion_cost := _get_adjusted_swordsmaster_cost(BIG_HEAL_POTION_COST)
		_swordsmaster_trade_buy_potion_button.disabled = coins < potion_cost
		_swordsmaster_trade_buy_potion_button.text = "Quick Buy Big Heal (%d coins)" % potion_cost
	var lines: Array[String] = []
	var total_value := 0
	for item_id in SWORDMASTER_SELL_VALUES.keys():
		if not FISHING_LOOT.get_data(String(item_id)).is_empty():
			continue
		var count := _get_inventory_item_count(String(item_id))
		if count <= 0:
			continue
		var value := _get_adjusted_swordsmaster_sell_value(int(SWORDMASTER_SELL_VALUES[item_id]))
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
	var raw_cost := _get_next_sword_upgrade_cost()
	var cost := _get_adjusted_swordsmaster_cost(raw_cost) if raw_cost >= 0 else -1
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
	var potion_cost := _get_adjusted_swordsmaster_cost(BIG_HEAL_POTION_COST)
	if not spend_coins(potion_cost):
		return
	add_inventory_loot(BIG_HEAL_POTION_ID, 1)
	_update_inventory_ui()
	_update_swordsmaster_trade_ui()
	if _feedback_label != null:
		_feedback_label.text = "Bought Big Heal Potion from Swordsmaster"

func _on_swordsmaster_sell_pressed() -> void:
	var total_coins := 0
	for item_id_variant in SWORDMASTER_SELL_VALUES.keys():
		var item_id := String(item_id_variant)
		if not FISHING_LOOT.get_data(item_id).is_empty():
			continue
		var count := _get_inventory_item_count(item_id)
		if count <= 0:
			continue
		var removed := _remove_inventory_loot(item_id, count)
		total_coins += removed * _get_adjusted_swordsmaster_sell_value(int(SWORDMASTER_SELL_VALUES[item_id]))
	if total_coins <= 0:
		return
	add_coins(total_coins)
	_update_swordsmaster_trade_ui()
	if _feedback_label != null:
		_feedback_label.text = "Sold slime drops for %d coins" % total_coins

func _create_settings_page(tabs: TabContainer, page_name: String, scrollable: bool = false) -> VBoxContainer:
	var page_margin := MarginContainer.new()
	page_margin.name = page_name
	page_margin.add_theme_constant_override("margin_left", 16)
	page_margin.add_theme_constant_override("margin_right", 16)
	page_margin.add_theme_constant_override("margin_top", 16)
	page_margin.add_theme_constant_override("margin_bottom", 14)
	tabs.add_child(page_margin)
	var content_parent: Control = page_margin
	if scrollable:
		var page_scroll := ScrollContainer.new()
		page_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		page_margin.add_child(page_scroll)
		content_parent = page_scroll
	var page_content := VBoxContainer.new()
	page_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_content.add_theme_constant_override("separation", 12)
	content_parent.add_child(page_content)
	return page_content

func _create_settings_section(parent: Control, title_text: String, description_text: String = "") -> VBoxContainer:
	var section := PanelContainer.new()
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var section_style := StyleBoxFlat.new()
	section_style.bg_color = Color(0.035, 0.060, 0.044, 0.92)
	section_style.border_color = Color(0.28, 0.23, 0.14, 0.94)
	section_style.set_border_width_all(2)
	section_style.set_corner_radius_all(3)
	section.add_theme_stylebox_override("panel", section_style)
	parent.add_child(section)
	var section_margin := MarginContainer.new()
	section_margin.add_theme_constant_override("margin_left", 16)
	section_margin.add_theme_constant_override("margin_right", 16)
	section_margin.add_theme_constant_override("margin_top", 13)
	section_margin.add_theme_constant_override("margin_bottom", 13)
	section.add_child(section_margin)
	var section_content := VBoxContainer.new()
	section_content.add_theme_constant_override("separation", 8)
	section_margin.add_child(section_content)
	var section_title := Label.new()
	section_title.text = title_text
	section_title.add_theme_font_override("font", NECRON_BOOK_FONT)
	section_title.add_theme_font_size_override("font_size", 18)
	section_title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.66, 1.0))
	section_content.add_child(section_title)
	if not description_text.is_empty():
		var section_description := Label.new()
		section_description.text = description_text
		section_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		section_description.add_theme_font_size_override("font_size", 12)
		section_description.add_theme_color_override("font_color", Color(0.72, 0.77, 0.70, 0.92))
		section_content.add_child(section_description)
	return section_content

func _make_settings_action_button(text_value: String, callback: Callable, variant: String = "normal") -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 38)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 14)
	_apply_menu_button_style(button, variant)
	button.pressed.connect(callback)
	return button

func _setup_settings_menu_ui() -> void:
	if _hud_root == null:
		return
	_settings_overlay = ColorRect.new()
	_settings_overlay.visible = false
	_settings_overlay.color = Color(0.005, 0.015, 0.025, 0.92)
	_settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_settings_overlay)

	_settings_panel = PanelContainer.new()
	_settings_panel.anchor_left = 0.5
	_settings_panel.anchor_right = 0.5
	_settings_panel.anchor_top = 0.5
	_settings_panel.anchor_bottom = 0.5
	_settings_panel.offset_left = -430
	_settings_panel.offset_right = 430
	_settings_panel.offset_top = -300
	_settings_panel.offset_bottom = 300
	_settings_overlay.add_child(_settings_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.045, 0.032, 0.98)
	panel_style.border_color = Color(0.38, 0.28, 0.14, 0.98)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(3)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.64)
	panel_style.shadow_size = 26
	_settings_panel.add_theme_stylebox_override("panel", panel_style)
	_time_tinted_panel_styles.append(panel_style)
	_decorate_pixel_panel(_settings_panel, Color.WHITE, "menu")

	var outer_margin := MarginContainer.new()
	outer_margin.add_theme_constant_override("margin_left", 46)
	outer_margin.add_theme_constant_override("margin_right", 46)
	outer_margin.add_theme_constant_override("margin_top", 30)
	outer_margin.add_theme_constant_override("margin_bottom", 28)
	_settings_panel.add_child(outer_margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	outer_margin.add_child(root)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 16)
	root.add_child(header_row)

	var header_copy := VBoxContainer.new()
	header_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_copy.add_theme_constant_override("separation", 1)
	header_row.add_child(header_copy)

	var title := Label.new()
	title.text = "System"
	title.add_theme_font_override("font", NECRON_BOOK_FONT)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.96, 0.92, 0.76, 1.0))
	header_copy.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Game settings, profile and progression"
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.77, 0.70, 0.9))
	header_copy.add_child(subtitle)

	var header_close_btn := _make_settings_action_button("Close", Callable(self, "_close_settings_menu"))
	header_close_btn.custom_minimum_size = Vector2(110, 42)
	header_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	header_row.add_child(header_close_btn)

	var tabs := TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 15)
	tabs.add_theme_constant_override("side_margin", 8)
	root.add_child(tabs)

	var general_page := _create_settings_page(tabs, "General")
	var audio_section := _create_settings_section(general_page, "Audio", "Adjust the overall game volume.")
	_settings_volume_label = Label.new()
	_settings_volume_label.text = "Master Volume  ·  100%"
	_settings_volume_label.add_theme_font_size_override("font_size", 14)
	audio_section.add_child(_settings_volume_label)
	_settings_volume_slider = HSlider.new()
	_settings_volume_slider.min_value = 0.0
	_settings_volume_slider.max_value = 100.0
	_settings_volume_slider.step = 1.0
	_settings_volume_slider.custom_minimum_size = Vector2(0, 30)
	_settings_volume_slider.value_changed.connect(_on_settings_volume_changed)
	audio_section.add_child(_settings_volume_slider)
	var master_bus_index := AudioServer.get_bus_index("Master")
	var initial_linear := 1.0
	if master_bus_index >= 0:
		initial_linear = db_to_linear(AudioServer.get_bus_volume_db(master_bus_index))
	_settings_volume_slider.value = clampf(initial_linear * 100.0, 0.0, 100.0)
	_on_settings_volume_changed(_settings_volume_slider.value)

	var display_section := _create_settings_section(general_page, "Display", "Control brightness and window mode.")
	_settings_brightness_label = Label.new()
	_settings_brightness_label.text = "Brightness  ·  50%"
	_settings_brightness_label.add_theme_font_size_override("font_size", 14)
	display_section.add_child(_settings_brightness_label)
	_settings_brightness_slider = HSlider.new()
	_settings_brightness_slider.min_value = 0.0
	_settings_brightness_slider.max_value = 100.0
	_settings_brightness_slider.step = 1.0
	_settings_brightness_slider.custom_minimum_size = Vector2(0, 30)
	_settings_brightness_slider.value_changed.connect(_on_settings_brightness_changed)
	display_section.add_child(_settings_brightness_slider)
	_settings_brightness_slider.value = _brightness_value
	_on_settings_brightness_changed(_brightness_value)
	_settings_fullscreen_button = CheckButton.new()
	_settings_fullscreen_button.text = "Fullscreen"
	_settings_fullscreen_button.custom_minimum_size = Vector2(0, 38)
	_settings_fullscreen_button.button_pressed = _is_fullscreen_enabled()
	_settings_fullscreen_button.toggled.connect(_on_settings_fullscreen_toggled)
	display_section.add_child(_settings_fullscreen_button)
	_settings_display_status_label = Label.new()
	_settings_display_status_label.add_theme_font_size_override("font_size", 12)
	_settings_display_status_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.76, 0.94))
	display_section.add_child(_settings_display_status_label)
	_refresh_display_settings_ui()

	var gameplay_page := _create_settings_page(tabs, "Gameplay", true)
	var world_section := _create_settings_section(gameplay_page, "World Lighting", "Choose whether the world follows its cycle or stays fixed.")
	_settings_day_cycle_label = Label.new()
	_settings_day_cycle_label.text = "Time of Day"
	_settings_day_cycle_label.add_theme_font_size_override("font_size", 14)
	world_section.add_child(_settings_day_cycle_label)
	_settings_day_cycle_select = OptionButton.new()
	_settings_day_cycle_select.custom_minimum_size = Vector2(0, 38)
	for label_text in DAY_CYCLE_MODE_LABELS:
		_settings_day_cycle_select.add_item(label_text)
	_settings_day_cycle_select.item_selected.connect(_on_settings_day_cycle_selected)
	world_section.add_child(_settings_day_cycle_select)
	_settings_day_cycle_status_label = Label.new()
	_settings_day_cycle_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_day_cycle_status_label.add_theme_font_size_override("font_size", 12)
	_settings_day_cycle_status_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.76, 0.94))
	world_section.add_child(_settings_day_cycle_status_label)
	_refresh_day_cycle_settings_ui()
	_settings_weather_label = Label.new()
	_settings_weather_label.text = "Weather"
	_settings_weather_label.add_theme_font_size_override("font_size", 14)
	world_section.add_child(_settings_weather_label)
	_settings_weather_select = OptionButton.new()
	_settings_weather_select.custom_minimum_size = Vector2(0, 38)
	for label_text in WEATHER_MODE_LABELS:
		_settings_weather_select.add_item(label_text)
	_settings_weather_select.item_selected.connect(_on_settings_weather_selected)
	world_section.add_child(_settings_weather_select)
	_settings_weather_status_label = Label.new()
	_settings_weather_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_weather_status_label.add_theme_font_size_override("font_size", 12)
	_settings_weather_status_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.76, 0.94))
	world_section.add_child(_settings_weather_status_label)
	_refresh_weather_settings_ui()

	var dungeon_section := _create_settings_section(gameplay_page, "Dungeon Automation", "Automatically clear floors after the Defense requirement is met.")
	_settings_dungeon_autoclear_button = CheckButton.new()
	_settings_dungeon_autoclear_button.text = "AutoClear Floors"
	_settings_dungeon_autoclear_button.custom_minimum_size = Vector2(0, 38)
	_settings_dungeon_autoclear_button.toggled.connect(_on_settings_dungeon_autoclear_toggled)
	dungeon_section.add_child(_settings_dungeon_autoclear_button)
	_settings_dungeon_status_label = Label.new()
	_settings_dungeon_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_dungeon_status_label.add_theme_font_size_override("font_size", 12)
	_settings_dungeon_status_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.76, 0.94))
	dungeon_section.add_child(_settings_dungeon_status_label)

	var relic_section := _create_settings_section(gameplay_page, "Necron Relics", "Review seals, quests and permanent upgrades.")
	_system_coin_status = Label.new()
	_system_coin_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_system_coin_status.add_theme_font_size_override("font_size", 14)
	_system_coin_status.add_theme_color_override("font_color", Color(0.56, 0.92, 1.0, 1.0))
	relic_section.add_child(_system_coin_status)
	_system_quest_title_label = Label.new()
	_system_quest_title_label.visible = false
	_system_quest_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	relic_section.add_child(_system_quest_title_label)
	_system_quest_progress_label = Label.new()
	_system_quest_progress_label.visible = false
	_system_quest_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	relic_section.add_child(_system_quest_progress_label)
	_system_quest_reward_label = Label.new()
	_system_quest_reward_label.visible = false
	relic_section.add_child(_system_quest_reward_label)
	_system_quest_status_label = Label.new()
	_system_quest_status_label.visible = false
	_system_quest_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	relic_section.add_child(_system_quest_status_label)
	var system_buttons_row := HBoxContainer.new()
	system_buttons_row.visible = false
	system_buttons_row.add_theme_constant_override("separation", 8)
	relic_section.add_child(system_buttons_row)
	_system_claim_button = _make_settings_action_button("Claim at friendly NPC", Callable(self, "_on_system_claim_pressed"))
	system_buttons_row.add_child(_system_claim_button)
	_system_reroll_button = _make_settings_action_button("Turn the Page", Callable(self, "_on_system_reroll_pressed"))
	system_buttons_row.add_child(_system_reroll_button)
	_system_xp_upgrade_button = _make_settings_action_button("XP Upgrade", Callable(self, "_on_system_buy_xp_pressed"))
	relic_section.add_child(_system_xp_upgrade_button)
	_system_stats_upgrade_button = _make_settings_action_button("Stats Upgrade", Callable(self, "_on_system_buy_stats_pressed"))
	relic_section.add_child(_system_stats_upgrade_button)

	var profile_page := _create_settings_page(tabs, "Profile")
	var identity_section := _create_settings_section(profile_page, "Player Identity", "Change your gamertag or bound class while out of combat.")
	var name_label := Label.new()
	name_label.text = "Gamertag"
	name_label.add_theme_font_size_override("font_size", 13)
	identity_section.add_child(name_label)
	_system_profile_name_input = LineEdit.new()
	_system_profile_name_input.placeholder_text = "3–16 letters, numbers or underscores"
	_system_profile_name_input.text = global.gamertag
	_system_profile_name_input.custom_minimum_size = Vector2(0, 38)
	identity_section.add_child(_system_profile_name_input)
	var spirit_label := Label.new()
	spirit_label.text = "Bound Spirit"
	spirit_label.add_theme_font_size_override("font_size", 13)
	identity_section.add_child(spirit_label)
	_system_profile_class_select = OptionButton.new()
	_system_profile_class_select.custom_minimum_size = Vector2(0, 38)
	var classes := ["berserk", "healer", "mage", "tank"]
	var spirit_names := ["Ember Wraith — Berserk", "Verdant Grace — Healer", "Astral Echo — Mage", "Aegis Soul — Tank"]
	for spirit_name in spirit_names:
		_system_profile_class_select.add_item(spirit_name)
	var selected_idx := classes.find(player_class_id)
	_system_profile_class_select.select(selected_idx if selected_idx >= 0 else 0)
	identity_section.add_child(_system_profile_class_select)
	var design_label := Label.new()
	design_label.text = "Player Design"
	design_label.add_theme_font_size_override("font_size", 13)
	identity_section.add_child(design_label)
	_system_profile_design_select = OptionButton.new()
	_system_profile_design_select.custom_minimum_size = Vector2(0, 38)
	_system_profile_design_select.add_item("Player redesign — custom sprite sheet")
	_system_profile_design_select.add_item("Player redesigned — class designs")
	_system_profile_design_select.select(1 if global.player_design_mode == global.PLAYER_DESIGN_LORE else 0)
	identity_section.add_child(_system_profile_design_select)
	_system_profile_status = Label.new()
	_system_profile_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_system_profile_status.add_theme_color_override("font_color", Color(0.94, 0.76, 0.54, 0.96))
	identity_section.add_child(_system_profile_status)
	var profile_actions := HBoxContainer.new()
	profile_actions.add_theme_constant_override("separation", 10)
	identity_section.add_child(profile_actions)
	profile_actions.add_child(_make_settings_action_button("Apply Profile", Callable(self, "_on_apply_profile_pressed"), "primary"))
	profile_actions.add_child(_make_settings_action_button("Save Game", Callable(self, "_on_manual_save_pressed")))

	var danger_section := _create_settings_section(profile_page, "Danger Zone", "These actions can reset or restart progression. Read carefully before using them.")
	var danger_actions := HBoxContainer.new()
	danger_actions.add_theme_constant_override("separation", 10)
	danger_section.add_child(danger_actions)
	danger_actions.add_child(_make_settings_action_button("New Game", Callable(self, "_on_new_game_pressed"), "danger"))
	danger_actions.add_child(_make_settings_action_button("Rebirth", Callable(self, "_on_rebirth_pressed"), "danger"))

	tabs.current_tab = 0
	_refresh_dungeon_settings_ui()
	_refresh_display_settings_ui()
	_refresh_day_cycle_settings_ui()
	_refresh_weather_settings_ui()

func _setup_settings_menu_ui_legacy() -> void:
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

	_settings_day_cycle_label = Label.new()
	_settings_day_cycle_label.text = "Time of Day"
	_settings_day_cycle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_day_cycle_label.add_theme_font_size_override("font_size", 14)
	content.add_child(_settings_day_cycle_label)

	_settings_day_cycle_select = OptionButton.new()
	for label_text in DAY_CYCLE_MODE_LABELS:
		_settings_day_cycle_select.add_item(label_text)
	_settings_day_cycle_select.item_selected.connect(_on_settings_day_cycle_selected)
	content.add_child(_settings_day_cycle_select)

	_settings_day_cycle_status_label = Label.new()
	_settings_day_cycle_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_day_cycle_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_day_cycle_status_label.modulate = Color(0.84, 0.90, 0.98, 0.90)
	_settings_day_cycle_status_label.add_theme_font_size_override("font_size", 12)
	content.add_child(_settings_day_cycle_status_label)
	_refresh_day_cycle_settings_ui()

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

	var system_title := Label.new()
	system_title.text = "Necron Relics"
	system_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	system_title.add_theme_font_size_override("font_size", 17)
	content.add_child(system_title)

	_system_coin_status = Label.new()
	_system_coin_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_system_coin_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_system_coin_status.modulate = Color(0.72, 0.94, 1.0, 0.96)
	content.add_child(_system_coin_status)

	_system_quest_title_label = Label.new()
	_system_quest_title_label.visible = false
	_system_quest_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_system_quest_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_system_quest_title_label.modulate = Color(0.96, 0.94, 0.86, 0.98)
	content.add_child(_system_quest_title_label)

	_system_quest_progress_label = Label.new()
	_system_quest_progress_label.visible = false
	_system_quest_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_system_quest_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_system_quest_progress_label.modulate = Color(0.82, 0.90, 0.98, 0.92)
	content.add_child(_system_quest_progress_label)

	_system_quest_reward_label = Label.new()
	_system_quest_reward_label.visible = false
	_system_quest_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_system_quest_reward_label.modulate = Color(0.94, 0.84, 0.56, 0.96)
	content.add_child(_system_quest_reward_label)

	_system_quest_status_label = Label.new()
	_system_quest_status_label.visible = false
	_system_quest_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_system_quest_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_system_quest_status_label.modulate = Color(0.92, 0.78, 0.62, 0.95)
	content.add_child(_system_quest_status_label)

	var system_buttons_row := HBoxContainer.new()
	system_buttons_row.visible = false
	system_buttons_row.add_theme_constant_override("separation", 8)
	content.add_child(system_buttons_row)

	_system_claim_button = Button.new()
	_system_claim_button.text = "Claim at friendly NPC"
	_system_claim_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_claim_button.custom_minimum_size = Vector2(0, 32)
	_system_claim_button.pressed.connect(_on_system_claim_pressed)
	system_buttons_row.add_child(_system_claim_button)

	_system_reroll_button = Button.new()
	_system_reroll_button.text = "Turn the Page"
	_system_reroll_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_reroll_button.custom_minimum_size = Vector2(0, 32)
	_system_reroll_button.pressed.connect(_on_system_reroll_pressed)
	system_buttons_row.add_child(_system_reroll_button)

	_system_xp_upgrade_button = Button.new()
	_system_xp_upgrade_button.custom_minimum_size = Vector2(0, 32)
	_system_xp_upgrade_button.pressed.connect(_on_system_buy_xp_pressed)
	content.add_child(_system_xp_upgrade_button)

	_system_stats_upgrade_button = Button.new()
	_system_stats_upgrade_button.custom_minimum_size = Vector2(0, 32)
	_system_stats_upgrade_button.pressed.connect(_on_system_buy_stats_pressed)
	content.add_child(_system_stats_upgrade_button)

	var profile_title := Label.new()
	profile_title.text = "Profile"
	profile_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	profile_title.add_theme_font_size_override("font_size", 17)
	content.add_child(profile_title)

	_system_profile_name_input = LineEdit.new()
	_system_profile_name_input.placeholder_text = "Gamertag"
	_system_profile_name_input.text = global.gamertag
	content.add_child(_system_profile_name_input)

	var spirit_label := Label.new()
	spirit_label.text = "Bound Spirit"
	spirit_label.add_theme_font_override("font", NECRON_BOOK_FONT)
	spirit_label.add_theme_font_size_override("font_size", 15)
	spirit_label.add_theme_color_override("font_color", Color(0.74, 0.88, 0.70, 1.0))
	content.add_child(spirit_label)

	_system_profile_class_select = OptionButton.new()
	var classes := ["berserk", "healer", "mage", "tank"]
	var spirit_names := ["Ember Wraith — Berserk", "Verdant Grace — Healer", "Astral Echo — Mage", "Aegis Soul — Tank"]
	for spirit_name in spirit_names:
		_system_profile_class_select.add_item(spirit_name)
	var selected_idx := classes.find(player_class_id)
	_system_profile_class_select.select(selected_idx if selected_idx >= 0 else 0)
	content.add_child(_system_profile_class_select)

	var design_label := Label.new()
	design_label.text = "Player Design"
	design_label.add_theme_font_override("font", NECRON_BOOK_FONT)
	design_label.add_theme_font_size_override("font_size", 15)
	design_label.add_theme_color_override("font_color", Color(0.74, 0.88, 0.70, 1.0))
	content.add_child(design_label)
	_system_profile_design_select = OptionButton.new()
	_system_profile_design_select.add_item("Player redesign — custom sprite sheet")
	_system_profile_design_select.add_item("Player redesigned — class designs")
	_system_profile_design_select.select(1 if global.player_design_mode == global.PLAYER_DESIGN_LORE else 0)
	content.add_child(_system_profile_design_select)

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
	hint.text = "Close with Esc."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	content.add_child(hint)

func _setup_game_system_menu_ui() -> void:
	if _hud_root == null:
		return
	_game_system_overlay = ColorRect.new()
	_game_system_overlay.visible = false
	_game_system_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_game_system_overlay.anchor_left = 0.0
	_game_system_overlay.anchor_top = 0.0
	_game_system_overlay.anchor_right = 1.0
	_game_system_overlay.anchor_bottom = 1.0
	_game_system_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_game_system_overlay)

	# Every shop state gets a proper full-screen scene rather than a dark empty panel.
	_game_system_hub_background = TextureRect.new()
	_game_system_hub_background.texture = PAUSE_MENU_BACKGROUND
	_game_system_hub_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_game_system_hub_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_game_system_hub_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_system_hub_background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_game_system_hub_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_system_hub_background.modulate = Color(0.78, 0.86, 1.0, 1.0)
	_game_system_overlay.add_child(_game_system_hub_background)

	_game_system_dungeon_background = TextureRect.new()
	_game_system_dungeon_background.texture = PREMIUM_SHOP_GEM_BACKGROUND
	_game_system_dungeon_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_game_system_dungeon_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_game_system_dungeon_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_system_dungeon_background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_game_system_dungeon_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_system_dungeon_background.modulate = Color(1.0, 1.0, 1.0, 0.92)
	_game_system_overlay.add_child(_game_system_dungeon_background)

	_game_system_premium_background = TextureRect.new()
	_game_system_premium_background.texture = DUNGEON_SHOP_GOLD_BACKGROUND
	_game_system_premium_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_game_system_premium_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_game_system_premium_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_system_premium_background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_game_system_premium_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_system_premium_background.modulate = Color(1.0, 1.0, 1.0, 0.92)
	_game_system_overlay.add_child(_game_system_premium_background)

	_game_system_panel = PanelContainer.new()
	_game_system_panel.anchor_left = 0.5
	_game_system_panel.anchor_right = 0.5
	_game_system_panel.anchor_top = 0.5
	_game_system_panel.anchor_bottom = 0.5
	_game_system_panel.offset_left = -390
	_game_system_panel.offset_right = 390
	_game_system_panel.offset_top = -280
	_game_system_panel.offset_bottom = 280
	_game_system_overlay.add_child(_game_system_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	panel_style.border_color = Color(0.0, 0.0, 0.0, 0.0)
	panel_style.set_border_width_all(0)
	panel_style.set_corner_radius_all(0)
	_game_system_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.06, 0.10, 0.15, 0.84),
		Color(0.08, 0.13, 0.20, 0.84),
		Color(0.24, 0.76, 0.96, 0.72),
		Color(0.34, 0.88, 1.0, 0.78)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_game_system_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	header_row.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(header_row)

	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.custom_minimum_size = Vector2(52, 38)
	_apply_pixel_liquid_button(close_btn, Color(0.72, 0.72, 0.90, 1.0))
	close_btn.pressed.connect(_close_game_system_menu)
	header_row.add_child(close_btn)
	# These values are still maintained for the shop logic, but are deliberately
	# not added to the visual hierarchy: the new shop layout stays uncluttered.
	_game_system_meta_label = Label.new()
	_game_system_social_label = Label.new()
	_game_system_coin_status = Label.new()

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root.add_child(tab_row)

	_game_system_quests_tab_button = Button.new()
	_game_system_quests_tab_button.text = "Chronicle"
	_game_system_quests_tab_button.visible = false
	_game_system_quests_tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_system_quests_tab_button.custom_minimum_size = Vector2(0, 34)
	_game_system_quests_tab_button.pressed.connect(_set_game_system_tab.bind("quests"))
	tab_row.add_child(_game_system_quests_tab_button)

	_game_system_inventory_tab_button = Button.new()
	_game_system_inventory_tab_button.text = "Inventory"
	_game_system_inventory_tab_button.visible = false
	_game_system_inventory_tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_system_inventory_tab_button.custom_minimum_size = Vector2(0, 34)
	_game_system_inventory_tab_button.pressed.connect(_set_game_system_tab.bind("inventory"))
	tab_row.add_child(_game_system_inventory_tab_button)

	_game_system_shop_tab_button = Button.new()
	_game_system_shop_tab_button.text = "← SHOPS"
	_game_system_shop_tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_system_shop_tab_button.custom_minimum_size = Vector2(0, 34)
	_apply_pixel_liquid_button(_game_system_shop_tab_button, Color(0.54, 0.76, 1.0, 1.0))
	_game_system_shop_tab_button.pressed.connect(_set_game_system_tab.bind("shop_hub"))
	tab_row.add_child(_game_system_shop_tab_button)

	var content_scroll := ScrollContainer.new()
	content_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(content_scroll)

	var content_panel := PanelContainer.new()
	content_panel.custom_minimum_size = Vector2(0, 480)
	content_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_panel.clip_contents = true
	content_scroll.add_child(content_panel)

	_game_system_content_style = StyleBoxFlat.new()
	_game_system_content_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_game_system_content_style.border_color = Color(0.0, 0.0, 0.0, 0.0)
	_game_system_content_style.set_border_width_all(0)
	_game_system_content_style.set_corner_radius_all(0)
	content_panel.add_theme_stylebox_override("panel", _game_system_content_style)

	var content_margin := MarginContainer.new()
	content_margin.add_theme_constant_override("margin_left", 12)
	content_margin.add_theme_constant_override("margin_right", 12)
	content_margin.add_theme_constant_override("margin_top", 12)
	content_margin.add_theme_constant_override("margin_bottom", 12)
	content_panel.add_child(content_margin)

	var content_root := VBoxContainer.new()
	content_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_root.add_theme_constant_override("separation", 8)
	content_margin.add_child(content_root)

	_game_system_quests_box = VBoxContainer.new()
	_game_system_quests_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_system_quests_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game_system_quests_box.add_theme_constant_override("separation", 8)
	content_root.add_child(_game_system_quests_box)

	var quests_title := Label.new()
	quests_title.text = "Pages of Necron"
	quests_title.add_theme_font_size_override("font_size", 18)
	_game_system_quests_box.add_child(quests_title)

	_game_system_quest_title_label = Label.new()
	_game_system_quest_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_game_system_quests_box.add_child(_game_system_quest_title_label)

	_game_system_quest_progress_label = Label.new()
	_game_system_quest_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_game_system_quest_progress_label.modulate = Color(0.82, 0.90, 0.98, 0.92)
	_game_system_quests_box.add_child(_game_system_quest_progress_label)

	_game_system_quest_reward_label = Label.new()
	_game_system_quest_reward_label.modulate = Color(0.94, 0.84, 0.56, 0.96)
	_game_system_quests_box.add_child(_game_system_quest_reward_label)

	_game_system_quest_status_label = Label.new()
	_game_system_quest_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_game_system_quest_status_label.modulate = Color(0.92, 0.78, 0.62, 0.95)
	_game_system_quests_box.add_child(_game_system_quest_status_label)

	var quest_buttons_row := HBoxContainer.new()
	quest_buttons_row.add_theme_constant_override("separation", 8)
	_game_system_quests_box.add_child(quest_buttons_row)

	_game_system_claim_button = Button.new()
	_game_system_claim_button.text = "Claim at friendly NPC"
	_game_system_claim_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_system_claim_button.custom_minimum_size = Vector2(0, 34)
	_game_system_claim_button.pressed.connect(_on_system_claim_pressed)
	quest_buttons_row.add_child(_game_system_claim_button)

	_game_system_reroll_button = Button.new()
	_game_system_reroll_button.text = "Turn the Page"
	_game_system_reroll_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_system_reroll_button.custom_minimum_size = Vector2(0, 34)
	_game_system_reroll_button.pressed.connect(_on_system_reroll_pressed)
	quest_buttons_row.add_child(_game_system_reroll_button)

	_game_system_inventory_box = VBoxContainer.new()
	_game_system_inventory_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_system_inventory_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game_system_inventory_box.add_theme_constant_override("separation", 8)
	content_root.add_child(_game_system_inventory_box)

	var inventory_title := Label.new()
	inventory_title.text = "System Inventory"
	inventory_title.add_theme_font_size_override("font_size", 18)
	_game_system_inventory_box.add_child(inventory_title)

	var inventory_info := Label.new()
	inventory_info.text = "Installed modules, your difficulty kernel, social badge, and the current quest chip are stored here."
	inventory_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_info.modulate = Color(0.80, 0.92, 1.0, 0.88)
	_game_system_inventory_box.add_child(inventory_info)

	_game_system_inventory_list = ItemList.new()
	_game_system_inventory_list.custom_minimum_size = Vector2(0, 250)
	_game_system_inventory_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game_system_inventory_list.select_mode = ItemList.SELECT_SINGLE
	_game_system_inventory_box.add_child(_game_system_inventory_list)

	_game_system_shop_hub_box = VBoxContainer.new()
	_game_system_shop_hub_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_system_shop_hub_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game_system_shop_hub_box.add_theme_constant_override("separation", 14)
	content_root.add_child(_game_system_shop_hub_box)
	var hub_top_spacer := Control.new()
	hub_top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game_system_shop_hub_box.add_child(hub_top_spacer)

	var shop_hub_title := Label.new()
	shop_hub_title.text = "SHOP"
	shop_hub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_hub_title.add_theme_font_override("font", NECRON_BOOK_FONT)
	shop_hub_title.add_theme_font_size_override("font_size", 24)
	_game_system_shop_hub_box.add_child(shop_hub_title)

	var shop_hub_hint := Label.new()
	shop_hub_hint.text = "Choose a shop"
	shop_hub_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_hub_hint.modulate = Color(0.78, 0.88, 1.0, 0.9)
	_game_system_shop_hub_box.add_child(shop_hub_hint)

	_game_system_dungeon_tab_button = Button.new()
	_game_system_dungeon_tab_button.text = "DUNGEON SHOP\nCoins, player upgrades and auto upgrades"
	_game_system_dungeon_tab_button.custom_minimum_size = Vector2(0, 86)
	_apply_pixel_liquid_button(_game_system_dungeon_tab_button, Color(0.42, 0.82, 1.0, 1.0))
	_apply_shop_card_background(_game_system_dungeon_tab_button, PREMIUM_SHOP_GEM_BACKGROUND, Color(0.72, 0.82, 1.0, 0.72))
	_game_system_dungeon_tab_button.pressed.connect(_set_game_system_tab.bind("dungeon"))
	_game_system_shop_hub_box.add_child(_game_system_dungeon_tab_button)

	_game_system_premium_tab_button = Button.new()
	_game_system_premium_tab_button.text = "PREMIUM SHOP\nAuto Dungeon, Double XP, offline mode and Ad-Free"
	_game_system_premium_tab_button.custom_minimum_size = Vector2(0, 86)
	_apply_pixel_liquid_button(_game_system_premium_tab_button, Color(1.0, 0.74, 0.20, 1.0), PREMIUM_SHOP_PIXEL_LIQUID_BUTTON_FRAME)
	_apply_shop_card_background(_game_system_premium_tab_button, DUNGEON_SHOP_GOLD_BACKGROUND, Color(1.0, 0.84, 0.58, 0.72))
	_game_system_premium_tab_button.pressed.connect(_set_game_system_tab.bind("premium"))
	_game_system_shop_hub_box.add_child(_game_system_premium_tab_button)

	var hub_bottom_spacer := Control.new()
	hub_bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game_system_shop_hub_box.add_child(hub_bottom_spacer)

	_game_system_shop_box = VBoxContainer.new()
	_game_system_shop_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_system_shop_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game_system_shop_box.add_theme_constant_override("separation", 8)
	content_root.add_child(_game_system_shop_box)

	var shop_title := Label.new()
	shop_title.text = "Dungeon Upgrades"
	shop_title.add_theme_font_size_override("font_size", 18)
	_game_system_shop_box.add_child(shop_title)

	var shop_info := Label.new()
	shop_info.text = "Floors begin with three enemies at once. More enemies arrive each floor in manageable waves; raise capacity here when you are ready. Accessories improve automatically after floors."
	shop_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_info.modulate = Color(0.80, 0.92, 1.0, 0.88)
	_game_system_shop_box.add_child(shop_info)

	var coin_upgrade_title := Label.new()
	coin_upgrade_title.text = "PLAYER UPGRADES — DUNGEON COINS"
	coin_upgrade_title.add_theme_font_size_override("font_size", 15)
	coin_upgrade_title.modulate = Color(1.0, 0.86, 0.48, 0.96)
	_game_system_shop_box.add_child(coin_upgrade_title)

	_dungeon_shop_attack_upgrade_button = Button.new()
	_dungeon_shop_attack_upgrade_button.custom_minimum_size = Vector2(0, 42)
	_apply_pixel_liquid_button(_dungeon_shop_attack_upgrade_button, Color(0.92, 0.45, 0.42, 1.0))
	_apply_shop_field_pixel_art(_dungeon_shop_attack_upgrade_button, DUNGEON_SHOP_ATTACK_ICON)
	_dungeon_shop_attack_upgrade_button.pressed.connect(_on_dungeon_player_upgrade_pressed.bind("attack"))
	_game_system_shop_box.add_child(_dungeon_shop_attack_upgrade_button)

	_dungeon_shop_health_upgrade_button = Button.new()
	_dungeon_shop_health_upgrade_button.custom_minimum_size = Vector2(0, 42)
	_apply_pixel_liquid_button(_dungeon_shop_health_upgrade_button, Color(0.44, 0.92, 0.58, 1.0))
	_apply_shop_field_pixel_art(_dungeon_shop_health_upgrade_button, DUNGEON_SHOP_HEALTH_ICON)
	_dungeon_shop_health_upgrade_button.pressed.connect(_on_dungeon_player_upgrade_pressed.bind("health"))
	_game_system_shop_box.add_child(_dungeon_shop_health_upgrade_button)

	_dungeon_shop_speed_upgrade_button = Button.new()
	_dungeon_shop_speed_upgrade_button.custom_minimum_size = Vector2(0, 42)
	_apply_pixel_liquid_button(_dungeon_shop_speed_upgrade_button, Color(0.50, 0.76, 1.0, 1.0))
	_apply_shop_field_pixel_art(_dungeon_shop_speed_upgrade_button, DUNGEON_SHOP_SPEED_ICON)
	_dungeon_shop_speed_upgrade_button.pressed.connect(_on_dungeon_player_upgrade_pressed.bind("speed"))
	_game_system_shop_box.add_child(_dungeon_shop_speed_upgrade_button)

	_dungeon_shop_enemy_capacity_upgrade_button = Button.new()
	_dungeon_shop_enemy_capacity_upgrade_button.custom_minimum_size = Vector2(0, 42)
	_apply_pixel_liquid_button(_dungeon_shop_enemy_capacity_upgrade_button, Color(0.86, 0.68, 0.34, 1.0))
	_dungeon_shop_enemy_capacity_upgrade_button.pressed.connect(_on_dungeon_enemy_capacity_upgrade_pressed)
	_game_system_shop_box.add_child(_dungeon_shop_enemy_capacity_upgrade_button)

	var mystery_loot_title := Label.new()
	mystery_loot_title.text = "GAME OF MYSTERIES — COIN ROLL"
	mystery_loot_title.add_theme_font_size_override("font_size", 15)
	mystery_loot_title.modulate = Color(0.84, 0.70, 1.0, 0.96)
	_game_system_shop_box.add_child(mystery_loot_title)
	_dungeon_shop_starter_ultra_button = Button.new()
	_dungeon_shop_starter_ultra_button.custom_minimum_size = Vector2(0, 62)
	_apply_pixel_liquid_button(_dungeon_shop_starter_ultra_button, Color(1.0, 0.76, 0.18, 1.0), PREMIUM_SHOP_PIXEL_LIQUID_BUTTON_FRAME)
	_dungeon_shop_starter_ultra_button.pressed.connect(_on_dungeon_starter_ultra_pressed)
	_game_system_shop_box.add_child(_dungeon_shop_starter_ultra_button)
	_dungeon_shop_mystery_loot_button = Button.new()
	_dungeon_shop_mystery_loot_button.custom_minimum_size = Vector2(0, 62)
	_apply_pixel_liquid_button(_dungeon_shop_mystery_loot_button, Color(0.80, 0.42, 1.0, 1.0))
	_dungeon_shop_mystery_loot_button.pressed.connect(_on_dungeon_mystery_loot_pressed)
	_game_system_shop_box.add_child(_dungeon_shop_mystery_loot_button)

	_game_system_premium_box = VBoxContainer.new()
	_game_system_premium_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_system_premium_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game_system_premium_box.add_theme_constant_override("separation", 8)
	content_root.add_child(_game_system_premium_box)

	var premium_title := Label.new()
	premium_title.text = "Premium Shop"
	premium_title.add_theme_font_size_override("font_size", 18)
	_game_system_premium_box.add_child(premium_title)

	var premium_info := Label.new()
	premium_info.text = "Optional iOS upgrades. Prices are confirmed by the App Store."
	premium_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	premium_info.modulate = Color(0.88, 0.78, 1.0, 0.92)
	_game_system_premium_box.add_child(premium_info)

	var auto_dungeon_button := Button.new()
	auto_dungeon_button.text = "AUTO DUNGEON  •  2,99 €\nAutomatic dungeon runs + 1 hour offline mode"
	auto_dungeon_button.custom_minimum_size = Vector2(0, 50)
	_apply_pixel_liquid_button(auto_dungeon_button, Color(1.0, 0.70, 0.20, 1.0), PREMIUM_SHOP_PIXEL_LIQUID_BUTTON_FRAME)
	_apply_shop_field_pixel_art(auto_dungeon_button, PREMIUM_SHOP_AUTO_DUNGEON_ICON)
	auto_dungeon_button.pressed.connect(_on_premium_shop_offer_pressed.bind("auto_dungeon"))
	_game_system_premium_box.add_child(auto_dungeon_button)

	var double_xp_button := Button.new()
	double_xp_button.text = "DOUBLE XP  •  1,99 €\nPermanent double dungeon experience"
	double_xp_button.custom_minimum_size = Vector2(0, 50)
	_apply_pixel_liquid_button(double_xp_button, Color(1.0, 0.78, 0.30, 1.0), PREMIUM_SHOP_PIXEL_LIQUID_BUTTON_FRAME)
	_apply_shop_field_pixel_art(double_xp_button, PREMIUM_SHOP_DOUBLE_XP_ICON)
	double_xp_button.pressed.connect(_on_premium_shop_offer_pressed.bind("double_xp"))
	_game_system_premium_box.add_child(double_xp_button)

	var offline_hour_button := Button.new()
	offline_hour_button.text = "OFFLINE DUNGEON  •  1 HOUR\nIncluded with Auto Dungeon"
	offline_hour_button.custom_minimum_size = Vector2(0, 50)
	_apply_pixel_liquid_button(offline_hour_button, Color(1.0, 0.72, 0.24, 1.0), PREMIUM_SHOP_PIXEL_LIQUID_BUTTON_FRAME)
	_apply_shop_field_pixel_art(offline_hour_button, PREMIUM_SHOP_OFFLINE_1H_ICON)
	offline_hour_button.pressed.connect(_on_premium_shop_offer_pressed.bind("offline_1h"))
	_game_system_premium_box.add_child(offline_hour_button)

	var offline_nine_hour_button := Button.new()
	offline_nine_hour_button.text = "OFFLINE DUNGEON  •  9 HOURS  •  0,99 €\nExtend one automatic run to 9 hours"
	offline_nine_hour_button.custom_minimum_size = Vector2(0, 50)
	_apply_pixel_liquid_button(offline_nine_hour_button, Color(1.0, 0.84, 0.36, 1.0), PREMIUM_SHOP_PIXEL_LIQUID_BUTTON_FRAME)
	_apply_shop_field_pixel_art(offline_nine_hour_button, PREMIUM_SHOP_OFFLINE_9H_ICON)
	offline_nine_hour_button.pressed.connect(_on_premium_shop_offer_pressed.bind("offline_9h"))
	_game_system_premium_box.add_child(offline_nine_hour_button)

	var ad_free_button := Button.new()
	ad_free_button.text = "AD-FREE  •  3,99 €\nRemove advertising permanently"
	ad_free_button.custom_minimum_size = Vector2(0, 50)
	_apply_pixel_liquid_button(ad_free_button, Color(1.0, 0.62, 0.24, 1.0), PREMIUM_SHOP_PIXEL_LIQUID_BUTTON_FRAME)
	_apply_shop_field_pixel_art(ad_free_button, PREMIUM_SHOP_AD_FREE_ICON)
	ad_free_button.pressed.connect(_on_premium_shop_offer_pressed.bind("ad_free"))
	_game_system_premium_box.add_child(ad_free_button)

	_premium_shop_notice = Label.new()
	_premium_shop_notice.text = "App Store products are being prepared."
	_premium_shop_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_premium_shop_notice.modulate = Color(0.84, 0.78, 0.66, 0.82)
	_game_system_premium_box.add_child(_premium_shop_notice)

	var shop_hint := Label.new()
	shop_hint.text = "Prices are shown in EUR and confirmed by the App Store."
	shop_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_hint.modulate = Color(0.84, 0.78, 0.66, 0.82)
	_game_system_premium_box.add_child(shop_hint)

	_refresh_game_system_tab_visibility()
	_refresh_dungeon_shop_ui()

func _setup_warp_menu_ui() -> void:
	if _hud_root == null:
		return
	_warp_overlay = ColorRect.new()
	_warp_overlay.visible = false
	_warp_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_warp_overlay.anchor_left = 0.0
	_warp_overlay.anchor_top = 0.0
	_warp_overlay.anchor_right = 1.0
	_warp_overlay.anchor_bottom = 1.0
	_warp_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_warp_overlay)

	_warp_panel = PanelContainer.new()
	_warp_panel.anchor_left = 0.5
	_warp_panel.anchor_right = 0.5
	_warp_panel.anchor_top = 0.5
	_warp_panel.anchor_bottom = 0.5
	_warp_panel.offset_left = -220
	_warp_panel.offset_right = 220
	_warp_panel.offset_top = -120
	_warp_panel.offset_bottom = 120
	_warp_overlay.add_child(_warp_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.97)
	panel_style.border_color = Color(0.56, 0.43, 0.29, 0.74)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_warp_panel.add_theme_stylebox_override("panel", panel_style)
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
	_warp_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	root.add_child(header_row)

	var title := Label.new()
	title.text = "WARP"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_font_size_override("font_size", 22)
	header_row.add_child(title)

	var close_button := Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(78, 0)
	close_button.pressed.connect(_close_warp_menu)
	header_row.add_child(close_button)

	var info_label := Label.new()
	info_label.text = "Fast travel is handled here now. Boss scenes stay excluded."
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(info_label)

	_system_warp_select = OptionButton.new()
	_system_warp_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(_system_warp_select)

	_system_warp_button = Button.new()
	_system_warp_button.text = "Warp"
	_system_warp_button.custom_minimum_size = Vector2(0, 34)
	_system_warp_button.pressed.connect(_on_system_warp_pressed)
	root.add_child(_system_warp_button)

	_system_warp_status = Label.new()
	_system_warp_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_system_warp_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_system_warp_status.modulate = Color(0.95, 0.78, 0.62, 0.95)
	root.add_child(_system_warp_status)

	var hint := Label.new()
	hint.text = "Close with Esc."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

func _on_settings_volume_changed(value: float) -> void:
	_apply_master_volume_value(value)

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
		_settings_brightness_label.text = "Brightness  ·  %d%%" % int(round(_brightness_value))
	_apply_brightness_overlay()
	_save_persistent_state()

func _refresh_day_cycle_settings_ui() -> void:
	var unlocked := global.is_environment_cycle_unlocked()
	if _settings_day_cycle_select != null:
		var selected_index := DAY_CYCLE_MODE_IDS.find(global.day_cycle_mode)
		_settings_day_cycle_select.select(selected_index if selected_index >= 0 else 0)
		_settings_day_cycle_select.disabled = not unlocked
	if _settings_day_cycle_status_label != null:
		if not unlocked:
			_settings_day_cycle_status_label.text = "Unlocks after your first Rebirth. Until then, the world stays in daylight."
			return
		match global.day_cycle_mode:
			"day":
				_settings_day_cycle_status_label.text = "World lighting is locked to daytime."
			"night":
				_settings_day_cycle_status_label.text = "World lighting is locked to nighttime."
			_:
				_settings_day_cycle_status_label.text = "World lighting follows the automatic day-night cycle."

func _on_settings_day_cycle_selected(index: int) -> void:
	var clamped_index := clampi(index, 0, DAY_CYCLE_MODE_IDS.size() - 1)
	global.day_cycle_mode = global.sanitize_day_cycle_mode(String(DAY_CYCLE_MODE_IDS[clamped_index]))
	_refresh_day_cycle_settings_ui()
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "Time of day set to %s" % DAY_CYCLE_MODE_LABELS[clamped_index]

func _refresh_weather_settings_ui() -> void:
	var unlocked := global.is_environment_cycle_unlocked()
	var selected_id := global.weather_override if not global.weather_override.is_empty() else "auto"
	if _settings_weather_select != null:
		var selected_index := WEATHER_MODE_IDS.find(selected_id)
		_settings_weather_select.select(selected_index if selected_index >= 0 else 0)
		_settings_weather_select.disabled = not unlocked
	if _settings_weather_status_label != null:
		if not unlocked:
			_settings_weather_status_label.text = "Unlocks after your first Rebirth. Until then, the weather is clear."
			return
		if selected_id == "auto":
			_settings_weather_status_label.text = "Weather follows the world cycle."
		else:
			var label_index := WEATHER_MODE_IDS.find(selected_id)
			_settings_weather_status_label.text = "%s is forced until Automatic is selected." % WEATHER_MODE_LABELS[label_index]

func _on_settings_weather_selected(index: int) -> void:
	var clamped_index := clampi(index, 0, WEATHER_MODE_IDS.size() - 1)
	var selected_id := String(WEATHER_MODE_IDS[clamped_index])
	global.set_weather_override("" if selected_id == "auto" else selected_id, false)
	_refresh_weather_settings_ui()
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "Weather set to %s" % WEATHER_MODE_LABELS[clamped_index]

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
		_settings_display_status_label.text = "Current mode: %s" % ("Fullscreen" if _is_fullscreen_enabled() else "Windowed")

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
	var new_design_mode := global.PLAYER_DESIGN_CLASSIC
	if _system_profile_design_select != null and _system_profile_design_select.selected == 1:
		new_design_mode = global.PLAYER_DESIGN_LORE
	global.set_player_design_mode(new_design_mode)
	global.set_profile(new_name, new_class_id)
	player_class_id = new_class_id
	_apply_class_player_design()
	_play_anim(0)
	_collect_spirit_internal(new_class_id)
	_setup_class_spirit()
	if player_class_id == "healer" and String(equipped_items.get("weapon", "")) == "taro_sword":
		equipped_items.erase("weapon")
	_grant_named_starter_accessories_if_needed()
	_refresh_skill_derived_stats()
	_save_persistent_state()
	if _system_profile_status != null:
		_system_profile_status.text = "Profile updated — %s design active." % ("Class design" if new_design_mode == global.PLAYER_DESIGN_LORE else "Player redesign")

func _on_manual_save_pressed() -> void:
	_save_persistent_state()
	global.save_to_disk()
	if _system_profile_status != null:
		_system_profile_status.text = "Game saved."

func _apply_master_volume_value(value: float, persist: bool = true) -> void:
	_master_volume_value = clampf(value, 0.0, 100.0)
	if _settings_volume_label != null:
		_settings_volume_label.text = "Master Volume  ·  %d%%" % int(round(_master_volume_value))
	var master_bus_index := AudioServer.get_bus_index("Master")
	if master_bus_index >= 0:
		var linear := clampf(_master_volume_value / 100.0, 0.0, 1.0)
		if linear <= 0.0001:
			AudioServer.set_bus_volume_db(master_bus_index, -80.0)
		else:
			AudioServer.set_bus_volume_db(master_bus_index, linear_to_db(linear))
	if persist:
		_save_persistent_state()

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
	if not global.can_perform_dungeon_rebirth():
		if _system_profile_status != null:
			_system_profile_status.text = "Defeat the F60 Rebirth Slayer first."
		return
	_perform_rebirth()
	if _system_profile_status != null:
		_system_profile_status.text = "Rebirth complete. You are back at Level 1 — enemies and bosses are stronger."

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
		var visited := global.has_visited_scene(scene_path) or (scene_path == "res://scenes/dungeon_1_etage_x.tscn" and target_floor > 0)
		var display_name := scene_name
		if not visited:
			display_name += " (not visited)"
		var is_current_target := false
		if scene_path == current_scene_path:
			if target_floor <= 0:
				is_current_target = true
			elif scene_path == "res://scenes/dungeon_1_etage_x.tscn" and global.dungeon1_etage_floor == target_floor:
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
	if target_path == "res://scenes/dungeon_1_etage_x.tscn" and target_floor > 0:
		global.set_dungeon1_active_floor(target_floor)
	_close_warp_menu()
	global.in_rimuru_trial = false
	global.transition_scene = true
	global.start_fast_travel(target_path)

func _open_warp_menu() -> void:
	if _warp_overlay == null:
		return
	_warp_menu_open = true
	_warp_overlay.visible = true
	if _system_warp_status != null:
		_system_warp_status.text = ""
	_refresh_warp_options()
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	_refresh_mouse_mode()
	get_tree().paused = true

func _set_game_system_tab(tab_id: String) -> void:
	var normalized := tab_id.to_lower()
	if normalized != "shop_hub" and normalized != "dungeon" and normalized != "premium":
		normalized = "shop_hub"
	_game_system_tab = normalized
	_refresh_game_system_tab_visibility()
	_sync_game_system_music()

func _sync_game_system_music() -> void:
	if not _game_system_menu_open or not global.has_method("set_menu_music_candidates"):
		return
	if _game_system_tab == "premium":
		global.set_menu_music_candidates(PREMIUM_SHOP_MUSIC_PATHS, PREMIUM_SHOP_MUSIC_VOLUME_DB, 9.0)
	else:
		global.set_menu_music_candidates(SHOP_MUSIC_PATHS, SHOP_MUSIC_VOLUME_DB, 9.0)

func _refresh_game_system_tab_visibility() -> void:
	var is_hub := _game_system_tab == "shop_hub"
	if _game_system_hub_background != null:
		_game_system_hub_background.visible = is_hub
	if _game_system_dungeon_background != null:
		_game_system_dungeon_background.visible = _game_system_tab == "dungeon"
	if _game_system_premium_background != null:
		_game_system_premium_background.visible = _game_system_tab == "premium"
	if _game_system_content_style != null:
		_game_system_content_style.bg_color = Color(0.0, 0.0, 0.0, 0.0) if is_hub else Color(0.015, 0.03, 0.07, 0.42)
		_game_system_content_style.border_color = Color(0.0, 0.0, 0.0, 0.0) if is_hub else Color(0.70, 0.84, 1.0, 0.34)
		_game_system_content_style.set_border_width_all(0 if is_hub else 1)
		_game_system_content_style.set_corner_radius_all(0 if is_hub else 12)
	if _game_system_quests_box != null:
		_game_system_quests_box.visible = false
	if _game_system_inventory_box != null:
		_game_system_inventory_box.visible = false
	if _game_system_shop_box != null:
		_game_system_shop_box.visible = _game_system_tab == "dungeon"
	if _game_system_shop_hub_box != null:
		_game_system_shop_hub_box.visible = _game_system_tab == "shop_hub"
	if _game_system_premium_box != null:
		_game_system_premium_box.visible = _game_system_tab == "premium"
	if _game_system_quests_tab_button != null:
		_game_system_quests_tab_button.visible = false
	if _game_system_inventory_tab_button != null:
		_game_system_inventory_tab_button.visible = false
	if _game_system_shop_tab_button != null:
		_game_system_shop_tab_button.visible = _game_system_tab != "shop_hub"
		_game_system_shop_tab_button.disabled = false

func _open_game_system_menu() -> void:
	if _game_system_overlay == null:
		return
	_set_game_system_tab("shop_hub")
	_game_system_menu_open = true
	_game_system_overlay.visible = true
	_sync_game_system_music()
	_refresh_system_ui()
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	_refresh_mouse_mode()
	get_tree().paused = true

func _close_game_system_menu() -> void:
	if _game_system_overlay == null:
		return
	_game_system_menu_open = false
	if global.has_method("clear_menu_music"):
		global.clear_menu_music()
	_game_system_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	_refresh_mouse_mode()
	get_tree().paused = false

func _close_warp_menu() -> void:
	if _warp_overlay == null:
		return
	_warp_menu_open = false
	_warp_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	_refresh_mouse_mode()
	get_tree().paused = false

func _perform_rebirth() -> void:
	if not global.can_perform_dungeon_rebirth():
		return
	var rebirth_level := level
	var dungeon_rebirth_rank := global.complete_dungeon_rebirth()
	rebirth_count += 1
	if rebirth_level > 1000 or dungeon_rebirth_rank > 0:
		high_level_rebirth_count += 1
	if global.has_method("reset_warp_progress_after_rebirth"):
		global.reset_warp_progress_after_rebirth()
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
	core_stage = 0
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
	coins = 5000 * dungeon_rebirth_rank
	global.coins = coins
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
	_refresh_warp_options()
	_save_persistent_state()
	global.save_to_disk()
	if dungeon_rebirth_rank == 1 and not global.environment_tutorial_shown:
		call_deferred("_show_environment_tutorial_after_first_rebirth")


func grant_floor60_rebirth_slayer_reward() -> void:
	# This reward is intentionally retained until the player chooses Rebirth.
	# It funds a short preparation window before the reset.
	add_coins(15000)
	dungeon_xp += 1200.0
	while dungeon_xp >= dungeon_xp_to_next_level:
		dungeon_xp -= dungeon_xp_to_next_level
		dungeon_level += 1
		dungeon_xp_to_next_level = maxf(300.0, dungeon_xp_to_next_level * 1.18)
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "F60 REWARD: 15,000 coins + Dungeon XP. Rebirth unlocked."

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
	if _system_profile_design_select != null:
		_system_profile_design_select.select(1 if global.player_design_mode == global.PLAYER_DESIGN_LORE else 0)
	if _system_profile_status != null:
		_system_profile_status.text = ""
	if _settings_brightness_slider != null:
		_settings_brightness_slider.value = _brightness_value
	if _settings_brightness_label != null:
		_settings_brightness_label.text = "Brightness  ·  %d%%" % int(round(_brightness_value))
	_refresh_dungeon_settings_ui()
	_refresh_display_settings_ui()
	_refresh_day_cycle_settings_ui()
	_refresh_system_ui()
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	_refresh_mouse_mode()
	get_tree().paused = true

func _close_settings_menu() -> void:
	if _settings_overlay == null:
		return
	_cancel_controls_rebind()
	_settings_menu_open = false
	_settings_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	_refresh_mouse_mode()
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
		"place_torch":
			return "Place Torch"
		"domain_orb":
			return "Domain Orb"
		"bracelet_power":
			return "Bracelet Power"
		"menu_skill_tree":
			return "Open/Close Skill Tree"
		"menu_slayer":
			return "Open/Close Slayer Menu"
		"menu_inventory":
			return "Open/Close Dungeon Shop"
		"menu_system":
			return "Open/Close Settings"
		"menu_tutorial":
			return "Open/Close Tutorial"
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
	_class_skill_button.text = "Class Skill  [%s]" % _get_action_bindings_text(&"class_skill")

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
	_enforce_fixed_menu_close_binding()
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

	for key_text in ["7", "8", "9", "/", "4", "5", "6", "*", "1", "2", "3", "-", "0", ".", "(", ")", "^", "+", "C", "Del", "="]:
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

	var school_refresh_btn := Button.new()
	school_refresh_btn.text = "↻"
	school_refresh_btn.tooltip_text = "Aktualisieren"
	school_refresh_btn.custom_minimum_size = Vector2(56, 0)
	school_refresh_btn.pressed.connect(_on_math_refresh_pressed)
	school_header.add_child(school_refresh_btn)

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
	_refresh_mouse_mode()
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
	_refresh_mouse_mode()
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

func _on_math_refresh_pressed() -> void:
	var text_fields := _get_math_text_fields()
	_set_math_text_fields(text_fields)
	var strokes := _get_math_canvas_strokes()
	_set_math_canvas_strokes(strokes)
	if _math_school_open and _math_school_canvas != null and _math_school_canvas.has_method("reset_view"):
		_math_school_canvas.call("reset_view")
	if _math_result_label != null and not _math_school_open:
		_math_result_label.text = "Result: Aktualisiert"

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

func _normalize_math_expression(expression_text: String) -> String:
	var normalized := expression_text.strip_edges()
	if normalized.is_empty():
		return normalized
	for fraction_symbol in MATH_VULGAR_FRACTIONS.keys():
		normalized = normalized.replace(fraction_symbol, String(MATH_VULGAR_FRACTIONS[fraction_symbol]))
	normalized = normalized.replace(",", ".")
	normalized = normalized.replace("÷", "/")
	normalized = normalized.replace("−", "-")
	normalized = normalized.replace("–", "-")
	normalized = normalized.replace("—", "-")
	normalized = normalized.replace("·", "*")
	normalized = normalized.replace("×", "*")
	normalized = normalized.replace(":", "/")
	normalized = _convert_letter_x_to_multiplication(normalized)
	normalized = _convert_superscript_exponents(normalized)
	normalized = normalized.replace("^", "**")
	return normalized

func _convert_letter_x_to_multiplication(expression_text: String) -> String:
	var rebuilt := ""
	for i in range(expression_text.length()):
		var current := expression_text.substr(i, 1)
		if current == "x" or current == "X":
			var previous := expression_text.substr(i - 1, 1) if i > 0 else ""
			var following := expression_text.substr(i + 1, 1) if i + 1 < expression_text.length() else ""
			if _is_math_operand_boundary(previous) and _is_math_operand_boundary(following):
				rebuilt += "*"
				continue
		rebuilt += current
	return rebuilt

func _convert_superscript_exponents(expression_text: String) -> String:
	var rebuilt := ""
	var index := 0
	while index < expression_text.length():
		var current := expression_text.substr(index, 1)
		if not MATH_SUPERSCRIPT_TO_NORMAL.has(current):
			rebuilt += current
			index += 1
			continue
		var exponent_text := ""
		while index < expression_text.length():
			var superscript_char := expression_text.substr(index, 1)
			if not MATH_SUPERSCRIPT_TO_NORMAL.has(superscript_char):
				break
			exponent_text += String(MATH_SUPERSCRIPT_TO_NORMAL[superscript_char])
			index += 1
		rebuilt += "^(%s)" % exponent_text
	return rebuilt

func _is_math_operand_boundary(character: String) -> bool:
	if character.is_empty():
		return false
	return character.is_valid_int() or character == "." or character == ")" or character == "]"

func _on_math_calculate_button_pressed() -> void:
	_on_math_calculate_pressed("")

func _on_math_calculate_pressed(_submitted_text: String) -> void:
	if _math_expression_input == null or _math_result_label == null:
		return
	var expression_text := _math_expression_input.text.strip_edges()
	if expression_text.is_empty():
		_math_result_label.text = "Result: -"
		return
	var normalized_expression := _normalize_math_expression(expression_text)
	var expression := Expression.new()
	var parse_error := expression.parse(normalized_expression, PackedStringArray())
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
	_tutorial_panel.offset_left = -330
	_tutorial_panel.offset_right = 330
	_tutorial_panel.offset_top = -270
	_tutorial_panel.offset_bottom = 270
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
	text.text = "[b]Movement & Combat[/b]\nDouble-tap a movement direction, then keep holding it to sprint. Sprinting uses Stamina; stopping lets it regenerate. On iPhone, double-tap and hold the left joystick in the direction you want to run.\nUse your current Attack binding to attack, Dash to evade, and Class Skill for your class ability.\n\n[b]Menus & More[/b]\nSkill Tree, Slayer, Inventory, System and Tutorial can all be rebound. Esc always opens the game menu and closes open menus."
	root.add_child(text)

	var mobile_visual_title := Label.new()
	mobile_visual_title.text = "PHONE CONTROLS — SCREENSHOT GUIDE"
	mobile_visual_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mobile_visual_title.add_theme_font_size_override("font_size", 13)
	mobile_visual_title.add_theme_color_override("font_color", Color(0.56, 0.86, 1.0, 1.0))
	root.add_child(mobile_visual_title)
	var mobile_previews := HBoxContainer.new()
	mobile_previews.alignment = BoxContainer.ALIGNMENT_CENTER
	mobile_previews.add_theme_constant_override("separation", 10)
	root.add_child(mobile_previews)
	for preview_mode in [0, 1]:
		var preview := MOBILE_CONTROLS_TUTORIAL_PREVIEW_SCRIPT.new() as Control
		preview.set("mode", preview_mode)
		preview.custom_minimum_size = Vector2(296, 136)
		preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mobile_previews.add_child(preview)

	var replay_screenshots_btn := Button.new()
	replay_screenshots_btn.text = "Replay mechanics screenshot guide"
	replay_screenshots_btn.custom_minimum_size = Vector2(0, 34)
	replay_screenshots_btn.pressed.connect(_replay_core_mechanics_tutorials)
	root.add_child(replay_screenshots_btn)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(0, 32)
	close_btn.pressed.connect(_close_tutorial_menu)
	root.add_child(close_btn)

	var hint := Label.new()
	hint.text = "Close with Esc or your Tutorial binding."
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
	_refresh_mouse_mode()
	get_tree().paused = true

func _close_tutorial_menu() -> void:
	if _tutorial_overlay == null:
		return
	_tutorial_menu_open = false
	_tutorial_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	_refresh_mouse_mode()
	get_tree().paused = false

func _replay_core_mechanics_tutorials() -> void:
	_core_mechanics_tutorial_queue.clear()
	_queue_core_mechanics_tutorials()
	_close_tutorial_menu()
	call_deferred("_consume_queued_tutorial_prompt")

func _on_inventory_slot_pressed(index: int) -> void:
	_inventory_selected_index = index
	_update_inventory_ui()

func _on_inventory_equip_pressed() -> void:
	if _inventory_page == INVENTORY_PAGE_SPIRITS:
		_bind_selected_spirit()
		_update_inventory_ui()
		return
	if _inventory_page == INVENTORY_PAGE_PETS:
		_toggle_selected_pet_equip()
		_update_inventory_ui()
		return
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
				_feedback_label.text = "You already own that RNG item"
			return
		if _is_rift_rng_item_id(rng_item_id):
			_rift_rng_target_id = rng_item_id
		else:
			_wither_rng_target_id = rng_item_id
		_save_persistent_state()
		if _feedback_label != null:
			var source_label := "Foggy RNG" if _is_rift_rng_item_id(rng_item_id) else "Dungeon RNG"
			_feedback_label.text = "%s target set to %s" % [source_label, String(_get_inventory_item_template(rng_item_id).get("name", rng_item_id))]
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
	if _inventory_page == INVENTORY_PAGE_PETS:
		_upgrade_selected_pet()
		_update_inventory_ui()
		return
	var item_index := _get_inventory_selected_item_index()
	if item_index < 0:
		return
	var item := inventory_items[item_index]
	if not MUSHROOM_CATALOG.get_prepared_id(String(item.get("id", ""))).is_empty():
		_prepare_mushroom_item(item_index)
	elif _is_torch_unlock_item_id(String(item.get("id", ""))):
		_upgrade_torch_unlock(item_index)
	else:
		_upgrade_accessory(item_index)
	_update_inventory_ui()

func _buy_inventory_shop_item(item_id: String) -> void:
	var item_template := _get_inventory_item_template(item_id)
	if item_template.is_empty():
		return
	if not _can_buy_inventory_shop_item(item_id, item_template, true):
		return
	var price := _get_shop_item_price(item_id, item_template)
	if not spend_coins(price):
		if _feedback_label != null:
			_feedback_label.text = "Not enough coins"
		return
	if _is_torch_unlock_item_id(item_id):
		_set_owned_torch_unlock(item_id)
		_update_inventory_ui()
		_save_persistent_state()
	else:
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
	_sync_armed_tame_state_after_inventory_change()
	add_coins(sale_value * sell_amount)
	if _feedback_label != null:
		_feedback_label.text = "Sold %s x%d for %d coins" % [String(item.get("name", "Item")), sell_amount, sale_value * sell_amount]
	if item["count"] <= 0 and _is_accessory_item(item):
		var slot := String(item.get("equip_slot", ""))
		if equipped_items.get(slot, "") == item_id:
			equipped_items.erase(slot)
	_apply_inventory_equip_bonuses()
	_apply_class_player_design()
	_play_anim(0)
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

func _upgrade_torch_unlock(index: int) -> void:
	if index < 0 or index >= inventory_items.size():
		return
	var item := inventory_items[index]
	var item_id := String(item.get("id", ""))
	if item_id == "torch_dungeon_unlock":
		if _feedback_label != null:
			_feedback_label.text = "Dungeon Torch already unlocked"
		return
	if item_id != "torch_big_unlock":
		if _feedback_label != null:
			_feedback_label.text = "Only the Big Torch can be upgraded"
		return
	if int(item.get("count", 0)) <= 0:
		return
	if coins < DUNGEON_TORCH_UPGRADE_COST:
		if _feedback_label != null:
			_feedback_label.text = "Need %d coins for Dungeon Torch" % DUNGEON_TORCH_UPGRADE_COST
		return
	if not spend_coins(DUNGEON_TORCH_UPGRADE_COST):
		return
	_set_owned_torch_unlock("torch_dungeon_unlock")
	_update_inventory_ui()
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "Big Torch upgraded to Dungeon Torch"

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
	if _dungeon_accessory_run_active and _is_dungeon_run_equipment(item_id) and not _can_use_accessory_in_dungeon_run(item_id):
		if _feedback_label != null:
			_feedback_label.text = "Clear dungeon floors to earn usable accessories"
		return
	if item_id == "taro_sword" and _is_class("healer"):
		if _feedback_label != null:
			_feedback_label.text = "Healer cannot equip Taro Sword"
		return
	if String(equipped_items.get(slot, "")) == item_id:
		equipped_items.erase(slot)
		if item_id == DEVASTATION_BRACELET_ITEM_ID:
			_set_bracelet_power_active(false, false)
		if _feedback_label != null:
			_feedback_label.text = "%s unequipped" % _get_item_display_name(item)
	else:
		equipped_items[slot] = item_id
		if _feedback_label != null:
			_feedback_label.text = "%s equipped" % _get_item_display_name(item)
		if item_id == DEVASTATION_BRACELET_ITEM_ID and bool(global.get("rimuru_phase3_defeated")):
			global.queue_tutorial_text("The Bracelet of Devastation awakens. Reach the blue teleportation point beyond the Slime King's hall.")
	_apply_inventory_equip_bonuses()
	_apply_class_player_design()
	_play_anim(0)
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()

func _toggle_selected_pet_equip() -> void:
	var pet_entry := _get_selected_pet_entry()
	if pet_entry.is_empty():
		return
	var pet_id := String(pet_entry.get("id", ""))
	if pet_id.is_empty():
		return
	if _equipped_pet_id == pet_id:
		_equipped_pet_id = ""
		if _active_pet_instance != null and is_instance_valid(_active_pet_instance):
			if _active_pet_instance.has_method("set_unequipped_idle_back"):
				_active_pet_instance.call("set_unequipped_idle_back")
		if _feedback_label != null:
			_feedback_label.text = "%s unequipped" % String(pet_entry.get("name", "Pet"))
	else:
		_clear_owned_pet_instances()
		_active_pet_instance = null
		_equipped_pet_id = pet_id
		if _feedback_label != null:
			_feedback_label.text = "%s equipped" % String(pet_entry.get("name", "Pet"))
	_ensure_active_pet_instance()
	_sync_active_pet_profile()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()

func _upgrade_selected_pet() -> void:
	var pet_entry := _get_selected_pet_entry()
	if pet_entry.is_empty():
		return
	var pet_id := String(pet_entry.get("id", ""))
	var pet_state := _get_pet_state(pet_id)
	if pet_state.is_empty():
		return
	var pet_level := clampi(int(pet_state.get("level", 1)), 1, FOX_PET_LEVEL_MAX)
	if pet_level >= FOX_PET_LEVEL_MAX:
		if _feedback_label != null:
			_feedback_label.text = "Pet is already max level"
		return
	var xp_cost := _get_pet_level_xp_requirement(pet_level)
	var pet_xp := maxi(0, int(pet_state.get("xp", 0)))
	if pet_xp < xp_cost:
		if _feedback_label != null:
			_feedback_label.text = "Need %d pet XP for pet level" % xp_cost
		return
	pet_state["xp"] = pet_xp - xp_cost
	pet_state["level"] = pet_level + 1
	_set_pet_state(pet_id, pet_state)
	_sync_active_pet_profile()
	_refresh_skill_derived_stats()
	_update_level_label()
	_update_hud_stats()
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "%s reached level %d" % [String(pet_entry.get("name", "Pet")), pet_level + 1]

func _use_inventory_item(index: int) -> void:
	var item := inventory_items[index]
	if not bool(item.get("usable", false)):
		return
	var count := int(item.get("count", 0))
	if count <= 0:
		return
	var item_id := String(item.get("id", ""))
	var consume_amount := 1
	if item_id in ["tree_kit", "stone_kit", "log_kit"]:
		if not _try_place_map_item(item_id):
			return
	elif not FISHING_BAIT.get_data(item_id).is_empty():
		consume_amount = 0
		active_fishing_bait_id = "" if active_fishing_bait_id == item_id else item_id
		if _feedback_label != null:
			_feedback_label.text = "%s ausgewählt (%d übrig)" % [String(FISHING_BAIT.get_data(item_id)["name"]), count] if active_fishing_bait_id == item_id else "Angelköder abgelegt"
	elif not MUSHROOM_CATALOG.get_data(item_id).is_empty():
		_use_mushroom_effect(item_id)
	elif item_id == SMALL_HEAL_POTION_ID:
		var heal_amount := maxi(1, int(round(float(current_max_health) * SMALL_HEAL_POTION_RATIO)))
		heal(heal_amount)
		if _feedback_label != null:
			_feedback_label.text = "Small Heal Potion used"
	elif item_id == MEDIUM_HEAL_POTION_ID:
		var heal_amount := maxi(1, int(round(float(current_max_health) * MEDIUM_HEAL_POTION_RATIO)))
		heal(heal_amount)
		if _feedback_label != null:
			_feedback_label.text = "Medium Heal Potion used"
	elif item_id == BIG_HEAL_POTION_ID:
		var heal_amount := maxi(1, int(round(float(current_max_health) * BIG_HEAL_POTION_RATIO)))
		heal(heal_amount)
		var active_stacks := _apply_big_heal_potion_regen_stack()
		if _feedback_label != null:
			_feedback_label.text = "Big Heal Potion used (%d regen stack%s)" % [active_stacks, "" if active_stacks == 1 else "s"]
	elif item_id == MANA_POTION_ID:
		var mana_amount := maxf(1.0, _get_effective_max_mana() * MANA_POTION_RATIO)
		current_mana = minf(_get_effective_max_mana(), current_mana + mana_amount)
		_update_mana_bar()
		if _feedback_label != null:
			_feedback_label.text = "Mana Potion used"
	elif item_id == WHEAT_ITEM_ID:
		if not _get_pet_state(DEER_PET_ID).is_empty():
			if _feedback_label != null:
				_feedback_label.text = "You already own the Deer Pet"
			return
		if _has_inventory_item(TAME_DEER_ITEM_ID):
			if _feedback_label != null:
				_feedback_label.text = "Use your Tame Deer item first"
			return
		if count < WHEAT_NEEDED_FOR_DEER_TAME:
			if _feedback_label != null:
				_feedback_label.text = "Need %d Wheat to craft Tame Deer" % WHEAT_NEEDED_FOR_DEER_TAME
			return
		consume_amount = WHEAT_NEEDED_FOR_DEER_TAME
		add_inventory_loot(TAME_DEER_ITEM_ID, 1, false)
		if _feedback_label != null:
			_feedback_label.text = "Tame Deer crafted"
	elif item_id == TAME_DEER_ITEM_ID:
		if not _get_pet_state(DEER_PET_ID).is_empty():
			if _feedback_label != null:
				_feedback_label.text = "You already own the Deer Pet"
			return
		consume_amount = 0
		_arm_tame_capture(TAME_DEER_ITEM_ID, &"deer", TAME_RING_RADIUS_DEER)
		call_deferred("_try_finish_armed_tame_capture")
		if _feedback_label != null:
			_feedback_label.text = "Tame Deer armed. Walk until the ring touches a deer."
	elif item_id == TAME_FOX_ITEM_ID:
		if _has_tamed_fox_companion():
			if _feedback_label != null:
				_feedback_label.text = "You already own the Fox Pet"
			return
		consume_amount = 0
		_arm_tame_capture(TAME_FOX_ITEM_ID, &"fox", TAME_RING_RADIUS_FOX)
		call_deferred("_try_finish_armed_tame_capture")
		if _feedback_label != null:
			_feedback_label.text = "Tame Fox armed. Walk until the ring touches a fox."
	elif item_id == TURKEY_TAMER_ITEM_ID:
		if not _get_pet_state(TURKEY_PET_ID).is_empty():
			if _feedback_label != null:
				_feedback_label.text = "You already own the Turkey Pet"
			return
		consume_amount = 0
		_arm_tame_capture(TURKEY_TAMER_ITEM_ID, &"turkey", TAME_RING_RADIUS_TURKEY)
		call_deferred("_try_finish_armed_tame_capture")
		if _feedback_label != null:
			_feedback_label.text = "Turkey Tamer armed. Walk until the ring touches a turkey."
	elif item_id == SYSTEM_DEBUG_ITEM_ID:
		consume_amount = 0
		_ensure_system_quest_state()
		if _inventory_menu_open:
			_close_inventory_menu()
		_open_game_system_menu()
		if _feedback_label != null:
			_feedback_label.text = "The Volklore opens to the reliquary."
	elif item_id == "deer_meat":
		consume_amount = count
		if _is_deer_cooking_active():
			_deer_cook_batch_count += count
			_save_persistent_state()
			if _feedback_label != null:
				_feedback_label.text = "Added %d Deer Meat to cooking (%d total)" % [count, _deer_cook_batch_count]
		else:
			_start_deer_cooking(count)
			if _feedback_label != null:
				_feedback_label.text = "Cooking %d Deer Meat started (60s)" % count
	elif item_id == "cooked_deer":
		if _has_tamed_fox_companion():
			if _feedback_label != null:
				_feedback_label.text = "You already own the Fox Pet"
			return
		if _has_inventory_item(TAME_FOX_ITEM_ID):
			if _feedback_label != null:
				_feedback_label.text = "Use your Tame Fox item first"
			return
		if count < COOKED_DEER_NEEDED_FOR_FOX_TAME:
			if _feedback_label != null:
				_feedback_label.text = "Need %d Cooked Deer to craft Tame Fox" % COOKED_DEER_NEEDED_FOR_FOX_TAME
			return
		consume_amount = COOKED_DEER_NEEDED_FOR_FOX_TAME
		add_inventory_loot(TAME_FOX_ITEM_ID, 1, false)
		if _feedback_label != null:
			_feedback_label.text = "Tame Fox crafted"
	elif item_id == "power_tonic":
		_inventory_consumed_attack_bonus += 5
		_refresh_skill_derived_stats()
		if _feedback_label != null:
			_feedback_label.text = "Power Tonic used"
	else:
		return
	item["count"] = count - consume_amount
	inventory_items[index] = item
	if item["count"] <= 0 and _is_accessory_item(item):
		var slot := String(item.get("equip_slot", ""))
		if equipped_items.get(slot, "") == item_id:
			equipped_items.erase(slot)
	_update_hud_stats()
	_refresh_quick_select_wheel()
	_save_persistent_state()

func _prepare_mushroom_item(index: int) -> void:
	if index < 0 or index >= inventory_items.size():
		return
	var item := inventory_items[index]
	var prepared_id := MUSHROOM_CATALOG.get_prepared_id(String(item.get("id", "")))
	if prepared_id.is_empty() or int(item.get("count", 0)) <= 0:
		return
	item["count"] = int(item.get("count", 0)) - 1
	inventory_items[index] = item
	add_inventory_loot(prepared_id, 1, false)
	if _feedback_label != null:
		_feedback_label.text = "%s prepared" % String(MUSHROOM_CATALOG.get_item_template(prepared_id).get("name", prepared_id))
	_save_persistent_state()

func _use_mushroom_effect(item_id: String) -> void:
	var data := MUSHROOM_CATALOG.get_data(item_id)
	if item_id == "mushroom_stolperpilz" and _is_deer_cooking_active():
		_deer_cook_finish_at = -1.0
		_deer_cook_batch_count = 0
		if _feedback_label != null:
			_feedback_label.text = "Stolperpilz ruined the cooking batch!"
		return
	if bool(data.get("bomb", false)):
		_detonate_mushroom_bomb()
		return
	var hurt_ratio := float(data.get("hurt", 0.0))
	if hurt_ratio > 0.0:
		var damage := maxi(1, int(round(float(current_max_health) * hurt_ratio)))
		take_damage({"source": null, "team_tag": &"neutral", "base_damage": damage + current_defense, "bypass_invulnerability": true, "knockback": 0.0})
	var heal_ratio := float(data.get("heal", 0.0))
	if heal_ratio > 0.0:
		heal(maxi(1, int(round(float(current_max_health) * heal_ratio))))
	var dizzy_duration := float(data.get("dizzy", 0.0))
	if dizzy_duration > 0.0 and _rng.randf() < float(data.get("dizzy_chance", 1.0)):
		apply_taro_night_stun(dizzy_duration)
	if _feedback_label != null:
		_feedback_label.text = "%s used" % String(data.get("name", item_id))

func _detonate_mushroom_bomb() -> void:
	var hit_count := 0
	for candidate in get_tree().get_nodes_in_group("damageable_enemy"):
		var enemy := candidate as Node2D
		if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		if enemy.global_position.distance_squared_to(global_position) > 96.0 * 96.0:
			continue
		var payload := make_damage_payload(enemy, current_attack, 42.0)
		payload["damage_type"] = &"slime_bomb"
		enemy.take_damage(payload)
		hit_count += 1
	if _feedback_label != null:
		_feedback_label.text = "Schleimpilz-Bombe hit %d enemies" % hit_count

func _arm_tame_capture(item_id: String, target_kind: StringName, radius: float) -> void:
	_armed_tame_item_id = item_id
	_armed_tame_target_kind = target_kind
	_armed_tame_radius = radius
	_deer_tame_armed = item_id == TAME_DEER_ITEM_ID
	queue_redraw()
	_save_persistent_state()

func _clear_armed_tame_capture() -> void:
	_armed_tame_item_id = ""
	_armed_tame_target_kind = &""
	_armed_tame_radius = 0.0
	_deer_tame_armed = false
	queue_redraw()

func _sync_armed_tame_state_after_inventory_change() -> void:
	if _armed_tame_item_id.is_empty():
		_deer_tame_armed = false
		return
	if _armed_tame_item_id == TURKEY_TAMER_ITEM_ID:
		if not _has_inventory_item(TURKEY_TAMER_ITEM_ID):
			_clear_armed_tame_capture()
		return
	if not _has_inventory_item(_armed_tame_item_id):
		_clear_armed_tame_capture()
	_deer_tame_armed = _armed_tame_item_id == TAME_DEER_ITEM_ID

func _try_finish_armed_tame_capture() -> void:
	if _armed_tame_item_id.is_empty() or _armed_tame_radius <= 0.0:
		return
	if not _has_inventory_item(_armed_tame_item_id):
		_clear_armed_tame_capture()
		return
	var target_pet_id := ""
	match _armed_tame_target_kind:
		&"deer":
			target_pet_id = DEER_PET_ID
		&"fox":
			target_pet_id = FOX_PET_ID
		&"turkey":
			target_pet_id = TURKEY_PET_ID
		_:
			_clear_armed_tame_capture()
			return
	if target_pet_id == DEER_PET_ID and not _get_pet_state(DEER_PET_ID).is_empty():
		_clear_armed_tame_capture()
		return
	if target_pet_id == FOX_PET_ID and _has_tamed_fox_companion():
		_clear_armed_tame_capture()
		return
	if target_pet_id == TURKEY_PET_ID and not _get_pet_state(TURKEY_PET_ID).is_empty():
		_clear_armed_tame_capture()
		return
	var nearest_animal: Node2D = null
	var nearest_sq := _armed_tame_radius * _armed_tame_radius
	for node in get_tree().get_nodes_in_group("wildlife"):
		var animal_node := node as Node2D
		if animal_node == null or not is_instance_valid(animal_node):
			continue
		if StringName(animal_node.get("animal_kind")) != _armed_tame_target_kind:
			continue
		if animal_node.has_method("can_be_tamed") and not bool(animal_node.call("can_be_tamed")):
			continue
		var distance_sq := global_position.distance_squared_to(animal_node.global_position)
		if distance_sq <= nearest_sq:
			nearest_sq = distance_sq
			nearest_animal = animal_node
	if nearest_animal == null:
		return
	var captured_kind := _armed_tame_target_kind
	var tame_succeeded := false
	if nearest_animal.has_method("tame"):
		var tame_result: Variant = nearest_animal.call("tame", self)
		tame_succeeded = bool(tame_result) if tame_result is bool else true
	if nearest_animal.has_method("is_tamed"):
		tame_succeeded = tame_succeeded and bool(nearest_animal.call("is_tamed"))
	if not tame_succeeded:
		return
	if _armed_tame_item_id != TURKEY_TAMER_ITEM_ID:
		if not _consume_inventory_item(_armed_tame_item_id, 1):
			return
	match target_pet_id:
		FOX_PET_ID:
			_grant_fox_pet(nearest_animal)
		DEER_PET_ID, TURKEY_PET_ID:
			_grant_pet(target_pet_id, nearest_animal)
	_clear_armed_tame_capture()
	if _feedback_label != null:
		match captured_kind:
			&"deer":
				_feedback_label.text = "Deer tamed"
			&"fox":
				_feedback_label.text = "Fox tamed"
			&"turkey":
				_feedback_label.text = "Turkey tamed"
			_:
				_feedback_label.text = "Animal tamed"
	_update_inventory_ui()
	_save_persistent_state()

func _has_tamed_fox_companion() -> bool:
	if not _get_pet_state(FOX_PET_ID).is_empty():
		return true
	for node in get_tree().get_nodes_in_group("wildlife_fox"):
		if node == null or not is_instance_valid(node):
			continue
		if not node.has_method("is_tamed") or not bool(node.call("is_tamed")):
			continue
		if node.has_method("get_summon_owner") and node.call("get_summon_owner") == self:
			return true
	return false

func _grant_fox_pet(existing_fox: Node2D = null) -> void:
	_grant_pet(FOX_PET_ID, existing_fox)

func _grant_pet(pet_id: String, existing_pet: Node2D = null) -> void:
	var pet_state := _ensure_pet_state(pet_id)
	_set_pet_state(pet_id, pet_state)
	if _active_pet_instance != null and is_instance_valid(_active_pet_instance) and _equipped_pet_id != pet_id:
		_active_pet_instance.queue_free()
		_active_pet_instance = null
	_equipped_pet_id = pet_id
	if existing_pet != null and is_instance_valid(existing_pet):
		var pet_kind := _get_pet_animal_kind(pet_id)
		if existing_pet.has_method("configure_animal"):
			existing_pet.call("configure_animal", pet_kind, self)
		if existing_pet.has_method("become_friendly"):
			existing_pet.call("become_friendly", self, true)
		_active_pet_instance = existing_pet
	_sync_active_pet_profile()
	_ensure_active_pet_instance()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_update_inventory_ui()
	_save_persistent_state()

func _apply_inventory_equip_bonuses() -> void:
	_inventory_attack_bonus = 0
	_inventory_defense_bonus = 0
	_inventory_health_bonus = 0
	_inventory_speed_bonus = 0.0
	_inventory_crit_bonus = 0.0
	_inventory_range_bonus = 0.0
	_inventory_intelligence_bonus = 0
	var invalid_slots: Array[String] = []
	for slot in equipped_items.keys():
		var equipped_id := String(equipped_items[slot])
		var matched := false
		for item in inventory_items:
			if String(item.get("id", "")) != equipped_id:
				continue
			if int(item.get("count", 0)) <= 0:
				break
			if _dungeon_accessory_run_active and _is_accessory_item(item) and not _can_use_accessory_in_dungeon_run(equipped_id):
				matched = true
				break
			matched = true
			_inventory_attack_bonus += int(item.get("attack_bonus", 0))
			_inventory_defense_bonus += int(item.get("defense_bonus", 0))
			_inventory_health_bonus += int(item.get("health_bonus", 0))
			_inventory_speed_bonus += float(item.get("speed_bonus", 0.0))
			_inventory_crit_bonus += float(item.get("crit_bonus", 0.0))
			_inventory_range_bonus += float(item.get("range_bonus", 0.0))
			_inventory_intelligence_bonus += int(item.get("intelligence_bonus", 0))
			break
		if not matched:
			invalid_slots.append(String(slot))
	for slot in invalid_slots:
		equipped_items.erase(slot)
	_refresh_attack_hitbox_range()

func _ensure_inventory_slot_count(count: int) -> void:
	if _inventory_grid == null:
		return
	while _inventory_slot_buttons.size() < count:
		var index := _inventory_slot_buttons.size()
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(82, 74)
		btn.clip_text = true
		btn.clip_contents = true
		btn.pressed.connect(_on_inventory_slot_pressed.bind(index))
		_inventory_grid.add_child(btn)
		_inventory_slot_buttons.append(btn)

func _update_inventory_ui() -> void:
	if _inventory_grid == null:
		return
	_refresh_inventory_consistency()
	_inventory_shop_item_ids.clear()
	for consumable_shop_item_id in INVENTORY_CONSUMABLE_SHOP_IDS:
		_inventory_shop_item_ids.append(String(consumable_shop_item_id))
	for item_id in INVENTORY_ACCESSORY_SHOP_IDS:
		_inventory_shop_item_ids.append(item_id)
	for torch_item_id in _get_visible_shop_torch_item_ids():
		_inventory_shop_item_ids.append(torch_item_id)
	_inventory_rng_item_ids.clear()
	for rune_id_variant in WITHER_RUNE_IDS:
		_inventory_rng_item_ids.append(String(rune_id_variant))
	for rift_item_id_variant in RIFT_RNG_ITEM_IDS:
		_inventory_rng_item_ids.append(String(rift_item_id_variant))
	_inventory_pet_entries = _get_inventory_pet_entries()
	_inventory_spirit_entries = _get_inventory_spirit_entries()
	_inventory_view_indices = _get_inventory_display_indices()
	var visible_entries := _inventory_view_indices.size()
	if _inventory_page == INVENTORY_PAGE_SHOP:
		visible_entries = _inventory_shop_item_ids.size()
	elif _inventory_page == INVENTORY_PAGE_RNG:
		visible_entries = _inventory_rng_item_ids.size()
	elif _inventory_page == INVENTORY_PAGE_PETS:
		visible_entries = _inventory_pet_entries.size()
	elif _inventory_page == INVENTORY_PAGE_SPIRITS:
		visible_entries = _inventory_spirit_entries.size()
	_ensure_inventory_slot_count(maxi(20, visible_entries))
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
		INVENTORY_PAGE_PETS:
			_inventory_title.text = "INVENTORY / PET'S"
		INVENTORY_PAGE_SPIRITS:
			_inventory_title.text = "INVENTORY / SPIRITS  %d / %d" % [_inventory_spirit_entries.size(), SPIRIT_CLASS_IDS.size()]
		INVENTORY_PAGE_WEAPONS:
			_inventory_title.text = "INVENTORY / WEAPONS"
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
	if _inventory_coins_label != null:
		_inventory_coins_label.text = "Coins: %d" % coins
	for i in range(_inventory_slot_buttons.size()):
		var btn := _inventory_slot_buttons[i]
		var fill_color := Color(0.13, 0.20, 0.14, 0.92)
		var border_color := Color(0.52, 0.41, 0.28, 0.72)
		var style := _make_inventory_slot_style()
		var is_selected := i == _inventory_selected_index
		if i >= visible_entries:
			btn.add_theme_stylebox_override("normal", style)
			btn.add_theme_stylebox_override("hover", style)
			btn.add_theme_stylebox_override("pressed", style)
			btn.modulate = Color(0.45, 0.52, 0.46, 0.82)
			btn.add_theme_color_override("font_color", Color(0.70, 0.76, 0.68, 1.0))
			btn.text = "Undiscovered" if _inventory_page == INVENTORY_PAGE_SPIRITS else ""
			_clear_inventory_torch_preview(btn)
			_clear_inventory_item_preview(btn)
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
			var shop_price := _get_shop_item_price(shop_item_id, shop_item)
			var block_reason := _get_shop_item_block_reason(shop_item_id)
			btn.text = "%s\n%s" % [_get_item_display_name(shop_item), block_reason if not block_reason.is_empty() else "%d coins" % shop_price]
			if _is_torch_unlock_item_id(shop_item_id):
				_clear_inventory_item_preview(btn)
				_show_inventory_torch_preview(btn, shop_item_id, block_reason if not block_reason.is_empty() else "%d c" % shop_price)
			elif _has_inventory_item_preview(shop_item_id):
				_clear_inventory_torch_preview(btn)
				_show_inventory_item_preview(btn, shop_item_id, block_reason if not block_reason.is_empty() else "%d c" % shop_price, shop_item)
			else:
				_clear_inventory_torch_preview(btn)
				_clear_inventory_item_preview(btn)
		elif _inventory_page == INVENTORY_PAGE_RNG:
			var rune_id := _inventory_rng_item_ids[i]
			var rune_item := _get_inventory_item_template(rune_id)
			var rune_progress := _get_rng_item_progress(rune_id)
			var owned_text := "OWNED" if _has_inventory_item(rune_id) else "%d / %d RNG" % [rune_progress, _get_rng_item_cost(rune_id)]
			var rune_color := _get_accessory_rarity_color(int(rune_item.get("accessory_rarity_tier", 0)))
			fill_color = rune_color.lerp(fill_color, 0.78)
			border_color = rune_color
			btn.text = "%s\n%s" % [String(rune_item.get("name", "Rune")), owned_text]
			_clear_inventory_torch_preview(btn)
			if _has_inventory_item_preview(rune_id):
				_show_inventory_item_preview(btn, rune_id, owned_text, rune_item)
			else:
				_clear_inventory_item_preview(btn)
		elif _inventory_page == INVENTORY_PAGE_PETS:
			var pet_entry := _inventory_pet_entries[i]
			var pet_level := int(pet_entry.get("pet_level", 1))
			var status_text := "Equipped" if bool(pet_entry.get("pet_equipped", false)) else "Ready"
			btn.text = "%s\nL%d %s" % [String(pet_entry.get("name", "Pet")), pet_level, status_text]
			_clear_inventory_torch_preview(btn)
			if _has_inventory_item_preview(String(pet_entry.get("id", ""))):
				_show_inventory_item_preview(btn, String(pet_entry.get("id", "")), "L%d" % pet_level, pet_entry)
			else:
				_clear_inventory_item_preview(btn)
		elif _inventory_page == INVENTORY_PAGE_SPIRITS:
			var spirit_entry := _inventory_spirit_entries[i]
			var spirit_id := String(spirit_entry.get("spirit_class", ""))
			var spirit_bound := bool(spirit_entry.get("spirit_equipped", false))
			var spirit_color: Color = spirit_entry.get("spirit_color", Color.WHITE)
			fill_color = spirit_color.lerp(fill_color, 0.78)
			border_color = spirit_color
			btn.text = "%s\n%s" % [String(spirit_entry.get("name", "Spirit")), "BOUND" if spirit_bound else "COLLECTED"]
			_clear_inventory_torch_preview(btn)
			_show_inventory_item_preview(btn, spirit_id, "BOUND" if spirit_bound else "READY", spirit_entry)
		else:
			var item := inventory_items[_inventory_view_indices[i]]
			if _is_accessory_item(item):
				var rarity_color := _get_accessory_rarity_color(int(item.get("accessory_rarity_tier", 0)))
				fill_color = rarity_color.lerp(fill_color, 0.78)
				border_color = rarity_color
			var fishing_data := FISHING_LOOT.get_data(String(item.get("id", "")))
			if not fishing_data.is_empty():
				var fishing_color := FISHING_LOOT.get_rarity_color(int(fishing_data["tier"]))
				fill_color = fishing_color.lerp(fill_color, 0.82)
				border_color = fishing_color
			btn.text = "%s\nx%d" % [_get_item_display_name(item), int(item.get("count", 0))]
			var item_id := String(item.get("id", ""))
			if _is_torch_unlock_item_id(item_id):
				_clear_inventory_item_preview(btn)
				_show_inventory_torch_preview(btn, item_id, "x%d" % int(item.get("count", 0)))
			elif _has_inventory_item_preview(item_id):
				_clear_inventory_torch_preview(btn)
				_show_inventory_item_preview(btn, item_id, "x%d" % int(item.get("count", 0)), item)
			else:
				_clear_inventory_torch_preview(btn)
				_clear_inventory_item_preview(btn)
		if is_selected:
			fill_color = fill_color.lerp(Color(0.32, 0.68, 0.42, 0.92), 0.55)
			border_color = border_color.lerp(Color(0.96, 0.88, 0.68, 1.0), 0.18)
		btn.modulate = Color(1.0, 1.16, 1.04, 1.0) if is_selected else Color.WHITE
		btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80, 1.0) if is_selected else Color(0.92, 0.90, 0.80, 1.0))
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
	elif _inventory_page == INVENTORY_PAGE_PETS:
		selected_item = _inventory_pet_entries[_inventory_selected_index]
	elif _inventory_page == INVENTORY_PAGE_SPIRITS:
		selected_item = _inventory_spirit_entries[_inventory_selected_index]
	else:
		selected_item = inventory_items[_inventory_view_indices[_inventory_selected_index]]
	_inventory_detail_name.text = _get_item_display_name(selected_item)
	var selected_fishing_data := FISHING_LOOT.get_data(String(selected_item.get("id", "")))
	var selected_name_color := FISHING_LOOT.get_rarity_color(int(selected_fishing_data["tier"])) if not selected_fishing_data.is_empty() else (_get_accessory_rarity_color(int(selected_item.get("accessory_rarity_tier", 0))) if _is_accessory_item(selected_item) else Color(0.96, 0.94, 0.86, 1.0))
	_inventory_detail_name.add_theme_color_override("font_color", selected_name_color)
	_inventory_detail_type.text = "Type: %s" % String(selected_item.get("type", "unknown"))
	_inventory_detail_desc.text = _get_inventory_item_description(selected_item)
	var selected_count := int(selected_item.get("count", 0))
	var selected_item_id := String(selected_item.get("id", ""))
	var is_shop_page := _inventory_page == INVENTORY_PAGE_SHOP
	var is_rng_page := _inventory_page == INVENTORY_PAGE_RNG
	var is_pet_page := _inventory_page == INVENTORY_PAGE_PETS
	var is_spirit_page := _inventory_page == INVENTORY_PAGE_SPIRITS
	var is_accessory := _is_accessory_item(selected_item)
	var is_weapon := _is_weapon_item(selected_item)
	if is_spirit_page:
		var selected_spirit_color: Color = selected_item.get("spirit_color", Color.WHITE)
		var selected_spirit_bound := bool(selected_item.get("spirit_equipped", false))
		_inventory_detail_name.add_theme_color_override("font_color", selected_spirit_color)
		_inventory_detail_type.text = "Spirit / %s" % String(selected_item.get("class_name", "Unknown Path"))
		_inventory_detail_desc.text = "%s\n\nCollection status: Collected\nBond status: %s\n\nBinding this spirit also changes your active class path." % [
			String(selected_item.get("description", "A collected spirit.")),
			"Currently bound" if selected_spirit_bound else "Ready to bind",
		]
	_inventory_equip_button.disabled = is_shop_page or is_rng_page or (not bool(selected_item.get("equippable", false))) or selected_count <= 0
	if is_spirit_page and bool(selected_item.get("spirit_equipped", false)):
		_inventory_equip_button.disabled = true
	_inventory_use_button.disabled = is_shop_page or is_rng_page or is_pet_page or is_spirit_page or (not bool(selected_item.get("usable", false))) or selected_count <= 0
	if selected_item_id == "deer_meat" and _is_deer_cooking_active():
		_inventory_use_button.disabled = true
	_inventory_buy_button.disabled = (not is_shop_page and not is_rng_page)
	_inventory_sell_button.disabled = is_shop_page or is_rng_page or is_spirit_page or _inventory_page != INVENTORY_PAGE_SELL or not SWORDMASTER_SELL_VALUES.has(selected_item_id) or _is_special_inventory_item(selected_item)
	_inventory_sell_stack_button.disabled = _inventory_sell_button.disabled or selected_count <= 1
	_inventory_upgrade_button.disabled = is_shop_page or is_rng_page or is_spirit_page or selected_count <= 0
	if is_shop_page:
		var price := _get_shop_item_price(selected_item_id, selected_item)
		var block_reason := _get_shop_item_block_reason(selected_item_id)
		if not block_reason.is_empty():
			_inventory_buy_button.text = block_reason
			_inventory_buy_button.disabled = true
		else:
			_inventory_buy_button.text = "Buy for %d coins" % price
			_inventory_buy_button.disabled = not _can_buy_inventory_shop_item(selected_item_id, selected_item)
	elif is_rng_page:
		if _is_rift_rng_item_id(selected_item_id):
			_inventory_buy_button.text = "Current Foggy Target" if _is_rng_item_current_target(selected_item_id) else "Set Foggy Target"
		else:
			_inventory_buy_button.text = "Current Dungeon Target" if _is_rng_item_current_target(selected_item_id) else "Set Dungeon Target"
		_inventory_buy_button.disabled = _has_inventory_item(selected_item_id)
	else:
		_inventory_buy_button.text = "Buy"
	if not is_shop_page and not is_rng_page and not is_pet_page and not is_spirit_page:
		if not FISHING_BAIT.get_data(selected_item_id).is_empty():
			_inventory_use_button.text = "Köder ablegen" if active_fishing_bait_id == selected_item_id else "Köder auswählen"
		elif not MUSHROOM_CATALOG.get_data(selected_item_id).is_empty():
			_inventory_use_button.text = "Add to Cooking" if selected_item_id == "mushroom_stolperpilz" and _is_deer_cooking_active() else "Use Raw" if MUSHROOM_CATALOG.get_prepared_id(selected_item_id) != "" else "Use"
		elif selected_item_id == "deer_meat":
			_inventory_use_button.text = "Add to Cooking (%d | %ds)" % [maxi(1, _deer_cook_batch_count), int(ceil(_get_deer_cook_remaining()))] if _is_deer_cooking_active() else "Cook All (60s)"
		elif selected_item_id == WHEAT_ITEM_ID:
			_inventory_use_button.text = "Craft Tame Deer (20)"
		elif selected_item_id == "cooked_deer":
			_inventory_use_button.text = "Craft Tame Fox (10)"
		elif selected_item_id == TAME_DEER_ITEM_ID:
			_inventory_use_button.text = "Armed" if _armed_tame_item_id == TAME_DEER_ITEM_ID else "Use"
		elif selected_item_id == TAME_FOX_ITEM_ID:
			_inventory_use_button.text = "Armed" if _armed_tame_item_id == TAME_FOX_ITEM_ID else "Use"
		elif selected_item_id == TURKEY_TAMER_ITEM_ID:
			_inventory_use_button.text = "Armed" if _armed_tame_item_id == TURKEY_TAMER_ITEM_ID else "Use"
		elif selected_item_id == SYSTEM_DEBUG_ITEM_ID:
			_inventory_use_button.text = "Open System"
		else:
			_inventory_use_button.text = "Use"
	if is_spirit_page:
		var spirit_is_bound := bool(selected_item.get("spirit_equipped", false))
		_inventory_equip_button.text = "Bound Spirit" if spirit_is_bound else "Bind Spirit"
		_inventory_use_button.text = "Spirit Ability"
		_inventory_upgrade_button.text = "Spirit is fully awakened"
		_inventory_upgrade_button.disabled = true
	elif is_pet_page:
		var pet_equipped := bool(selected_item.get("pet_equipped", false))
		_inventory_equip_button.text = "Unequip" if pet_equipped else "Equip"
		var pet_level := int(selected_item.get("pet_level", 1))
		var pet_next_xp := int(selected_item.get("pet_next_xp", 0))
		var pet_xp := int(selected_item.get("pet_xp", 0))
		if pet_level >= FOX_PET_LEVEL_MAX:
			_inventory_upgrade_button.text = "Pet Maxed"
			_inventory_upgrade_button.disabled = true
		else:
			_inventory_upgrade_button.text = "Level Up (%d / %d XP)" % [pet_xp, pet_next_xp]
			_inventory_upgrade_button.disabled = pet_xp < pet_next_xp
	elif is_weapon and not is_shop_page and not is_rng_page:
		var weapon_slot := String(selected_item.get("equip_slot", ""))
		var weapon_equipped := String(equipped_items.get(weapon_slot, "")) == selected_item_id
		_inventory_equip_button.text = "Unequip" if weapon_equipped else "Equip"
		_inventory_upgrade_button.text = "Upgrades from T5 Taro drops" if selected_item_id == "taro_sword" else "Weapon upgrades unavailable"
		_inventory_upgrade_button.disabled = true
	elif is_accessory and not is_weapon and not is_shop_page:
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
	elif not is_shop_page and not is_rng_page and not MUSHROOM_CATALOG.get_prepared_id(selected_item_id).is_empty():
		_inventory_equip_button.text = "Equip"
		_inventory_upgrade_button.text = MUSHROOM_CATALOG.get_prepare_label(selected_item_id)
		_inventory_upgrade_button.disabled = selected_count <= 0
	elif not is_shop_page and selected_item_id == "torch_big_unlock":
		_inventory_equip_button.text = "Equip"
		_inventory_upgrade_button.text = "Upgrade to Dungeon Torch (%d coins)" % DUNGEON_TORCH_UPGRADE_COST
		_inventory_upgrade_button.disabled = coins < DUNGEON_TORCH_UPGRADE_COST
	elif not is_shop_page and selected_item_id == "torch_dungeon_unlock":
		_inventory_equip_button.text = "Equip"
		_inventory_upgrade_button.text = "Dungeon Torch Maxed"
		_inventory_upgrade_button.disabled = true
	else:
		_inventory_equip_button.text = "Equip"
		_inventory_upgrade_button.text = "Upgrade Accessory"
		_inventory_upgrade_button.disabled = true
	if _inventory_page == INVENTORY_PAGE_SELL and SWORDMASTER_SELL_VALUES.has(selected_item_id):
		var single_value := int(SWORDMASTER_SELL_VALUES[selected_item_id])
		_inventory_sell_button.text = "Sell 1 for %d coins" % single_value
		_inventory_sell_stack_button.text = "Sell stack for %d coins" % (single_value * selected_count)
	else:
		_inventory_sell_button.text = "Sell"
		_inventory_sell_stack_button.text = "Sell Whole Stack"
	if is_rng_page:
		var rng_progress := _get_rng_item_progress(selected_item_id)
		var rng_cost := _get_rng_item_cost(selected_item_id)
		var status_text := "Owned" if _has_inventory_item(selected_item_id) else "Progress: %d / %d RNG" % [rng_progress, rng_cost]
		var target_text := "Current target" if _is_rng_item_current_target(selected_item_id) else "Not targeted"
		if _is_rift_rng_item_id(selected_item_id):
			_inventory_detail_desc.text = "%s\n\n%s\n%s\nFoggy RNG only: light enemies +1, medium +10, strong +50, bosses +150.\nThis item is special and cannot be sold." % [
				_get_inventory_item_description(selected_item),
				status_text,
				target_text,
			]
		else:
			_inventory_detail_desc.text = "%s\n\n%s\n%s\nFloor RNG: F1-F50 gives floor x5 RNG. After F50, each floor adds +200 RNG.\nThese runes are special and cannot be sold." % [
				_get_inventory_item_description(selected_item),
				status_text,
				target_text,
			]

func _get_inventory_torch_preview_frames() -> SpriteFrames:
	if _inventory_torch_preview_frames != null:
		return _inventory_torch_preview_frames
	if TORCH_SCENE == null:
		return null
	var torch_instance := TORCH_SCENE.instantiate()
	if torch_instance == null:
		return null
	var preview_sprite := torch_instance.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if preview_sprite != null and preview_sprite.sprite_frames != null:
		_inventory_torch_preview_frames = preview_sprite.sprite_frames.duplicate(true) as SpriteFrames
	torch_instance.free()
	return _inventory_torch_preview_frames

func _has_inventory_item_preview(item_id: String) -> bool:
	if _get_custom_inventory_item_icon_texture(item_id) != null:
		return true
	if SPIRIT_CLASS_IDS.has(item_id):
		return true
	match item_id:
		DOMAIN_ORB_ITEM_ID, DEVASTATION_BRACELET_ITEM_ID, LIFEBLOOM_PRISM_ID, "slime_summon_ring", "war_banner", "taro_sword", BANANA_RANG_ID, PHOENIX_WHIP_ID, ANCIENT_MONSTER_RING_ID, FOX_PET_ID, DEER_PET_ID, TURKEY_PET_ID, SMALL_HEAL_POTION_ID, MEDIUM_HEAL_POTION_ID, BIG_HEAL_POTION_ID:
			return true
		_:
			return WITHER_RUNE_IDS.has(item_id)

func _get_custom_inventory_item_icon_texture(item_id: String) -> Texture2D:
	if item_id == "tree_kit":
		return PLACEABLE_TREE_FRAMES.get_frame_texture(&"stand", 0)
	if item_id == "stone_kit":
		var stone_icon := AtlasTexture.new()
		stone_icon.atlas = PLACEABLE_STONE_ATLAS
		stone_icon.region = Rect2(0.0, 0.0, 16.0, 16.0)
		stone_icon.filter_clip = true
		return stone_icon
	if item_id == "log_kit":
		return PLACEABLE_LOG_ICON
	var bait_icon := FISHING_BAIT.get_icon(item_id)
	if bait_icon != null:
		return bait_icon
	var fishing_icon := FISHING_LOOT.get_icon(item_id)
	if fishing_icon != null:
		return fishing_icon
	if not MUSHROOM_CATALOG.get_data(item_id).is_empty():
		return MUSHROOM_CATALOG.get_frame(item_id, true)
	if item_id == NORMAL_SWORD_ID:
		return NORMAL_SWORD_ICON_TEXTURE
	if item_id == BANANA_RANG_ID:
		var banana_icon := AtlasTexture.new()
		banana_icon.atlas = BANANA_RANG_ICON_TEXTURE
		banana_icon.region = Rect2(0.0, 0.0, 32.0, 32.0)
		banana_icon.filter_clip = true
		return banana_icon
	if item_id == PHOENIX_WHIP_ID:
		var phoenix_icon := AtlasTexture.new()
		phoenix_icon.atlas = PHOENIX_WHIP_ATTACK_TEXTURE
		phoenix_icon.region = Rect2(Vector2.ZERO, PHOENIX_WHIP_ATTACK_FRAME_SIZE)
		phoenix_icon.filter_clip = true
		return phoenix_icon
	if item_id == ANCIENT_MONSTER_RING_ID:
		var monster_ring_icon := AtlasTexture.new()
		monster_ring_icon.atlas = ANCIENT_MONSTER_RING_TEXTURE
		monster_ring_icon.region = Rect2(Vector2.ZERO, ANCIENT_MONSTER_RING_FRAME_SIZE)
		monster_ring_icon.filter_clip = true
		return monster_ring_icon
	if item_id == TAME_FOX_ITEM_ID:
		return _get_quick_select_sprite_frame(_get_inventory_fox_pet_preview_frames())
	if item_id == "fox_pelt":
		return FOX_PELT_ICON_TEXTURE
	if not MISSING_ITEM_ICON_REGIONS.has(item_id):
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = MISSING_ITEM_DESIGNS_TEXTURE
	atlas.region = MISSING_ITEM_ICON_REGIONS[item_id] as Rect2
	atlas.filter_clip = true
	return atlas

func _stop_custom_inventory_item_preview_motion(btn: Button, preview_texture: TextureRect) -> void:
	if btn.has_meta("custom_item_preview_tween"):
		var existing_tween := btn.get_meta("custom_item_preview_tween") as Tween
		if existing_tween != null and is_instance_valid(existing_tween):
			existing_tween.kill()
		btn.remove_meta("custom_item_preview_tween")
	preview_texture.scale = Vector2.ONE
	preview_texture.rotation = 0.0
	preview_texture.modulate = Color.WHITE

func _play_custom_inventory_item_preview_motion(btn: Button, preview_texture: TextureRect, item_id: String) -> void:
	_stop_custom_inventory_item_preview_motion(btn, preview_texture)
	if not CUSTOM_ITEM_ICON_ANIMATED_IDS.has(item_id):
		return
	preview_texture.pivot_offset = preview_texture.size * 0.5
	var preview_tween := preview_texture.create_tween().set_loops()
	if item_id == SYSTEM_DEBUG_ITEM_ID:
		preview_tween.tween_property(preview_texture, "rotation", 0.075, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		preview_tween.tween_property(preview_texture, "rotation", -0.075, 0.64).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		preview_tween.tween_property(preview_texture, "rotation", 0.0, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		preview_tween.tween_property(preview_texture, "scale", Vector2(1.13, 1.13), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		preview_tween.parallel().tween_property(preview_texture, "modulate", Color(1.0, 0.88, 0.42, 1.0), 0.55)
		preview_tween.tween_property(preview_texture, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		preview_tween.parallel().tween_property(preview_texture, "modulate", Color.WHITE, 0.55)
	btn.set_meta("custom_item_preview_tween", preview_tween)

func _get_inventory_spirit_preview_frames(class_id: String) -> SpriteFrames:
	if _inventory_spirit_preview_frames.has(class_id):
		return _inventory_spirit_preview_frames[class_id] as SpriteFrames
	if not SPIRIT_ROWS.has(class_id):
		return null
	var spirit_texture := load(SPIRIT_IDLE_TEXTURE_PATH) as Texture2D
	if spirit_texture == null:
		return null
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 6.0)
	var row := int(SPIRIT_ROWS.get(class_id, 0))
	for frame_index in range(4):
		var atlas := AtlasTexture.new()
		atlas.atlas = spirit_texture
		atlas.region = Rect2(float(frame_index * 64), float(row * 64), 64.0, 64.0)
		frames.add_frame("default", atlas)
	_inventory_spirit_preview_frames[class_id] = frames
	return frames

func _get_inventory_taro_sword_preview_sheet() -> Texture2D:
	if _inventory_taro_sword_preview_texture != null:
		return _inventory_taro_sword_preview_texture
	_inventory_taro_sword_preview_texture = load(TARO_SWORD_TEXTURE_PATH) as Texture2D
	return _inventory_taro_sword_preview_texture

func _get_inventory_slime_ring_preview_sheet() -> Texture2D:
	if _inventory_slime_ring_preview_texture != null:
		return _inventory_slime_ring_preview_texture
	_inventory_slime_ring_preview_texture = load(SLIME_SUMMON_RING_TEXTURE_PATH) as Texture2D
	return _inventory_slime_ring_preview_texture

func _get_inventory_unholy_preview_sheet() -> Texture2D:
	if _inventory_unholy_preview_texture != null:
		return _inventory_unholy_preview_texture
	_inventory_unholy_preview_texture = load(UNHOLY_ITEMS_TEXTURE_PATH) as Texture2D
	return _inventory_unholy_preview_texture

func _get_inventory_taro_sword_preview_texture(item: Dictionary) -> Texture2D:
	var sword_texture := _get_inventory_taro_sword_preview_sheet()
	if sword_texture == null:
		return null
	var sword_level := clampi(int(item.get("taro_sword_level", 1)), 1, 4)
	var region := Rect2(11.0, 151.0, 24.0, 37.0)
	match sword_level:
		2:
			region = Rect2(57.0, 151.0, 24.0, 37.0)
		3:
			region = Rect2(94.0, 144.0, 31.0, 46.0)
		4:
			region = Rect2(131.0, 140.0, 41.0, 54.0)
	var atlas := AtlasTexture.new()
	atlas.atlas = sword_texture
	atlas.region = region
	return atlas

func _get_inventory_slime_ring_preview_frames() -> SpriteFrames:
	if _inventory_slime_ring_preview_frames != null:
		return _inventory_slime_ring_preview_frames
	var ring_texture := _get_inventory_slime_ring_preview_sheet()
	if ring_texture == null:
		return null
	var frames := SpriteFrames.new()
	frames.add_animation("default")
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 8.0)
	for frame_index in range(6):
		var atlas := AtlasTexture.new()
		atlas.atlas = ring_texture
		atlas.region = Rect2(float(frame_index * 25), 0.0, 25.0, 42.0)
		frames.add_frame("default", atlas)
	_inventory_slime_ring_preview_frames = frames
	return _inventory_slime_ring_preview_frames

func _get_inventory_unholy_preview_frames(item_id: String) -> SpriteFrames:
	if _inventory_unholy_preview_frames.has(item_id):
		return _inventory_unholy_preview_frames[item_id] as SpriteFrames
	var unholy_texture := _get_inventory_unholy_preview_sheet()
	if unholy_texture == null:
		return null
	var region_y := 0.0
	var region_h := 28.0
	match item_id:
		"wither_explosion_rune":
			region_y = 78.0
			region_h = 29.0
		"wither_warp_rune":
			region_y = 28.0
			region_h = 28.0
		"wither_heal_rune":
			region_y = 50.0
			region_h = 29.0
		_:
			region_y = 0.0
			region_h = 28.0
	var frames := SpriteFrames.new()
	frames.add_animation("default")
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 5.0)
	for frame_index in range(5):
		var atlas := AtlasTexture.new()
		atlas.atlas = unholy_texture
		atlas.region = Rect2(5.0 + float(frame_index * 22), region_y, 22.0, region_h)
		frames.add_frame("default", atlas)
	_inventory_unholy_preview_frames[item_id] = frames
	return frames

func _get_inventory_devastation_bracelet_preview_frames(equipped: bool) -> SpriteFrames:
	var cache_key := "equipped" if equipped else "unequipped"
	if _inventory_devastation_bracelet_preview_frames.has(cache_key):
		return _inventory_devastation_bracelet_preview_frames[cache_key] as SpriteFrames
	var bracelet_texture := load(DEVASTATION_BRACELET_TEXTURE_PATH) as Texture2D
	if bracelet_texture == null:
		return null
	var frames := SpriteFrames.new()
	frames.add_animation(&"default")
	frames.set_animation_loop(&"default", true)
	frames.set_animation_speed(&"default", 4.0)
	var row := 1 if equipped else 0
	for frame_index in range(8):
		var atlas := AtlasTexture.new()
		atlas.atlas = bracelet_texture
		atlas.region = Rect2(float(frame_index * 64), float(row * 64), 64.0, 64.0)
		atlas.filter_clip = true
		frames.add_frame(&"default", atlas)
	_inventory_devastation_bracelet_preview_frames[cache_key] = frames
	return frames

func _get_inventory_eye_preview_frames() -> SpriteFrames:
	if _inventory_eye_preview_frames != null:
		return _inventory_eye_preview_frames
	var eye_instance := _create_eye_of_the_one_visual()
	if eye_instance == null:
		return null
	var eye_sprite := eye_instance.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if eye_sprite != null and eye_sprite.sprite_frames != null:
		_inventory_eye_preview_frames = eye_sprite.sprite_frames.duplicate(true) as SpriteFrames
		_inventory_eye_preview_frames.set_animation_speed(&"new_animation", 2.2)
	eye_instance.free()
	return _inventory_eye_preview_frames

func _get_inventory_war_banner_preview_frames() -> SpriteFrames:
	if _inventory_war_banner_preview_frames != null:
		return _inventory_war_banner_preview_frames
	var banner_instance := WAR_BANNER_SCENE.instantiate()
	if banner_instance == null:
		return null
	var banner_sprite := banner_instance.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if banner_sprite != null and banner_sprite.sprite_frames != null:
		_inventory_war_banner_preview_frames = banner_sprite.sprite_frames.duplicate(true) as SpriteFrames
	banner_instance.free()
	return _inventory_war_banner_preview_frames

func _get_inventory_potion_sheet() -> Texture2D:
	if _inventory_potion_preview_texture != null:
		return _inventory_potion_preview_texture
	_inventory_potion_preview_texture = load(HEAL_POTIONS_TEXTURE_PATH) as Texture2D
	return _inventory_potion_preview_texture

func _get_inventory_fox_pet_preview_frames() -> SpriteFrames:
	if _inventory_fox_pet_preview_frames != null:
		return _inventory_fox_pet_preview_frames
	var fox_texture := load(FOX_PET_TEXTURE_PATH) as Texture2D
	if fox_texture == null:
		return null
	var frames := SpriteFrames.new()
	frames.add_animation("default")
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 7.0)
	for frame_index in range(4):
		var atlas := AtlasTexture.new()
		atlas.atlas = fox_texture
		atlas.region = Rect2(float(frame_index * 32), 0.0, 32.0, 32.0)
		frames.add_frame("default", atlas)
	_inventory_fox_pet_preview_frames = frames
	return _inventory_fox_pet_preview_frames

func _get_inventory_deer_pet_preview_frames() -> SpriteFrames:
	if _inventory_deer_pet_preview_frames != null:
		return _inventory_deer_pet_preview_frames
	var deer_texture := load(DEER_PET_TEXTURE_PATH) as Texture2D
	if deer_texture == null:
		return null
	var frames := SpriteFrames.new()
	frames.add_animation("default")
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 7.0)
	for frame_index in range(4):
		var atlas := AtlasTexture.new()
		atlas.atlas = deer_texture
		atlas.region = Rect2(float(frame_index * 32), 0.0, 32.0, 32.0)
		frames.add_frame("default", atlas)
	_inventory_deer_pet_preview_frames = frames
	return _inventory_deer_pet_preview_frames

func _get_inventory_turkey_pet_preview_frames() -> SpriteFrames:
	if _inventory_turkey_pet_preview_frames != null:
		return _inventory_turkey_pet_preview_frames
	var turkey_texture := load(TURKEY_PET_TEXTURE_PATH) as Texture2D
	if turkey_texture == null:
		return null
	var frames := SpriteFrames.new()
	frames.add_animation("default")
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 7.0)
	for frame_index in range(4):
		var atlas := AtlasTexture.new()
		atlas.atlas = turkey_texture
		atlas.region = Rect2(float(frame_index * 32), 0.0, 32.0, 32.0)
		frames.add_frame("default", atlas)
	_inventory_turkey_pet_preview_frames = frames
	return _inventory_turkey_pet_preview_frames

func _get_inventory_potion_preview_texture(item_id: String) -> Texture2D:
	var potion_texture := _get_inventory_potion_sheet()
	if potion_texture == null:
		return null
	# Tight, non-overlapping bottle bounds keep each potion large and clean.
	var region := Rect2(18.0, 28.0, 8.0, 15.0)
	match item_id:
		MEDIUM_HEAL_POTION_ID:
			region = Rect2(27.0, 25.0, 13.0, 19.0)
		BIG_HEAL_POTION_ID:
			region = Rect2(40.0, 22.0, 18.0, 23.0)
		_:
			region = Rect2(18.0, 28.0, 8.0, 15.0)
	var atlas := AtlasTexture.new()
	atlas.atlas = potion_texture
	atlas.region = region
	atlas.filter_clip = true
	return atlas

func _center_inventory_preview_texture(preview_texture: TextureRect) -> void:
	if preview_texture == null:
		return
	preview_texture.position = INVENTORY_ICON_PREVIEW_POSITION
	preview_texture.custom_minimum_size = INVENTORY_ICON_PREVIEW_SIZE
	preview_texture.size = INVENTORY_ICON_PREVIEW_SIZE
	preview_texture.pivot_offset = INVENTORY_ICON_PREVIEW_SIZE * 0.5

func _center_inventory_preview_sprite(preview_sprite: AnimatedSprite2D) -> void:
	if preview_sprite == null:
		return
	preview_sprite.position = INVENTORY_ICON_PREVIEW_CENTER

func _show_inventory_item_preview(btn: Button, item_id: String, label_text: String, item: Dictionary = {}) -> void:
	if btn == null:
		return
	var preview_sprite: AnimatedSprite2D = null
	if btn.has_meta("item_preview_sprite"):
		preview_sprite = btn.get_meta("item_preview_sprite") as AnimatedSprite2D
	if preview_sprite == null:
		preview_sprite = AnimatedSprite2D.new()
		preview_sprite.position = INVENTORY_ICON_PREVIEW_CENTER
		preview_sprite.scale = Vector2.ONE
		preview_sprite.centered = true
		preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		btn.add_child(preview_sprite)
		btn.set_meta("item_preview_sprite", preview_sprite)
	var preview_texture: TextureRect = null
	if btn.has_meta("item_preview_texture"):
		preview_texture = btn.get_meta("item_preview_texture") as TextureRect
	if preview_texture == null:
		preview_texture = TextureRect.new()
		preview_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview_texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		btn.add_child(preview_texture)
		btn.set_meta("item_preview_texture", preview_texture)
	var preview_label: Label = null
	if btn.has_meta("item_preview_label"):
		preview_label = btn.get_meta("item_preview_label") as Label
	if preview_label == null:
		preview_label = Label.new()
		preview_label.anchor_top = 1.0
		preview_label.anchor_right = 1.0
		preview_label.anchor_bottom = 1.0
		preview_label.offset_left = 4.0
		preview_label.offset_top = -21.0
		preview_label.offset_right = -7.0
		preview_label.offset_bottom = -6.0
		preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		preview_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		preview_label.add_theme_font_size_override("font_size", 10)
		preview_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86, 1.0))
		preview_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		preview_label.add_theme_constant_override("shadow_offset_x", 1)
		preview_label.add_theme_constant_override("shadow_offset_y", 1)
		btn.add_child(preview_label)
		btn.set_meta("item_preview_label", preview_label)
	preview_sprite.visible = false
	preview_sprite.stop()
	_center_inventory_preview_sprite(preview_sprite)
	preview_sprite.scale = Vector2.ONE
	preview_texture.visible = true
	_center_inventory_preview_texture(preview_texture)
	var custom_icon := _get_custom_inventory_item_icon_texture(item_id)
	if custom_icon != null:
		preview_texture.texture = custom_icon
		_play_custom_inventory_item_preview_motion(btn, preview_texture, item_id)
		preview_label.visible = true
		preview_label.text = label_text
		btn.text = ""
		return
	_stop_custom_inventory_item_preview_motion(btn, preview_texture)
	match item_id:
		"berserk", "healer", "mage", "tank":
			var spirit_frames := _get_inventory_spirit_preview_frames(item_id)
			preview_texture.visible = false
			preview_sprite.visible = spirit_frames != null
			preview_sprite.position = Vector2(44.0, 32.0)
			preview_sprite.scale = Vector2(0.58, 0.58)
			preview_sprite.sprite_frames = spirit_frames
			if spirit_frames != null:
				preview_sprite.play(&"default")
		DOMAIN_ORB_ITEM_ID:
			var eye_frames := _get_inventory_eye_preview_frames()
			preview_texture.visible = false
			preview_sprite.visible = eye_frames != null
			preview_sprite.position = Vector2(44.0, 33.0)
			preview_sprite.scale = Vector2(1.65, 1.65)
			preview_sprite.sprite_frames = eye_frames
			if eye_frames != null:
				preview_sprite.play(&"new_animation")
		"slime_summon_ring":
			var ring_frames := _get_inventory_slime_ring_preview_frames()
			preview_texture.visible = false
			preview_sprite.visible = ring_frames != null
			preview_sprite.position = Vector2(44.0, 32.0)
			preview_sprite.scale = Vector2(1.0, 1.0)
			preview_sprite.sprite_frames = ring_frames
			if ring_frames != null:
				preview_sprite.play(&"default")
		DEVASTATION_BRACELET_ITEM_ID:
			var bracelet_frames := _get_inventory_devastation_bracelet_preview_frames(has_bracelet_of_devastation_equipped())
			preview_texture.visible = false
			preview_sprite.visible = bracelet_frames != null
			preview_sprite.position = Vector2(44.0, 32.0)
			# The authored bracelet is a true 16px sprite; enlarge it only for the UI preview.
			preview_sprite.scale = Vector2(2.0, 2.0)
			preview_sprite.sprite_frames = bracelet_frames
			if bracelet_frames != null:
				preview_sprite.play(&"default")
		"war_banner":
			var banner_frames := _get_inventory_war_banner_preview_frames()
			preview_texture.visible = false
			preview_sprite.visible = banner_frames != null
			preview_sprite.position = Vector2(44.0, 33.0)
			preview_sprite.scale = Vector2(0.84, 0.84)
			preview_sprite.sprite_frames = banner_frames
			if banner_frames != null:
				preview_sprite.play(&"anim1")
		"wither_shield_rune", "wither_explosion_rune", "wither_warp_rune", "wither_heal_rune":
			var unholy_frames := _get_inventory_unholy_preview_frames(item_id)
			preview_texture.visible = false
			preview_sprite.visible = unholy_frames != null
			preview_sprite.position = Vector2(44.0, 33.0)
			preview_sprite.scale = Vector2(1.15, 1.15)
			match item_id:
				"wither_explosion_rune":
					preview_sprite.position = Vector2(44.0, 32.0)
					preview_sprite.scale = Vector2(1.08, 1.08)
				"wither_warp_rune":
					preview_sprite.position = Vector2(44.0, 32.0)
				"wither_heal_rune":
					preview_sprite.position = Vector2(44.0, 32.0)
			preview_sprite.sprite_frames = unholy_frames
			if unholy_frames != null:
				preview_sprite.play(&"default")
		FOX_PET_ID:
			var fox_frames := _get_inventory_fox_pet_preview_frames()
			preview_texture.visible = false
			preview_sprite.visible = fox_frames != null
			preview_sprite.position = Vector2(44.0, 32.0)
			preview_sprite.scale = Vector2(1.15, 1.15)
			preview_sprite.sprite_frames = fox_frames
			if fox_frames != null:
				preview_sprite.play(&"default")
		DEER_PET_ID:
			var deer_frames := _get_inventory_deer_pet_preview_frames()
			preview_texture.visible = false
			preview_sprite.visible = deer_frames != null
			preview_sprite.position = Vector2(44.0, 32.0)
			preview_sprite.scale = Vector2(1.15, 1.15)
			preview_sprite.sprite_frames = deer_frames
			if deer_frames != null:
				preview_sprite.play(&"default")
		TURKEY_PET_ID:
			var turkey_frames := _get_inventory_turkey_pet_preview_frames()
			preview_texture.visible = false
			preview_sprite.visible = turkey_frames != null
			preview_sprite.position = Vector2(44.0, 32.0)
			preview_sprite.scale = Vector2(1.15, 1.15)
			preview_sprite.sprite_frames = turkey_frames
			if turkey_frames != null:
				preview_sprite.play(&"default")
		"taro_sword":
			preview_texture.position = Vector2(18.0, 8.0)
			preview_texture.custom_minimum_size = Vector2(52.0, 44.0)
			preview_texture.size = Vector2(52.0, 44.0)
			preview_texture.texture = _get_inventory_taro_sword_preview_texture(item)
		LIFEBLOOM_PRISM_ID:
			preview_texture.position = Vector2(22.0, 7.0)
			preview_texture.custom_minimum_size = Vector2(44.0, 48.0)
			preview_texture.size = Vector2(44.0, 48.0)
			preview_texture.texture = _get_lifebloom_prism_icon_texture()
		_:
			preview_texture.position = Vector2(22.0, 7.0)
			preview_texture.custom_minimum_size = Vector2(44.0, 46.0)
			preview_texture.size = Vector2(44.0, 46.0)
			preview_texture.texture = _get_inventory_potion_preview_texture(item_id)
	_center_inventory_preview_sprite(preview_sprite)
	_center_inventory_preview_texture(preview_texture)
	preview_label.visible = true
	preview_label.text = label_text
	btn.text = ""

func _clear_inventory_item_preview(btn: Button) -> void:
	if btn == null:
		return
	var preview_sprite: AnimatedSprite2D = null
	if btn.has_meta("item_preview_sprite"):
		preview_sprite = btn.get_meta("item_preview_sprite") as AnimatedSprite2D
	if preview_sprite != null:
		preview_sprite.visible = false
		preview_sprite.stop()
	var preview_texture: TextureRect = null
	if btn.has_meta("item_preview_texture"):
		preview_texture = btn.get_meta("item_preview_texture") as TextureRect
	if preview_texture != null:
		_stop_custom_inventory_item_preview_motion(btn, preview_texture)
		preview_texture.visible = false
	var preview_label: Label = null
	if btn.has_meta("item_preview_label"):
		preview_label = btn.get_meta("item_preview_label") as Label
	if preview_label != null:
		preview_label.visible = false

func _get_torch_preview_animation_name(item_id: String) -> StringName:
	match String(TORCH_ITEM_TIERS.get(item_id, "small")):
		"medium":
			return &"medium_torch"
		"medium_big":
			return &"medium_big_torch"
		"big":
			return &"big_torch"
		"dungeon":
			return &"big_torch"
		_:
			return &"small_torch"

func _show_inventory_torch_preview(btn: Button, item_id: String, label_text: String) -> void:
	if btn == null:
		return
	var frames := _get_inventory_torch_preview_frames()
	if frames == null:
		return
	var preview_sprite: AnimatedSprite2D = null
	if btn.has_meta("torch_preview_sprite"):
		preview_sprite = btn.get_meta("torch_preview_sprite") as AnimatedSprite2D
	if preview_sprite == null:
		preview_sprite = AnimatedSprite2D.new()
		preview_sprite.position = INVENTORY_ICON_PREVIEW_CENTER
		preview_sprite.scale = Vector2(0.92, 0.92)
		preview_sprite.centered = true
		btn.add_child(preview_sprite)
		btn.set_meta("torch_preview_sprite", preview_sprite)
	var preview_label: Label = null
	if btn.has_meta("torch_preview_label"):
		preview_label = btn.get_meta("torch_preview_label") as Label
	if preview_label == null:
		preview_label = Label.new()
		preview_label.anchor_top = 1.0
		preview_label.anchor_right = 1.0
		preview_label.anchor_bottom = 1.0
		preview_label.offset_left = 4.0
		preview_label.offset_top = -21.0
		preview_label.offset_right = -7.0
		preview_label.offset_bottom = -6.0
		preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		preview_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		preview_label.add_theme_font_size_override("font_size", 10)
		preview_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86, 1.0))
		preview_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		preview_label.add_theme_constant_override("shadow_offset_x", 1)
		preview_label.add_theme_constant_override("shadow_offset_y", 1)
		btn.add_child(preview_label)
		btn.set_meta("torch_preview_label", preview_label)
	preview_sprite.visible = true
	_center_inventory_preview_sprite(preview_sprite)
	preview_sprite.scale = Vector2(0.92, 0.92)
	preview_sprite.sprite_frames = frames
	preview_sprite.play(_get_torch_preview_animation_name(item_id))
	preview_label.visible = true
	preview_label.text = label_text
	btn.text = ""

func _clear_inventory_torch_preview(btn: Button) -> void:
	if btn == null:
		return
	var preview_sprite: AnimatedSprite2D = null
	if btn.has_meta("torch_preview_sprite"):
		preview_sprite = btn.get_meta("torch_preview_sprite") as AnimatedSprite2D
	if preview_sprite != null:
		preview_sprite.visible = false
		preview_sprite.stop()
	var preview_label: Label = null
	if btn.has_meta("torch_preview_label"):
		preview_label = btn.get_meta("torch_preview_label") as Label
	if preview_label != null:
		preview_label.visible = false

func _is_in_attacker_green_sector(attacker: Node) -> bool:
	if attacker == null or not is_instance_valid(attacker):
		return false
	var attacker_2d := attacker as Node2D
	if attacker_2d == null:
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
	if _floor_reward_roll_active or not alive or not can_take_damage:
		return 0

	var source: Node = damage_info.get("source", null)
	var source_team: StringName = damage_info.get("team_tag", &"neutral")
	if source_team == team_tag and source_team != &"neutral":
		return 0

	var base_damage: int = _coerce_combat_int(damage_info.get("base_damage", 1), 1)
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
	if source_team != &"player" and is_lore_awakening_active():
		mitigated = maxi(1, int(round(float(mitigated) * (1.0 - LORE_AWAKENING_DAMAGE_REDUCTION))))
	if source_team != &"player" and _equipped_pet_id == DEER_PET_ID and _deer_pet_last_stand_until > (Time.get_ticks_msec() / 1000.0):
		mitigated = maxi(1, int(round(float(mitigated) * (1.0 - DEER_PET_LAST_STAND_DAMAGE_REDUCTION))))
	if source_team != &"player" and _equipped_pet_id == DEER_PET_ID and _deer_pet_last_stand_until <= (Time.get_ticks_msec() / 1000.0) and _deer_pet_last_stand_cooldown_until <= (Time.get_ticks_msec() / 1000.0):
		var trigger_threshold := int(round(float(current_max_health) * DEER_PET_LAST_STAND_TRIGGER_RATIO))
		if current_health - mitigated <= trigger_threshold:
			var now := Time.get_ticks_msec() / 1000.0
			_deer_pet_last_stand_until = now + DEER_PET_LAST_STAND_DURATION
			_deer_pet_last_stand_cooldown_until = now + DEER_PET_LAST_STAND_COOLDOWN
			_deer_pet_last_stand_shield_current = maxi(_deer_pet_last_stand_shield_current, int(round(float(current_max_health) * DEER_PET_LAST_STAND_SHIELD_RATIO)))
			_refresh_skill_derived_stats()
			_update_hud_stats()
			if _feedback_label != null:
				_feedback_label.text = "Deer Pet: Last Stand activated"
			mitigated = maxi(1, int(round(float(mitigated) * (1.0 - DEER_PET_LAST_STAND_DAMAGE_REDUCTION))))

	if source_team != &"player" and _has_active_wither_rune("wither_shield_rune") and _wither_shield_current > 0:
		var absorbed := mini(_wither_shield_current, mitigated)
		_wither_shield_current -= absorbed
		mitigated -= absorbed
	if source_team != &"player" and _equipped_pet_id == DEER_PET_ID and _deer_pet_last_stand_shield_current > 0:
		var deer_absorbed := mini(_deer_pet_last_stand_shield_current, mitigated)
		_deer_pet_last_stand_shield_current -= deer_absorbed
		mitigated -= deer_absorbed
	if mitigated <= 0:
		can_take_damage = false
		_invuln_timer.wait_time = maxf(invulnerability_duration, 0.5)
		_invuln_timer.start()
		emit_signal("damage_taken", source, 0, is_crit)
		if source_team != &"player" and source != null and is_instance_valid(source) and source.has_method("take_damage") and _rng.randf() < _get_active_deer_pet_ricochet_chance():
			var ricochet_payload := make_damage_payload(source, 0, 0.0, false)
			ricochet_payload["base_damage"] = maxi(1, base_damage)
			ricochet_payload["bypass_invulnerability"] = true
			source.take_damage(ricochet_payload)
		return 0
	if source_team != &"player" and _has_active_wither_rune("wither_shield_rune") and current_health > 1 and mitigated >= current_health:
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
	if source_team != &"player" and source != null and is_instance_valid(source) and source.has_method("take_damage") and _rng.randf() < _get_active_deer_pet_ricochet_chance():
		var ricochet_payload := make_damage_payload(source, 0, 0.0, false)
		ricochet_payload["base_damage"] = maxi(1, mitigated)
		ricochet_payload["bypass_invulnerability"] = true
		source.take_damage(ricochet_payload)

	emit_signal("damage_taken", source, mitigated, is_crit)
	emit_signal("health_changed", current_health, current_max_health)
	_update_healthbar(true)

	if source != null and is_instance_valid(source) and source.has_method("_emit_damage_dealt"):
		source.call("_emit_damage_dealt", self, mitigated, is_crit)
	elif source != null and is_instance_valid(source) and source.has_signal("damage_dealt"):
		source.emit_signal("damage_dealt", self, mitigated, is_crit)

	if current_health <= 0:
		_die(source)

	return mitigated

func _queue_initial_tutorial_messages() -> void:
	# The visual walkthrough now replaces the old "Kill a slime" start prompt.
	# Keep a dedicated flag so existing saves get the new screenshots exactly once.
	if not global.tutorial_screenshot_intro_shown:
		global.tutorial_screenshot_intro_shown = true
		global.tutorial_core_mechanics_shown = true
		_queue_core_mechanics_tutorials()
		global.save_to_disk()
	elif not global.tutorial_core_mechanics_shown:
		# Preserve compatibility with saves made before the visual intro existed.
		global.tutorial_core_mechanics_shown = true
		global.save_to_disk()
	if not global.tutorial_intro_shown:
		global.tutorial_intro_shown = true
		global.save_to_disk()
	_check_level4_tutorial_unlock()
	if (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()) and not global.tutorial_mobile_controls_shown:
		global.tutorial_mobile_controls_shown = true
		global.queue_tutorial_text("SPRINT\nEN: Double-tap and hold the left joystick to sprint.\nDE: Tippe zweimal auf den linken Joystick und halte ihn, um zu sprinten.")

func _queue_core_mechanics_tutorials() -> void:
	_core_mechanics_tutorial_history.clear()
	_core_mechanics_tutorial_history_index = -1
	_core_mechanics_tutorial_queue = [
		{
			"text": _tutorial_copy("MOVEMENT\n\nDrag the left joystick up or down to move. Double-tap and hold it to sprint while you have stamina.", "BEWEGUNG\n\nZiehe den linken Joystick nach oben oder unten, um dich zu bewegen. Tippe zweimal und halte ihn, um mit Ausdauer zu sprinten."),
			"image": MOVEMENT_TUTORIAL_IMAGE,
		},
		{
			"text": _tutorial_copy("ATTACK\n\nGet close to an enemy, face it and tap ATTACK. Keep moving between attacks so enemies cannot surround you.", "ANGRIFF\n\nGehe nah an einen Gegner heran, schaue ihn an und tippe auf ATTACK. Bewege dich zwischen Angriffen weiter."),
			"image": ATTACK_TUTORIAL_IMAGE,
		},
		{
			"text": _tutorial_copy("FOG POWER\n\nWhen you own the Bracelet of Devastation, tap FOG to enter Wraith World. Tap FOG again to leave it; then the cooldown begins.", "NEBELKRAFT\n\nMit dem Bracelet of Devastation tippst du auf FOG, um Wraith World zu betreten. Tippe erneut auf FOG zum Verlassen; danach startet die Abklingzeit."),
			"image": FOG_TUTORIAL_IMAGE,
		},
		{
			"text": _tutorial_copy("HEAL\n\nTap HEAL to drink your strongest healing potion. It restores HP and has a short visible cooldown. Buy more potions in the Shop.", "HEILEN\n\nTippe auf HEAL, um deinen stärksten Heiltrank zu trinken. Er stellt HP wieder her und hat eine kurze sichtbare Abklingzeit. Weitere Tränke gibt es im Shop."),
			"image": HEAL_TUTORIAL_IMAGE,
		},
		{
			"text": _tutorial_copy("MENU, COINS & SHOP\n\nYour coins are shown at the top right. Tap the inventory icon in the hotbar, then Menu and SHOP to buy dungeon upgrades and useful items.", "MENÜ, MÜNZEN & SHOP\n\nDeine Münzen siehst du oben rechts. Tippe in der Hotbar auf Inventar, dann auf Menu und SHOP, um Dungeon-Upgrades und nützliche Gegenstände zu kaufen."),
			"image": MENU_COINS_SHOP_TUTORIAL_IMAGE,
		},
		{
			"text": _tutorial_copy("GAME OF MYSTERIES\n\nAt the end of a floor, four fog cards turn over. Matching symbols earn rewards: 2 matches are small, 3 are medium, and 4 are the best.", "SPIEL DER GEHEIMNISSE\n\nAm Ende eines Floors drehen sich vier Nebelkarten um. Gleiche Symbole geben Belohnungen: 2 Treffer sind klein, 3 mittel und 4 am besten."),
			"image": MYSTERY_GAME_TUTORIAL_IMAGE,
		},
	]

func _show_core_mechanics_tutorial(tutorial_data: Dictionary) -> void:
	_show_tutorial_prompt(
		String(tutorial_data.get("text", "")),
		Callable(),
		tutorial_data.get("image") as Texture2D,
		false,
		true
	)

func _navigate_core_mechanics_tutorial(next: bool) -> void:
	if not _tutorial_prompt_is_core_mechanics:
		return
	if next:
		if _core_mechanics_tutorial_history_index < _core_mechanics_tutorial_history.size() - 1:
			_core_mechanics_tutorial_history_index += 1
		elif not _core_mechanics_tutorial_queue.is_empty():
			var next_tutorial: Dictionary = _core_mechanics_tutorial_queue.pop_front() as Dictionary
			_core_mechanics_tutorial_history.append(next_tutorial)
			_core_mechanics_tutorial_history_index = _core_mechanics_tutorial_history.size() - 1
		else:
			return
	else:
		if _core_mechanics_tutorial_history_index <= 0:
			return
		_core_mechanics_tutorial_history_index -= 1
	var selected := _core_mechanics_tutorial_history[_core_mechanics_tutorial_history_index]
	_show_core_mechanics_tutorial(selected)

func _tutorial_copy(english: String, german: String) -> String:
	return german if TranslationServer.get_locale().to_lower().begins_with("de") else english

func heal(amount: int) -> void:
	if _has_active_meta_timer("slime_slayer_heal_block_until"):
		return
	super.heal(amount)

func apply_taro_night_stun(duration: float = 1.0) -> void:
	if duration <= 0.0:
		return
	var stun_until := (Time.get_ticks_msec() / 1000.0) + duration
	set_meta(TARO_NIGHT_STUN_META_KEY, maxf(stun_until, float(get_meta(TARO_NIGHT_STUN_META_KEY, 0.0))))
	is_dashing = false
	dash_velocity = Vector2.ZERO
	_is_sprinting = false
	velocity = Vector2.ZERO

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
	panel_style.bg_color = Color(0.008, 0.012, 0.020, 0.98)
	panel_style.border_color = Color(0.52, 0.60, 0.70, 0.94)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(14)
	_tutorial_prompt_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.008, 0.012, 0.020, 0.98),
		Color(0.012, 0.018, 0.030, 0.98),
		Color(0.52, 0.60, 0.70, 0.94),
		Color(0.68, 0.76, 0.86, 0.96)
	)

	var prompt_margin := MarginContainer.new()
	prompt_margin.add_theme_constant_override("margin_left", 6)
	prompt_margin.add_theme_constant_override("margin_right", 6)
	prompt_margin.add_theme_constant_override("margin_top", 6)
	prompt_margin.add_theme_constant_override("margin_bottom", 6)
	_tutorial_prompt_panel.add_child(prompt_margin)

	var prompt_content := VBoxContainer.new()
	prompt_content.add_theme_constant_override("separation", 0)
	prompt_margin.add_child(prompt_content)

	_tutorial_prompt_image = TextureRect.new()
	_tutorial_prompt_image.texture = ELECTRO_SLIME_TUTORIAL_IMAGE
	_tutorial_prompt_image.custom_minimum_size = Vector2(420.0, 236.0)
	_tutorial_prompt_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tutorial_prompt_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tutorial_prompt_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tutorial_prompt_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial_prompt_image.visible = false
	prompt_content.add_child(_tutorial_prompt_image)

	var tutorial_text_panel := PanelContainer.new()
	tutorial_text_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tutorial_text_style := StyleBoxFlat.new()
	tutorial_text_style.bg_color = Color(0.0, 0.0, 0.0, 0.98)
	tutorial_text_style.border_color = Color(0.20, 0.26, 0.34, 0.96)
	tutorial_text_style.border_width_top = 2
	tutorial_text_panel.add_theme_stylebox_override("panel", tutorial_text_style)
	prompt_content.add_child(tutorial_text_panel)

	var tutorial_text_margin := MarginContainer.new()
	tutorial_text_margin.add_theme_constant_override("margin_left", 24)
	tutorial_text_margin.add_theme_constant_override("margin_right", 24)
	tutorial_text_margin.add_theme_constant_override("margin_top", 16)
	tutorial_text_margin.add_theme_constant_override("margin_bottom", 16)
	tutorial_text_panel.add_child(tutorial_text_margin)

	_tutorial_prompt_label = Label.new()
	_tutorial_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tutorial_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tutorial_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_prompt_label.add_theme_font_size_override("font_size", 14)
	_tutorial_prompt_label.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	tutorial_text_margin.add_child(_tutorial_prompt_label)

	_tutorial_prompt_layer.visible = false

	_tutorial_prompt_delay_timer = Timer.new()
	_tutorial_prompt_delay_timer.one_shot = true
	_tutorial_prompt_delay_timer.wait_time = PROMPT_DISMISS_DELAY
	_tutorial_prompt_delay_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_tutorial_prompt_delay_timer)
	_tutorial_prompt_delay_timer.timeout.connect(_on_tutorial_prompt_delay_timeout)
	_on_viewport_resized()

func _setup_core_stage_prompt_ui() -> void:
	_core_stage_prompt_layer = CanvasLayer.new()
	_core_stage_prompt_layer.layer = 310
	add_child(_core_stage_prompt_layer)

	var shade := ColorRect.new()
	shade.anchor_left = 0.0
	shade.anchor_right = 1.0
	shade.anchor_top = 0.0
	shade.anchor_bottom = 1.0
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.color = Color(0.02, 0.03, 0.06, 0.76)
	_core_stage_prompt_layer.add_child(shade)

	_core_stage_prompt_panel = PanelContainer.new()
	_core_stage_prompt_panel.anchor_left = 0.5
	_core_stage_prompt_panel.anchor_right = 0.5
	_core_stage_prompt_panel.anchor_top = 0.5
	_core_stage_prompt_panel.anchor_bottom = 0.5
	_core_stage_prompt_panel.offset_left = -290
	_core_stage_prompt_panel.offset_right = 290
	_core_stage_prompt_panel.offset_top = -92
	_core_stage_prompt_panel.offset_bottom = 92
	_core_stage_prompt_layer.add_child(_core_stage_prompt_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.95, 0.97, 0.92, 0.98)
	panel_style.border_color = Color(0.58, 0.45, 0.28, 1.0)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(18)
	_core_stage_prompt_panel.add_theme_stylebox_override("panel", panel_style)

	var prompt_margin := MarginContainer.new()
	prompt_margin.add_theme_constant_override("margin_left", 18)
	prompt_margin.add_theme_constant_override("margin_right", 18)
	prompt_margin.add_theme_constant_override("margin_top", 14)
	prompt_margin.add_theme_constant_override("margin_bottom", 14)
	_core_stage_prompt_panel.add_child(prompt_margin)

	_core_stage_prompt_label = Label.new()
	_core_stage_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_core_stage_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_core_stage_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_core_stage_prompt_label.add_theme_font_size_override("font_size", 22)
	_core_stage_prompt_label.add_theme_color_override("font_color", Color(0.18, 0.24, 0.16, 1.0))
	prompt_margin.add_child(_core_stage_prompt_label)

	_core_stage_prompt_layer.visible = false

	_core_stage_prompt_delay_timer = Timer.new()
	_core_stage_prompt_delay_timer.one_shot = true
	_core_stage_prompt_delay_timer.wait_time = PROMPT_DISMISS_DELAY
	_core_stage_prompt_delay_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_core_stage_prompt_delay_timer)
	_core_stage_prompt_delay_timer.timeout.connect(_on_core_stage_prompt_delay_timeout)

func _setup_difficulty_prompt_ui() -> void:
	if _hud_root == null:
		return
	_difficulty_prompt_overlay = ColorRect.new()
	_difficulty_prompt_overlay.visible = false
	_difficulty_prompt_overlay.color = Color(0.01, 0.03, 0.08, 0.94)
	_difficulty_prompt_overlay.anchor_right = 1.0
	_difficulty_prompt_overlay.anchor_bottom = 1.0
	_difficulty_prompt_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_difficulty_prompt_overlay)

	_difficulty_prompt_panel = PanelContainer.new()
	_difficulty_prompt_panel.anchor_left = 0.5
	_difficulty_prompt_panel.anchor_right = 0.5
	_difficulty_prompt_panel.anchor_top = 0.5
	_difficulty_prompt_panel.anchor_bottom = 0.5
	_difficulty_prompt_panel.offset_left = -320.0
	_difficulty_prompt_panel.offset_right = 320.0
	_difficulty_prompt_panel.offset_top = -210.0
	_difficulty_prompt_panel.offset_bottom = 210.0
	_difficulty_prompt_overlay.add_child(_difficulty_prompt_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.10, 0.15, 0.98)
	panel_style.border_color = Color(0.28, 0.82, 1.0, 0.78)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(16)
	_difficulty_prompt_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.06, 0.10, 0.15, 0.98),
		Color(0.08, 0.13, 0.20, 0.98),
		Color(0.28, 0.82, 1.0, 0.78),
		Color(0.38, 0.92, 1.0, 0.84)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_difficulty_prompt_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var title := Label.new()
	title.text = "CHOOSE DIFFICULTY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	root.add_child(title)

	var info := Label.new()
	info.text = "The Volklore answers every path differently. Your choice decides how dangerous its forbidden leaves may become."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.modulate = Color(0.82, 0.93, 1.0, 0.94)
	root.add_child(info)

	var easy_btn := Button.new()
	easy_btn.text = "Easy\nNormal enemies | only easy quests | no death penalty"
	easy_btn.custom_minimum_size = Vector2(0, 72)
	easy_btn.pressed.connect(_on_difficulty_selected_pressed.bind(global.GAME_DIFFICULTY_EASY))
	root.add_child(easy_btn)

	var medium_btn := Button.new()
	medium_btn.text = "Medium\nSlightly stronger enemies | broader quests | no death penalty"
	medium_btn.custom_minimum_size = Vector2(0, 72)
	medium_btn.pressed.connect(_on_difficulty_selected_pressed.bind(global.GAME_DIFFICULTY_MEDIUM))
	root.add_child(medium_btn)

	var hard_btn := Button.new()
	hard_btn.text = "Hard\nMuch stronger enemies | important quests can kill you after 10 minutes"
	hard_btn.custom_minimum_size = Vector2(0, 72)
	hard_btn.pressed.connect(_on_difficulty_selected_pressed.bind(global.GAME_DIFFICULTY_HARD))
	root.add_child(hard_btn)

	_difficulty_prompt_status_label = Label.new()
	_difficulty_prompt_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_difficulty_prompt_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_difficulty_prompt_status_label.modulate = Color(0.96, 0.80, 0.62, 0.96)
	root.add_child(_difficulty_prompt_status_label)

func _maybe_open_difficulty_prompt() -> void:
	_ensure_game_system_access()
	# Difficulty no longer interrupts the start of a run. Older saves without a
	# value use the established Easy tuning until a future settings UI changes it.
	if not global.has_selected_difficulty():
		global.set_game_difficulty(global.GAME_DIFFICULTY_EASY, false)
		global.save_to_disk()
	_refresh_system_ui()

func _open_difficulty_prompt() -> void:
	if _difficulty_prompt_overlay == null:
		return
	_difficulty_prompt_open = true
	_difficulty_prompt_overlay.visible = true
	if _difficulty_prompt_status_label != null:
		_difficulty_prompt_status_label.text = "Choose your run difficulty once before continuing."
	get_tree().paused = true
	_refresh_mouse_mode()

func _close_difficulty_prompt() -> void:
	if _difficulty_prompt_overlay == null:
		return
	_difficulty_prompt_open = false
	_difficulty_prompt_overlay.visible = false
	get_tree().paused = false
	_refresh_mouse_mode()
	call_deferred("_consume_queued_tutorial_prompt")

func _on_difficulty_selected_pressed(mode: String) -> void:
	var selected_mode := global.sanitize_game_difficulty(mode)
	if selected_mode.is_empty():
		return
	global.set_game_difficulty(selected_mode)
	_ensure_game_system_access()
	_roll_system_quest()
	_refresh_system_ui()
	_save_persistent_state()
	global.save_to_disk()
	if _feedback_label != null:
		_feedback_label.text = "Difficulty set to %s" % selected_mode.capitalize()
	_close_difficulty_prompt()

func _consume_queued_tutorial_prompt() -> void:
	if _difficulty_prompt_open or _tutorial_prompt_active or _death_cutscene_active:
		return
	if not _core_mechanics_tutorial_queue.is_empty():
		var tutorial_data: Dictionary = _core_mechanics_tutorial_queue.pop_front() as Dictionary
		_core_mechanics_tutorial_history.append(tutorial_data)
		_core_mechanics_tutorial_history_index = _core_mechanics_tutorial_history.size() - 1
		_show_core_mechanics_tutorial(tutorial_data)
		return
	if global.tutorial_boss_phases_pending:
		global.tutorial_boss_phases_pending = false
		_show_boss_phases_tutorial()
		return
	if global.tutorial_electro_slime_pending:
		global.tutorial_electro_slime_pending = false
		_show_electro_slime_attack_tutorial()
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

func _show_electro_slime_attack_tutorial() -> void:
	_show_tutorial_prompt(
		_tutorial_copy("ELECTRO SLIME — BREAK THE SHELL\n\nStand in the green ring segment, face the slime and attack. Hits from outside the green segment do no damage. After the shell breaks, watch for its dash every 15 seconds.", "ELEKTRO-SCHLEIM — ZERBRICH DIE PANZERUNG\n\nStehe im grünen Ringsegment, schaue den Schleim an und greife an. Treffer außerhalb des grünen Segments machen keinen Schaden. Nach dem Panzerbruch kommt alle 15 Sekunden ein Dash."),
		Callable(),
		ELECTRO_SLIME_TUTORIAL_IMAGE
	)

func _show_boss_phases_tutorial() -> void:
	_show_tutorial_prompt("", Callable(), BOSS_PHASES_TUTORIAL_IMAGE, true)

func _show_tutorial_prompt(text: String, on_close: Callable = Callable(), tutorial_image: Texture2D = null, image_only: bool = false, is_core_mechanics: bool = false) -> void:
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
	_tutorial_prompt_showing_image = tutorial_image != null
	_tutorial_prompt_image_only = image_only
	_tutorial_prompt_is_core_mechanics = is_core_mechanics
	if _tutorial_prompt_image != null:
		_tutorial_prompt_image.texture = tutorial_image
		_tutorial_prompt_image.visible = _tutorial_prompt_showing_image
	if _tutorial_prompt_label != null:
		_tutorial_prompt_label.visible = not _tutorial_prompt_image_only
	_on_viewport_resized()
	_tutorial_prompt_label.text = _tutorial_prompt_base_text
	_tutorial_prompt_layer.visible = true
	_tutorial_prompt_active = true
	if is_core_mechanics and global.has_method("set_menu_music_candidates"):
		global.set_menu_music_candidates(SCREENSHOT_TUTORIAL_MUSIC_PATHS, SCREENSHOT_TUTORIAL_MUSIC_VOLUME_DB, 10.0)
	if _tutorial_prompt_delay_timer != null:
		_tutorial_prompt_delay_timer.start()
	get_tree().paused = true

func _on_tutorial_prompt_delay_timeout() -> void:
	if not _tutorial_prompt_active:
		return
	_tutorial_prompt_can_close = true
	if _tutorial_prompt_label != null and not _tutorial_prompt_image_only:
		var dismiss_hint := _tutorial_copy("Tap or press any key...", "Tippe oder drücke eine beliebige Taste...")
		if _tutorial_prompt_is_core_mechanics:
			dismiss_hint = _tutorial_copy("Swipe right for next • Swipe left for previous", "Wische rechts zum nächsten Bild • links zurück")
		_tutorial_prompt_label.text = _tutorial_prompt_base_text + "\n\n" + dismiss_hint

func _dismiss_tutorial_prompt() -> void:
	if not _tutorial_prompt_active:
		return
	_tutorial_prompt_active = false
	if global.has_method("clear_menu_music"):
		global.clear_menu_music()
	_tutorial_prompt_can_close = false
	_tutorial_prompt_base_text = ""
	_tutorial_prompt_showing_image = false
	_tutorial_prompt_image_only = false
	_tutorial_prompt_is_core_mechanics = false
	_tutorial_swipe_tracking = false
	if _tutorial_prompt_image != null:
		_tutorial_prompt_image.visible = false
		_tutorial_prompt_image.texture = null
	if _tutorial_prompt_label != null:
		_tutorial_prompt_label.visible = true
	_on_viewport_resized()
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
	_refresh_mouse_mode()
	call_deferred("_consume_queued_tutorial_prompt")

func skip_all_tutorial_prompts() -> void:
	if global.has_method("clear_tutorial_text_queue"):
		global.clear_tutorial_text_queue()
	_core_mechanics_tutorial_queue.clear()
	_core_mechanics_tutorial_history.clear()
	_core_mechanics_tutorial_history_index = -1
	if _tutorial_prompt_active:
		_tutorial_prompt_active = false
		if global.has_method("clear_menu_music"):
			global.clear_menu_music()
		_tutorial_prompt_can_close = false
		_tutorial_prompt_base_text = ""
		_tutorial_prompt_showing_image = false
		_tutorial_prompt_image_only = false
		_tutorial_prompt_is_core_mechanics = false
		_tutorial_swipe_tracking = false
		if _tutorial_prompt_image != null:
			_tutorial_prompt_image.visible = false
			_tutorial_prompt_image.texture = null
		if _tutorial_prompt_label != null:
			_tutorial_prompt_label.visible = true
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
		_ensure_spirit_collection_defaults()
		_grant_named_starter_accessories_if_needed()
		ensure_min_level(STARTING_PLAYER_LEVEL)
		_apply_inventory_equip_bonuses()
		_brightness_value = 50.0
		_apply_master_volume_value(100.0, false)
		_apply_brightness_overlay()
		current_health = current_max_health
		current_stamina = _get_effective_stamina_max()
		current_intelligence = _get_core_intelligence_value()
		current_mana = _get_effective_max_mana()
		_deer_cook_finish_at = -1.0
		return

	_apply_saved_action_bindings(state.get("action_bindings", {}))
	player_class_id = String(state.get("class_id", global.class_id))
	global.class_id = player_class_id
	_restore_spirit_collection(state)
	_tank_aura_active = bool(state.get("tank_aura_active", false))
	_brightness_value = float(state.get("brightness_value", 50.0))
	_master_volume_value = float(state.get("master_volume_value", 100.0))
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
	_apply_master_volume_value(_master_volume_value, false)
	_set_fullscreen_enabled(bool(state.get("fullscreen_enabled", false)), false)

	level = int(state.get("level", level))
	current_xp = int(state.get("current_xp", 0))
	xp_to_next_level = int(state.get("xp_to_next_level", base_xp_to_next_level))
	dungeon_level = clampi(int(state.get("dungeon_level", dungeon_level)), 1, DUNGEON_LEVEL_MAX)
	dungeon_xp = maxf(0.0, float(state.get("dungeon_xp", 0.0)))
	dungeon_xp_to_next_level = float(state.get("dungeon_xp_to_next_level", _get_dungeon_level_xp_requirement(dungeon_level)))
	dungeon_enemy_capacity_level = clampi(int(state.get("dungeon_enemy_capacity_level", 0)), 0, DUNGEON_ENEMY_CAPACITY_MAX_LEVEL)
	if dungeon_level >= DUNGEON_LEVEL_MAX:
		dungeon_xp = 0.0
		dungeon_xp_to_next_level = 0.0
	elif dungeon_xp_to_next_level <= 0.0:
		dungeon_xp_to_next_level = _get_dungeon_level_xp_requirement(dungeon_level)
	_eye_of_the_one_awarded = bool(state.get("eye_of_the_one_awarded", false))
	skill_xp = int(state.get("skill_xp", 0))
	rebirth_count = int(state.get("rebirth_count", 0))
	high_level_rebirth_count = int(state.get("high_level_rebirth_count", 0))
	lucky_roll_bad_luck_streak = clampi(int(state.get("lucky_roll_bad_luck_streak", 0)), 0, 10)
	fishing_successful_catches = maxi(0, int(state.get("fishing_successful_catches", 0)))
	fishing_treasure_misses = clampi(int(state.get("fishing_treasure_misses", 0)), 0, 24)
	fishing_legendary_misses = clampi(int(state.get("fishing_legendary_misses", 0)), 0, 99)
	fishing_level = clampi(int(state.get("fishing_level", 1)), 1, FISHING_PROGRESSION.MAX_LEVEL)
	fishing_xp = clampi(int(state.get("fishing_xp", 0)), 0, FISHING_PROGRESSION.xp_required(fishing_level) - 1) if fishing_level < FISHING_PROGRESSION.MAX_LEVEL else 0
	active_fishing_bait_id = String(state.get("active_fishing_bait_id", ""))
	humble_king_unlocked = bool(state.get("humble_king_unlocked", false))
	creator_support_bonus_claimed = bool(state.get("creator_support_bonus_claimed", false))
	starter_ultra_roll_claimed = bool(state.get("starter_ultra_roll_claimed", false))
	unholy_upgrade_levels.clear()
	var saved_unholy_upgrade_levels: Variant = state.get("unholy_upgrade_levels", {})
	if saved_unholy_upgrade_levels is Dictionary:
		for rune_id_variant in WITHER_RUNE_IDS:
			var rune_id := String(rune_id_variant)
			unholy_upgrade_levels[rune_id] = maxi(0, int((saved_unholy_upgrade_levels as Dictionary).get(rune_id, 0)))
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
	karma = clampi(int(state.get("karma", KARMA_DEFAULT)), KARMA_MIN, KARMA_MAX)
	core_stage = clampi(int(state.get("core_stage", 0)), 0, MAX_CORE_STAGE)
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
	_dungeon_accessory_run_active = bool(state.get("dungeon_accessory_run_active", false))
	_dungeon_pre_run_equipped_items.clear()
	var saved_dungeon_pre_run_equipped: Variant = state.get("dungeon_pre_run_equipped_items", {})
	if saved_dungeon_pre_run_equipped is Dictionary:
		_dungeon_pre_run_equipped_items = (saved_dungeon_pre_run_equipped as Dictionary).duplicate(true)
	_dungeon_run_earned_accessory_ids.clear()
	var saved_dungeon_earned_accessories: Variant = state.get("dungeon_run_earned_accessory_ids", [])
	if saved_dungeon_earned_accessories is Array:
		for item_id_variant in saved_dungeon_earned_accessories as Array:
			var item_id := String(item_id_variant)
			if DUNGEON_RUN_ACCESSORY_IDS.has(item_id) or WITHER_RUNE_IDS.has(item_id):
				_dungeon_run_earned_accessory_ids.append(item_id)
	_pet_collection.clear()
	var saved_pets: Variant = state.get("pet_collection", {})
	if saved_pets is Dictionary:
		for pet_key in (saved_pets as Dictionary).keys():
			var pet_id := String(pet_key)
			var pet_payload: Variant = (saved_pets as Dictionary).get(pet_key, {})
			if pet_payload is Dictionary:
				_pet_collection[pet_id] = (pet_payload as Dictionary).duplicate(true)
	_equipped_pet_id = String(state.get("equipped_pet_id", ""))
	_migrate_legacy_pet_ids()
	_deer_tame_armed = false
	_armed_tame_item_id = String(state.get("armed_tame_item_id", ""))
	if _armed_tame_item_id.is_empty() and bool(state.get("deer_tame_armed", false)) and _has_inventory_item(TAME_DEER_ITEM_ID):
		_armed_tame_item_id = TAME_DEER_ITEM_ID
	match _armed_tame_item_id:
		TAME_DEER_ITEM_ID:
			_armed_tame_target_kind = &"deer"
			_armed_tame_radius = TAME_RING_RADIUS_DEER
		TAME_FOX_ITEM_ID:
			_armed_tame_target_kind = &"fox"
			_armed_tame_radius = TAME_RING_RADIUS_FOX
		TURKEY_TAMER_ITEM_ID:
			_armed_tame_target_kind = &"turkey"
			_armed_tame_radius = TAME_RING_RADIUS_TURKEY
		_:
			_armed_tame_item_id = ""
			_armed_tame_target_kind = &""
			_armed_tame_radius = 0.0
	_sync_armed_tame_state_after_inventory_change()
	_system_coins = maxi(0, int(state.get("system_coins", 0)))
	_system_xp_overdrive_owned = bool(state.get("system_xp_overdrive_owned", false))
	_system_better_stats_level = clampi(int(state.get("system_better_stats_level", 0)), 0, SYSTEM_BETTER_STATS_MAX_LEVEL)
	var saved_system_quest: Variant = state.get("system_active_quest", {})
	_system_active_quest = {}
	if saved_system_quest is Dictionary:
		_system_active_quest = (saved_system_quest as Dictionary).duplicate(true)
		_migrate_saved_quest_to_necron_page()
	_system_quest_claim_ready = bool(state.get("system_quest_claim_ready", false))
	var saved_system_quest_remaining := maxf(0.0, float(state.get("system_quest_remaining", 0.0)))
	_system_quest_finish_at = (Time.get_ticks_msec() / 1000.0) + saved_system_quest_remaining if saved_system_quest_remaining > 0.0 else -1.0
	var saved_wither_rng_target := String(state.get("wither_rng_target_id", _wither_rng_target_id))
	if WITHER_RUNE_IDS.has(saved_wither_rng_target):
		_wither_rng_target_id = saved_wither_rng_target
	var saved_rift_rng_target := String(state.get("rift_rng_target_id", _rift_rng_target_id))
	if RIFT_RNG_ITEM_IDS.has(saved_rift_rng_target):
		_rift_rng_target_id = saved_rift_rng_target
	var saved_wither_rng_progress: Variant = state.get("wither_rng_progress", {})
	if saved_wither_rng_progress is Dictionary:
		for rune_id_variant in WITHER_RUNE_IDS:
			var rune_id := String(rune_id_variant)
			_wither_rng_progress[rune_id] = int((saved_wither_rng_progress as Dictionary).get(rune_id, _wither_rng_progress.get(rune_id, 0)))
	var saved_rift_rng_progress: Variant = state.get("rift_rng_progress", {})
	if saved_rift_rng_progress is Dictionary:
		for rift_item_id_variant in RIFT_RNG_ITEM_IDS:
			var rift_item_id := String(rift_item_id_variant)
			_rift_rng_progress[rift_item_id] = int((saved_rift_rng_progress as Dictionary).get(rift_item_id, _rift_rng_progress.get(rift_item_id, 0)))
	_grant_named_starter_accessories_if_needed()
	ensure_min_level(STARTING_PLAYER_LEVEL)
	_ensure_system_quest_state()
	_apply_inventory_equip_bonuses()
	_ensure_valid_wither_rng_target()
	_ensure_valid_rift_rng_target()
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
	_ensure_eye_of_the_one_unlock()
	if global.in_rimuru_trial:
		# Trial ignores normal level progression, but keeps skill-tree investments.
		level = 1
		current_xp = 0
		xp_to_next_level = base_xp_to_next_level
		_recalculate_stats(false)
		_refresh_skill_derived_stats()
	current_health = clampi(int(state.get("current_health", current_max_health)), 1, current_max_health)
	current_stamina = clampf(float(state.get("current_stamina", _get_effective_stamina_max())), 0.0, _get_effective_stamina_max())
	current_mana = clampf(float(state.get("current_mana", _get_effective_max_mana())), 0.0, _get_effective_max_mana())
	var saved_deer_cook_remaining := maxf(0.0, float(state.get("deer_cook_remaining", 0.0)))
	_deer_cook_finish_at = (Time.get_ticks_msec() / 1000.0) + saved_deer_cook_remaining if saved_deer_cook_remaining > 0.0 else -1.0
	_deer_cook_batch_count = maxi(0, int(state.get("deer_cook_batch_count", 0)))
	if _deer_cook_finish_at > 0.0 and _deer_cook_batch_count <= 0:
		_deer_cook_batch_count = 1
	_update_level_label()

func _save_persistent_state() -> void:
	if _disable_save_for_tests:
		return
	var state_to_save := {
		"level": level,
		"current_xp": current_xp,
		"xp_to_next_level": xp_to_next_level,
		"dungeon_level": dungeon_level,
		"dungeon_xp": dungeon_xp,
		"dungeon_xp_to_next_level": dungeon_xp_to_next_level,
		"dungeon_enemy_capacity_level": dungeon_enemy_capacity_level,
		"eye_of_the_one_awarded": _eye_of_the_one_awarded,
		"current_health": current_health,
		"current_stamina": current_stamina,
		"current_mana": current_mana,
		"deer_cook_remaining": _get_deer_cook_remaining(),
		"deer_cook_batch_count": _deer_cook_batch_count if _deer_cook_finish_at > 0.0 else 0,
		"deer_tame_armed": _deer_tame_armed and _has_inventory_item(TAME_DEER_ITEM_ID),
		"armed_tame_item_id": _armed_tame_item_id if (_armed_tame_item_id == TURKEY_TAMER_ITEM_ID or _has_inventory_item(_armed_tame_item_id)) else "",
		"system_coins": _system_coins,
		"system_xp_overdrive_owned": _system_xp_overdrive_owned,
		"system_better_stats_level": _system_better_stats_level,
		"system_active_quest": _system_active_quest,
		"system_quest_claim_ready": _system_quest_claim_ready,
		"system_quest_remaining": _get_system_quest_remaining(),
			"class_id": player_class_id,
			"tank_aura_active": _tank_aura_active,
			"master_volume_value": _master_volume_value,
			"gamertag": global.gamertag,
			"skill_xp": skill_xp,
		"rebirth_count": rebirth_count,
		"high_level_rebirth_count": high_level_rebirth_count,
		"lucky_roll_bad_luck_streak": lucky_roll_bad_luck_streak,
		"fishing_successful_catches": fishing_successful_catches,
		"fishing_treasure_misses": fishing_treasure_misses,
		"fishing_legendary_misses": fishing_legendary_misses,
		"fishing_level": fishing_level,
		"fishing_xp": fishing_xp,
		"active_fishing_bait_id": active_fishing_bait_id,
		"humble_king_unlocked": humble_king_unlocked,
		"creator_support_bonus_claimed": creator_support_bonus_claimed,
		"starter_ultra_roll_claimed": starter_ultra_roll_claimed,
		"unholy_upgrade_levels": unholy_upgrade_levels,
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
		"karma": karma,
		"core_stage": core_stage,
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
		"dungeon_accessory_run_active": _dungeon_accessory_run_active,
		"dungeon_pre_run_equipped_items": _dungeon_pre_run_equipped_items,
		"dungeon_run_earned_accessory_ids": _dungeon_run_earned_accessory_ids,
		"collected_spirit_ids": _collected_spirit_ids,
		"pet_collection": _pet_collection,
		"equipped_pet_id": _equipped_pet_id,
		"wither_rng_target_id": _wither_rng_target_id,
		"wither_rng_progress": _wither_rng_progress,
		"rift_rng_target_id": _rift_rng_target_id,
		"rift_rng_progress": _rift_rng_progress,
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

func _update_time_displays(delta: float) -> void:
	if delta <= 0.0:
		return
	_time_display_accumulator += delta
	var whole_seconds := int(floor(_time_display_accumulator))
	if whole_seconds <= 0:
		return
	_time_display_accumulator -= float(whole_seconds)
	global.add_play_time_seconds(whole_seconds)
	_update_clock_label()

func _update_clock_label() -> void:
	if _clock_label == null:
		return
	var world_hour := float(global.get_world_clock_hour())
	var hour_value := int(floor(world_hour)) % 24
	var minute_value := int(floor(fposmod(world_hour * 60.0, 60.0)))
	_clock_label.text = "%02d:%02d" % [
		hour_value,
		minute_value,
	]
	if _is_rift_scene_active():
		var rift_time_text := "INFINITE" if global.is_rift_debug_mode() else _format_rift_timer(global.get_rift_remaining_seconds())
		_rift_timer_label.text = "FOGGY  %s" % rift_time_text
		_rift_timer_label.visible = true
	else:
		_rift_timer_label.text = ""
		_rift_timer_label.visible = false
	_update_level_label()

func _is_rift_scene_active() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var scene_path := String(scene.scene_file_path).to_lower()
	return scene_path.find("rift_(path_2)") != -1 or scene_path.find("rift_boss_realm_") != -1

func _format_rift_timer(total_seconds: int) -> String:
	var safe_seconds := maxi(0, total_seconds)
	var minutes := safe_seconds / 60
	var seconds := safe_seconds % 60
	return "%02d:%02d" % [minutes, seconds]

func _get_dungeon_rank_name(level_value: int) -> String:
	var clamped_level := clampi(level_value, 1, DUNGEON_LEVEL_MAX)
	if clamped_level <= 10:
		return "Easy"
	if clamped_level <= 20:
		return "Medium"
	if clamped_level <= 35:
		return "Medium Hard"
	if clamped_level <= 45:
		return "Hard"
	return "Impossible"

func _get_dungeon_level_xp_requirement(level_value: int) -> float:
	var clamped_level := clampi(level_value, 1, DUNGEON_LEVEL_MAX)
	if clamped_level >= DUNGEON_LEVEL_MAX:
		return 0.0
	if clamped_level < 10:
		return 180.0 + (pow(float(clamped_level), 1.9) * 120.0)
	if clamped_level < 20:
		return 2200.0 * pow(1.68, float(clamped_level - 10))
	if clamped_level < 35:
		return 180000.0 * pow(1.95, float(clamped_level - 20))
	if clamped_level < 45:
		return 2800000000.0 * pow(2.65, float(clamped_level - 35))
	return 40000000000000.0 * pow(18.0, float(clamped_level - 45))

func _get_dungeon_floor_xp_reward(floor_value: int, from_autoclear: bool = false) -> float:
	var safe_floor := float(maxi(1, floor_value))
	var reward := 90.0 + (pow(safe_floor, 1.7) * 28.0)
	if safe_floor >= 20.0:
		reward += pow(safe_floor - 19.0, 2.0) * 45.0
	if safe_floor >= 35.0:
		reward += pow(safe_floor - 34.0, 2.2) * 120.0
	if from_autoclear:
		reward *= 0.22
	return reward

func _get_dungeon_rng_bonus() -> int:
	return maxi(0, dungeon_level * DUNGEON_RNG_BONUS_PER_LEVEL)

func _get_dungeon_attack_multiplier() -> float:
	if not _is_dungeon_scene_active():
		return 1.0
	return 1.0 + (float(dungeon_level) * DUNGEON_DAMAGE_BONUS_PER_LEVEL)

func _format_large_value(value: float) -> String:
	var abs_value := absf(value)
	if abs_value < 1000000.0:
		return str(int(round(value)))
	if abs_value < 1000000000000000.0:
		var suffixes := ["K", "M", "B", "T"]
		var scaled := value
		var suffix_index := -1
		while absf(scaled) >= 1000.0 and suffix_index < suffixes.size() - 1:
			scaled /= 1000.0
			suffix_index += 1
		return "%.2f%s" % [scaled, suffixes[maxi(0, suffix_index)]]
	return "%.2e" % value

func _ensure_eye_of_the_one_unlock() -> bool:
	if dungeon_level < DUNGEON_LEVEL_MAX:
		return false
	if _eye_of_the_one_awarded or _has_inventory_item(DOMAIN_ORB_ITEM_ID):
		_eye_of_the_one_awarded = true
		return false
	_eye_of_the_one_awarded = true
	add_inventory_loot(DOMAIN_ORB_ITEM_ID, 1, false, {
		"showcase": true,
		"subtitle": "DUNGEON LEVEL 50",
	})
	return true

func add_dungeon_xp(amount: float) -> Dictionary:
	var result := {
		"gained": maxf(0.0, amount),
		"levels_gained": 0,
		"unlocked_eye": false,
	}
	if amount <= 0.0 or dungeon_level >= DUNGEON_LEVEL_MAX:
		return result
	dungeon_xp += amount
	while dungeon_level < DUNGEON_LEVEL_MAX and dungeon_xp >= dungeon_xp_to_next_level:
		dungeon_xp -= dungeon_xp_to_next_level
		dungeon_level += 1
		result["levels_gained"] = int(result.get("levels_gained", 0)) + 1
		dungeon_xp_to_next_level = 0.0 if dungeon_level >= DUNGEON_LEVEL_MAX else _get_dungeon_level_xp_requirement(dungeon_level)
	if dungeon_level >= DUNGEON_LEVEL_MAX:
		dungeon_level = DUNGEON_LEVEL_MAX
		dungeon_xp = 0.0
		dungeon_xp_to_next_level = 0.0
	if int(result.get("levels_gained", 0)) > 0:
		result["unlocked_eye"] = _ensure_eye_of_the_one_unlock()
		_refresh_dynamic_combat_context(true)
		_save_persistent_state()
	return result

func begin_dungeon_accessory_run() -> void:
	if _dungeon_accessory_run_active:
		return
	_dungeon_accessory_run_active = true
	_dungeon_pre_run_equipped_items = equipped_items.duplicate(true)
	_dungeon_run_earned_accessory_ids.clear()
	_auto_equip_owned_accessories()
	_apply_inventory_equip_bonuses()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()
	if _feedback_label != null:
		_feedback_label.text = "Dungeon run: all accessories equipped"

func end_dungeon_accessory_run() -> void:
	if not _dungeon_accessory_run_active:
		return
	equipped_items = _dungeon_pre_run_equipped_items.duplicate(true)
	_dungeon_accessory_run_active = false
	_dungeon_pre_run_equipped_items.clear()
	_dungeon_run_earned_accessory_ids.clear()
	_auto_equip_owned_accessories()
	_apply_inventory_equip_bonuses()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()

func restore_safe_dungeon_entrance_loadout() -> void:
	# The entrance is a safe equipment area. This also repairs a stale run state
	# from an interrupted iOS scene change before the inventory is shown.
	if _dungeon_accessory_run_active:
		end_dungeon_accessory_run()
	_grant_named_starter_accessories_if_needed()
	_auto_equip_owned_accessories()
	_apply_inventory_equip_bonuses()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()

func _can_use_accessory_in_dungeon_run(item_id: String) -> bool:
	return not item_id.is_empty()

func _is_dungeon_run_equipment(item_id: String) -> bool:
	return DUNGEON_RUN_ACCESSORY_IDS.has(item_id) or WITHER_RUNE_IDS.has(item_id)

func _get_dungeon_floor_reward_accessory_id(floor_value: int) -> String:
	var safe_floor := maxi(1, floor_value)
	if safe_floor % DUNGEON_UNHOLY_REWARD_INTERVAL == 0:
		var unclaimed_runes: Array[String] = []
		for rune_id_variant in WITHER_RUNE_IDS:
			var rune_id := String(rune_id_variant)
			if not _has_inventory_item(rune_id):
				unclaimed_runes.append(rune_id)
		if not unclaimed_runes.is_empty():
			return unclaimed_runes[_floor_reward_rng.randi_range(0, unclaimed_runes.size() - 1)]
	var unearned_accessories: Array[String] = []
	for accessory_id_variant in DUNGEON_RUN_ACCESSORY_IDS:
		var accessory_id := String(accessory_id_variant)
		if not _dungeon_run_earned_accessory_ids.has(accessory_id):
			unearned_accessories.append(accessory_id)
	var reward_pool := unearned_accessories if not unearned_accessories.is_empty() else DUNGEON_RUN_ACCESSORY_IDS
	return String(reward_pool[_floor_reward_rng.randi_range(0, reward_pool.size() - 1)])

func _equip_dungeon_reward_accessory(item_id: String) -> void:
	var item := _get_inventory_item_template(item_id)
	if item.is_empty() or not bool(item.get("equippable", false)):
		return
	var slot := String(item.get("equip_slot", ""))
	if slot.is_empty():
		return
	equipped_items[slot] = item_id
	_apply_inventory_equip_bonuses()
	_refresh_skill_derived_stats()
	_update_hud_stats()

func _get_dungeon_accessory_upgrade_cost(rarity_tier: int) -> int:
	return DUNGEON_AUTO_ACCESSORY_UPGRADE_BASE_COST * maxi(1, rarity_tier + 1)

func _try_auto_upgrade_owned_accessory_with_coins() -> String:
	var selected_index := -1
	var selected_tier := ACCESSORY_RARITY_NAMES.size()
	for index in range(inventory_items.size()):
		var item := inventory_items[index]
		if not _is_accessory_item(item) or int(item.get("count", 0)) <= 0:
			continue
		var rarity_tier := int(item.get("accessory_rarity_tier", 0))
		if rarity_tier >= ACCESSORY_RARITY_NAMES.size() - 1 or rarity_tier >= selected_tier:
			continue
		selected_index = index
		selected_tier = rarity_tier
	if selected_index < 0:
		return ""
	var upgrade_cost := _get_dungeon_accessory_upgrade_cost(selected_tier)
	if not spend_coins(upgrade_cost):
		return ""
	var selected_item := inventory_items[selected_index]
	selected_item["accessory_rarity_tier"] = selected_tier + 1
	selected_item = _recalculate_accessory_item_stats(selected_item)
	inventory_items[selected_index] = selected_item
	_auto_equip_owned_accessories()
	_apply_inventory_equip_bonuses()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()
	return "%s → %s" % [
		String(selected_item.get("name", "Accessory")),
		_get_accessory_rarity_name(int(selected_item.get("accessory_rarity_tier", 0)))
	]

func grant_dungeon_floor_clear_reward(floor_value: int, from_autoclear: bool = false) -> void:
	_grant_wither_rng_progress(floor_value, 0.01 if from_autoclear else 1.0)
	var dungeon_xp_gain := _get_dungeon_floor_xp_reward(floor_value, from_autoclear)
	var dungeon_progress := add_dungeon_xp(dungeon_xp_gain)
	var coin_reward := DUNGEON_FLOOR_COIN_BASE + (maxi(1, floor_value) * DUNGEON_FLOOR_COIN_PER_FLOOR)
	if from_autoclear:
		coin_reward = maxi(1, int(round(float(coin_reward) * 0.5)))
	add_coins(coin_reward)
	var automatic_upgrade := _try_auto_upgrade_owned_accessory_with_coins()
	var reward := _roll_dungeon_floor_clear_reward(floor_value)
	reward["floor"] = maxi(1, floor_value)
	if _feedback_label != null:
		var feedback := "Floor %d cleared | +%d Coins | DXP +%s | Game of Mysteries awaits" % [floor_value, coin_reward, _format_large_value(dungeon_xp_gain)]
		if not automatic_upgrade.is_empty():
			feedback += " | Auto-upgraded: %s" % automatic_upgrade
		if int(dungeon_progress.get("levels_gained", 0)) > 0:
			feedback += " | DLV %d (%s)" % [dungeon_level, _get_dungeon_rank_name(dungeon_level)]
		if bool(dungeon_progress.get("unlocked_eye", false)):
			feedback += " | The eye of the ONE awakened"
		_feedback_label.text = feedback
	_play_floor_reward_roll(reward)

func _roll_dungeon_floor_clear_reward(floor_value: int) -> Dictionary:
	var outcome := _roll_game_of_mysteries_outcome()
	if outcome == GameOfMysteriesOutcome.NO_MATCH:
		return {
			"item_id": "",
			"amount": 0,
			"text": "NO BONUS DROP",
			"subtitle": "NO MATCH  •  COINS + DXP COLLECTED",
			"color": Color(0.62, 0.68, 0.72, 1.0),
			"outcome": outcome,
		}
	var reward_id := BANANA_RANG_ID if outcome == GameOfMysteriesOutcome.ULTRA_RARE else _get_dungeon_floor_reward_accessory_id(floor_value)
	var reward_item := _get_inventory_item_template(reward_id)
	var is_unholy := WITHER_RUNE_IDS.has(reward_id)
	var reward_amount := 1
	if outcome == GameOfMysteriesOutcome.FOUR_OF_A_KIND:
		reward_amount = 2
	elif outcome == GameOfMysteriesOutcome.ULTRA_RARE:
		reward_amount = 3
	return {
		"item_id": reward_id,
		"amount": reward_amount,
		"text": String(reward_item.get("name", "Accessory")),
		"subtitle": _get_game_of_mysteries_outcome_subtitle(outcome, is_unholy, floor_value),
		"color": _get_reward_item_accent_color(reward_item),
		"outcome": outcome,
	}

func _roll_game_of_mysteries_outcome() -> GameOfMysteriesOutcome:
	var roll := _floor_reward_rng.randf()
	if roll < GAME_OF_MYSTERIES_ULTRA_RARE_CHANCE:
		return GameOfMysteriesOutcome.ULTRA_RARE
	roll -= GAME_OF_MYSTERIES_ULTRA_RARE_CHANCE
	if roll < GAME_OF_MYSTERIES_FOUR_OF_A_KIND_CHANCE:
		return GameOfMysteriesOutcome.FOUR_OF_A_KIND
	roll -= GAME_OF_MYSTERIES_FOUR_OF_A_KIND_CHANCE
	if roll < GAME_OF_MYSTERIES_THREE_OF_A_KIND_CHANCE:
		return GameOfMysteriesOutcome.THREE_OF_A_KIND
	roll -= GAME_OF_MYSTERIES_THREE_OF_A_KIND_CHANCE
	if roll < GAME_OF_MYSTERIES_TWO_OF_A_KIND_CHANCE:
		return GameOfMysteriesOutcome.TWO_OF_A_KIND
	roll -= GAME_OF_MYSTERIES_TWO_OF_A_KIND_CHANCE
	if roll < GAME_OF_MYSTERIES_NO_MATCH_CHANCE:
		return GameOfMysteriesOutcome.NO_MATCH
	return GameOfMysteriesOutcome.NO_MATCH

func _roll_special_drop_outcome() -> int:
	var roll := _floor_reward_rng.randf()
	if roll < SPECIAL_DROP_ULTRA_RARE_CHANCE:
		return GameOfMysteriesOutcome.ULTRA_RARE
	roll -= SPECIAL_DROP_ULTRA_RARE_CHANCE
	if roll < SPECIAL_DROP_FOUR_OF_A_KIND_CHANCE:
		return GameOfMysteriesOutcome.FOUR_OF_A_KIND
	return GameOfMysteriesOutcome.THREE_OF_A_KIND

func _roll_mystery_loot_outcome() -> GameOfMysteriesOutcome:
	var roll := _floor_reward_rng.randf()
	if roll < MYSTERY_LOOT_COIN_SPECIAL_CHANCE:
		return GameOfMysteriesOutcome.COIN_SPECIAL
	roll -= MYSTERY_LOOT_COIN_SPECIAL_CHANCE
	if roll < MYSTERY_LOOT_ULTRA_RARE_CHANCE:
		return GameOfMysteriesOutcome.ULTRA_RARE
	roll -= MYSTERY_LOOT_ULTRA_RARE_CHANCE
	if roll < MYSTERY_LOOT_FOUR_OF_A_KIND_CHANCE:
		return GameOfMysteriesOutcome.FOUR_OF_A_KIND
	roll -= MYSTERY_LOOT_FOUR_OF_A_KIND_CHANCE
	if roll < MYSTERY_LOOT_THREE_OF_A_KIND_CHANCE:
		return GameOfMysteriesOutcome.THREE_OF_A_KIND
	roll -= MYSTERY_LOOT_THREE_OF_A_KIND_CHANCE
	if roll < MYSTERY_LOOT_TWO_OF_A_KIND_CHANCE:
		return GameOfMysteriesOutcome.TWO_OF_A_KIND
	# The public weights total 100%; this only protects against floating-point
	# edge cases at exactly 1.0.
	return GameOfMysteriesOutcome.TWO_OF_A_KIND

func _get_mystery_loot_accessory_id() -> String:
	if DUNGEON_RUN_ACCESSORY_IDS.is_empty():
		return ""
	return String(DUNGEON_RUN_ACCESSORY_IDS[_floor_reward_rng.randi_range(0, DUNGEON_RUN_ACCESSORY_IDS.size() - 1)])

func _get_mystery_ultra_loot_id() -> String:
	var unowned_runes: Array[String] = []
	for rune_id_variant in WITHER_RUNE_IDS:
		var rune_id := String(rune_id_variant)
		if not _has_inventory_item(rune_id):
			unowned_runes.append(rune_id)
	var pool := unowned_runes if not unowned_runes.is_empty() else WITHER_RUNE_IDS
	return String(pool[_floor_reward_rng.randi_range(0, pool.size() - 1)])

func _build_mystery_loot_reward(outcome: GameOfMysteriesOutcome) -> Dictionary:
	if outcome == GameOfMysteriesOutcome.COIN_SPECIAL:
		var upgrade_target := _get_unholy_upgrade_target()
		if not upgrade_target.is_empty():
			var upgrade_level := _upgrade_unholy_rune_once(upgrade_target)
			return {
				"floor": 0,
				"item_id": upgrade_target,
				"amount": 0,
				"text": "COIN SPECIAL",
				"subtitle": "UNHOLY UPGRADED  •  %s Lv %d  •  +8%% POWER" % [String(_get_inventory_item_template(upgrade_target).get("name", "Unholy")), upgrade_level],
				"color": Color(1.0, 0.78, 0.24, 1.0),
				"outcome": outcome,
				"already_granted": true,
				"unholy_upgrade": true,
			}
		# A new player cannot lose the 0.01% result: their first Coin Special
		# becomes an Unholy unlock, and later specials upgrade it.
		var first_unholy_id := _get_mystery_ultra_loot_id()
		var first_unholy_item := _get_inventory_item_template(first_unholy_id)
		return {
			"floor": 0,
			"item_id": first_unholy_id,
			"amount": 1,
			"text": String(first_unholy_item.get("name", "Unholy Rune")),
			"subtitle": "COIN SPECIAL  •  UNHOLY UNLOCKED",
			"color": Color(1.0, 0.78, 0.24, 1.0),
			"outcome": outcome,
		}
	var reward_id := BANANA_RANG_ID if outcome == GameOfMysteriesOutcome.ULTRA_RARE else _get_mystery_loot_accessory_id()
	var reward_item := _get_inventory_item_template(reward_id)
	var reward_amount := 1
	if outcome == GameOfMysteriesOutcome.THREE_OF_A_KIND:
		reward_amount = 2
	elif outcome == GameOfMysteriesOutcome.FOUR_OF_A_KIND:
		reward_amount = 3
	return {
		"floor": 0,
		"item_id": reward_id,
		"amount": reward_amount,
		"text": String(reward_item.get("name", "Mystery Loot")),
		"subtitle": _get_mystery_loot_subtitle(outcome),
		"color": _get_reward_item_accent_color(reward_item),
		"outcome": outcome,
	}

func _get_mystery_loot_subtitle(outcome: GameOfMysteriesOutcome) -> String:
	match outcome:
		GameOfMysteriesOutcome.ULTRA_RARE:
			return "MYSTERY LOOT  •  ULTRA LOOT  •  5%"
		GameOfMysteriesOutcome.FOUR_OF_A_KIND:
			return "MYSTERY LOOT  •  FOUR OF A KIND  •  25%"
		GameOfMysteriesOutcome.THREE_OF_A_KIND:
			return "MYSTERY LOOT  •  THREE OF A KIND  •  55%"
		_:
			return "MYSTERY LOOT  •  TWO OF A KIND  •  14.99%"

## Call this only from a completed, receipt-verified StoreKit purchase.
func grant_special_drop_after_verified_purchase() -> Dictionary:
	var outcome := _roll_special_drop_outcome()
	var reward_id := BANANA_RANG_ID if outcome == GameOfMysteriesOutcome.ULTRA_RARE else _get_dungeon_floor_reward_accessory_id(1)
	var reward_item := _get_inventory_item_template(reward_id)
	var reward_amount := 1
	if outcome == GameOfMysteriesOutcome.FOUR_OF_A_KIND:
		reward_amount = 2
	elif outcome == GameOfMysteriesOutcome.ULTRA_RARE:
		reward_amount = 3
	var reward := {
		"floor": 0,
		"item_id": reward_id,
		"amount": reward_amount,
		"text": String(reward_item.get("name", "Special Drop")),
		"subtitle": _get_special_drop_subtitle(outcome),
		"color": _get_reward_item_accent_color(reward_item),
		"outcome": outcome,
		"already_granted": true,
	}
	_grant_lucky_roll_item_reward(reward)
	_play_floor_reward_roll(reward)
	return reward

func _get_special_drop_subtitle(outcome: int) -> String:
	match outcome:
		GameOfMysteriesOutcome.ULTRA_RARE:
			return "SPECIAL DROP  •  ULTRA RARE  •  FIFTH CARD  •  TRIPLE DROP"
		GameOfMysteriesOutcome.FOUR_OF_A_KIND:
			return "SPECIAL DROP  •  FOUR OF A KIND  •  DOUBLE DROP"
		_:
			return "SPECIAL DROP  •  THREE OF A KIND"

func _get_game_of_mysteries_outcome_subtitle(outcome: GameOfMysteriesOutcome, is_unholy: bool, floor_value: int) -> String:
	var source := "UNHOLY FLOOR %d" % maxi(1, floor_value) if is_unholy else "DUNGEON ACCESSORY"
	match outcome:
		GameOfMysteriesOutcome.TWO_OF_A_KIND:
			return "TWO OF A KIND  •  %s" % source
		GameOfMysteriesOutcome.THREE_OF_A_KIND:
			return "THREE OF A KIND  •  %s" % source
		GameOfMysteriesOutcome.FOUR_OF_A_KIND:
			return "FOUR OF A KIND  •  DOUBLE DROP"
		GameOfMysteriesOutcome.ULTRA_RARE:
			return "ULTRA RARE  •  FIFTH CARD  •  TRIPLE DROP"
		_:
			return source

func _play_floor_reward_roll(reward: Dictionary) -> void:
	_queue_floor_reward_overlay({
		"kind": "floor_roll",
		"reward": reward.duplicate(true),
	})

func _run_floor_reward_roll(reward: Dictionary) -> void:
	_floor_reward_roll_active = true
	if _floor_reward_overlay == null or _floor_reward_label == null or _floor_reward_subtitle == null:
		_floor_reward_roll_active = false
		return
	_begin_floor_reward_pause()
	_floor_reward_overlay.visible = true
	_floor_reward_overlay.color = Color(0.0, 0.0, 0.0, 0.20)
	if _floor_reward_card != null:
		_floor_reward_card.visible = false
	if _floor_reward_gambling_panel != null:
		_floor_reward_gambling_panel.visible = true
		_floor_reward_gambling_panel.modulate = Color.WHITE
	if _floor_reward_gambling_machine != null:
		_floor_reward_gambling_machine.scale = Vector2(0.72, 0.72)
		_floor_reward_gambling_machine.modulate = Color(1.0, 1.0, 1.0, 0.0)
		var entrance_tween := _create_floor_reward_tween()
		entrance_tween.tween_property(_floor_reward_gambling_machine, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		entrance_tween.parallel().tween_property(_floor_reward_gambling_machine, "modulate:a", 1.0, 0.16)
		await entrance_tween.finished
	var outcome: int = int(reward.get("outcome", GameOfMysteriesOutcome.NO_MATCH))
	_set_floor_reward_gambling_card_count(_get_game_of_mysteries_card_count(outcome))
	var reveal_context := "COIN ROLL  •  GAME OF MYSTERIES" if int(reward.get("floor", 0)) <= 0 else "FLOOR %d  •  GAME OF MYSTERIES" % int(reward.get("floor", 1))
	if bool(reward.get("starter_ultra", false)):
		reveal_context = "STARTER GIFT  •  100% ULTRA  •  5 OF A KIND"
	if _floor_reward_gambling_title != null:
		_floor_reward_gambling_title.text = reveal_context
	_show_floor_reward_card_backs()
	_floor_reward_subtitle.visible = false
	_floor_reward_subtitle.text = reveal_context
	var winner_symbol := _get_floor_reward_gambling_winner_symbol(reward)
	var has_bonus_drop := outcome != GameOfMysteriesOutcome.NO_MATCH
	var bad_luck := outcome == GameOfMysteriesOutcome.NO_MATCH
	var card_symbols := _get_floor_reward_card_symbols(winner_symbol, outcome)
	var has_golden_joker: bool = card_symbols.size() == FLOOR_GAMBLING_MAX_CARD_COUNT and int(card_symbols.back()) == FLOOR_GAMBLING_GOLDEN_JOKER_SYMBOL
	if _floor_reward_gambling_title != null:
		_floor_reward_gambling_title.text = "CARDS FROM THE FOG"
	await _animate_floor_reward_card_deal(has_golden_joker)
	if _floor_reward_gambling_title != null:
		_floor_reward_gambling_title.text = "SHUFFLING THE FOG"
	await _animate_floor_reward_card_shuffle()
	if _floor_reward_gambling_title != null:
		_floor_reward_gambling_title.text = "REVEALING CARDS"
	if _floor_reward_gambling_panel != null:
		var regular_card_count := FLOOR_GAMBLING_SYMBOL_COUNT if has_golden_joker else _floor_reward_gambling_visible_card_count
		for slot_index in range(regular_card_count):
			await _lock_floor_reward_gambling_reel(slot_index, card_symbols[slot_index], has_bonus_drop)
		if has_golden_joker:
			if _floor_reward_gambling_title != null:
				_floor_reward_gambling_title.text = "GOLDEN JOKER DESCENDS"
			await _animate_golden_joker_drop()
		_apply_floor_reward_gambling_result_style(outcome)
		var reveal_pitch := 1.55 if outcome == GameOfMysteriesOutcome.COIN_SPECIAL else (1.48 if outcome == GameOfMysteriesOutcome.ULTRA_RARE else (1.42 if outcome == GameOfMysteriesOutcome.FOUR_OF_A_KIND else (1.18 if has_bonus_drop else 0.70)))
		_play_floor_reward_roll_sound(reveal_pitch, -1.5 if has_bonus_drop else -5.5, true)
		if has_golden_joker:
			await _animate_golden_joker_finale()
		else:
			await get_tree().create_timer(0.42, true).timeout
		_floor_reward_gambling_panel.visible = false
	if has_bonus_drop and not bool(reward.get("already_granted", false)):
		_grant_lucky_roll_item_reward(reward)
	var humble_king_just_unlocked := _register_lucky_roll_result(bad_luck)
	if _floor_reward_card != null:
		_floor_reward_card.visible = true
	_floor_reward_subtitle.visible = true
	_floor_reward_subtitle.add_theme_font_size_override("font_size", 22)
	if humble_king_just_unlocked:
		_set_floor_reward_visual(
			"HUMBLE KING UNLOCKED",
			"10 BAD LUCKS IN A ROW  •  ALL COOLDOWNS -10%",
			Color(0.70, 0.88, 1.0, 1.0)
		)
	elif bad_luck:
		_set_floor_reward_visual(
			"NO MATCH",
			"COINS + DXP COLLECTED  •  STREAK %d / 10" % lucky_roll_bad_luck_streak,
			Color(0.78, 0.58, 0.92, 1.0)
		)
	elif has_bonus_drop:
		var showcase_data := _get_floor_reward_item_showcase_data(reward)
		showcase_data["upgraded"] = bool(reward.get("unholy_upgrade", false))
		showcase_data["full_description"] = true
		_set_floor_reward_item_visual(showcase_data)
	else:
		_set_floor_reward_visual(
			"NO BONUS DROP",
			"COINS + DXP COLLECTED",
			Color(0.66, 0.72, 0.78, 1.0)
		)
	if _floor_reward_card != null:
		_floor_reward_card.custom_minimum_size = Vector2(700.0, 250.0) if has_bonus_drop else Vector2(500.0, 0.0)
	if has_bonus_drop and _floor_reward_fanfare_player != null:
		_duck_music_for_special_audio(_floor_reward_fanfare_player.stream)
		_floor_reward_fanfare_player.play()
	else:
		_play_floor_reward_roll_sound(1.0, -6.0, true)
	_floor_reward_overlay.color = Color(0.0, 0.0, 0.0, 0.20)
	var show_tween := _create_floor_reward_tween()
	show_tween.tween_property(_floor_reward_card, "scale", Vector2(1.05, 1.05), 0.12).from(Vector2(0.84, 0.84))
	show_tween.parallel().tween_property(_floor_reward_card, "modulate:a", 1.0, 0.12).from(0.0)
	await show_tween.finished
	if has_bonus_drop and _floor_reward_continue_button != null:
		if _floor_reward_safety_timer != null:
			_floor_reward_safety_timer.stop()
		_floor_reward_continue_button.visible = true
		_floor_reward_continue_button.grab_focus()
		await _floor_reward_continue_button.pressed
	else:
		await get_tree().create_timer(1.05, true).timeout
	if _floor_reward_continue_button != null:
		_floor_reward_continue_button.visible = false
	var hide_tween := _create_floor_reward_tween()
	hide_tween.tween_property(_floor_reward_overlay, "color:a", 0.0, 0.22)
	hide_tween.parallel().tween_property(_floor_reward_card, "modulate:a", 0.0, 0.22)
	hide_tween.parallel().tween_property(_floor_reward_subtitle, "modulate:a", 0.0, 0.22)
	await hide_tween.finished
	_reset_floor_reward_visual_state()

func _grant_lucky_roll_item_reward(reward: Dictionary) -> void:
	var reward_id := String(reward.get("item_id", ""))
	var reward_amount := int(reward.get("amount", 0))
	if reward_amount <= 0 or reward_id.is_empty():
		return
	add_inventory_loot(reward_id, reward_amount, false)
	if _is_dungeon_run_equipment(reward_id):
		if not _dungeon_run_earned_accessory_ids.has(reward_id):
			_dungeon_run_earned_accessory_ids.append(reward_id)
		_equip_dungeon_reward_accessory(reward_id)

func _register_lucky_roll_result(bad_luck: bool) -> bool:
	if not bad_luck:
		lucky_roll_bad_luck_streak = 0
		_save_persistent_state()
		return false
	lucky_roll_bad_luck_streak = mini(10, lucky_roll_bad_luck_streak + 1)
	var just_unlocked := lucky_roll_bad_luck_streak >= 10 and not humble_king_unlocked
	if just_unlocked:
		humble_king_unlocked = true
	if _feedback_label != null:
		_feedback_label.text = "HUMBLE KING: all cooldowns -10%" if just_unlocked else "Bad Luck — perfect line missed (%d/10)" % lucky_roll_bad_luck_streak
	_save_persistent_state()
	return just_unlocked

func _get_floor_reward_preview_rewards(floor_value: int) -> Array[Dictionary]:
	var preview_rewards: Array[Dictionary] = [
		{"text": "SLIME GEL", "subtitle": "COMMON", "color": FLOOR_REWARD_GEL_COLOR},
		{"text": "SLIME CORE", "subtitle": "RARE", "color": FLOOR_REWARD_CORE_COLOR},
		{"text": "ACCESSORY UPGRADER", "subtitle": "ULTRA RARE", "color": FLOOR_REWARD_UPGRADER_COLOR},
	]
	if floor_value <= 50:
		return preview_rewards
	for rune_id_variant in WITHER_RUNE_IDS:
		var rune_id := String(rune_id_variant)
		if _has_inventory_item(rune_id):
			continue
		var rune_item := _get_inventory_item_template(rune_id)
		if rune_item.is_empty():
			continue
		preview_rewards.append({
			"item": rune_item,
			"amount": 1,
			"subtitle": "UNHOLY RNG DROP",
			"color": _get_reward_item_accent_color(rune_item),
		})
	return preview_rewards

func _set_floor_reward_gambling_symbols(symbol_seed: int, lock_reels: bool = false) -> void:
	if _floor_reward_gambling_slots.is_empty():
		return
	for slot_index in range(_floor_reward_gambling_visible_card_count):
		var symbol_index := symbol_seed if lock_reels else symbol_seed + slot_index
		_floor_reward_gambling_slots[slot_index].texture = _get_floor_reward_gambling_symbol_texture(symbol_index)

func _set_floor_reward_gambling_card_count(card_count: int) -> void:
	_floor_reward_gambling_visible_card_count = clampi(card_count, FLOOR_GAMBLING_SYMBOL_COUNT, FLOOR_GAMBLING_MAX_CARD_COUNT)
	for slot_index in range(_floor_reward_gambling_slot_panels.size()):
		_floor_reward_gambling_slot_panels[slot_index].visible = slot_index < _floor_reward_gambling_visible_card_count

func _show_floor_reward_card_backs() -> void:
	for slot_index in range(_floor_reward_gambling_visible_card_count):
		var slot_panel := _floor_reward_gambling_slot_panels[slot_index]
		slot_panel.scale = Vector2.ONE
		slot_panel.rotation = 0.0
		var golden_joker_light := slot_panel.get_node_or_null("GoldenJokerLight") as Control
		if golden_joker_light != null:
			golden_joker_light.visible = false
		if slot_index < _floor_reward_gambling_card_backs.size() and not _floor_reward_gambling_card_back_frames.is_empty():
			var card_back := _floor_reward_gambling_card_backs[slot_index]
			card_back.texture = _floor_reward_gambling_card_back_frames[wrapi(slot_index, 0, _floor_reward_gambling_card_back_frames.size())]
			card_back.visible = true
		if slot_index < _floor_reward_gambling_slots.size():
			_floor_reward_gambling_slots[slot_index].visible = false

func _animate_floor_reward_card_deal(has_golden_joker: bool) -> void:
	if _floor_reward_gambling_slot_panels.size() < FLOOR_GAMBLING_SYMBOL_COUNT:
		return
	if has_golden_joker and _floor_reward_gambling_slot_panels.size() >= FLOOR_GAMBLING_MAX_CARD_COUNT:
		_floor_reward_gambling_slot_panels[FLOOR_GAMBLING_MAX_CARD_COUNT - 1].visible = false
	await get_tree().process_frame
	for slot_index in range(FLOOR_GAMBLING_SYMBOL_COUNT):
		var slot_panel := _floor_reward_gambling_slot_panels[slot_index]
		var landing_position := slot_panel.position
		var horizontal_offset := -42.0 + (float(slot_index) * 28.0)
		slot_panel.position = landing_position + Vector2(horizontal_offset, -360.0 - (float(slot_index % 2) * 34.0))
		slot_panel.scale = Vector2(0.70, 0.70)
		slot_panel.rotation = -0.20 + (float(slot_index) * 0.13)
		slot_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
		slot_panel.z_index = 30 + slot_index
		var drop_tween := _create_floor_reward_tween()
		drop_tween.tween_property(slot_panel, "modulate:a", 1.0, 0.08)
		drop_tween.parallel().tween_property(slot_panel, "position", landing_position, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		drop_tween.parallel().tween_property(slot_panel, "rotation", 0.0, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		drop_tween.parallel().tween_property(slot_panel, "scale", Vector2(1.07, 1.07), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		drop_tween.tween_property(slot_panel, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_play_floor_reward_roll_sound(0.82 + (float(slot_index) * 0.06), -10.0)
		await get_tree().create_timer(0.09, true).timeout
	await get_tree().create_timer(0.56, true).timeout

func _animate_floor_reward_card_shuffle() -> void:
	if _floor_reward_gambling_slot_panels.size() < FLOOR_GAMBLING_SYMBOL_COUNT:
		return
	var landing_positions: Array[Vector2] = []
	for slot_index in range(FLOOR_GAMBLING_SYMBOL_COUNT):
		landing_positions.append(_floor_reward_gambling_slot_panels[slot_index].position)
	var shuffle_order := [2, 0, 3, 1]
	for slot_index in range(FLOOR_GAMBLING_SYMBOL_COUNT):
		var slot_panel := _floor_reward_gambling_slot_panels[slot_index]
		var shuffle_tween := _create_floor_reward_tween()
		shuffle_tween.tween_property(slot_panel, "position", landing_positions[shuffle_order[slot_index]] + Vector2(0.0, -24.0), 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		shuffle_tween.parallel().tween_property(slot_panel, "rotation", (-0.18 if slot_index % 2 == 0 else 0.18), 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		shuffle_tween.parallel().tween_property(slot_panel, "scale", Vector2(0.91, 0.91), 0.30)
	_play_floor_reward_roll_sound(1.08, -7.0)
	await get_tree().create_timer(0.34, true).timeout
	for slot_index in range(FLOOR_GAMBLING_SYMBOL_COUNT):
		var slot_panel := _floor_reward_gambling_slot_panels[slot_index]
		var lift_tween := _create_floor_reward_tween()
		lift_tween.tween_property(slot_panel, "position", landing_positions[slot_index] + Vector2(0.0, -190.0), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		lift_tween.parallel().tween_property(slot_panel, "rotation", -0.28 + (float(slot_index) * 0.18), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		lift_tween.parallel().tween_property(slot_panel, "scale", Vector2(0.78, 0.78), 0.34)
	_play_floor_reward_roll_sound(1.23, -6.5)
	await get_tree().create_timer(0.38, true).timeout
	for slot_index in range(FLOOR_GAMBLING_SYMBOL_COUNT):
		var slot_panel := _floor_reward_gambling_slot_panels[slot_index]
		var land_tween := _create_floor_reward_tween()
		land_tween.tween_property(slot_panel, "position", landing_positions[slot_index], 0.46).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		land_tween.parallel().tween_property(slot_panel, "rotation", 0.0, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		land_tween.parallel().tween_property(slot_panel, "scale", Vector2.ONE, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		land_tween.tween_callback(func() -> void: slot_panel.z_index = 0)
	_play_floor_reward_roll_sound(1.34, -5.5)
	await get_tree().create_timer(0.52, true).timeout

func _animate_golden_joker_drop() -> void:
	var golden_index := FLOOR_GAMBLING_MAX_CARD_COUNT - 1
	if golden_index >= _floor_reward_gambling_slot_panels.size() or golden_index >= _floor_reward_gambling_slots.size() or golden_index >= _floor_reward_gambling_card_backs.size():
		return
	var slot_panel := _floor_reward_gambling_slot_panels[golden_index]
	var card_back := _floor_reward_gambling_card_backs[golden_index]
	var card_face := _floor_reward_gambling_slots[golden_index]
	slot_panel.visible = true
	card_back.visible = false
	card_face.texture = GOLDEN_JOKER_CARD
	card_face.visible = true
	await get_tree().process_frame
	var landing_position := slot_panel.position
	slot_panel.position = landing_position + Vector2(0.0, -440.0)
	slot_panel.scale = Vector2(0.66, 0.66)
	slot_panel.rotation = 0.16
	slot_panel.modulate = Color(1.0, 0.90, 0.34, 0.0)
	slot_panel.z_index = 40
	_play_floor_reward_roll_sound(1.60, -2.5)
	var drop_tween := _create_floor_reward_tween()
	drop_tween.tween_property(slot_panel, "modulate:a", 1.0, 0.10)
	drop_tween.parallel().tween_property(slot_panel, "position", landing_position, 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop_tween.parallel().tween_property(slot_panel, "rotation", 0.0, 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	drop_tween.parallel().tween_property(slot_panel, "scale", Vector2(1.16, 1.16), 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop_tween.tween_property(slot_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await drop_tween.finished
	_play_golden_joker_reveal_light(slot_panel)
	slot_panel.z_index = 0

func _animate_golden_joker_finale() -> void:
	var golden_index := FLOOR_GAMBLING_MAX_CARD_COUNT - 1
	if golden_index >= _floor_reward_gambling_slot_panels.size():
		return
	var slot_panel := _floor_reward_gambling_slot_panels[golden_index]
	var golden_joker_light := slot_panel.get_node_or_null("GoldenJokerLight") as Control
	await get_tree().create_timer(0.48, true).timeout
	_play_floor_reward_roll_sound(1.72, -3.0)
	var finale_tween := _create_floor_reward_tween()
	finale_tween.tween_property(slot_panel, "scale", Vector2(1.20, 1.20), 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	finale_tween.parallel().tween_property(slot_panel, "modulate", Color(1.55, 1.32, 0.66, 1.0), 0.36)
	if golden_joker_light != null:
		finale_tween.parallel().tween_property(golden_joker_light, "scale", Vector2(1.32, 1.32), 0.36)
	finale_tween.tween_property(slot_panel, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	finale_tween.parallel().tween_property(slot_panel, "modulate", Color(1.38, 1.12, 0.42, 1.0), 0.48)
	if golden_joker_light != null:
		finale_tween.parallel().tween_property(golden_joker_light, "scale", Vector2.ONE, 0.48)
	await finale_tween.finished
	await get_tree().create_timer(0.55, true).timeout

func _pulse_floor_reward_gambling_slots(step: int) -> void:
	for slot_index in range(_floor_reward_gambling_visible_card_count):
		var slot_panel := _floor_reward_gambling_slot_panels[slot_index]
		var is_active := slot_index == wrapi(step, 0, _floor_reward_gambling_slot_panels.size())
		slot_panel.modulate = Color(0.68, 1.22, 1.30, 1.0) if is_active else Color(0.82, 0.90, 1.0, 1.0)
		if slot_index < _floor_reward_gambling_card_backs.size() and not _floor_reward_gambling_card_back_frames.is_empty():
			_floor_reward_gambling_card_backs[slot_index].texture = _floor_reward_gambling_card_back_frames[wrapi(step + slot_index, 0, _floor_reward_gambling_card_back_frames.size())]

func _lock_floor_reward_gambling_reel(slot_index: int, symbol_index: int, has_bonus_drop: bool) -> void:
	if slot_index < 0 or slot_index >= _floor_reward_gambling_slot_panels.size() or slot_index >= _floor_reward_gambling_slots.size() or slot_index >= _floor_reward_gambling_card_backs.size():
		return
	var slot_panel := _floor_reward_gambling_slot_panels[slot_index]
	var card_back := _floor_reward_gambling_card_backs[slot_index]
	var card_face := _floor_reward_gambling_slots[slot_index]
	slot_panel.scale = Vector2.ONE
	var is_golden_joker := symbol_index == FLOOR_GAMBLING_GOLDEN_JOKER_SYMBOL
	card_face.texture = GOLDEN_JOKER_CARD if is_golden_joker else _get_floor_reward_gambling_symbol_texture(symbol_index)
	card_face.visible = false
	card_back.visible = true
	slot_panel.modulate = Color(1.36, 1.12, 0.40, 1.0) if is_golden_joker else (Color(0.64, 1.30, 1.18, 1.0) if has_bonus_drop else Color(0.76, 0.82, 0.98, 1.0))
	_play_floor_reward_roll_sound(1.04 + (float(slot_index) * 0.05), -6.0)
	var lock_tween := _create_floor_reward_tween()
	lock_tween.tween_property(slot_panel, "scale:x", 0.06, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await lock_tween.finished
	card_back.visible = false
	card_face.visible = true
	if is_golden_joker:
		_play_golden_joker_reveal_light(slot_panel)
	var reveal_tween := _create_floor_reward_tween()
	reveal_tween.tween_property(slot_panel, "scale:x", 1.10, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	reveal_tween.tween_property(slot_panel, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await reveal_tween.finished

func _play_golden_joker_reveal_light(slot_panel: PanelContainer) -> void:
	var golden_joker_light := slot_panel.get_node_or_null("GoldenJokerLight") as Control
	if golden_joker_light == null:
		return
	golden_joker_light.visible = true
	golden_joker_light.pivot_offset = golden_joker_light.size * 0.5
	golden_joker_light.modulate = Color(1.0, 0.92, 0.42, 0.0)
	golden_joker_light.scale = Vector2(0.48, 0.48)
	var light_tween := _create_floor_reward_tween()
	light_tween.tween_property(golden_joker_light, "modulate:a", 1.0, 0.10).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	light_tween.parallel().tween_property(golden_joker_light, "scale", Vector2(1.24, 1.24), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	light_tween.tween_property(golden_joker_light, "modulate:a", 0.78, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	light_tween.parallel().tween_property(golden_joker_light, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _apply_floor_reward_gambling_result_style(outcome: int) -> void:
	var has_bonus_drop := outcome != GameOfMysteriesOutcome.NO_MATCH
	var four_of_a_kind := outcome == GameOfMysteriesOutcome.FOUR_OF_A_KIND
	var ultra_rare := outcome == GameOfMysteriesOutcome.ULTRA_RARE or outcome == GameOfMysteriesOutcome.COIN_SPECIAL
	for slot_index in range(_floor_reward_gambling_slot_panels.size()):
		var slot_panel := _floor_reward_gambling_slot_panels[slot_index]
		var card_face := _floor_reward_gambling_slots[slot_index] if slot_index < _floor_reward_gambling_slots.size() else null
		var is_golden_joker := card_face != null and card_face.texture == GOLDEN_JOKER_CARD
		slot_panel.scale = Vector2.ONE
		slot_panel.modulate = Color(1.38, 1.12, 0.42, 1.0) if is_golden_joker else (Color(1.16, 0.90, 1.42, 1.0) if ultra_rare else (Color(0.94, 1.38, 1.22, 1.0) if four_of_a_kind else (Color(0.66, 1.32, 1.20, 1.0) if has_bonus_drop else Color(0.76, 0.82, 0.98, 1.0))))
	if _floor_reward_gambling_title != null:
		match outcome:
			GameOfMysteriesOutcome.COIN_SPECIAL:
				_floor_reward_gambling_title.text = "COIN SPECIAL!  •  UNHOLY POWER!"
			GameOfMysteriesOutcome.ULTRA_RARE:
				_floor_reward_gambling_title.text = "ULTRA RARE!  •  GOLDEN JOKER!"
			GameOfMysteriesOutcome.FOUR_OF_A_KIND:
				_floor_reward_gambling_title.text = "FOUR OF A KIND!"
			GameOfMysteriesOutcome.THREE_OF_A_KIND:
				_floor_reward_gambling_title.text = "THREE OF A KIND!"
			GameOfMysteriesOutcome.TWO_OF_A_KIND:
				_floor_reward_gambling_title.text = "TWO OF A KIND!"
			_:
				_floor_reward_gambling_title.text = "NO MATCH"
	if _floor_reward_gambling_machine != null:
		_floor_reward_gambling_machine.modulate = Color.WHITE if has_bonus_drop else Color(0.76, 0.84, 1.0, 1.0)
		var win_tween := _create_floor_reward_tween()
		var result_scale := Vector2(1.09, 1.09) if ultra_rare else (Vector2(1.065, 1.065) if has_bonus_drop else Vector2(0.965, 0.965))
		win_tween.tween_property(_floor_reward_gambling_machine, "scale", result_scale, 0.10).from(Vector2(0.96, 0.96))
		win_tween.tween_property(_floor_reward_gambling_machine, "scale", Vector2.ONE, 0.16)

func _spin_floor_reward_gambling_symbols(_spin_amount: float, duration: float) -> void:
	if _floor_reward_gambling_slot_panels.is_empty():
		return
	var reel_duration := maxf(0.04, duration * 0.72)
	for slot_index in range(_floor_reward_gambling_slot_panels.size()):
		var slot_panel := _floor_reward_gambling_slot_panels[slot_index]
		slot_panel.scale = Vector2.ONE
		slot_panel.rotation = 0.0
		var reel_tween := _create_floor_reward_tween()
		reel_tween.tween_interval(float(slot_index) * 0.018)
		reel_tween.tween_property(slot_panel, "rotation", -0.055 if slot_index % 2 == 0 else 0.055, reel_duration * 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		reel_tween.tween_property(slot_panel, "rotation", 0.0, reel_duration * 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(duration + 0.08, true).timeout

func _begin_floor_reward_pause() -> void:
	if get_tree().paused:
		return
	_floor_reward_paused_game = true
	get_tree().paused = true
	_start_floor_reward_safety_timer()

func _start_floor_reward_safety_timer() -> void:
	if _floor_reward_safety_timer == null:
		_floor_reward_safety_timer = Timer.new()
		_floor_reward_safety_timer.one_shot = true
		_floor_reward_safety_timer.process_mode = Node.PROCESS_MODE_ALWAYS
		_floor_reward_safety_timer.timeout.connect(_on_floor_reward_safety_timeout)
		add_child(_floor_reward_safety_timer)
	_floor_reward_safety_timer.start(FLOOR_REWARD_SAFETY_TIMEOUT_SECONDS)

func _on_floor_reward_safety_timeout() -> void:
	if not _floor_reward_roll_active:
		return
	_reset_floor_reward_visual_state()
	if _feedback_label != null:
		_feedback_label.text = "Reward reveal skipped — rewards were kept."

func _resume_after_floor_reward() -> void:
	if _floor_reward_safety_timer != null:
		_floor_reward_safety_timer.stop()
	if not _floor_reward_paused_game:
		return
	_floor_reward_paused_game = false
	get_tree().paused = false

func _create_floor_reward_tween() -> Tween:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	return tween

func _get_floor_reward_gambling_symbol_texture(symbol_index: int) -> Texture2D:
	if symbol_index == FLOOR_GAMBLING_GOLDEN_JOKER_SYMBOL:
		return GOLDEN_JOKER_CARD
	if _floor_reward_gambling_textures.is_empty():
		for frame_index in range(FLOOR_GAMBLING_SYMBOL_COUNT):
			var symbol_texture := AtlasTexture.new()
			symbol_texture.atlas = FLOOR_GAMBLING_SYMBOLS
			symbol_texture.region = Rect2(Vector2(float(frame_index), 0.0) * FLOOR_GAMBLING_SYMBOL_SIZE, FLOOR_GAMBLING_SYMBOL_SIZE)
			_floor_reward_gambling_textures.append(symbol_texture)
	return _floor_reward_gambling_textures[wrapi(symbol_index, 0, _floor_reward_gambling_textures.size())]

func _get_floor_reward_gambling_winner_symbol(reward: Dictionary) -> int:
	var item_id := String(reward.get("item_id", ""))
	if WITHER_RUNE_IDS.has(item_id):
		return 3
	var item := _get_inventory_item_template(item_id)
	var rarity_tier := int(item.get("accessory_rarity_tier", 0))
	return clampi(rarity_tier, 0, FLOOR_GAMBLING_SYMBOL_COUNT - 1)

func _get_game_of_mysteries_card_count(outcome: int) -> int:
	return FLOOR_GAMBLING_MAX_CARD_COUNT if outcome == GameOfMysteriesOutcome.ULTRA_RARE or outcome == GameOfMysteriesOutcome.COIN_SPECIAL else FLOOR_GAMBLING_SYMBOL_COUNT

func _get_floor_reward_card_symbols(winner_symbol: int, outcome: int) -> Array[int]:
	var symbols: Array[int] = []
	if outcome == GameOfMysteriesOutcome.ULTRA_RARE or outcome == GameOfMysteriesOutcome.COIN_SPECIAL:
		# The rare five-card reveal always reserves its last slot for the
		# supplied golden Joker instead of showing a fifth ordinary copy.
		for card_index in range(FLOOR_GAMBLING_MAX_CARD_COUNT):
			symbols.append(FLOOR_GAMBLING_GOLDEN_JOKER_SYMBOL if card_index == FLOOR_GAMBLING_MAX_CARD_COUNT - 1 else winner_symbol)
		return symbols
	if outcome == GameOfMysteriesOutcome.FOUR_OF_A_KIND:
		for _card_index in range(FLOOR_GAMBLING_SYMBOL_COUNT):
			symbols.append(winner_symbol)
		return symbols
	if outcome == GameOfMysteriesOutcome.THREE_OF_A_KIND:
		var odd_card_index := _floor_reward_rng.randi_range(0, FLOOR_GAMBLING_SYMBOL_COUNT - 1)
		var odd_symbol := winner_symbol + _floor_reward_rng.randi_range(1, FLOOR_GAMBLING_SYMBOL_COUNT - 1)
		for card_index in range(FLOOR_GAMBLING_SYMBOL_COUNT):
			symbols.append(odd_symbol if card_index == odd_card_index else winner_symbol)
		return symbols
	if outcome == GameOfMysteriesOutcome.TWO_OF_A_KIND:
		symbols.append(winner_symbol)
		symbols.append(winner_symbol)
		for offset in range(1, 3):
			symbols.append(wrapi(winner_symbol + offset, 0, FLOOR_GAMBLING_SYMBOL_COUNT))
		symbols.shuffle()
		return symbols
	# No match: every base symbol appears exactly once.
	for symbol_index in range(FLOOR_GAMBLING_SYMBOL_COUNT):
		symbols.append(symbol_index)
	symbols.shuffle()
	return symbols

func _play_floor_reward_roll_sound(pitch: float = 1.0, volume: float = -6.0, duck_music: bool = false) -> void:
	if _floor_reward_sound_player == null or _floor_reward_sound_player.stream == null:
		return
	_floor_reward_sound_player.stop()
	_floor_reward_sound_player.pitch_scale = pitch
	_floor_reward_sound_player.volume_db = volume
	if duck_music:
		_duck_music_for_special_audio(_floor_reward_sound_player.stream, pitch)
	_floor_reward_sound_player.play()

func _duck_music_for_special_audio(stream: AudioStream, pitch_scale: float = 1.0) -> void:
	if stream == null or global == null or not global.has_method("duck_music_for_special_sound"):
		return
	var duration := stream.get_length() / maxf(absf(pitch_scale), 0.05) + 0.12
	global.duck_music_for_special_sound(duration, 10.0)


func _play_sword_slash_sound() -> void:
	if _sword_slash_sound_player == null or _sword_slash_sound_player.stream == null:
		return
	_sword_slash_sound_player.pitch_scale = randf_range(0.94, 1.06)
	_sword_slash_sound_player.play()

func _set_floor_reward_visual(text_value: String, subtitle_value: String, text_color: Color) -> void:
	if _floor_reward_label == null or _floor_reward_subtitle == null or _floor_reward_card == null:
		return
	_apply_floor_reward_card_style(text_color, false)
	if _floor_reward_icon_panel != null:
		_floor_reward_icon_panel.visible = false
	if _floor_reward_description != null:
		_floor_reward_description.text = ""
	if _floor_reward_description_scroll != null:
		_floor_reward_description_scroll.visible = false
	_floor_reward_label.text = text_value
	_floor_reward_label.modulate = text_color
	_floor_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_floor_reward_label.scale = Vector2.ONE
	_floor_reward_subtitle.text = subtitle_value
	_floor_reward_subtitle.modulate = Color(0.97, 0.92, 0.74, 0.96)

func _get_floor_reward_item_showcase_data(reward: Dictionary) -> Dictionary:
	var item_id := String(reward.get("item_id", ""))
	var item := _get_inventory_item_template(item_id)
	if item.is_empty():
		item = {
			"id": item_id,
			"name": String(reward.get("text", "Reward")),
			"description": "",
		}
	return {
		"item": item,
		"amount": int(reward.get("amount", 1)),
		"subtitle": String(reward.get("subtitle", "FLOOR CLEAR")),
		"color": reward.get("color", _get_reward_item_accent_color(item)) as Color,
	}

func _set_floor_reward_item_visual(data: Dictionary) -> void:
	if _floor_reward_label == null or _floor_reward_subtitle == null or _floor_reward_card == null:
		return
	var item := data.get("item", {}) as Dictionary
	var amount := int(data.get("amount", 1))
	var accent := data.get("color", _get_reward_item_accent_color(item)) as Color
	_apply_floor_reward_card_style(accent, true)
	_floor_reward_subtitle.text = String(data.get("subtitle", "ITEM OBTAINED"))
	_floor_reward_subtitle.modulate = Color(0.97, 0.92, 0.74, 0.96)
	_floor_reward_label.text = "%s  •  UPGRADED" % _get_item_display_name(item) if bool(data.get("upgraded", false)) else "%s x%d" % [_get_item_display_name(item), maxi(1, amount)]
	_floor_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_floor_reward_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_floor_reward_label.scale = Vector2.ONE
	if _floor_reward_icon_panel != null:
		_floor_reward_icon_panel.visible = true
	if _floor_reward_icon_label != null:
		_floor_reward_icon_label.text = _get_reward_item_symbol(item)
		_floor_reward_icon_label.modulate = accent.lightened(0.30)
	if _floor_reward_description != null:
		_floor_reward_description.text = _get_inventory_item_description(item).strip_edges() if bool(data.get("full_description", false)) else _get_reward_item_short_description(item)
		if _floor_reward_description.text.is_empty() and bool(data.get("full_description", false)):
			_floor_reward_description.text = "A rare find from beyond the fog."
	if _floor_reward_description_scroll != null:
		_floor_reward_description_scroll.visible = _floor_reward_description != null and not _floor_reward_description.text.is_empty()
		_floor_reward_description_scroll.scroll_vertical = 0

func _apply_floor_reward_card_style(accent: Color, showcase_mode: bool) -> void:
	if _floor_reward_card == null:
		return
	var clamped_accent := Color(
		clampf(accent.r, 0.0, 1.0),
		clampf(accent.g, 0.0, 1.0),
		clampf(accent.b, 0.0, 1.0),
		1.0
	)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.06, 0.09, 0.08, 0.95).lerp(clamped_accent, 0.12 if showcase_mode else 0.08)
	card_style.border_color = clamped_accent.lightened(0.24)
	card_style.set_border_width_all(2 if showcase_mode else 1)
	card_style.set_corner_radius_all(18)
	_floor_reward_card.add_theme_stylebox_override("panel", card_style)
	if _floor_reward_icon_panel != null:
		var icon_style := StyleBoxFlat.new()
		icon_style.bg_color = Color(0.10, 0.12, 0.11, 0.98).lerp(clamped_accent, 0.18)
		icon_style.border_color = clamped_accent.lightened(0.34)
		icon_style.set_border_width_all(2)
		icon_style.set_corner_radius_all(20)
		_floor_reward_icon_panel.add_theme_stylebox_override("panel", icon_style)

func _reset_floor_reward_visual_state() -> void:
	if _floor_reward_fanfare_player != null:
		_floor_reward_fanfare_player.stop()
	if _floor_reward_overlay != null:
		_floor_reward_overlay.visible = false
		_floor_reward_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	if _floor_reward_card != null:
		_floor_reward_card.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_floor_reward_card.scale = Vector2.ONE
	if _floor_reward_label != null:
		_floor_reward_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_floor_reward_label.scale = Vector2.ONE
	if _floor_reward_subtitle != null:
		_floor_reward_subtitle.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_floor_reward_subtitle.visible = true
	if _floor_reward_description != null:
		_floor_reward_description.text = ""
	if _floor_reward_description_scroll != null:
		_floor_reward_description_scroll.visible = false
	if _floor_reward_continue_button != null:
		_floor_reward_continue_button.visible = false
	if _floor_reward_icon_panel != null:
		_floor_reward_icon_panel.visible = false
	if _floor_reward_icon_label != null:
		_floor_reward_icon_label.text = ""
	if _floor_reward_gambling_panel != null:
		_floor_reward_gambling_panel.visible = false
		_floor_reward_gambling_panel.modulate = Color.WHITE
	if _floor_reward_gambling_machine != null:
		_floor_reward_gambling_machine.scale = Vector2.ONE
		_floor_reward_gambling_machine.modulate = Color.WHITE
	if _floor_reward_gambling_title != null:
		_floor_reward_gambling_title.text = "GAME OF MYSTERIES"
	for slot_panel in _floor_reward_gambling_slot_panels:
		slot_panel.scale = Vector2.ONE
		slot_panel.modulate = Color.WHITE
		slot_panel.rotation = 0.0
	if _floor_reward_card != null:
		_floor_reward_card.visible = true
		_floor_reward_card.custom_minimum_size = Vector2(500.0, 0.0)
	_resume_after_floor_reward()
	_floor_reward_roll_active = false

func _get_reward_item_short_description(item: Dictionary) -> String:
	var description := String(item.get("description", "")).strip_edges()
	if description.is_empty():
		return ""
	return description.split("\n")[0].strip_edges()

func _get_reward_item_symbol(item: Dictionary) -> String:
	var item_id := String(item.get("id", ""))
	var explicit_symbols := {
		SMALL_HEAL_POTION_ID: "H5",
		MEDIUM_HEAL_POTION_ID: "H15",
		BIG_HEAL_POTION_ID: "H25",
		"heal_potion": "H25",
		"power_tonic": "ATK",
		"accessory_upgrader": "UP",
		"dungeon_slime_gel": "GEL",
		"dungeon_slime_core": "CORE",
		"fox_pelt": "FUR",
		"turkey_drumstick": "DRUM",
		"slime_summon_ring": "RING",
		BANANA_RANG_ID: "BRNG",
		PHOENIX_WHIP_ID: "PHX",
		ANCIENT_MONSTER_RING_ID: "MON",
		"reach_charm": "RCH",
		"bronze_charm": "BRZ",
		"guardian_ring": "DEF",
		"slime_charm": "SLM",
		"gel_ring": "GRNG",
		"ooze_amulet": "OOZE",
		"swift_feather": "FAST",
		"hunter_lens": "LENS",
		"war_banner": "WAR",
		"stone_heart": "HP+",
		"ember_badge": "FIRE",
		LIFEBLOOM_PRISM_ID: "MANA",
		"eye_of_the_one": "EYE",
		"wither_shield_rune": "SHLD",
		"wither_explosion_rune": "BOOM",
		"wither_warp_rune": "WARP",
		"wither_heal_rune": "HEAL",
		"torch_small_unlock": "TORCH",
		"torch_medium_unlock": "TORCH",
		"torch_medium_big_unlock": "TORCH",
		"torch_big_unlock": "TORCH",
		"torch_dungeon_unlock": "TORCH",
	}
	if explicit_symbols.has(item_id):
		return String(explicit_symbols[item_id])
	var name_value := _get_item_display_name(item).strip_edges()
	if name_value.is_empty():
		return "ITEM"
	var words := name_value.split(" ", false)
	var initials := ""
	for word in words:
		var cleaned := word.strip_edges()
		if cleaned.is_empty():
			continue
		initials += cleaned.substr(0, 1).to_upper()
		if initials.length() >= 4:
			break
	if initials.length() >= 2:
		return initials
	return name_value.substr(0, mini(4, name_value.length())).to_upper()

func _get_reward_item_accent_color(item: Dictionary) -> Color:
	var item_id := String(item.get("id", ""))
	if _is_accessory_item(item):
		return _get_accessory_rarity_color(int(item.get("accessory_rarity_tier", 0)))
	match item_id:
		"dungeon_slime_gel":
			return FLOOR_REWARD_GEL_COLOR
		"dungeon_slime_core":
			return FLOOR_REWARD_CORE_COLOR
		"accessory_upgrader":
			return FLOOR_REWARD_UPGRADER_COLOR
		SMALL_HEAL_POTION_ID:
			return Color(0.92, 0.34, 0.34, 1.0)
		MEDIUM_HEAL_POTION_ID:
			return Color(0.96, 0.70, 0.22, 1.0)
		BIG_HEAL_POTION_ID, "heal_potion":
			return Color(0.76, 0.24, 0.24, 1.0)
		"power_tonic":
			return Color(0.82, 0.50, 0.20, 1.0)
		BANANA_RANG_ID:
			return Color(1.0, 0.78, 0.20, 1.0)
		PHOENIX_WHIP_ID:
			return Color(1.0, 0.56, 0.12, 1.0)
		"torch_small_unlock", "torch_medium_unlock", "torch_medium_big_unlock", "torch_big_unlock", "torch_dungeon_unlock":
			return Color(0.86, 0.58, 0.18, 1.0)
		_:
			return Color(0.76, 0.82, 0.78, 1.0)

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
		_enforce_fixed_menu_close_binding()
		return
	var bindings := saved_bindings as Dictionary
	var migrate_legacy_fog_keys := (
		_saved_action_is_single_key(bindings, "spin_attack", KEY_F)
		and _saved_action_is_single_key(bindings, "bracelet_power", KEY_B)
	)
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
	if migrate_legacy_fog_keys:
		for action in [&"spin_attack", &"bracelet_power"]:
			InputMap.action_erase_events(action)
			for event in _get_default_action_events(action):
				InputMap.action_add_event(action, event)
	_enforce_fixed_menu_close_binding()

func _saved_action_is_single_key(bindings: Dictionary, action: String, key: Key) -> bool:
	var entries: Variant = bindings.get(action, [])
	if not (entries is Array) or (entries as Array).size() != 1:
		return false
	var encoded: Variant = (entries as Array)[0]
	if not (encoded is Dictionary) or String((encoded as Dictionary).get("type", "")) != "key":
		return false
	var data := encoded as Dictionary
	return int(data.get("physical_keycode", 0)) == int(key) or int(data.get("keycode", 0)) == int(key)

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
	var system_multiplier := 2.0 if _system_xp_overdrive_owned else 1.0
	var scaled_amount := maxi(1, int(round(float(amount) * PLAYER_XP_GAIN_MULTIPLIER * early_level_multiplier * system_multiplier)))
	super.add_xp(scaled_amount)
	skill_xp += scaled_amount
	_increment_system_quest_progress("xp", scaled_amount)
	_add_pet_xp(scaled_amount)
	_update_level_label()
	_update_skill_tree_ui()
	_update_slayer_menu_ui()

func _add_pet_xp(amount: int) -> void:
	if amount <= 0:
		return
	for pet_id_variant in _pet_collection.keys():
		var pet_id := String(pet_id_variant)
		var pet_state := _get_pet_state(pet_id)
		if pet_state.is_empty():
			continue
		var pet_level := clampi(int(pet_state.get("level", 1)), 1, FOX_PET_LEVEL_MAX)
		if pet_level >= FOX_PET_LEVEL_MAX:
			continue
		pet_state["xp"] = maxi(0, int(pet_state.get("xp", 0))) + amount
		_set_pet_state(pet_id, pet_state)
	if _inventory_menu_open and _inventory_page == INVENTORY_PAGE_PETS:
		_update_inventory_ui()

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
	_apply_damage_payload_with_ferocity_and_get_dealt(target, payload)

func _apply_damage_payload_with_ferocity_and_get_dealt(target: Node, payload: Dictionary) -> int:
	if target == null or not is_instance_valid(target) or not target.has_method("take_damage"):
		return 0
	if not bool(payload.get("allow_ferocity", true)):
		return int(target.take_damage(payload))
	var allow_ferocity := false
	if _node_has_property(target, "current_health") and _node_has_property(target, "current_defense"):
		var target_health := int(target.get("current_health"))
		var target_defense := int(target.get("current_defense"))
		var base_damage := _coerce_combat_int(payload.get("base_damage", 1), 1)
		var mitigated := maxi(1, base_damage - target_defense)
		if bool(payload.get("is_crit", false)):
			mitigated = _scale_combat_int(mitigated, float(payload.get("crit_bonus", 1.5)), 1)
		allow_ferocity = target_health > mitigated
	var total_dealt := int(target.take_damage(payload))
	if not allow_ferocity:
		return total_dealt
	var extra_hits := _get_ferocity_extra_hits()
	if extra_hits <= 0:
		return total_dealt
	for _i in range(extra_hits):
		if target == null or not is_instance_valid(target):
			break
		if target.has_method("is_alive") and not target.is_alive():
			break
		var extra_payload := payload.duplicate(false)
		extra_payload["bypass_invulnerability"] = true
		extra_payload["knockback"] = 0.0
		total_dealt += int(target.take_damage(extra_payload))
	return total_dealt

func _get_speed_upgrade_cost() -> int:
	return _get_next_upgrade_cost()

func _get_crit_upgrade_cost() -> int:
	return _get_next_upgrade_cost()

func _get_total_purchased_nodes() -> int:
	var total := health_skill_level + attack_skill_level + defense_skill_level + speed_skill_level + crit_skill_level
	total += attack_speed_skill_level + crit_damage_skill_level + true_defense_skill_level + stamina_skill_level + regeneration_skill_level
	return total

func _get_next_upgrade_cost() -> int:
	return 10 + (_get_total_purchased_nodes() * 10)

func _get_next_core_upgrade_cost() -> int:
	if core_stage >= MAX_CORE_STAGE:
		return 0
	return int(CORE_STAGE_COSTS[core_stage])

func _get_invested_base_path_count() -> int:
	var total := 0
	for skill_id_variant in SKILL_IDS:
		if _get_skill_level(String(skill_id_variant)) > 0:
			total += 1
	return total

func _can_upgrade_skill_path(skill_id: String) -> bool:
	if _get_skill_level(skill_id) > 0:
		return true
	return _get_invested_base_path_count() < core_stage

func _get_required_core_stage_for_skill_path(skill_id: String) -> int:
	if _get_skill_level(skill_id) > 0:
		return core_stage
	return clampi(_get_invested_base_path_count() + 1, 1, MAX_CORE_STAGE)

func _get_core_path_prompt_text(stage_value: int) -> String:
	return "Choose the path you wanna upgrade and remember, with this core stage you can only upgrade %d %s" % [
		stage_value,
		"path" if stage_value == 1 else "paths"
	]

func _show_core_stage_upgrade_prompts(stage_value: int, reopen_skill_tree_after: bool) -> void:
	if _core_stage_prompt_layer == null or _core_stage_prompt_label == null:
		return
	if _skill_tree_open:
		_close_skill_tree()
	_core_stage_prompt_stage = stage_value
	_core_stage_prompt_step = 0
	_core_stage_prompt_reopen_skill_tree = reopen_skill_tree_after
	_core_stage_prompt_active = true
	_core_stage_prompt_can_advance = false
	_update_core_stage_prompt_text()
	_core_stage_prompt_layer.visible = true
	if _core_stage_prompt_delay_timer != null:
		_core_stage_prompt_delay_timer.start()
	get_tree().paused = true

func _update_core_stage_prompt_text() -> void:
	if _core_stage_prompt_label == null:
		return
	var base_text := "You've successfully reached core stage %d" % _core_stage_prompt_stage if _core_stage_prompt_step == 0 else _get_core_path_prompt_text(_core_stage_prompt_stage)
	if _core_stage_prompt_can_advance:
		base_text += "\n\nPress any key..."
	_core_stage_prompt_label.text = base_text

func _on_core_stage_prompt_delay_timeout() -> void:
	if not _core_stage_prompt_active:
		return
	_core_stage_prompt_can_advance = true
	_update_core_stage_prompt_text()

func _advance_core_stage_prompt() -> void:
	if not _core_stage_prompt_active:
		return
	if _core_stage_prompt_step == 0:
		_core_stage_prompt_step = 1
		_core_stage_prompt_can_advance = false
		_update_core_stage_prompt_text()
		if _core_stage_prompt_delay_timer != null:
			_core_stage_prompt_delay_timer.start()
		return
	_dismiss_core_stage_prompt()

func _dismiss_core_stage_prompt() -> void:
	if not _core_stage_prompt_active:
		return
	_core_stage_prompt_active = false
	_core_stage_prompt_can_advance = false
	if _core_stage_prompt_delay_timer != null:
		_core_stage_prompt_delay_timer.stop()
	if _core_stage_prompt_layer != null:
		_core_stage_prompt_layer.visible = false
	_finish_core_stage_prompt_flow(_core_stage_prompt_reopen_skill_tree)

func _finish_core_stage_prompt_flow(reopen_skill_tree_after: bool) -> void:
	get_tree().paused = false
	if reopen_skill_tree_after:
		call_deferred("_open_skill_tree")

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
	var path_gate_text := ""
	if SKILL_IDS.has(skill_id) and _get_skill_level(skill_id) <= 0 and core_stage > 0 and not _can_upgrade_skill_path(skill_id):
		path_gate_text = "\nNeeds Core Stage %d to unlock another path" % _get_required_core_stage_for_skill_path(skill_id)
	match skill_id:
		"HEALTH":
			return "%s\nCurrent: +%d%% max HP\nNext: +1%% max HP\nCost: %d Skill XP%s" % [_get_skill_display_name(skill_id), health_skill_level, cost, path_gate_text]
		"ATTACK":
			return "%s\nCurrent: +%d%% damage\nNext: +1%% damage\nCost: %d Skill XP%s" % [_get_skill_display_name(skill_id), attack_skill_level, cost, path_gate_text]
		"DEFENSE":
			var extra := "\nMaxed bonus: unlocks Lock Ability" if defense_skill_level >= SKILL_MAX_LEVEL else "\nAt max: unlocks Lock Ability"
			return "%s\nCurrent: +%d%% defense\nNext: +1%% defense\nCost: %d Skill XP%s%s" % [_get_skill_display_name(skill_id), defense_skill_level, cost, extra, path_gate_text]
		"SPEED":
			return "%s\nCurrent: +%d%% move speed\nNext: +1%% move speed\nCost: %d Skill XP%s" % [_get_skill_display_name(skill_id), speed_skill_level, cost, path_gate_text]
		"CRIT":
			return "%s\nCurrent: +%d%% crit chance\nNext: +1%% crit chance\nCost: %d Skill XP%s" % [_get_skill_display_name(skill_id), crit_skill_level, cost, path_gate_text]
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
	if core_stage >= MAX_CORE_STAGE:
		return "Core\nStage 5 / 5\nAll 5 paths are unlocked."
	var next_stage := core_stage + 1
	return "Core\nCurrent Stage: %d\nNext Stage: %d\nUnlocks %d %s\nCost: %d Skill XP" % [
		core_stage,
		next_stage,
		next_stage,
		"path" if next_stage == 1 else "paths",
		_get_next_core_upgrade_cost()
	]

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
	var previous_mana := current_mana
	var previous_mana_max := maxf(1.0, _get_effective_max_mana())
	var rebirth_multiplier := pow(1.10, float(high_level_rebirth_count))
	var level_offset := maxi(0, level - 1)
	var base_health := _clamp_positive_combat_int(float(base_max_health) + (float(health_growth) * float(level_offset)), 1)
	var base_attack_value := _clamp_positive_combat_int(float(base_attack) + (float(attack_growth) * float(level_offset)), 1)
	var base_defense_value := maxi(0, base_defense)
	var base_speed_value := base_speed
	var base_crit_value := clampf(base_crit_chance, 0.0, 1.0)
	var core_flat_bonus := 5 if core_skill_unlocked else 0
	var core_crit_bonus := 0.05 if core_skill_unlocked else 0.0
	var system_stats_ratio := float(_system_better_stats_level) * SYSTEM_BETTER_STATS_RATIO_PER_LEVEL

	var health_bonus := 1.0 + (float(health_skill_level) * 0.01) + system_stats_ratio
	var attack_bonus := 1.0 + (float(attack_skill_level) * 0.01) + system_stats_ratio
	var defense_bonus := 1.0 + (float(defense_skill_level) * 0.01) + system_stats_ratio
	health_bonus += float(_healer_external_bonuses.get("HEALTH", 0.0))
	attack_bonus += float(_healer_external_bonuses.get("ATTACK", 0.0))
	defense_bonus += float(_healer_external_bonuses.get("DEFENSE", 0.0))
	var fox_attack_ratio := _get_active_fox_pet_attack_bonus_ratio()
	var fox_crit_damage_ratio := _get_active_fox_pet_crit_damage_bonus_ratio()
	var deer_attack_ratio := _get_active_deer_pet_attack_bonus_ratio()
	var deer_health_ratio := _get_active_deer_pet_health_bonus_ratio()
	var deer_last_stand_attack_ratio := _get_active_deer_pet_last_stand_attack_bonus_ratio()
	var turkey_intelligence_bonus := _get_active_turkey_pet_intelligence_bonus()

	current_max_health = _clamp_positive_combat_int((float(int(round(float(base_health) * health_bonus)) + core_flat_bonus + _inventory_health_bonus)) * rebirth_multiplier * (1.0 + deer_health_ratio), 1)
	var flat_attack_bonus := core_flat_bonus + _inventory_attack_bonus + _get_sword_attack_bonus() + _get_windy_unholy_strength_bonus()
	var uncapped_attack := _get_attack_value_for_level(level, attack_bonus, flat_attack_bonus, rebirth_multiplier)
	current_attack = uncapped_attack
	current_defense = maxi(0, _clamp_positive_combat_int((float(int(round(float(base_defense_value) * defense_bonus)) + core_flat_bonus + _inventory_defense_bonus)) * rebirth_multiplier, 0))
	current_true_defense = maxi(0, _clamp_positive_combat_int(float(true_defense_skill_level * HYBRID_TRUE_DEFENSE_PER_LEVEL) * rebirth_multiplier, 0))
	current_speed = (((base_speed_value + float(core_flat_bonus) + _inventory_speed_bonus)) * (1.0 + float(_healer_external_bonuses.get("SPEED", 0.0)))) * rebirth_multiplier
	current_crit_chance = clampf(((base_crit_value + core_crit_bonus + float(_healer_external_bonuses.get("CRIT", 0.0)) + _inventory_crit_bonus + _get_windy_unholy_crit_bonus())) * rebirth_multiplier, 0.0, 1.0)
	crit_bonus_multiplier = (1.5 + (float(crit_damage_skill_level) * HYBRID_CRIT_DAMAGE_BONUS_PER_LEVEL)) * rebirth_multiplier
	current_attack = _clamp_positive_combat_int(float(current_attack) * _get_dungeon_attack_multiplier(), 1)
	if _domain_orb_buff_active:
		current_attack = _clamp_positive_combat_int(float(current_attack) * (1.0 + DOMAIN_ORB_ATTACK_MULTIPLIER), 1)
		current_defense = _clamp_positive_combat_int(float(current_defense) * (1.0 + DOMAIN_ORB_DEFENSE_MULTIPLIER), 0)
		current_speed += DOMAIN_ORB_SPEED_BONUS
		current_crit_chance = clampf(current_crit_chance + DOMAIN_ORB_CRIT_BONUS, 0.0, 1.0)
	if _turkey_pet_camouflage_until > (Time.get_ticks_msec() / 1000.0):
		current_defense = mini(TURKEY_PET_CAMOUFLAGE_DEFENSE_CAP, current_defense + _get_active_turkey_pet_camouflage_defense_bonus())
	current_attack = _clamp_positive_combat_int(float(current_attack) * (1.0 + fox_attack_ratio), 1)
	current_attack = _clamp_positive_combat_int(float(current_attack) * (1.0 + deer_attack_ratio + deer_last_stand_attack_ratio), 1)
	current_attack = _clamp_positive_combat_int(float(current_attack) * _get_karma_attack_multiplier(), 1)
	crit_bonus_multiplier *= (1.0 + fox_crit_damage_ratio)
	if is_lore_awakening_active():
		# Every further boss phase strengthens the awakening a little more.
		var phase_bonus := float(maxi(0, _lore_awakening_phase - 2))
		current_max_health = _clamp_positive_combat_int(float(current_max_health) * (LORE_AWAKENING_HEALTH_MULTIPLIER + (phase_bonus * 0.15)), 1)
		current_attack = _clamp_positive_combat_int(float(current_attack) * (LORE_AWAKENING_ATTACK_MULTIPLIER + (phase_bonus * 0.20)), 1)
		current_defense = _clamp_positive_combat_int(float(current_defense) * (LORE_AWAKENING_DEFENSE_MULTIPLIER + (phase_bonus * 0.10)), 0)
		current_true_defense = _clamp_positive_combat_int(float(current_true_defense) * (LORE_AWAKENING_DEFENSE_MULTIPLIER + (phase_bonus * 0.10)), 0)
		current_speed *= LORE_AWAKENING_SPEED_MULTIPLIER + (phase_bonus * 0.05)
		current_crit_chance = clampf(current_crit_chance + LORE_AWAKENING_CRIT_BONUS + (phase_bonus * 0.04), 0.0, 1.0)
	current_intelligence = maxi(BASE_INTELLIGENCE_MIN, _get_core_intelligence_value() + _inventory_intelligence_bonus + _get_active_fox_pet_intelligence_bonus() + turkey_intelligence_bonus + (_system_better_stats_level * SYSTEM_BETTER_INTELLIGENCE_PER_LEVEL))
	current_ferocity = 0
	if _great_fog_stat_multiplier < 0.999:
		current_max_health = maxi(1, int(round(float(current_max_health) * _great_fog_stat_multiplier)))
		current_attack = maxi(1, int(round(float(current_attack) * _great_fog_stat_multiplier)))
		current_defense = maxi(0, int(round(float(current_defense) * _great_fog_stat_multiplier)))
		current_true_defense = maxi(0, int(round(float(current_true_defense) * _great_fog_stat_multiplier)))
		current_speed = maxf(1.0, current_speed * _great_fog_stat_multiplier)
		current_crit_chance = clampf(current_crit_chance * _great_fog_stat_multiplier, 0.0, 1.0)
		current_intelligence = maxi(1, int(round(float(current_intelligence) * _great_fog_stat_multiplier)))
	if creator_support_bonus_claimed:
		# This is intentionally applied near the end so the reward truly boosts
		# the player's complete built stat line, including dungeon and pet bonuses.
		current_max_health = maxi(1, int(round(float(current_max_health) * CREATOR_SUPPORT_STAT_MULTIPLIER)))
		current_attack = maxi(1, int(round(float(current_attack) * CREATOR_SUPPORT_STAT_MULTIPLIER)))
		current_defense = maxi(0, int(round(float(current_defense) * CREATOR_SUPPORT_STAT_MULTIPLIER)))
		current_true_defense = maxi(0, int(round(float(current_true_defense) * CREATOR_SUPPORT_STAT_MULTIPLIER)))
		current_speed *= CREATOR_SUPPORT_STAT_MULTIPLIER
		current_crit_chance = clampf(current_crit_chance * CREATOR_SUPPORT_STAT_MULTIPLIER, 0.0, 1.0)
		current_intelligence = maxi(1, int(round(float(current_intelligence) * CREATOR_SUPPORT_STAT_MULTIPLIER)))
		crit_bonus_multiplier *= CREATOR_SUPPORT_STAT_MULTIPLIER

	var hp_ratio := clampf(float(previous_health) / float(previous_max), 0.0, 1.0)
	current_health = clampi(int(round(float(current_max_health) * hp_ratio)), 1, current_max_health)
	current_stamina = clampf(previous_stamina, 0.0, _get_effective_stamina_max())
	var mana_ratio := clampf(previous_mana / previous_mana_max, 0.0, 1.0)
	current_mana = clampf(_get_effective_max_mana() * mana_ratio, 0.0, _get_effective_max_mana())
	_refresh_wither_rune_state()
	emit_signal("health_changed", current_health, current_max_health)
	_update_mana_bar()

func get_great_fog_stat_snapshot() -> Dictionary:
	return {
		"max_health": current_max_health,
		"attack": current_attack,
		"defense": current_defense,
		"true_defense": current_true_defense,
		"speed": current_speed,
		"crit_chance": current_crit_chance,
		"intelligence": current_intelligence,
	}

func begin_great_fog_split() -> void:
	if _great_fog_stat_multiplier <= 0.501:
		return
	_great_fog_stat_multiplier = 0.5
	_refresh_skill_derived_stats()
	_update_hud_stats()

func end_great_fog_split(restore_to_full_health: bool = false) -> void:
	if _great_fog_stat_multiplier >= 0.999:
		return
	_great_fog_stat_multiplier = 1.0
	_refresh_skill_derived_stats()
	if restore_to_full_health:
		current_health = current_max_health
		emit_signal("health_changed", current_health, current_max_health)
	_update_hud_stats()

func _update_windy_unholy_weather_bonus() -> void:
	var weather_type := String(global.get_current_world_weather_state().get("type", global.WEATHER_CLEAR))
	if weather_type == _last_weather_stat_type:
		return
	_last_weather_stat_type = weather_type
	_refresh_skill_derived_stats()
	_update_hud_stats()

func _has_equipped_unholy_item() -> bool:
	for equipped_id_variant in equipped_items.values():
		var item_id := String(equipped_id_variant)
		if item_id.is_empty():
			continue
		var item_data := _get_inventory_item_template(item_id)
		if String(item_data.get("name", "")).to_lower().begins_with("unholy "):
			return true
	return false

func _is_windy_unholy_bonus_active() -> bool:
	return String(global.get_current_world_weather_state().get("type", "")) == global.WEATHER_WINDY and _has_equipped_unholy_item()

func _get_windy_unholy_strength_bonus() -> int:
	return WINDY_UNHOLY_STRENGTH_BONUS if _is_windy_unholy_bonus_active() else 0

func _get_windy_unholy_crit_bonus() -> float:
	return WINDY_UNHOLY_CRIT_BONUS if _is_windy_unholy_bonus_active() else 0.0

func _get_speed_dash_bonus() -> float:
	return min(2.0, float(_speed_dash_buffs_expiry.size()) * 0.5)

func _get_crit_dash_bonus() -> float:
	return min(0.8, float(_crit_dash_buffs_expiry.size()) * 0.25)

func apply_unholy_relic_slow(duration_seconds: float) -> void:
	if duration_seconds <= 0.0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var previous_until := float(get_meta("unholy_relic_slow_until", 0.0))
	if is_dashing and now >= previous_until:
		dash_velocity *= 0.9
	set_meta("unholy_relic_slow_until", maxf(previous_until, now + duration_seconds))

func _get_unholy_relic_speed_multiplier() -> float:
	return 0.9 if Time.get_ticks_msec() / 1000.0 < float(get_meta("unholy_relic_slow_until", 0.0)) else 1.0

func _get_effective_speed() -> float:
	var skill_bonus := float(speed_skill_level) * 0.01
	return minf(PLAYER_MAX_SPEED, current_speed * (1.0 + skill_bonus + _get_speed_dash_bonus())) * _get_unholy_relic_speed_multiplier()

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
	var cooldown := (0.35 / _get_effective_attack_speed_multiplier()) * _get_active_ability_cooldown_multiplier()
	if _is_class("healer"):
		cooldown *= HEALER_ATTACK_COOLDOWN_MULTIPLIER
	return maxf(0.08, cooldown)

func _get_effective_attack_window() -> float:
	var attack_window := 0.28 / _get_effective_attack_speed_multiplier()
	if _is_class("healer"):
		attack_window *= HEALER_ATTACK_WINDOW_MULTIPLIER
	return maxf(0.06, attack_window)

func _get_effective_crit_bonus_multiplier() -> float:
	return crit_bonus_multiplier

func _get_effective_stamina_max() -> float:
	var stamina_value := (STAMINA_MAX + (float(stamina_skill_level) * HYBRID_STAMINA_BONUS_PER_LEVEL)) * pow(1.10, float(high_level_rebirth_count))
	return stamina_value * CREATOR_SUPPORT_STAT_MULTIPLIER if creator_support_bonus_claimed else stamina_value

func _get_effective_regen_amount() -> int:
	var regen_value := float(REGEN_AMOUNT + (regeneration_skill_level * HYBRID_REGEN_PER_LEVEL)) * pow(1.10, float(high_level_rebirth_count))
	if creator_support_bonus_claimed:
		regen_value *= CREATOR_SUPPORT_STAT_MULTIPLIER
	return maxi(1, int(round(regen_value)))

func _get_core_intelligence_value() -> int:
	if MAX_CORE_STAGE <= 0:
		return BASE_INTELLIGENCE_MIN
	var progress := clampf(float(core_stage) / float(MAX_CORE_STAGE), 0.0, 1.0)
	return int(round(lerpf(float(BASE_INTELLIGENCE_MIN), float(BASE_INTELLIGENCE_MAX), progress)))

func _is_easy_mode() -> bool:
	return global.game_difficulty == global.GAME_DIFFICULTY_EASY

func _is_medium_mode() -> bool:
	return global.game_difficulty == global.GAME_DIFFICULTY_MEDIUM

func _is_hard_mode() -> bool:
	return global.game_difficulty == global.GAME_DIFFICULTY_HARD

func _get_system_quest_tier_limit_index() -> int:
	if _is_hard_mode():
		return SYSTEM_QUEST_TIER_ORDER.size() - 1
	if _is_medium_mode():
		return 5
	return 1

func _get_system_quest_pool() -> Array[Dictionary]:
	var quest_pool: Array[Dictionary] = []
	var max_tier_index := _get_system_quest_tier_limit_index()
	for quest_variant in SYSTEM_QUEST_DEFINITIONS:
		var quest_template := quest_variant as Dictionary
		var tier_name := String(quest_template.get("tier", "very easy")).to_lower()
		var tier_index := SYSTEM_QUEST_TIER_ORDER.find(tier_name)
		if tier_index < 0 or tier_index > max_tier_index:
			continue
		if bool(quest_template.get("important", false)) and not _is_hard_mode():
			continue
		quest_pool.append(quest_template)
	return quest_pool

func _get_system_difficulty_label() -> String:
	if not global.has_selected_difficulty():
		return "Unselected"
	return global.game_difficulty.capitalize()

func _get_system_quest_tier_border_color(tier_name: String) -> Color:
	match tier_name.to_lower():
		"very easy":
			return Color(0.52, 0.62, 0.44, 0.76)
		"easy":
			return Color(0.58, 0.56, 0.40, 0.80)
		"medium":
			return Color(0.54, 0.45, 0.28, 0.84)
		"medium hard":
			return Color(0.41, 0.29, 0.17, 0.88)
		"difficult":
			return Color(0.29, 0.20, 0.13, 0.92)
		"hard":
			return Color(0.16, 0.12, 0.10, 0.96)
		"special":
			return Color(0.26, 0.09, 0.09, 0.96)
		"very special":
			return Color(0.88, 0.18, 0.18, 1.0)
		_:
			return Color(0.67, 0.54, 0.38, 0.72)

func _get_system_quest_tier_background_color(tier_name: String) -> Color:
	match tier_name.to_lower():
		"very easy":
			return Color(0.10, 0.14, 0.10, 0.86)
		"easy":
			return Color(0.10, 0.13, 0.09, 0.88)
		"medium":
			return Color(0.10, 0.11, 0.08, 0.90)
		"medium hard":
			return Color(0.09, 0.08, 0.06, 0.92)
		"difficult":
			return Color(0.08, 0.07, 0.05, 0.94)
		"hard":
			return Color(0.06, 0.05, 0.04, 0.96)
		"special":
			return Color(0.08, 0.04, 0.04, 0.95)
		"very special":
			return Color(0.11, 0.03, 0.03, 0.97)
		_:
			return Color(0.07, 0.11, 0.09, 0.84)

func _get_system_quest_tier_title_color(tier_name: String) -> Color:
	match tier_name.to_lower():
		"very special":
			return Color(1.0, 0.42, 0.42, 1.0)
		"special":
			return Color(1.0, 0.72, 0.44, 0.98)
		"hard", "difficult":
			return Color(0.93, 0.84, 0.72, 0.98)
		_:
			return Color(0.96, 0.94, 0.86, 0.98)

func _apply_active_quest_visuals(tier_name: String) -> void:
	if _quest_hud_panel != null:
		var panel_style := _quest_hud_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if panel_style != null:
			panel_style.bg_color = _get_system_quest_tier_background_color(tier_name)
			panel_style.border_color = _get_system_quest_tier_border_color(tier_name)
	if _quest_hud_title_label != null:
		_quest_hud_title_label.add_theme_color_override("font_color", _get_system_quest_tier_title_color(tier_name))
	if _system_quest_title_label != null:
		_system_quest_title_label.modulate = _get_system_quest_tier_title_color(tier_name)
	if _game_system_quest_title_label != null:
		_game_system_quest_title_label.modulate = _get_system_quest_tier_title_color(tier_name)

func _get_system_enemy_power_text() -> String:
	if _is_hard_mode():
		return "High"
	if _is_medium_mode():
		return "Raised"
	return "Normal"

func _get_system_social_rank_text() -> String:
	var next_xp := global.get_next_social_rank_xp()
	if next_xp < 0:
		return "Social XP: %d   |   Rank: %s   |   Next rank: MAX" % [global.social_xp, global.get_social_rank_name()]
	return "Social XP: %d   |   Rank: %s   |   Next rank at %d" % [global.social_xp, global.get_social_rank_name(), next_xp]

func _get_game_system_inventory_entries() -> Array[String]:
	var entries: Array[String] = []
	entries.append("System Access Key")
	entries.append("Difficulty Kernel: %s" % _get_system_difficulty_label())
	entries.append("Social Badge: %s" % global.get_social_rank_name())
	if _system_xp_overdrive_owned:
		entries.append("2x XP Module")
	if _system_better_stats_level > 0:
		entries.append("Better Stats Matrix Lv %d" % _system_better_stats_level)
	if not _system_active_quest.is_empty():
		var tier_name := String(_system_active_quest.get("tier", "very easy")).capitalize()
		entries.append("Quest Chip: %s [%s]" % [String(_system_active_quest.get("title", "System Quest")), tier_name])
	if entries.is_empty():
		entries.append("No system modules installed yet")
	return entries

func _has_system_debug_item() -> bool:
	return _has_inventory_item(SYSTEM_DEBUG_ITEM_ID)

func _get_system_quest_remaining() -> float:
	if _system_quest_claim_ready or _system_quest_finish_at <= 0.0:
		return 0.0
	return maxf(0.0, _system_quest_finish_at - (Time.get_ticks_msec() / 1000.0))

func _migrate_saved_quest_to_necron_page() -> void:
	if _system_active_quest.is_empty():
		return
	var saved_id := String(_system_active_quest.get("id", ""))
	var saved_progress := maxi(0, int(_system_active_quest.get("progress", 0)))
	for definition_variant in SYSTEM_QUEST_DEFINITIONS:
		var definition := definition_variant as Dictionary
		if String(definition.get("id", "")) != saved_id:
			continue
		_system_active_quest = definition.duplicate(true)
		_system_active_quest["progress"] = mini(saved_progress, maxi(1, int(definition.get("target", 1))))
		return

func _has_spoken_to_friendly_lore_npc() -> bool:
	for lore_state_value in global.lore_npc_states.values():
		if lore_state_value is Dictionary and bool((lore_state_value as Dictionary).get("met", false)):
			return true
	return false

func _can_volklore_offer_quests() -> bool:
	return _has_system_debug_item() and _has_spoken_to_friendly_lore_npc()

func _unlock_volklore_quests_from_friendly_npc(npc_name: String = "a friendly NPC") -> String:
	if not _can_volklore_offer_quests():
		return "Recover The Volklore first, then speak with a friendly NPC for quests."
	if _system_quest_claim_ready:
		var claimed_seals := maxi(0, int(_system_active_quest.get("reward", 0)))
		var claimed_social_xp := maxi(0, int(_system_active_quest.get("social_reward", 0)))
		_claim_system_quest_reward(true)
		_roll_system_quest()
		if _feedback_label != null:
			_feedback_label.text = "%s receives your reward and gives you a new Volklore quest." % npc_name
		return "Volklore reward received: +%d Necron Seals  •  +%d Chronicle XP\nA new Volklore quest has been issued." % [claimed_seals, claimed_social_xp]
	elif _system_active_quest.is_empty():
		_roll_system_quest()
		if _feedback_label != null:
			_feedback_label.text = "%s gives you a new Volklore quest." % npc_name
		return "I have given you a Volklore quest. Return to any friendly NPC to receive its reward once you finish it."
	elif _feedback_label != null:
		_feedback_label.text = "Your Volklore quest is still active. Return to %s when it is complete." % npc_name
	_refresh_system_ui()
	_save_persistent_state()
	return "Your Volklore quest is still active. Return to any friendly NPC to receive the reward when it is complete."

func _clear_system_quest() -> void:
	_system_active_quest = {}
	_system_quest_claim_ready = false
	_system_quest_finish_at = -1.0

func _roll_system_quest() -> void:
	if not _can_volklore_offer_quests():
		_system_active_quest = {}
		_system_quest_claim_ready = false
		_system_quest_finish_at = -1.0
		return
	var quest_pool := _get_system_quest_pool()
	if quest_pool.is_empty():
		_system_active_quest = {}
		_system_quest_claim_ready = false
		_system_quest_finish_at = -1.0
		return
	var quest_template: Dictionary = quest_pool[_rng_local.randi_range(0, quest_pool.size() - 1)]
	_system_active_quest = quest_template.duplicate(true)
	_system_active_quest["progress"] = 0
	_system_quest_claim_ready = false
	_system_quest_finish_at = (Time.get_ticks_msec() / 1000.0) + float(_system_active_quest.get("duration", 180.0))
	_refresh_system_ui()
	_save_persistent_state()

func _ensure_system_quest_state() -> void:
	if not _can_volklore_offer_quests():
		_clear_system_quest()

func _increment_system_quest_progress(progress_type: String, amount: int) -> void:
	if amount <= 0 or not _can_volklore_offer_quests():
		return
	if _system_active_quest.is_empty() or _system_quest_claim_ready:
		return
	if String(_system_active_quest.get("type", "")) != progress_type:
		return
	var current_progress := maxi(0, int(_system_active_quest.get("progress", 0)))
	var target := maxi(1, int(_system_active_quest.get("target", 1)))
	current_progress = mini(target, current_progress + amount)
	_system_active_quest["progress"] = current_progress
	if current_progress >= target:
		_system_quest_claim_ready = true
		_system_quest_finish_at = -1.0
		if _feedback_label != null:
			_feedback_label.text = "Volklore quest complete. Return to a friendly NPC to receive your reward."
		_refresh_system_ui()
		_save_persistent_state()
		return
	_refresh_system_ui()
	_save_persistent_state()

func _update_system_quest_state() -> void:
	if not _can_volklore_offer_quests():
		if not _system_active_quest.is_empty():
			_ensure_system_quest_state()
			_refresh_system_ui()
		return
	if _system_active_quest.is_empty():
		_refresh_system_ui()
		return
	if _get_system_quest_remaining() > 0.0:
		_refresh_system_ui()
		return
	var failed_quest := _system_active_quest.duplicate(true)
	_system_quest_claim_ready = false
	if bool(failed_quest.get("important", false)) and _is_hard_mode():
		_apply_important_system_quest_failure(failed_quest)
	else:
		_clear_system_quest()
		if _feedback_label != null:
			_feedback_label.text = "A page faded before its memory was restored. Return to a friendly NPC for a new quest."
		_refresh_system_ui()
		_save_persistent_state()

func _apply_important_system_quest_failure(failed_quest: Dictionary) -> void:
	var lost_coins := int(round(float(coins) * SYSTEM_IMPORTANT_QUEST_FAIL_COIN_RATIO))
	var lost_xp := int(round(float(current_xp) * SYSTEM_IMPORTANT_QUEST_FAIL_XP_RATIO))
	coins = maxi(0, coins - lost_coins)
	global.coins = coins
	current_xp = maxi(0, current_xp - lost_xp)
	_clear_system_quest()
	_save_persistent_state()
	_system_forced_death_active = true
	if _feedback_label != null:
		_feedback_label.text = "Important quest failed: %s. You lost %d coins and %d XP." % [
			String(failed_quest.get("title", "System Quest")),
			lost_coins,
			lost_xp
		]
	alive = false
	current_health = 0
	can_take_damage = false
	emit_signal("health_changed", current_health, current_max_health)
	_on_died(null)
	_system_forced_death_active = false

func _get_system_stats_bonus_percent() -> int:
	return int(round(float(_system_better_stats_level) * SYSTEM_BETTER_STATS_RATIO_PER_LEVEL * 100.0))

func _refresh_system_ui() -> void:
	if _system_coin_status == null:
		_refresh_game_system_ui()
		return
	if not _has_system_debug_item():
		_system_coin_status.text = "The chronicle is sealed until The Volklore is recovered."
		if _system_quest_title_label != null:
			_system_quest_title_label.text = ""
		if _system_quest_progress_label != null:
			_system_quest_progress_label.text = ""
		if _system_quest_reward_label != null:
			_system_quest_reward_label.text = ""
		if _system_quest_status_label != null:
			_system_quest_status_label.text = ""
		if _system_claim_button != null:
			_system_claim_button.disabled = true
			_system_claim_button.text = "Claim at friendly NPC"
		if _system_reroll_button != null:
			_system_reroll_button.disabled = true
		if _system_xp_upgrade_button != null:
			_system_xp_upgrade_button.disabled = true
			_system_xp_upgrade_button.text = "Buy 2x XP"
		if _system_stats_upgrade_button != null:
			_system_stats_upgrade_button.disabled = true
			_system_stats_upgrade_button.text = "Buy Better Stats"
		_refresh_quest_hud()
		_refresh_game_system_ui()
		return
	if not global.has_selected_difficulty():
		_system_coin_status.text = "The Book is awake. Choose how dangerous its pages may become."
		if _system_quest_title_label != null:
			_system_quest_title_label.text = "No difficulty selected yet."
		if _system_quest_progress_label != null:
			_system_quest_progress_label.text = ""
		if _system_quest_reward_label != null:
			_system_quest_reward_label.text = ""
		if _system_quest_status_label != null:
			_system_quest_status_label.text = "Choose a path before the Book reveals its first page."
		if _system_claim_button != null:
			_system_claim_button.disabled = true
			_system_claim_button.text = "Auto Claim Enabled"
		if _system_reroll_button != null:
			_system_reroll_button.disabled = true
		if _system_xp_upgrade_button != null:
			_system_xp_upgrade_button.disabled = _system_xp_overdrive_owned or _system_coins < SYSTEM_XP_OVERDRIVE_COST
		if _system_stats_upgrade_button != null:
			_system_stats_upgrade_button.disabled = _system_better_stats_level >= SYSTEM_BETTER_STATS_MAX_LEVEL or _system_coins < SYSTEM_BETTER_STATS_COST
		_refresh_quest_hud()
		_refresh_game_system_ui()
		return
	_system_coin_status.text = "Necron Seals: %d" % _system_coins
	if _system_active_quest.is_empty():
		if _system_quest_title_label != null:
			_system_quest_title_label.text = "No page is calling."
		if _system_quest_progress_label != null:
			_system_quest_progress_label.text = ""
		if _system_quest_reward_label != null:
			_system_quest_reward_label.text = ""
		if _system_quest_status_label != null:
			_system_quest_status_label.text = "Speak to a friendly NPC to receive a new quest."
	else:
		var progress := maxi(0, int(_system_active_quest.get("progress", 0)))
		var target := maxi(1, int(_system_active_quest.get("target", 1)))
		var reward := maxi(0, int(_system_active_quest.get("reward", 0)))
		var social_reward := maxi(0, int(_system_active_quest.get("social_reward", 0)))
		var tier_name := String(_system_active_quest.get("tier", "very easy")).capitalize()
		_apply_active_quest_visuals(tier_name)
		var important_suffix := "  |  Important" if bool(_system_active_quest.get("important", false)) else ""
		if _system_quest_title_label != null:
			_system_quest_title_label.text = "%s\nTier: %s%s\n%s" % [
				String(_system_active_quest.get("title", "System Quest")),
				tier_name,
				important_suffix,
				String(_system_active_quest.get("description", ""))
			]
		if _system_quest_progress_label != null:
			_system_quest_progress_label.text = "Progress: %d / %d" % [progress, target]
		if _system_quest_reward_label != null:
			_system_quest_reward_label.text = "Offering: %d Necron Seals   |   +%d Chronicle XP" % [reward, social_reward]
		if _system_quest_status_label != null:
			if _system_quest_claim_ready:
				_system_quest_status_label.text = "Quest finished. Return to a friendly NPC to receive your reward."
			else:
				_system_quest_status_label.text = "Time left: %s" % _format_system_quest_time(_get_system_quest_remaining())
	if _system_claim_button != null:
		_system_claim_button.disabled = true
		_system_claim_button.text = "Claim at friendly NPC"
	if _system_reroll_button != null:
		_system_reroll_button.disabled = true
		_system_reroll_button.text = "Get quest from friendly NPC"
	if _system_xp_upgrade_button != null:
		if _system_xp_overdrive_owned:
			_system_xp_upgrade_button.text = "2x XP bought"
			_system_xp_upgrade_button.disabled = true
		else:
			_system_xp_upgrade_button.text = "Buy 2x XP (%d SC)" % SYSTEM_XP_OVERDRIVE_COST
			_system_xp_upgrade_button.disabled = _system_coins < SYSTEM_XP_OVERDRIVE_COST
	if _system_stats_upgrade_button != null:
		if _system_better_stats_level >= SYSTEM_BETTER_STATS_MAX_LEVEL:
			_system_stats_upgrade_button.text = "Better Stats maxed (+%d%%)" % _get_system_stats_bonus_percent()
			_system_stats_upgrade_button.disabled = true
		else:
			_system_stats_upgrade_button.text = "Better Stats Lv %d (%d SC)  [+%d%% stats, +%d INT]" % [
				_system_better_stats_level + 1,
				SYSTEM_BETTER_STATS_COST,
				_get_system_stats_bonus_percent() + int(round(SYSTEM_BETTER_STATS_RATIO_PER_LEVEL * 100.0)),
				(_system_better_stats_level + 1) * SYSTEM_BETTER_INTELLIGENCE_PER_LEVEL
			]
			_system_stats_upgrade_button.disabled = _system_coins < SYSTEM_BETTER_STATS_COST
	_refresh_quest_hud()
	_refresh_game_system_ui()

func _toggle_necron_book() -> void:
	if not VOLKLORE_ENABLED:
		return
	_refresh_quest_hud()
	_set_necron_book_expanded(not _quest_hud_expanded)

func _set_necron_book_expanded(expanded: bool) -> void:
	_quest_hud_expanded = expanded
	if _quest_hud_details != null:
		_quest_hud_details.visible = expanded
	if _quest_hud_toggle_button != null:
		_quest_hud_toggle_button.text = ("▾  " if expanded else "▸  ") + "The Volklore"
	if _quest_hud_panel != null:
		var book_size := Vector2(360, 252 if expanded else 52)
		_quest_hud_panel.custom_minimum_size = book_size
		_quest_hud_panel.size = book_size
	call_deferred("_on_viewport_resized")

func _refresh_quest_hud() -> void:
	if _quest_hud_panel == null:
		return
	if not VOLKLORE_ENABLED:
		_quest_hud_panel.visible = false
		return
	if not _has_system_debug_item():
		_quest_hud_panel.visible = false
		return
	_quest_hud_panel.visible = true
	if not global.has_selected_difficulty():
		_apply_active_quest_visuals("")
		if _quest_hud_title_label != null:
			_quest_hud_title_label.text = "No difficulty selected"
		if _quest_hud_progress_label != null:
			_quest_hud_progress_label.text = "Choose how dangerous Necron's pages may become."
		if _quest_hud_description_label != null:
			_quest_hud_description_label.text = "The ink remains still until the path is chosen."
		if _quest_hud_reward_label != null:
			_quest_hud_reward_label.text = ""
		if _quest_hud_status_label != null:
			_quest_hud_status_label.text = ""
		return
	if not _has_spoken_to_friendly_lore_npc():
		_apply_active_quest_visuals("")
		if _quest_hud_title_label != null:
			_quest_hud_title_label.text = "The Volklore is silent"
		if _quest_hud_progress_label != null:
			_quest_hud_progress_label.text = "Speak to a friendly NPC to reveal a quest."
		if _quest_hud_description_label != null:
			_quest_hud_description_label.text = "Its pages answer only after a story has been shared."
		if _quest_hud_reward_label != null:
			_quest_hud_reward_label.text = ""
		if _quest_hud_status_label != null:
			_quest_hud_status_label.text = ""
		return
	if _system_active_quest.is_empty():
		_apply_active_quest_visuals("")
		if _quest_hud_title_label != null:
			_quest_hud_title_label.text = "No page is calling"
		if _quest_hud_progress_label != null:
			_quest_hud_progress_label.text = "Speak to a friendly NPC to receive a new quest."
		if _quest_hud_description_label != null:
			_quest_hud_description_label.text = ""
		if _quest_hud_reward_label != null:
			_quest_hud_reward_label.text = ""
		if _quest_hud_status_label != null:
			_quest_hud_status_label.text = ""
		return
	var progress := maxi(0, int(_system_active_quest.get("progress", 0)))
	var target := maxi(1, int(_system_active_quest.get("target", 1)))
	var reward := maxi(0, int(_system_active_quest.get("reward", 0)))
	var social_reward := maxi(0, int(_system_active_quest.get("social_reward", 0)))
	var tier_name := String(_system_active_quest.get("tier", "very easy")).capitalize()
	_apply_active_quest_visuals(tier_name)
	var important_suffix := " | Important" if bool(_system_active_quest.get("important", false)) else ""
	if _quest_hud_title_label != null:
		_quest_hud_title_label.text = "%s\nLeaf: %s%s" % [
			String(_system_active_quest.get("title", "System Quest")),
			tier_name,
			important_suffix
		]
	if _quest_hud_description_label != null:
		_quest_hud_description_label.text = String(_system_active_quest.get("description", ""))
	if _quest_hud_progress_label != null:
		_quest_hud_progress_label.text = "Memory restored: %d / %d" % [progress, target]
	if _quest_hud_reward_label != null:
		_quest_hud_reward_label.text = "Offering: %d Necron Seals | +%d Chronicle XP" % [reward, social_reward]
	if _quest_hud_status_label != null:
		if _system_quest_claim_ready:
			_quest_hud_status_label.text = "Return to a friendly NPC to receive the offering."
		else:
			_quest_hud_status_label.text = "Ink fades in: %s" % _format_system_quest_time(_get_system_quest_remaining())

func _refresh_game_system_ui() -> void:
	if _game_system_coin_status == null:
		return
	_refresh_game_system_tab_visibility()
	if not _has_system_debug_item():
		_game_system_coin_status.text = "Dungeon Coins: %d  •  Every cleared floor pays coins." % coins
		if _game_system_meta_label != null:
			_game_system_meta_label.text = ""
		if _game_system_social_label != null:
			_game_system_social_label.text = ""
		_apply_active_quest_visuals("")
		if _game_system_quest_title_label != null:
			_game_system_quest_title_label.text = ""
		if _game_system_quest_progress_label != null:
			_game_system_quest_progress_label.text = ""
		if _game_system_quest_reward_label != null:
			_game_system_quest_reward_label.text = ""
		if _game_system_quest_status_label != null:
			_game_system_quest_status_label.text = ""
		if _game_system_claim_button != null:
			_game_system_claim_button.disabled = true
			_game_system_claim_button.text = "Claim at friendly NPC"
		if _game_system_reroll_button != null:
			_game_system_reroll_button.disabled = true
		if _game_system_xp_upgrade_button != null:
			_game_system_xp_upgrade_button.disabled = true
			_game_system_xp_upgrade_button.text = "Buy 2x XP"
		if _game_system_stats_upgrade_button != null:
			_game_system_stats_upgrade_button.disabled = true
			_game_system_stats_upgrade_button.text = "Buy Better Stats"
		if _game_system_inventory_list != null:
			_game_system_inventory_list.clear()
		return
	if _game_system_meta_label != null:
		_game_system_meta_label.text = "Difficulty: %s   |   Enemy Power: %s" % [_get_system_difficulty_label(), _get_system_enemy_power_text()]
	if _game_system_social_label != null:
		_game_system_social_label.text = _get_system_social_rank_text()
	if _game_system_inventory_list != null:
		_game_system_inventory_list.clear()
		for entry in _get_game_system_inventory_entries():
			_game_system_inventory_list.add_item(entry)
	if not global.has_selected_difficulty():
		_game_system_coin_status.text = "Dungeon Coins: %d  •  Every cleared floor pays coins." % coins
		_apply_active_quest_visuals("")
		if _game_system_quest_title_label != null:
			_game_system_quest_title_label.text = "No difficulty selected yet."
		if _game_system_quest_progress_label != null:
			_game_system_quest_progress_label.text = ""
		if _game_system_quest_reward_label != null:
			_game_system_quest_reward_label.text = ""
		if _game_system_quest_status_label != null:
			_game_system_quest_status_label.text = "Easy = safe quests, Medium = raised danger, Hard = important quest death penalty."
		if _game_system_claim_button != null:
			_game_system_claim_button.disabled = true
			_game_system_claim_button.text = "Auto Claim Enabled"
		if _game_system_reroll_button != null:
			_game_system_reroll_button.disabled = true
		if _game_system_xp_upgrade_button != null:
			_game_system_xp_upgrade_button.text = "Buy 2x XP (%d SC)" % SYSTEM_XP_OVERDRIVE_COST
			_game_system_xp_upgrade_button.disabled = _system_xp_overdrive_owned or _system_coins < SYSTEM_XP_OVERDRIVE_COST
		if _game_system_stats_upgrade_button != null:
			if _system_better_stats_level >= SYSTEM_BETTER_STATS_MAX_LEVEL:
				_game_system_stats_upgrade_button.text = "Better Stats maxed (+%d%%)" % _get_system_stats_bonus_percent()
				_game_system_stats_upgrade_button.disabled = true
			else:
				_game_system_stats_upgrade_button.text = "Better Stats Lv %d (%d SC)" % [_system_better_stats_level + 1, SYSTEM_BETTER_STATS_COST]
				_game_system_stats_upgrade_button.disabled = _system_coins < SYSTEM_BETTER_STATS_COST
		return
	_game_system_coin_status.text = "Dungeon Coins: %d  •  Every cleared floor pays coins." % coins
	if _system_active_quest.is_empty():
		_apply_active_quest_visuals("")
		if _game_system_quest_title_label != null:
			_game_system_quest_title_label.text = "No page is calling."
		if _game_system_quest_progress_label != null:
			_game_system_quest_progress_label.text = ""
		if _game_system_quest_reward_label != null:
			_game_system_quest_reward_label.text = ""
		if _game_system_quest_status_label != null:
			_game_system_quest_status_label.text = "Speak to a friendly NPC to receive a new quest."
	else:
		var progress := maxi(0, int(_system_active_quest.get("progress", 0)))
		var target := maxi(1, int(_system_active_quest.get("target", 1)))
		var reward := maxi(0, int(_system_active_quest.get("reward", 0)))
		var social_reward := maxi(0, int(_system_active_quest.get("social_reward", 0)))
		var tier_name := String(_system_active_quest.get("tier", "very easy")).capitalize()
		var important_suffix := "  |  Important" if bool(_system_active_quest.get("important", false)) else ""
		if _game_system_quest_title_label != null:
			_game_system_quest_title_label.text = "%s\nTier: %s%s\n%s" % [
				String(_system_active_quest.get("title", "System Quest")),
				tier_name,
				important_suffix,
				String(_system_active_quest.get("description", ""))
			]
		if _game_system_quest_progress_label != null:
			_game_system_quest_progress_label.text = "Progress: %d / %d" % [progress, target]
		if _game_system_quest_reward_label != null:
			_game_system_quest_reward_label.text = "Offering: %d Necron Seals   |   +%d Chronicle XP" % [reward, social_reward]
		if _game_system_quest_status_label != null:
			if _system_quest_claim_ready:
				_game_system_quest_status_label.text = "Quest finished. Return to a friendly NPC to receive your reward."
			else:
				_game_system_quest_status_label.text = "Time left: %s" % _format_system_quest_time(_get_system_quest_remaining())
	if _game_system_claim_button != null:
		_game_system_claim_button.disabled = true
		_game_system_claim_button.text = "Claim at friendly NPC"
	if _game_system_reroll_button != null:
		_game_system_reroll_button.disabled = true
		_game_system_reroll_button.text = "Get quest from friendly NPC"
	if _game_system_xp_upgrade_button != null:
		if _system_xp_overdrive_owned:
			_game_system_xp_upgrade_button.text = "2x XP bought"
			_game_system_xp_upgrade_button.disabled = true
		else:
			_game_system_xp_upgrade_button.text = "Buy 2x XP (%d SC)" % SYSTEM_XP_OVERDRIVE_COST
			_game_system_xp_upgrade_button.disabled = _system_coins < SYSTEM_XP_OVERDRIVE_COST
	if _game_system_stats_upgrade_button != null:
		if _system_better_stats_level >= SYSTEM_BETTER_STATS_MAX_LEVEL:
			_game_system_stats_upgrade_button.text = "Better Stats maxed (+%d%%)" % _get_system_stats_bonus_percent()
			_game_system_stats_upgrade_button.disabled = true
		else:
			_game_system_stats_upgrade_button.text = "Better Stats Lv %d (%d SC)  [+%d%% stats, +%d INT]" % [
				_system_better_stats_level + 1,
				SYSTEM_BETTER_STATS_COST,
				_get_system_stats_bonus_percent() + int(round(SYSTEM_BETTER_STATS_RATIO_PER_LEVEL * 100.0)),
				(_system_better_stats_level + 1) * SYSTEM_BETTER_INTELLIGENCE_PER_LEVEL
			]
			_game_system_stats_upgrade_button.disabled = _system_coins < SYSTEM_BETTER_STATS_COST

func _format_system_quest_time(remaining: float) -> String:
	var safe_seconds := maxi(0, int(ceil(remaining)))
	var minutes := safe_seconds / 60
	var seconds := safe_seconds % 60
	return "%02d:%02d" % [minutes, seconds]

func _claim_system_quest_reward(from_friendly_npc: bool = false) -> void:
	if not from_friendly_npc or _system_active_quest.is_empty() or not _system_quest_claim_ready:
		return
	var reward := maxi(0, int(_system_active_quest.get("reward", 0)))
	var social_reward := maxi(0, int(_system_active_quest.get("social_reward", 0)))
	_system_coins += reward
	global.add_social_xp(social_reward, false)
	if _feedback_label != null:
		_feedback_label.text = "Necron's page is restored: +%d Seals, +%d Chronicle XP" % [reward, social_reward]
	_clear_system_quest()
	_refresh_system_ui()
	_save_persistent_state()

func _on_system_claim_pressed() -> void:
	if _feedback_label != null:
		_feedback_label.text = "Return to a friendly NPC to receive Volklore quest rewards."

func _on_system_reroll_pressed() -> void:
	if _feedback_label != null:
		_feedback_label.text = "Speak to a friendly NPC to receive a new Volklore quest."

func _on_premium_shop_offer_pressed(product_id: String) -> void:
	var product_text := ""
	match product_id:
		"special_drop":
			product_text = "Special Drop (%s) — Ultra 10%%, 4× same 40%%, 3× same 50%%" % SPECIAL_DROP_PRICE_TEXT
		"auto_dungeon":
			product_text = "Auto Dungeon (2,99 €)"
		"double_xp":
			product_text = "Double XP (1,99 €)"
		"offline_1h":
			product_text = "Offline Dungeon (1 hour)"
		"offline_9h":
			product_text = "Offline Dungeon 9 hours (0,99 €)"
		"ad_free":
			product_text = "Ad-Free (3,99 €)"
		_:
			product_text = "This offer"
	var message := "%s needs its App Store Connect product before Apple checkout can open." % product_text
	if _premium_shop_notice != null:
		_premium_shop_notice.text = message
	if _feedback_label != null:
		_feedback_label.text = message

func _on_system_buy_xp_pressed() -> void:
	if _system_xp_overdrive_owned or _system_coins < SYSTEM_XP_OVERDRIVE_COST:
		return
	_system_coins -= SYSTEM_XP_OVERDRIVE_COST
	_system_xp_overdrive_owned = true
	if _feedback_label != null:
		_feedback_label.text = "System upgrade bought: 2x XP"
	_refresh_system_ui()
	_save_persistent_state()

func _on_system_buy_stats_pressed() -> void:
	if _system_better_stats_level >= SYSTEM_BETTER_STATS_MAX_LEVEL or _system_coins < SYSTEM_BETTER_STATS_COST:
		return
	_system_coins -= SYSTEM_BETTER_STATS_COST
	_system_better_stats_level += 1
	_refresh_skill_derived_stats()
	_update_hud_stats()
	if _feedback_label != null:
		_feedback_label.text = "System upgrade bought: Better Stats Lv %d" % _system_better_stats_level
	_refresh_system_ui()
	_save_persistent_state()

func _get_active_fox_pet_attack_bonus_ratio() -> float:
	if _equipped_pet_id != FOX_PET_ID:
		return 0.0
	var pet_state := _get_pet_state(FOX_PET_ID)
	if pet_state.is_empty():
		return 0.0
	return _get_active_fox_pet_attack_bonus_ratio_for_level(int(pet_state.get("level", 1)))

func _get_active_fox_pet_crit_damage_bonus_ratio() -> float:
	if _equipped_pet_id != FOX_PET_ID:
		return 0.0
	var pet_state := _get_pet_state(FOX_PET_ID)
	if pet_state.is_empty():
		return 0.0
	return _get_active_fox_pet_crit_damage_bonus_ratio_for_level(int(pet_state.get("level", 1)))

func _get_active_fox_pet_attack_bonus_ratio_for_level(level_value: int) -> float:
	return FOX_PET_PLAYER_ATTACK_BONUS_AT_MAX * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))

func _get_active_fox_pet_crit_damage_bonus_ratio_for_level(level_value: int) -> float:
	return FOX_PET_PLAYER_CRIT_DAMAGE_BONUS_AT_MAX * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))

func _get_active_fox_pet_intelligence_bonus() -> int:
	if _equipped_pet_id != FOX_PET_ID:
		return 0
	var pet_state := _get_pet_state(FOX_PET_ID)
	if pet_state.is_empty():
		return 0
	return _get_active_fox_pet_intelligence_bonus_for_level(int(pet_state.get("level", 1)))

func _get_active_fox_pet_intelligence_bonus_for_level(level_value: int) -> int:
	return int(round(float(FOX_PET_INTELLIGENCE_BONUS_AT_MAX) * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))))

func _get_fox_pet_companion_damage_bonus_ratio() -> float:
	return _get_fox_pet_companion_damage_bonus_ratio_for_level(_get_fox_pet_level())

func _get_fox_pet_companion_damage_bonus_ratio_for_level(level_value: int) -> float:
	return FOX_PET_COMPANION_DAMAGE_BONUS_AT_MAX * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))

func _get_fox_pet_companion_speed_bonus_ratio() -> float:
	return _get_fox_pet_companion_speed_bonus_ratio_for_level(_get_fox_pet_level())

func _get_fox_pet_companion_speed_bonus_ratio_for_level(level_value: int) -> float:
	return FOX_PET_COMPANION_SPEED_BONUS_AT_MAX * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))

func _get_active_deer_pet_attack_bonus_ratio() -> float:
	if _equipped_pet_id != DEER_PET_ID:
		return 0.0
	return _get_active_deer_pet_attack_bonus_ratio_for_level(_get_pet_level(DEER_PET_ID))

func _get_active_deer_pet_attack_bonus_ratio_for_level(level_value: int) -> float:
	return DEER_PET_PLAYER_ATTACK_BONUS_AT_MAX * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))

func _get_active_deer_pet_health_bonus_ratio() -> float:
	if _equipped_pet_id != DEER_PET_ID:
		return 0.0
	return _get_active_deer_pet_health_bonus_ratio_for_level(_get_pet_level(DEER_PET_ID))

func _get_active_deer_pet_health_bonus_ratio_for_level(level_value: int) -> float:
	return DEER_PET_PLAYER_HEALTH_BONUS_AT_MAX * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))

func _get_active_deer_pet_range_bonus() -> float:
	if _equipped_pet_id != DEER_PET_ID:
		return 0.0
	return _get_active_deer_pet_range_bonus_for_level(_get_pet_level(DEER_PET_ID))

func _get_active_deer_pet_range_bonus_for_level(level_value: int) -> float:
	return DEER_PET_PLAYER_RANGE_BONUS_AT_MAX * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))

func _get_active_deer_pet_ricochet_chance() -> float:
	if _equipped_pet_id != DEER_PET_ID:
		return 0.0
	return _get_active_deer_pet_ricochet_chance_for_level(_get_pet_level(DEER_PET_ID))

func _get_active_deer_pet_ricochet_chance_for_level(level_value: int) -> float:
	return DEER_PET_RICOCHET_CHANCE_AT_MAX * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))

func _get_active_deer_pet_last_stand_attack_bonus_ratio() -> float:
	return DEER_PET_LAST_STAND_ATTACK_BONUS if _equipped_pet_id == DEER_PET_ID and _deer_pet_last_stand_until > (Time.get_ticks_msec() / 1000.0) else 0.0

func _get_active_turkey_pet_intelligence_bonus() -> int:
	if _equipped_pet_id != TURKEY_PET_ID:
		return 0
	return _get_active_turkey_pet_intelligence_bonus_for_level(_get_pet_level(TURKEY_PET_ID))

func _get_active_turkey_pet_intelligence_bonus_for_level(level_value: int) -> int:
	return int(round(float(TURKEY_PET_INTELLIGENCE_BONUS_AT_MAX) * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))))

func _get_active_turkey_pet_cooldown_reduction() -> float:
	if _equipped_pet_id != TURKEY_PET_ID:
		return 0.0
	return _get_active_turkey_pet_cooldown_reduction_for_level(_get_pet_level(TURKEY_PET_ID))

func _get_active_turkey_pet_cooldown_reduction_for_level(level_value: int) -> float:
	return TURKEY_PET_COOLDOWN_REDUCTION_AT_MAX * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))

func _get_active_turkey_pet_camouflage_defense_bonus() -> int:
	if _equipped_pet_id != TURKEY_PET_ID:
		return 0
	return _get_active_turkey_pet_camouflage_defense_bonus_for_level(_get_pet_level(TURKEY_PET_ID))

func _get_active_turkey_pet_camouflage_defense_bonus_for_level(level_value: int) -> int:
	return int(round(float(TURKEY_PET_CAMOUFLAGE_DEFENSE_CAP) * TURKEY_PET_CAMOUFLAGE_DEFENSE_RATIO_AT_MAX * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))))

func _get_active_turkey_pet_mana_save_chance() -> float:
	if _equipped_pet_id != TURKEY_PET_ID:
		return 0.0
	return _get_active_turkey_pet_mana_save_chance_for_level(_get_pet_level(TURKEY_PET_ID))

func _get_active_turkey_pet_mana_save_chance_for_level(level_value: int) -> float:
	return TURKEY_PET_MANA_SAVE_CHANCE_AT_MAX * (float(clampi(level_value, 1, FOX_PET_LEVEL_MAX)) / float(FOX_PET_LEVEL_MAX))

func _get_active_ability_cooldown_multiplier() -> float:
	var reduction := _get_active_turkey_pet_cooldown_reduction()
	if humble_king_unlocked:
		reduction += HUMBLE_KING_COOLDOWN_REDUCTION
	return clampf(1.0 - reduction, 0.65, 1.0)

func _trigger_turkey_pet_camouflage() -> void:
	if _equipped_pet_id != TURKEY_PET_ID:
		return
	_turkey_pet_camouflage_until = (Time.get_ticks_msec() / 1000.0) + TURKEY_PET_CAMOUFLAGE_DURATION
	_refresh_skill_derived_stats()
	_update_hud_stats()

func _update_pet_ability_states() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var needs_refresh := false
	if _deer_pet_last_stand_until > 0.0 and now >= _deer_pet_last_stand_until:
		_deer_pet_last_stand_until = -1.0
		_deer_pet_last_stand_shield_current = 0
		needs_refresh = true
	if _turkey_pet_camouflage_until > 0.0 and now >= _turkey_pet_camouflage_until:
		_turkey_pet_camouflage_until = -1.0
		needs_refresh = true
	if needs_refresh:
		_refresh_skill_derived_stats()
		_update_hud_stats()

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
	# Kept in normal canvas order so its child controls render above its backdrop.
	# It is moved to the front whenever opened, after world HUD controls are hidden.
	_skill_tree_overlay.z_index = 0
	_skill_tree_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_skill_tree_overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.015, 0.035, 0.065, 0.72)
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
	panel_style.bg_color = Color(0.012, 0.03, 0.065, 0.98)
	panel_style.border_color = Color(0.19, 0.56, 0.82, 0.88)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(4)
	panel_style.content_margin_left = 10.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_right = 10.0
	panel_style.content_margin_bottom = 10.0
	_skill_tree_panel.add_theme_stylebox_override("panel", panel_style)
	_skill_tree_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 8)
	_skill_tree_panel.add_child(root)

	var header_box := HBoxContainer.new()
	header_box.custom_minimum_size = Vector2(0, 44)
	header_box.add_theme_constant_override("separation", 12)
	root.add_child(header_box)

	var title := Label.new()
	title.text = "THE WORLD TREE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_font_override("font", NECRON_BOOK_FONT)
	title.add_theme_font_size_override("font_size", 22)
	title.modulate = Color(0.92, 0.95, 1.0, 0.95)
	header_box.add_child(title)

	var navigation_hint := Label.new()
	navigation_hint.text = "RMB drag   •   Wheel zoom"
	navigation_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	navigation_hint.add_theme_font_size_override("font_size", 14)
	navigation_hint.add_theme_color_override("font_color", Color(0.66, 0.76, 0.88, 0.90))
	header_box.add_child(navigation_hint)

	_skill_tree_xp_label = Label.new()
	_skill_tree_xp_label.custom_minimum_size = Vector2(124, 0)
	_skill_tree_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skill_tree_xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_skill_tree_xp_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.35, 1.0))
	header_box.add_child(_skill_tree_xp_label)

	_skill_tree_zoom_label = Label.new()
	_skill_tree_zoom_label.custom_minimum_size = Vector2(58, 0)
	_skill_tree_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_tree_zoom_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_skill_tree_zoom_label.add_theme_color_override("font_color", Color(0.74, 0.84, 1.0, 0.95))
	header_box.add_child(_skill_tree_zoom_label)
	_update_skill_tree_zoom_label()

	var center_tree_button := Button.new()
	center_tree_button.text = "Center [R]"
	center_tree_button.custom_minimum_size = Vector2(132, 42)
	center_tree_button.pressed.connect(_center_skill_tree_view)
	_apply_skill_tree_ui_button_style(center_tree_button)
	header_box.add_child(center_tree_button)

	var skilltree_close_btn := Button.new()
	skilltree_close_btn.text = "Close"
	skilltree_close_btn.custom_minimum_size = Vector2(108, 42)
	skilltree_close_btn.pressed.connect(_close_skill_tree)
	_apply_skill_tree_ui_button_style(skilltree_close_btn, true)
	header_box.add_child(skilltree_close_btn)

	_skill_tree_scroll = ScrollContainer.new()
	_skill_tree_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_tree_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_skill_tree_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_skill_tree_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_skill_tree_scroll.mouse_default_cursor_shape = Control.CURSOR_DRAG
	root.add_child(_skill_tree_scroll)

	_skill_tree_graph = Control.new()
	_skill_tree_graph.custom_minimum_size = SKILL_TREE_GRAPH_BASE_SIZE * _skill_tree_zoom
	_skill_tree_graph.mouse_filter = Control.MOUSE_FILTER_PASS
	_skill_tree_scroll.add_child(_skill_tree_graph)

	_skill_tree_content = Control.new()
	_skill_tree_content.custom_minimum_size = SKILL_TREE_GRAPH_BASE_SIZE
	_skill_tree_content.size = SKILL_TREE_GRAPH_BASE_SIZE
	_skill_tree_content.scale = Vector2.ONE * _skill_tree_zoom
	_skill_tree_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_skill_tree_graph.add_child(_skill_tree_content)

	var graph_bg := ColorRect.new()
	graph_bg.position = Vector2.ZERO
	graph_bg.size = SKILL_TREE_GRAPH_BASE_SIZE
	graph_bg.color = Color(0.01, 0.04, 0.11, 0.55)
	graph_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_tree_content.add_child(graph_bg)

	# A deterministic star field gives the constellation room depth without
	# distracting from the readable skill paths or changing between openings.
	for star_index in range(180):
		var star := ColorRect.new()
		var star_x := fposmod(float((star_index * 104729) + 181), SKILL_TREE_GRAPH_BASE_SIZE.x)
		var star_y := fposmod(float((star_index * 224737) + 337), SKILL_TREE_GRAPH_BASE_SIZE.y)
		var star_size := 2.0 if star_index % 11 == 0 else 1.0
		var star_alpha := 0.42 if star_index % 11 == 0 else 0.20
		star.position = Vector2(star_x, star_y)
		star.size = Vector2.ONE * star_size
		star.color = Color(0.64, 0.82, 1.0, star_alpha)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_skill_tree_content.add_child(star)

	_core_center = SKILL_TREE_GRAPH_BASE_SIZE * 0.5
	var node_step := SKILL_TREE_NODE_STEP
	var skill_styles := {
		"HEALTH": {"dir": Vector2(-0.82, -0.58), "color": Color(0.24, 0.93, 0.48, 1.0)},
		"ATTACK": {"dir": Vector2(0.82, -0.58), "color": Color(0.98, 0.54, 0.20, 1.0)},
		"DEFENSE": {"dir": Vector2(-0.88, 0.46), "color": Color(0.38, 0.72, 1.0, 1.0)},
		"SPEED": {"dir": Vector2(0.0, -1.0), "color": Color(1.0, 0.90, 0.22, 1.0)},
		"CRIT": {"dir": Vector2(0.90, 0.42), "color": Color(0.95, 0.25, 0.30, 1.0)}
	}

	_core_visual_root = Node2D.new()
	_core_visual_root.position = _core_center
	_skill_tree_content.add_child(_core_visual_root)

	_core_visual_aura = Polygon2D.new()
	_core_visual_root.add_child(_core_visual_aura)

	_core_visual_outer = Polygon2D.new()
	_core_visual_root.add_child(_core_visual_outer)

	_core_visual_inner = Polygon2D.new()
	_core_visual_root.add_child(_core_visual_inner)

	_core_visual_ring = Line2D.new()
	_core_visual_ring.closed = true
	_core_visual_ring.antialiased = true
	_core_visual_ring.width = 6.0
	_core_visual_root.add_child(_core_visual_ring)
	for radius in [node_step * 5.0, node_step * 10.0, node_step * 15.0]:
		var guide_ring := Line2D.new()
		guide_ring.points = _make_circle(radius, 64)
		guide_ring.closed = true
		guide_ring.width = 1.0
		guide_ring.default_color = Color(0.54, 0.72, 0.84, 0.12)
		guide_ring.antialiased = true
		_skill_tree_content.add_child(guide_ring)

	var crown_radius := node_step * float(SKILL_MAX_LEVEL)
	_skill_outer_ring_bark = Line2D.new()
	_skill_outer_ring_bark.position = _core_center
	_skill_outer_ring_bark.points = _make_circle(crown_radius, 160)
	_skill_outer_ring_bark.closed = true
	_skill_outer_ring_bark.width = 14.0
	_skill_outer_ring_bark.default_color = Color(0.28, 0.15, 0.065, 0.82)
	_skill_outer_ring_bark.antialiased = true
	_skill_tree_content.add_child(_skill_outer_ring_bark)

	_skill_outer_ring_vine = Line2D.new()
	_skill_outer_ring_vine.position = _core_center
	_skill_outer_ring_vine.points = _make_circle(crown_radius, 160)
	_skill_outer_ring_vine.closed = true
	_skill_outer_ring_vine.width = 4.0
	_skill_outer_ring_vine.default_color = Color(0.40, 0.82, 0.32, 0.62)
	_skill_outer_ring_vine.antialiased = true
	_skill_tree_content.add_child(_skill_outer_ring_vine)

	_center_node_button = _make_skill_node_button(Color(0.95, 0.90, 0.22, 1.0), "CORE")
	_center_node_button.position = _node_top_left(_core_center, 90.0)
	_center_node_button.pressed.connect(_on_core_upgrade_pressed)
	_decorate_skill_tree_button(_center_node_button, "CORE", "", Vector2(154.0, 154.0), 4.0)
	var core_button_caption := _center_node_button.get_node_or_null("SkillCaption") as Label
	if core_button_caption != null:
		core_button_caption.visible = false
	_skill_tree_content.add_child(_center_node_button)

	_core_caption_label = Label.new()
	_core_caption_label.custom_minimum_size = Vector2(240, 54)
	_core_caption_label.position = _core_center + Vector2(-120, 122)
	_core_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_core_caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_core_caption_label.add_theme_font_size_override("font_size", 18)
	_core_caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_tree_content.add_child(_core_caption_label)
	_update_core_visual()

	_skill_nodes_by_id.clear()
	_skill_lines_by_id.clear()
	_skill_path_title_labels.clear()
	_skill_path_root_labels.clear()
	_hybrid_skill_nodes.clear()
	_hybrid_skill_lines.clear()

	for skill_id in SKILL_IDS:
		_skill_nodes_by_id[skill_id] = []
		_skill_lines_by_id[skill_id] = []
		var style: Dictionary = skill_styles[skill_id]
		var direction: Vector2 = (style["dir"] as Vector2).normalized()
		var color: Color = style["color"] as Color
		var path_label := Label.new()
		var label_offset := Vector2(-direction.y, direction.x) * 48.0
		var label_center := _core_center + (direction * node_step * 3.45) + label_offset
		path_label.position = label_center - Vector2(82.0, 12.0)
		path_label.size = Vector2(164.0, 24.0)
		path_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		path_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		path_label.add_theme_font_size_override("font_size", 12)
		path_label.add_theme_constant_override("outline_size", 3)
		path_label.add_theme_color_override("font_outline_color", Color(0.005, 0.015, 0.04, 0.96))
		path_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_skill_tree_content.add_child(path_label)
		_skill_path_root_labels[skill_id] = path_label

		for i in range(SKILL_MAX_LEVEL):
			var distance := node_step * float(i + 1)
			var skill_center := _core_center + (direction * distance)
			var is_fruit := i == SKILL_MAX_LEVEL - 1
			var current_half_size := SKILL_TREE_FRUIT_HALF_SIZE if is_fruit else SKILL_TREE_BRANCH_HALF_SIZE
			var previous_half_size := SKILL_TREE_CORE_CONNECTION_RADIUS if i == 0 else SKILL_TREE_BRANCH_HALF_SIZE

			var previous_center := _core_center if i == 0 else _core_center + (direction * node_step * float(i))
			var line := _make_connector_line(
				previous_center,
				skill_center,
				Color(0.40, 0.23, 0.09, 0.96).lerp(color, 0.18),
				previous_half_size,
				current_half_size,
				maxf(4.0, 10.0 - (float(i) * 0.28))
			)
			line.visible = false
			_skill_tree_content.add_child(line)
			(_skill_lines_by_id[skill_id] as Array).append(line)

			var skill_node := _make_path_node_button(skill_id, color) if is_fruit else _make_branch_node_button(color)
			skill_node.position = _node_top_left(skill_center, current_half_size)
			skill_node.pressed.connect(_on_skill_upgrade_pressed.bind(skill_id))
			skill_node.visible = false
			if is_fruit:
				_decorate_skill_tree_button(skill_node, skill_id, "MAX", Vector2(68.0, 68.0), 5.0)
			else:
				_decorate_branch_knot(skill_node, direction, color, i)
			_skill_tree_content.add_child(skill_node)
			(_skill_nodes_by_id[skill_id] as Array).append(skill_node)

			if is_fruit:
				var path_title := Label.new()
				path_title.text = "%s FRUIT" % skill_id
				path_title.position = skill_center + (direction * 82.0) - Vector2(80.0, 14.0)
				path_title.size = Vector2(160.0, 28.0)
				path_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				path_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				path_title.add_theme_font_size_override("font_size", 14)
				path_title.add_theme_color_override("font_color", color.lightened(0.18))
				path_title.add_theme_constant_override("outline_size", 4)
				path_title.add_theme_color_override("font_outline_color", Color(0.01, 0.025, 0.06, 0.98))
				path_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_skill_tree_content.add_child(path_title)
				_skill_path_title_labels[skill_id] = path_title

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
		var left_direction := (left_style["dir"] as Vector2).normalized()
		var right_direction := (right_style["dir"] as Vector2).normalized()
		var left_center := _core_center + (left_direction * crown_radius)
		var right_center := _core_center + (right_direction * crown_radius)
		var hybrid_direction := (left_direction + right_direction).normalized()
		var hybrid_center := _core_center + (hybrid_direction * crown_radius)
		var hybrid_style: Dictionary = HYBRID_SKILL_STYLES.get(hybrid_id, {})
		var hybrid_color: Color = hybrid_style.get("color", Color(1.0, 1.0, 1.0, 1.0))
		var hybrid_caption := String(hybrid_style.get("caption", hybrid_id))

		var left_line := _make_connector_line(left_center, hybrid_center, Color(hybrid_color.r, hybrid_color.g, hybrid_color.b, 0.58), SKILL_TREE_FRUIT_HALF_SIZE, SKILL_TREE_FRUIT_HALF_SIZE, 4.0)
		left_line.visible = false
		_skill_tree_content.add_child(left_line)
		var right_line := _make_connector_line(right_center, hybrid_center, Color(hybrid_color.r, hybrid_color.g, hybrid_color.b, 0.58), SKILL_TREE_FRUIT_HALF_SIZE, SKILL_TREE_FRUIT_HALF_SIZE, 4.0)
		right_line.visible = false
		_skill_tree_content.add_child(right_line)
		_hybrid_skill_lines[hybrid_id] = [left_line, right_line]

		var hybrid_node := _make_path_node_button(hybrid_caption, hybrid_color)
		hybrid_node.position = _node_top_left(hybrid_center, SKILL_TREE_FRUIT_HALF_SIZE)
		hybrid_node.pressed.connect(_on_hybrid_skill_upgrade_pressed.bind(hybrid_id))
		hybrid_node.visible = false
		_decorate_skill_tree_button(hybrid_node, hybrid_id, hybrid_caption, Vector2(68.0, 68.0), 5.0)
		_skill_tree_content.add_child(hybrid_node)
		_hybrid_skill_nodes[hybrid_id] = hybrid_node

	# The trunks terminate behind the crystal so the core reads as their shared
	# physical connector instead of another node sitting beside the branches.
	_skill_tree_content.move_child(_center_node_button, _skill_tree_content.get_child_count() - 1)
	_skill_tree_content.move_child(_core_caption_label, _skill_tree_content.get_child_count() - 1)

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

	var stats_style := _make_skill_tree_ui_texture_style(Vector2i(0, 0), 36.0, 14.0)
	_skill_tree_stats_panel.add_theme_stylebox_override("panel", stats_style)
	_skill_tree_stats_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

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
	_apply_skill_tree_ui_button_style(_speed_ult_toggle_button)
	ult_toggle_row.add_child(_speed_ult_toggle_button)

	_crit_ult_toggle_button = Button.new()
	_crit_ult_toggle_button.custom_minimum_size = Vector2(180, 34)
	_crit_ult_toggle_button.pressed.connect(_on_crit_ult_toggle_pressed)
	_apply_skill_tree_ui_button_style(_crit_ult_toggle_button)
	ult_toggle_row.add_child(_crit_ult_toggle_button)

func _on_core_upgrade_pressed() -> void:
	if core_stage >= MAX_CORE_STAGE:
		return
	var cost := _get_next_core_upgrade_cost()
	if skill_xp < cost:
		if _feedback_label != null:
			_feedback_label.text = "You need %d Skill XP for Core Stage %d" % [cost, core_stage + 1]
		return
	var reopen_skill_tree_after := _skill_tree_open
	skill_xp -= cost
	core_stage += 1
	core_skill_unlocked = true
	_refresh_skill_derived_stats()
	_update_skill_tree_ui()
	_update_hud_stats()
	_update_cooldown_ui()
	_update_stamina_bar()
	if _feedback_label != null:
		_feedback_label.text = "Core Stage %d unlocked" % core_stage
	_save_persistent_state()
	_show_core_stage_upgrade_prompts(core_stage, reopen_skill_tree_after)

func _open_skill_tree() -> void:
	if _skill_tree_panel == null or _skill_tree_overlay == null or _skill_tree_scroll == null:
		return
	_skill_tree_open = true
	_skill_tree_show_stats = false
	_dragging_tree = false
	_skill_tree_overlay.visible = true
	_skill_tree_overlay.move_to_front()
	_set_skill_tree_world_hud_visible(false)
	_set_edge_nav_visible(false)
	_refresh_mouse_mode()
	get_tree().paused = true
	_update_skill_tree_ui()
	_set_skill_tree_zoom(0.82)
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
	_set_skill_tree_world_hud_visible(true)
	_set_edge_nav_visible(true)
	_refresh_mouse_mode()
	get_tree().paused = false
	_dragging_tree = false

func _set_skill_tree_world_hud_visible(show_world_hud: bool) -> void:
	var world_hud_controls: Array[Control] = [
		_hud_panel,
		_spirit_hud_panel,
		_quest_hud_panel,
		_clock_panel,
	]
	if not show_world_hud:
		_skill_tree_hidden_hud_visibility.clear()
		for hud_control in world_hud_controls:
			if hud_control == null:
				continue
			_skill_tree_hidden_hud_visibility[hud_control.get_instance_id()] = hud_control.visible
			hud_control.visible = false
		return
	for hud_control in world_hud_controls:
		if hud_control == null:
			continue
		var control_id := hud_control.get_instance_id()
		if _skill_tree_hidden_hud_visibility.has(control_id):
			hud_control.visible = bool(_skill_tree_hidden_hud_visibility[control_id])
	_skill_tree_hidden_hud_visibility.clear()

func _on_skill_upgrade_pressed(skill_id: String) -> void:
	if not core_skill_unlocked:
		return
	var level_value := _get_skill_level(skill_id)
	if level_value >= SKILL_MAX_LEVEL:
		return
	if not _can_upgrade_skill_path(skill_id):
		if _feedback_label != null:
			_feedback_label.text = "Reach Core Stage %d to unlock another path" % _get_required_core_stage_for_skill_path(skill_id)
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
	if _skill_tree_xp_label != null:
		_skill_tree_xp_label.text = "Skill XP  %d" % skill_xp
	if _level_label != null:
		_update_level_label()
	if core_stage <= 0:
		_set_skill_tree_button_caption(_center_node_button, "CORE\n10 XP")
	elif core_stage >= MAX_CORE_STAGE:
		_set_skill_tree_button_caption(_center_node_button, "CORE\nS5")
	else:
		_set_skill_tree_button_caption(_center_node_button, "CORE\nS%d" % core_stage)
	if _core_caption_label != null:
		_core_caption_label.visible = true
		var stage_name := String(CORE_STAGE_NAMES[clampi(core_stage, 0, MAX_CORE_STAGE)])
		_core_caption_label.text = "Core Stage %d / %d\n%s" % [core_stage, MAX_CORE_STAGE, stage_name]
		_core_caption_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.78, 0.92))
	_center_node_button.disabled = core_stage >= MAX_CORE_STAGE or skill_xp < _get_next_core_upgrade_cost()
	_apply_core_stage_button_visual()
	_center_node_button.tooltip_text = _get_core_tooltip()

	var maxed_base_paths := 0
	for skill_id in SKILL_IDS:
		var nodes_variant: Variant = _skill_nodes_by_id.get(skill_id, [])
		var lines_variant: Variant = _skill_lines_by_id.get(skill_id, [])
		var nodes: Array = nodes_variant as Array
		var lines: Array = lines_variant as Array
		var level_value := _get_skill_level(skill_id)
		if level_value >= SKILL_MAX_LEVEL:
			maxed_base_paths += 1
		var can_upgrade_path := _can_upgrade_skill_path(skill_id)
		for i in range(nodes.size()):
			var is_purchased := core_skill_unlocked and i < level_value
			var is_next := core_skill_unlocked and i == level_value and level_value < SKILL_MAX_LEVEL
			var is_first_locked := not core_skill_unlocked and i == 0
			# Locked routes remain as dim seedlings, so the World Tree still reads as
			# a living five-branch structure instead of one lonely diagonal.
			var is_dormant_preview := core_skill_unlocked and level_value <= 0 and not can_upgrade_path and i < 3
			var node: Button = nodes[i] as Button
			var line: ColorRect = lines[i] as ColorRect
			if line != null:
				line.visible = is_purchased or is_dormant_preview
				line.modulate = Color(1.0, 1.0, 1.0, 0.28) if is_dormant_preview else Color.WHITE
			if node == null:
				continue
			node.visible = is_purchased or is_next or is_first_locked or is_dormant_preview
			_set_skill_tree_button_caption(node, "MAX" if i == SKILL_MAX_LEVEL - 1 else "%02d" % (i + 1))
			node.disabled = not is_next or (not can_upgrade_path) or skill_xp < _get_next_upgrade_cost()
			if is_dormant_preview:
				node.modulate = Color(0.58, 0.68, 0.78, 0.46)
				node.tooltip_text = "Dormant branch — unlock Core Stage %d to grow this route." % _get_required_core_stage_for_skill_path(skill_id)
			else:
				node.modulate = Color.WHITE if (is_purchased or (is_next and can_upgrade_path)) else Color(1.0, 1.0, 1.0, 0.55)
				node.tooltip_text = _get_skill_tooltip(skill_id)
		var title_variant: Variant = _skill_path_title_labels.get(skill_id, null)
		if title_variant is Label:
			var path_title := title_variant as Label
			path_title.visible = not nodes.is_empty() and nodes[-1] is Button and (nodes[-1] as Button).visible
		var root_label_variant: Variant = _skill_path_root_labels.get(skill_id, null)
		if root_label_variant is Label:
			var root_label := root_label_variant as Label
			var required_stage := _get_required_core_stage_for_skill_path(skill_id)
			if level_value >= SKILL_MAX_LEVEL:
				root_label.text = "%s  •  FRUIT" % skill_id
			elif level_value > 0:
				root_label.text = "%s  •  %d / %d" % [skill_id, level_value, SKILL_MAX_LEVEL]
			elif can_upgrade_path:
				root_label.text = "%s  •  CHOOSE" % skill_id
			else:
				root_label.text = "%s  •  S%d" % [skill_id, required_stage]
			root_label.visible = core_skill_unlocked or level_value > 0
			root_label.add_theme_color_override("font_color", Color(0.78, 0.86, 0.98, 0.46) if not can_upgrade_path and level_value <= 0 else Color(0.92, 0.97, 1.0, 0.94))

	if _skill_outer_ring_bark != null:
		_skill_outer_ring_bark.default_color = Color(0.28, 0.15, 0.065, 0.68 + (float(maxed_base_paths) * 0.05))
	if _skill_outer_ring_vine != null:
		_skill_outer_ring_vine.default_color = Color(0.40, 0.82, 0.32, 0.24 + (float(maxed_base_paths) * 0.13))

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
		_set_skill_tree_button_caption(hybrid_button, "%s  %d" % [hybrid_caption, hybrid_level + 1])
		hybrid_button.disabled = not hybrid_unlocked or skill_xp < _get_next_upgrade_cost()
		hybrid_button.modulate = Color(1.0, 1.0, 1.0, 1.0) if hybrid_unlocked else Color(1.0, 1.0, 1.0, 0.45)
		hybrid_button.tooltip_text = _get_skill_tooltip(hybrid_id)

	if _skill_tree_stats_panel != null:
		_skill_tree_stats_panel.visible = _skill_tree_show_stats
	if _skill_tree_stats_label != null:
		var attack_ready := _attack_cooldown != null and _attack_cooldown.is_stopped() and not attack_in_progress
		var dash_ready := can_dash and not is_dashing
		_skill_tree_stats_label.text = "ATK %d   FER %d%%   DEF %d   TDEF %d   SPD %.0f   CRIT %.0f%%   INT %d\nSkill XP %d   HP %d/%d   STA %.0f/%.0f   MANA %.0f/%.0f   REGEN %d\nAttack %s   Dash %s   AS x%.2f   CDMG x%.2f   RNG +%.0f\nHighest DMG %d\nLv: HP %d  ATK %d  DEF %d  SPD %d  CRIT %d\nWeb: AS %d  CD %d  TD %d  STA %d  REG %d\nRebirth Bonus: x%.2f  (%d runs >1000)" % [
			current_attack,
			current_ferocity,
			current_defense,
			current_true_defense,
			_get_effective_speed(),
			_get_effective_crit_chance() * 100.0,
			current_intelligence,
			skill_xp,
			current_health,
			current_max_health,
			current_stamina,
			_get_effective_stamina_max(),
			current_mana,
			_get_effective_max_mana(),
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
	_sync_skill_tree_pan_position()

func _set_skill_tree_zoom(new_zoom: float, focus_in_view: Vector2 = Vector2.INF) -> void:
	if _skill_tree_scroll == null or _skill_tree_graph == null or _skill_tree_content == null:
		return
	var old_zoom := _skill_tree_zoom
	_skill_tree_zoom = clampf(new_zoom, SKILL_TREE_ZOOM_MIN, SKILL_TREE_ZOOM_MAX)
	_update_skill_tree_zoom_label()
	if is_equal_approx(old_zoom, _skill_tree_zoom):
		return

	var view_size := _skill_tree_scroll.size
	var zoom_focus := view_size * 0.5
	if is_finite(focus_in_view.x) and is_finite(focus_in_view.y):
		zoom_focus = Vector2(
			clampf(focus_in_view.x, 0.0, view_size.x),
			clampf(focus_in_view.y, 0.0, view_size.y)
		)
	var old_scroll := Vector2(
		float(_skill_tree_scroll.scroll_horizontal),
		float(_skill_tree_scroll.scroll_vertical)
	)
	var anchored_graph_position := (old_scroll + zoom_focus) / old_zoom

	_skill_tree_graph.custom_minimum_size = SKILL_TREE_GRAPH_BASE_SIZE * _skill_tree_zoom
	_skill_tree_content.scale = Vector2.ONE * _skill_tree_zoom

	var new_scroll := (anchored_graph_position * _skill_tree_zoom) - zoom_focus
	_skill_tree_scroll.scroll_horizontal = maxi(0, int(new_scroll.x))
	_skill_tree_scroll.scroll_vertical = maxi(0, int(new_scroll.y))
	_sync_skill_tree_pan_position()

func _handle_skill_tree_navigation_input(event: InputEvent) -> bool:
	if not _skill_tree_open or _skill_tree_scroll == null:
		return false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			if mb.pressed:
				if not _is_mouse_over_skill_tree_canvas(mb.position):
					return false
				_dragging_tree = true
				_drag_last_mouse = mb.position
				_sync_skill_tree_pan_position()
				return true
			if _dragging_tree:
				_dragging_tree = false
				return true
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and _is_mouse_over_skill_tree_canvas(mb.position):
			_set_skill_tree_zoom(_skill_tree_zoom + SKILL_TREE_ZOOM_STEP, _get_skill_tree_mouse_focus())
			return true
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and _is_mouse_over_skill_tree_canvas(mb.position):
			_set_skill_tree_zoom(_skill_tree_zoom - SKILL_TREE_ZOOM_STEP, _get_skill_tree_mouse_focus())
			return true
	if event is InputEventMouseMotion and _dragging_tree:
		var mm := event as InputEventMouseMotion
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
			_dragging_tree = false
			return false
		_pan_skill_tree_by(mm.relative)
		_drag_last_mouse = mm.position
		return true
	return false

func _is_mouse_over_skill_tree_canvas(viewport_position: Vector2) -> bool:
	return _skill_tree_scroll != null and _skill_tree_scroll.get_global_rect().has_point(viewport_position)

func _pan_skill_tree_by(pointer_delta: Vector2) -> void:
	if _skill_tree_scroll == null:
		return
	_skill_tree_pan_position -= pointer_delta
	_skill_tree_scroll.scroll_horizontal = maxi(0, int(round(_skill_tree_pan_position.x)))
	_skill_tree_scroll.scroll_vertical = maxi(0, int(round(_skill_tree_pan_position.y)))
	_sync_skill_tree_pan_position()

func _sync_skill_tree_pan_position() -> void:
	if _skill_tree_scroll == null:
		return
	_skill_tree_pan_position = Vector2(
		float(_skill_tree_scroll.scroll_horizontal),
		float(_skill_tree_scroll.scroll_vertical)
	)

func _update_skill_tree_zoom_label() -> void:
	if _skill_tree_zoom_label != null:
		_skill_tree_zoom_label.text = "%d%%" % int(round(_skill_tree_zoom * 100.0))

func _get_skill_tree_mouse_focus() -> Vector2:
	if _skill_tree_scroll == null:
		return Vector2.INF
	return get_viewport().get_mouse_position() - _skill_tree_scroll.get_global_rect().position

func _make_connector_line(
	from_pos: Vector2,
	to_pos: Vector2,
	color: Color,
	trim_start: float = 0.0,
	trim_end: float = 0.0,
	thickness: float = 4.0
) -> ColorRect:
	var line := ColorRect.new()
	var full_delta := to_pos - from_pos
	var direction := full_delta.normalized()
	var start_pos := from_pos + (direction * trim_start)
	var end_pos := to_pos - (direction * trim_end)
	var delta := end_pos - start_pos
	# Layer a warm sap vein over dark bark so trunks read as grown wood rather
	# than a single flat coloured bar.
	line.color = color.darkened(0.52)
	line.position = start_pos
	line.size = Vector2(maxf(0.0, delta.length()), thickness)
	line.rotation = delta.angle()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sap_vein := ColorRect.new()
	sap_vein.color = color.lightened(0.12)
	sap_vein.position = Vector2(0.0, maxf(1.0, floorf(thickness * 0.32)))
	sap_vein.size = Vector2(line.size.x, maxf(1.0, floorf(thickness * 0.22)))
	sap_vein.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(sap_vein)
	return line

func _node_top_left(center_pos: Vector2, half_size: float) -> Vector2:
	return center_pos - Vector2(half_size, half_size)

func _get_skill_tree_icon_texture(skill_id: String) -> Texture2D:
	if _skill_tree_icon_cache.has(skill_id):
		return _skill_tree_icon_cache[skill_id] as Texture2D
	if not SKILL_TREE_ICON_CELLS.has(skill_id):
		return null
	var grid_position := SKILL_TREE_ICON_CELLS[skill_id] as Vector2i
	var cell_size := Vector2(
		float(SKILL_TREE_ICON_ATLAS.get_width()) / 4.0,
		float(SKILL_TREE_ICON_ATLAS.get_height()) / 3.0
	)
	var inset := cell_size * 0.05
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = SKILL_TREE_ICON_ATLAS
	atlas_texture.region = Rect2(
		Vector2(grid_position) * cell_size + inset,
		cell_size - (inset * 2.0)
	)
	atlas_texture.filter_clip = true
	_skill_tree_icon_cache[skill_id] = atlas_texture
	return atlas_texture

func _get_core_stage_icon_texture(stage_value: int) -> Texture2D:
	if stage_value <= 0:
		return _get_skill_tree_icon_texture("CORE")
	var safe_stage := clampi(stage_value, 1, MAX_CORE_STAGE)
	if _core_stage_icon_cache.has(safe_stage):
		return _core_stage_icon_cache[safe_stage] as Texture2D
	var cell_index := safe_stage - 1
	var grid_position := Vector2i(cell_index % 3, cell_index / 3)
	var cell_size := Vector2(
		float(CORE_STAGE_ICON_ATLAS.get_width()) / 3.0,
		float(CORE_STAGE_ICON_ATLAS.get_height()) / 2.0
	)
	var stage_inset_ratios := [0.20, 0.16, 0.10, 0.05, 0.03]
	var inset := cell_size * float(stage_inset_ratios[safe_stage - 1])
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = CORE_STAGE_ICON_ATLAS
	atlas_texture.region = Rect2(
		Vector2(grid_position) * cell_size + inset,
		cell_size - (inset * 2.0)
	)
	atlas_texture.filter_clip = true
	_core_stage_icon_cache[safe_stage] = atlas_texture
	return atlas_texture

func _get_lifebloom_prism_icon_texture() -> Texture2D:
	const CACHE_KEY := "lifebloom_prism_icon"
	if _core_stage_icon_cache.has(CACHE_KEY):
		return _core_stage_icon_cache[CACHE_KEY] as Texture2D
	var cell_size := Vector2(
		float(CORE_STAGE_ICON_ATLAS.get_width()) / 3.0,
		float(CORE_STAGE_ICON_ATLAS.get_height()) / 2.0
	)
	var inset := cell_size * 0.12
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = CORE_STAGE_ICON_ATLAS
	atlas_texture.region = Rect2((Vector2(2.0, 1.0) * cell_size) + inset, cell_size - (inset * 2.0))
	atlas_texture.filter_clip = true
	_core_stage_icon_cache[CACHE_KEY] = atlas_texture
	return atlas_texture

func _get_skill_tree_ui_frame_texture(grid_position: Vector2i) -> Texture2D:
	var safe_position := Vector2i(clampi(grid_position.x, 0, 2), clampi(grid_position.y, 0, 1))
	var cache_key := "%d_%d" % [safe_position.x, safe_position.y]
	if _skill_tree_ui_frame_cache.has(cache_key):
		return _skill_tree_ui_frame_cache[cache_key] as Texture2D
	var cell_size := Vector2(
		float(SKILL_TREE_UI_FRAME_ATLAS.get_width()) / 3.0,
		float(SKILL_TREE_UI_FRAME_ATLAS.get_height()) / 2.0
	)
	var inset := Vector2(cell_size.x * 0.045, cell_size.y * 0.055)
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = SKILL_TREE_UI_FRAME_ATLAS
	atlas_texture.region = Rect2(Vector2(safe_position) * cell_size + inset, cell_size - (inset * 2.0))
	atlas_texture.filter_clip = true
	_skill_tree_ui_frame_cache[cache_key] = atlas_texture
	return atlas_texture

func _make_skill_tree_ui_texture_style(
	grid_position: Vector2i,
	texture_margin: float = 24.0,
	content_margin: float = 10.0,
	tint: Color = Color.WHITE
) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = _get_skill_tree_ui_frame_texture(grid_position)
	style.texture_margin_left = texture_margin
	style.texture_margin_top = texture_margin
	style.texture_margin_right = texture_margin
	style.texture_margin_bottom = texture_margin
	style.content_margin_left = content_margin
	style.content_margin_top = content_margin
	style.content_margin_right = content_margin
	style.content_margin_bottom = content_margin
	style.modulate_color = tint
	style.draw_center = true
	return style

func _apply_skill_tree_ui_button_style(button: Button, danger: bool = false) -> void:
	if button == null:
		return
	var normal_cell := Vector2i(2, 1) if danger else Vector2i(0, 0)
	var hover_cell := Vector2i(2, 1) if danger else Vector2i(1, 0)
	var pressed_cell := Vector2i(2, 1) if danger else Vector2i(2, 0)
	var normal := _make_skill_tree_ui_texture_style(normal_cell, 8.0, 10.0)
	var hover_tint := Color(1.0, 0.88, 0.88, 1.0) if danger else Color.WHITE
	var hover := _make_skill_tree_ui_texture_style(hover_cell, 8.0, 10.0, hover_tint)
	var pressed := _make_skill_tree_ui_texture_style(pressed_cell, 8.0, 10.0)
	var disabled := normal.duplicate() as StyleBoxTexture
	disabled.modulate_color = Color(0.46, 0.52, 0.62, 0.72)
	button.flat = false
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color(0.06, 0.10, 0.18, 1.0))

func _decorate_skill_tree_button(
	button: Button,
	skill_id: String,
	caption: String,
	icon_size: Vector2 = Vector2(42.0, 42.0),
	icon_top: float = 5.0
) -> void:
	if button == null:
		return
	button.text = ""
	button.clip_contents = true
	var button_size := button.custom_minimum_size
	var icon_rect := TextureRect.new()
	icon_rect.name = "SkillIcon"
	icon_rect.texture = _get_skill_tree_icon_texture(skill_id)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.position = Vector2((button_size.x - icon_size.x) * 0.5, icon_top)
	icon_rect.size = icon_size
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon_rect)

	var caption_label := Label.new()
	caption_label.name = "SkillCaption"
	caption_label.position = Vector2(4.0, icon_top + icon_size.y - 2.0)
	caption_label.size = Vector2(button_size.x - 8.0, button_size.y - caption_label.position.y - 4.0)
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption_label.add_theme_font_size_override("font_size", 12 if button_size.x <= 90.0 else 13)
	caption_label.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0, 1.0))
	caption_label.add_theme_constant_override("outline_size", 2)
	caption_label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.06, 0.96))
	caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(caption_label)
	_set_skill_tree_button_caption(button, caption)

func _set_skill_tree_button_caption(button: Button, caption: String) -> void:
	if button == null:
		return
	var caption_label := button.get_node_or_null("SkillCaption") as Label
	if caption_label != null:
		caption_label.text = caption
	else:
		button.text = caption

func _make_path_node_button(caption: String, color: Color) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.custom_minimum_size = Vector2(108, 108)
	btn.flat = false
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var normal := _make_skill_tree_ui_texture_style(Vector2i(2, 0), 24.0, 8.0, Color.WHITE.lerp(color, 0.12))
	var hover := _make_skill_tree_ui_texture_style(Vector2i(1, 0), 24.0, 8.0, Color.WHITE.lerp(color, 0.10))
	var disabled := _make_skill_tree_ui_texture_style(Vector2i(0, 0), 24.0, 8.0, Color(0.42, 0.46, 0.56, 0.72))
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn

func _make_branch_node_button(color: Color) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(54, 54)
	btn.flat = false
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 11)
	btn.add_theme_color_override("font_color", Color(0.94, 0.88, 0.70, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.55, 0.42, 0.88))
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.075, 0.046, 0.022, 0.98).lerp(color, 0.14)
	normal.border_color = Color(0.42, 0.24, 0.08, 1.0).lerp(color, 0.30)
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(2)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.56)
	normal.shadow_size = 3
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = normal.bg_color.lightened(0.18)
	hover.border_color = color.lightened(0.30)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.045, 0.033, 0.025, 0.80)
	disabled.border_color = Color(0.28, 0.24, 0.16, 0.70)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn

func _decorate_branch_knot(button: Button, direction: Vector2, color: Color, rank_index: int) -> void:
	if button == null or rank_index % 3 != 1:
		return
	var side_sign := -1.0 if (rank_index / 3) % 2 == 0 else 1.0
	var twig := Line2D.new()
	twig.name = "BranchTwig"
	twig.position = Vector2(27.0, 27.0)
	twig.rotation = direction.angle()
	twig.points = PackedVector2Array([
		Vector2(-8.0, 0.0),
		Vector2(7.0, 0.0),
		Vector2(21.0, 15.0 * side_sign),
	])
	twig.width = 5.0
	twig.default_color = Color(0.39, 0.22, 0.08, 0.98).lerp(color, 0.12)
	twig.antialiased = true
	button.add_child(twig)

	var leaf := Polygon2D.new()
	leaf.name = "BranchLeaf"
	leaf.position = twig.points[-1]
	leaf.polygon = PackedVector2Array([
		Vector2(-6.0, 0.0),
		Vector2(0.0, -4.0),
		Vector2(7.0, 0.0),
		Vector2(0.0, 4.0),
	])
	leaf.color = Color(0.34, 0.76, 0.28, 0.90).lerp(color, 0.20)
	twig.add_child(leaf)

func _make_skill_node_button(border_color: Color, caption: String) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.custom_minimum_size = Vector2(180, 180)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxEmpty.new()
	var hover := StyleBoxEmpty.new()
	var disabled := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn

func _update_core_visual() -> void:
	if _core_visual_root == null or _core_visual_outer == null or _core_visual_inner == null or _core_visual_ring == null or _core_visual_aura == null:
		return
	var palette := _get_core_stage_palette()
	_core_visual_root.position = _core_center
	_core_visual_aura.polygon = _make_circle(64.0, 48)
	_core_visual_aura.color = palette.get("aura", Color(0.0, 0.0, 0.0, 0.0))
	_core_visual_aura.visible = false
	_core_visual_outer.polygon = _make_circle(52.0, 48)
	_core_visual_outer.color = palette.get("outer", Color(0.22, 0.24, 0.28, 0.96))
	_core_visual_outer.visible = false
	_core_visual_inner.polygon = _make_circle(30.0, 32)
	_core_visual_inner.color = palette.get("inner", Color(0.42, 0.44, 0.48, 0.92))
	_core_visual_inner.visible = false
	_core_visual_ring.points = _make_circle(57.0, 48)
	_core_visual_ring.default_color = palette.get("ring", Color(0.84, 0.82, 0.76, 0.96))
	_core_visual_ring.visible = false

func _make_circle(radius: float, points: int) -> PackedVector2Array:
	var circle := PackedVector2Array()
	var point_count := maxi(8, points)
	for i in range(point_count):
		var angle := TAU * float(i) / float(point_count)
		circle.append(Vector2(cos(angle), sin(angle)) * radius)
	return circle

func _make_starburst(inner_radius: float, outer_radius: float, points: int) -> PackedVector2Array:
	var burst := PackedVector2Array()
	var point_count := maxi(4, points)
	for i in range(point_count):
		var angle := TAU * float(i) / float(point_count)
		burst.append(Vector2(cos(angle), sin(angle)) * outer_radius)
		var inner_angle := angle + (PI / float(point_count))
		burst.append(Vector2(cos(inner_angle), sin(inner_angle)) * inner_radius)
	return burst

func _apply_core_stage_button_visual() -> void:
	if _center_node_button == null:
		return
	_update_core_visual()
	var palette := _get_core_stage_palette()
	var core_icon := _center_node_button.get_node_or_null("SkillIcon") as TextureRect
	if core_icon != null:
		core_icon.texture = _get_core_stage_icon_texture(core_stage)
		core_icon.modulate = Color(0.72, 0.78, 0.88, 0.82) if _center_node_button.disabled else Color.WHITE
	var normal := StyleBoxEmpty.new()
	var hover := StyleBoxEmpty.new()
	var disabled := StyleBoxEmpty.new()
	_center_node_button.add_theme_stylebox_override("normal", normal)
	_center_node_button.add_theme_stylebox_override("hover", hover)
	_center_node_button.add_theme_stylebox_override("pressed", hover)
	_center_node_button.add_theme_stylebox_override("disabled", disabled)
	_center_node_button.add_theme_color_override("font_color", palette.get("font", Color(0.98, 0.98, 0.98, 1.0)))
	_center_node_button.add_theme_color_override("font_hover_color", palette.get("font", Color(0.98, 0.98, 0.98, 1.0)))
	_center_node_button.add_theme_color_override("font_pressed_color", palette.get("font", Color(0.98, 0.98, 0.98, 1.0)))
	_center_node_button.add_theme_color_override("font_disabled_color", palette.get("font_disabled", Color(0.72, 0.72, 0.72, 0.94)))
	_center_node_button.add_theme_font_size_override("font_size", 16)
	_center_node_button.clip_text = false
	if _core_visual_root != null:
		_core_visual_root.visible = false

func _get_core_stage_palette() -> Dictionary:
	match core_stage:
		1:
			return {
				"bg": Color(0.06, 0.16, 0.32, 0.30),
				"hover": Color(0.10, 0.30, 0.56, 0.38),
				"disabled": Color(0.04, 0.10, 0.20, 0.24),
				"border": Color(0.58, 0.84, 1.0, 1.0),
				"outer": Color(0.12, 0.40, 0.82, 0.98),
				"inner": Color(0.48, 0.78, 1.0, 0.96),
				"ring": Color(0.82, 0.95, 1.0, 1.0),
				"aura": Color(0.34, 0.68, 1.0, 0.20),
				"font": Color(0.96, 0.99, 1.0, 1.0),
				"font_disabled": Color(0.72, 0.84, 0.94, 0.96),
			}
		2:
			return {
				"bg": Color(0.14, 0.28, 0.56, 0.24),
				"hover": Color(0.18, 0.38, 0.74, 0.34),
				"disabled": Color(0.10, 0.18, 0.34, 0.18),
				"border": Color(0.68, 0.86, 1.0, 1.0),
				"outer": Color(0.18, 0.44, 0.92, 0.97),
				"inner": Color(0.62, 0.84, 1.0, 0.94),
				"ring": Color(0.90, 0.97, 1.0, 0.98),
				"aura": Color(0.44, 0.70, 1.0, 0.20),
				"font": Color(0.96, 0.99, 1.0, 1.0),
				"font_disabled": Color(0.80, 0.88, 0.96, 0.96),
			}
		3:
			return {
				"bg": Color(0.50, 0.14, 0.14, 0.24),
				"hover": Color(0.72, 0.18, 0.18, 0.34),
				"disabled": Color(0.32, 0.10, 0.10, 0.18),
				"border": Color(1.0, 0.78, 0.78, 1.0),
				"outer": Color(0.86, 0.20, 0.20, 0.97),
				"inner": Color(1.0, 0.58, 0.48, 0.94),
				"ring": Color(1.0, 0.86, 0.78, 0.98),
				"aura": Color(1.0, 0.40, 0.24, 0.22),
				"font": Color(1.0, 0.96, 0.96, 1.0),
				"font_disabled": Color(0.94, 0.80, 0.80, 0.96),
			}
		4:
			return {
				"bg": Color(0.14, 0.42, 0.16, 0.24),
				"hover": Color(0.22, 0.62, 0.28, 0.34),
				"disabled": Color(0.08, 0.26, 0.10, 0.18),
				"border": Color(0.84, 1.0, 0.82, 1.0),
				"outer": Color(0.20, 0.72, 0.24, 0.97),
				"inner": Color(0.72, 0.98, 0.52, 0.94),
				"ring": Color(0.90, 1.0, 0.82, 0.98),
				"aura": Color(0.44, 1.0, 0.36, 0.20),
				"font": Color(0.98, 1.0, 0.97, 1.0),
				"font_disabled": Color(0.84, 0.94, 0.82, 0.96),
			}
		5:
			return {
				"bg": Color(0.52, 0.34, 0.08, 0.20),
				"hover": Color(0.74, 0.48, 0.12, 0.30),
				"disabled": Color(0.34, 0.22, 0.05, 0.16),
				"border": Color(1.0, 0.86, 0.38, 1.0),
				"outer": Color(0.70, 0.46, 0.16, 0.98),
				"inner": Color(0.92, 0.75, 0.38, 0.96),
				"ring": Color(0.96, 0.88, 0.62, 1.0),
				"aura": Color(0.74, 0.54, 0.22, 0.16),
				"font": Color(0.18, 0.10, 0.02, 1.0),
				"font_disabled": Color(0.38, 0.24, 0.05, 0.96),
				"border_width": 4,
			}
		_:
			return {
				"bg": Color(0.08, 0.10, 0.14, 0.18),
				"hover": Color(0.14, 0.17, 0.24, 0.26),
				"disabled": Color(0.05, 0.07, 0.10, 0.16),
				"border": Color(0.74, 0.68, 0.54, 1.0),
				"outer": Color(0.18, 0.20, 0.24, 0.96),
				"inner": Color(0.34, 0.36, 0.40, 0.94),
				"ring": Color(0.82, 0.78, 0.68, 0.96),
				"aura": Color(0.62, 0.56, 0.42, 0.10),
				"font": Color(0.96, 0.94, 0.88, 1.0),
				"font_disabled": Color(0.72, 0.70, 0.64, 0.96),
			}
const INVENTORY_CONSUMABLE_SHOP_IDS := [
	SMALL_HEAL_POTION_ID,
	MEDIUM_HEAL_POTION_ID,
	BIG_HEAL_POTION_ID,
	WHEAT_ITEM_ID,
	TURKEY_TAMER_ITEM_ID,
	"bait_nebelmade",
	"bait_krabbenstueck",
	"bait_goldflocke",
	"bait_seegras",
	"bait_sternenstaub",
]
