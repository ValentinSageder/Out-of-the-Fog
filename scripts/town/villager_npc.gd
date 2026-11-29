extends CharacterBody2D

## Town villager: wander AI around a home point, lore-npc-style interaction
## (92 px + E / right-click) with trade + fetch quests through the shared town
## UI, rock-throwing hostility while the town hates the player, and flee
## behavior during raids. All persistent state lives in the `towns` autoload.

const CollisionLayersLib := preload("res://scripts/collision_layers.gd")
const TownRegistry := preload("res://scripts/town/town_registry.gd")
const TownSprites := preload("res://scripts/town/town_sprites.gd")

const TOWN_UI_SCRIPT_PATH := "res://scripts/town/town_ui.gd"

const INTERACTION_DISTANCE := 92.0
const WANDER_RADIUS := 90.0
const WALK_SPEED := 38.0
const FLEE_SPEED := 68.0
const IDLE_TIME_MIN := 2.0
const IDLE_TIME_MAX := 5.0
const STROLL_TIMEOUT := 5.0
const HOSTILE_ROCK_RANGE := 160.0
const HOSTILE_ROCK_INTERVAL := 3.0
const HOSTILE_SHOUT_COOLDOWN := 8.0
const HOSTILE_SHOUT_GLOBAL_COOLDOWN := 4.0
const ROCK_DAMAGE := 8
const VILLAGER_MAX_HP := 60
const VILLAGER_KILL_KARMA_GAIN := 100
const PANIC_DURATION := 8.0
const MONSTER_RING_UNEASE_RADIUS := 150.0

## Fallback quests when a configured quest_id is missing from TownRegistry
## (item-fetch per town type; rewards match the town expansion baseline).
const FALLBACK_QUESTS := {
	"farming": {"title": "Bread Before Winter", "text": "Bring me 5 wheat for the ovens.", "type": "item", "item_id": "wheat", "target": 5},
	"mining": {"title": "Lamps in the Dark", "text": "Bring me 3 dungeon slime gel for the mine lamps.", "type": "item", "item_id": "dungeon_slime_gel", "target": 3},
	"fishing": {"title": "Meat for the Smokehouse", "text": "Bring me 2 deer meat to fill the smokehouse.", "type": "item", "item_id": "deer_meat", "target": 2},
}
const FALLBACK_QUEST_REP := 15
const FALLBACK_QUEST_COINS := 40
const FALLBACK_QUEST_XP := 120

const TRADE_STOCK_BY_TYPE := {
	"farming": [
		{"id": "wheat", "name": "Wheat", "buy": 4, "sell": 2},
		{"id": "deer_meat", "name": "Deer Meat", "buy": 12, "sell": 6},
		{"id": "cooked_deer", "name": "Cooked Deer", "buy": 30, "sell": 15},
	],
	"mining": [
		{"id": "dungeon_slime_gel", "name": "Dungeon Slime Gel", "buy": 8, "sell": 4},
		{"id": "dungeon_slime_core", "name": "Dungeon Slime Core", "buy": 60, "sell": 30},
		{"id": "power_tonic", "name": "Power Tonic", "buy": 90, "sell": 45},
	],
	"fishing": [
		{"id": "turkey_drumstick", "name": "Turkey Drumstick", "buy": 14, "sell": 7},
		{"id": "mana_potion", "name": "Mana Potion", "buy": 25, "sell": 12},
		{"id": "small_heal_potion", "name": "Small Healing Potion", "buy": 10, "sell": 5},
	],
}

## DESIGN section 5: the trade loop. A town's own specialty is cheap at home and
## dear abroad, so buying wheat in a farming village and hauling it to the mines
## pays. Each entry lists the good's home town type (where it is stocked at the
## base price) and the sell multiplier every OTHER type pays for it. Foreign
## goods appear as sell-only rows in the stock the villager hands to the trade
## panel; the global social multipliers still apply on top of these prices.
const SPECIALTY_GOODS := [
	{"id": "wheat", "name": "Wheat", "home": "farming", "sell": 2,
		"bonus": {"mining": 3.0, "fishing": 3.0}},
	{"id": "dungeon_slime_gel", "name": "Dungeon Slime Gel", "home": "mining", "sell": 4,
		"bonus": {"farming": 2.0, "fishing": 2.0}},
	{"id": "dungeon_slime_core", "name": "Dungeon Slime Core", "home": "mining", "sell": 30,
		"bonus": {"farming": 2.0, "fishing": 2.0}},
	{"id": "turkey_drumstick", "name": "Turkey Drumstick", "home": "fishing", "sell": 7,
		"bonus": {"farming": 2.0, "mining": 2.0}},
]

const GREETINGS := {
	"farming": {
		"neutral": "Fields are heavy this season, stranger. Mind the scarecrows.",
		"friendly": "Good to see you again, friend! The harvest smells sweeter when you're around.",
		"ruled": "My lord! The fields are yours as far as the fog allows.",
		"occupied": "Keep your voice down... the barbarians took everything. Please, drive them out.",
		"razed": "Ash and cinders... that is all they left us. Help us rebuild, if you can.",
	},
	"mining": {
		"neutral": "Watch your step near the shafts. The mountain owes you nothing.",
		"friendly": "Ha, the fog-walker returns! The forge is warm and so is the welcome.",
		"ruled": "The seams are rich, my lord. The mountain answers to you now.",
		"occupied": "They chained the foreman to his own ore cart... free us, please.",
		"razed": "The tunnels collapsed with the town. Only rubble answers the pick now.",
	},
	"fishing": {
		"neutral": "The nets came up light today. The lake keeps its secrets.",
		"friendly": "Welcome back! We saved you the best catch of the morning.",
		"ruled": "My lord! Fair winds follow your banner across the water.",
		"occupied": "They burned the boats first... we cannot even flee. Help us.",
		"razed": "The docks are gone. The lake took what the fire spared.",
	},
}

const HOSTILE_SHOUTS := [
	"Get out of here, fog-walker! We know your kind!",
	"Take another step and you'll eat a rock!",
	"We don't trade with strangers. Leave!",
]

static var _last_global_shout_at := -1000.0

var town_id: String = ""
var npc_kind: String = "farmer_m"
var npc_name: String = "Villager"
var quest_id: String = ""
var home_position: Vector2 = Vector2.ZERO

var _player: Node2D
var _sprite: AnimatedSprite2D
var _name_label: Label
var _alive := true
var _hp := VILLAGER_MAX_HP
var _idle_left := 2.0
var _strolling := false
var _stroll_target := Vector2.ZERO
var _stroll_left := 0.0
var _fleeing := false
var _panic_until := -1000.0
var _rock_cooldown := 0.0
var _shout_cooldown := 0.0
var _facing := Vector2.DOWN
var _attack_anim_until := -1000.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	add_to_group("town_npc")
	collision_layer = CollisionLayersLib.ACTORS
	collision_mask = CollisionLayersLib.WORLD | CollisionLayersLib.ACTORS
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_ensure_children()
	home_position = global_position
	_idle_left = _rng.randf_range(IDLE_TIME_MIN, IDLE_TIME_MAX)
	if towns != null:
		towns.raid_started.connect(_on_raid_started)
		towns.raid_ended.connect(_on_raid_ended)
	call_deferred("_resolve_player")


## Accepts both the TownBuilder convention configure(town_id, npc_def) and the
## explicit configure(town_id, kind, display_name, quest_id, home_pos).
func configure(p_town_id: String, kind_or_def: Variant, display_name: String = "", p_quest_id: String = "", home_pos: Variant = null) -> void:
	town_id = p_town_id
	if kind_or_def is Dictionary:
		var def := kind_or_def as Dictionary
		npc_kind = String(def.get("kind", "farmer_m"))
		npc_name = String(def.get("name", "Villager"))
		quest_id = String(def.get("quest_id", ""))
	else:
		npc_kind = String(kind_or_def)
		if not display_name.is_empty():
			npc_name = display_name
		quest_id = p_quest_id
	if home_pos is Vector2:
		home_position = home_pos
	elif is_inside_tree():
		home_position = global_position
	name = "Villager_%s" % npc_name.replace(" ", "_")
	_refresh_sprite_frames()
	if _name_label != null:
		_name_label.text = npc_name


func _ensure_children() -> void:
	_sprite = get_node_or_null("sprite") as AnimatedSprite2D
	if _sprite == null:
		_sprite = AnimatedSprite2D.new()
		_sprite.name = "sprite"
		_sprite.position = Vector2(0, -14)
		add_child(_sprite)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if get_node_or_null("CollisionShape2D") == null:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(10, 14)
		shape.shape = rect
		shape.position = Vector2(0, -7)
		add_child(shape)
	_refresh_sprite_frames()
	if _name_label == null:
		_name_label = Label.new()
		_name_label.position = Vector2(-60, -52)
		_name_label.size = Vector2(120, 18)
		_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_label.text = npc_name
		_name_label.add_theme_font_size_override("font_size", 10)
		_name_label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
		_name_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		_name_label.add_theme_constant_override("shadow_offset_x", 1)
		_name_label.add_theme_constant_override("shadow_offset_y", 1)
		add_child(_name_label)


func _refresh_sprite_frames() -> void:
	if _sprite == null:
		return
	var frames: SpriteFrames = TownSprites.build_frames(TownRegistry.char_sheet_path(npc_kind))
	_apply_missing_art_fallback(frames)
	_sprite.sprite_frames = frames
	if frames.has_animation(&"front_idle"):
		_sprite.play(&"front_idle")


static func _apply_missing_art_fallback(frames: SpriteFrames) -> void:
	if frames == null or not frames.has_animation(&"front_idle"):
		return
	if frames.get_frame_count(&"front_idle") > 0:
		return
	push_warning("villager_npc: character sheet missing, using magenta fallback")
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 0.0, 1.0, 1.0))
	var texture := ImageTexture.create_from_image(image)
	for animation_name in frames.get_animation_names():
		if frames.get_frame_count(animation_name) == 0:
			frames.add_frame(animation_name, texture)


func _resolve_player() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var node := tree.get_first_node_in_group("player")
	if node is Node2D:
		_player = node


func get_team() -> StringName:
	return &"neutral"


func is_alive() -> bool:
	return _alive


## Minimal damage interface so raiding barbarians can threaten villagers.
func take_damage(damage_info: Dictionary) -> int:
	if not _alive:
		return 0
	var dealt := maxi(1, int(damage_info.get("base_damage", 1)))
	_hp -= dealt
	_panic_until = _now() + PANIC_DURATION
	if _sprite != null:
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate", Color(1.0, 0.45, 0.45), 0.06)
		tween.tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	if _hp <= 0:
		var damage_source := damage_info.get("source", null) as Node
		if damage_source != null and damage_source.is_in_group("player") and damage_source.has_method("register_bad_deed"):
			damage_source.call("register_bad_deed", VILLAGER_KILL_KARMA_GAIN)
		_alive = false
		velocity = Vector2.ZERO
		collision_layer = 0
		collision_mask = 0
		if _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(&"death"):
			_sprite.play(&"death")
		get_tree().create_timer(0.9).timeout.connect(queue_free)
	return dealt


# ---------------------------------------------------------------------------
# Movement / AI
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _alive:
		velocity = Vector2.ZERO
		return
	if _player == null or not is_instance_valid(_player):
		_resolve_player()
	_rock_cooldown = maxf(0.0, _rock_cooldown - delta)
	_shout_cooldown = maxf(0.0, _shout_cooldown - delta)

	if _is_uneasy_near_ring_bearer():
		_process_monster_ring_unease()
	elif _fleeing or _now() < _panic_until:
		_process_flee(delta)
	elif _is_hostile():
		_process_hostile(delta)
	else:
		_process_wander(delta)
	move_and_slide()
	_update_animation()

func _is_uneasy_near_ring_bearer() -> bool:
	return _player != null and is_instance_valid(_player) \
		and _player.has_method("makes_humans_uneasy") and bool(_player.call("makes_humans_uneasy")) \
		and global_position.distance_to(_player.global_position) <= MONSTER_RING_UNEASE_RADIUS

func _process_monster_ring_unease() -> void:
	var away := global_position - _player.global_position
	if away.length_squared() < 0.01:
		away = Vector2.RIGHT
	velocity = away.normalized() * FLEE_SPEED
	_facing = -away.normalized()
	_strolling = false


func _process_wander(delta: float) -> void:
	# Face the player and stand still while they are close (invitation to talk).
	if _player != null and is_instance_valid(_player) and global_position.distance_squared_to(_player.global_position) <= INTERACTION_DISTANCE * INTERACTION_DISTANCE:
		velocity = Vector2.ZERO
		_facing = (_player.global_position - global_position).normalized()
		_strolling = false
		return
	if _strolling:
		_stroll_left -= delta
		var to_target := _stroll_target - global_position
		if to_target.length() <= 6.0 or _stroll_left <= 0.0:
			_strolling = false
			velocity = Vector2.ZERO
			_idle_left = _rng.randf_range(IDLE_TIME_MIN, IDLE_TIME_MAX)
			return
		velocity = to_target.normalized() * WALK_SPEED
	else:
		velocity = Vector2.ZERO
		_idle_left -= delta
		if _idle_left <= 0.0:
			var angle := _rng.randf_range(0.0, TAU)
			var radius := _rng.randf_range(WANDER_RADIUS * 0.25, WANDER_RADIUS)
			_stroll_target = home_position + Vector2.RIGHT.rotated(angle) * radius
			_stroll_left = STROLL_TIMEOUT
			_strolling = true


func _process_hostile(delta: float) -> void:
	_process_wander(delta)
	if _player == null or not is_instance_valid(_player):
		return
	var distance := global_position.distance_to(_player.global_position)
	if distance > HOSTILE_ROCK_RANGE:
		return
	_facing = (_player.global_position - global_position).normalized()
	velocity = Vector2.ZERO
	_strolling = false
	if _shout_cooldown <= 0.0 and _now() - _last_global_shout_at >= HOSTILE_SHOUT_GLOBAL_COOLDOWN:
		_shout_cooldown = HOSTILE_SHOUT_COOLDOWN
		_last_global_shout_at = _now()
		global.queue_tutorial_text("%s: \"%s\"" % [npc_name, HOSTILE_SHOUTS[_rng.randi() % HOSTILE_SHOUTS.size()]])
	if _rock_cooldown <= 0.0:
		_rock_cooldown = HOSTILE_ROCK_INTERVAL
		_throw_rock_at(_player)
		_attack_anim_until = _now() + 0.4


func _process_flee(_delta: float) -> void:
	var threat := _nearest_barbarian()
	if threat != null:
		var away := global_position - threat.global_position
		if away.length_squared() < 0.01:
			away = Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU))
		velocity = away.normalized() * FLEE_SPEED
	else:
		# No visible raider: hurry back home.
		var to_home := home_position - global_position
		if to_home.length() > 12.0:
			velocity = to_home.normalized() * WALK_SPEED
		else:
			velocity = Vector2.ZERO


func _nearest_barbarian() -> Node2D:
	var nearest: Node2D = null
	var nearest_distance_sq := INF
	for node in get_tree().get_nodes_in_group("barbarian"):
		var barbarian := node as Node2D
		if barbarian == null or not is_instance_valid(barbarian):
			continue
		if barbarian.has_method("is_alive") and not bool(barbarian.call("is_alive")):
			continue
		var distance_sq := global_position.distance_squared_to(barbarian.global_position)
		if distance_sq < nearest_distance_sq:
			nearest_distance_sq = distance_sq
			nearest = barbarian
	return nearest


func _update_animation() -> void:
	if _sprite == null or _sprite.sprite_frames == null or not _alive:
		return
	if _now() < _attack_anim_until:
		_play_directional("attack", _facing)
		return
	var moving := velocity.length_squared() > 4.0
	if moving:
		_facing = velocity.normalized()
	_play_directional("walk" if moving else "idle", _facing)


func _play_directional(base: String, direction: Vector2) -> void:
	var animation_name := "front_" + base
	var flip := false
	if absf(direction.x) >= absf(direction.y) and direction.length_squared() > 0.0001:
		animation_name = "side_" + base
		flip = direction.x < 0.0
	elif direction.y < 0.0:
		animation_name = "back_" + base
	if not _sprite.sprite_frames.has_animation(StringName(animation_name)):
		return
	_sprite.flip_h = flip
	if _sprite.animation != StringName(animation_name) or not _sprite.is_playing():
		_sprite.play(StringName(animation_name))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# ---------------------------------------------------------------------------
# Raids
# ---------------------------------------------------------------------------

func _on_raid_started(raided_town: String) -> void:
	if raided_town == town_id:
		_fleeing = true


func _on_raid_ended(raided_town: String, _survived: bool) -> void:
	if raided_town == town_id:
		_fleeing = false


# ---------------------------------------------------------------------------
# Hostile rock projectile (built in code, no separate scene file)
# ---------------------------------------------------------------------------

class ThrownRock:
	extends Area2D

	var flight_velocity := Vector2.ZERO
	var life_left := 1.8
	var payload := {}

	func _ready() -> void:
		collision_layer = 0
		collision_mask = CollisionLayersLib.PLAYER | CollisionLayersLib.WORLD
		monitoring = true
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 3.0
		shape.shape = circle
		add_child(shape)
		var sprite := Sprite2D.new()
		var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.52, 0.50, 0.46, 1.0))
		sprite.texture = ImageTexture.create_from_image(image)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)
		body_entered.connect(_on_body_entered)

	func _physics_process(delta: float) -> void:
		position += flight_velocity * delta
		life_left -= delta
		if life_left <= 0.0:
			queue_free()

	func _on_body_entered(body: Node2D) -> void:
		if body == null:
			return
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.call("take_damage", payload)
			queue_free()
		elif not (body is CharacterBody2D):
			queue_free()


func _throw_rock_at(target: Node2D) -> void:
	if target == null or not is_instance_valid(target) or get_parent() == null:
		return
	var rock := ThrownRock.new()
	rock.name = "ThrownRock"
	var direction := (target.global_position - global_position).normalized()
	rock.payload = {
		"source": self,
		"base_damage": ROCK_DAMAGE,
		"crit_bonus": 1.0,
		"is_crit": false,
		"knockback": 30.0,
		"team_tag": &"neutral",
	}
	rock.flight_velocity = direction * 150.0
	get_parent().add_child(rock)
	rock.global_position = global_position + direction * 8.0 + Vector2(0, -10)


# ---------------------------------------------------------------------------
# Interaction & dialogue
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event == null or not _alive or _fleeing:
		return
	if get_viewport() != null and get_viewport().is_input_handled():
		return
	if not _is_player_nearby():
		return
	if _player != null and _player.has_method("_can_accept_world_input") and not bool(_player.call("_can_accept_world_input")):
		return
	var interact := false
	if event is InputEventKey:
		var key_event := event as InputEventKey
		interact = key_event.pressed and not key_event.echo and key_event.keycode == KEY_E
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		interact = mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT
	if interact:
		_open_greeting()
		get_viewport().set_input_as_handled()


## Every `towns` lookup in this script funnels through a town_id guard: the
## builder add_child()s villagers BEFORE configure() gives them their id, so
## _ready and the first frames run with town_id still "".
func _is_configured() -> bool:
	return towns != null and not town_id.is_empty()


func _is_hostile() -> bool:
	return _is_configured() and towns.get_stance(town_id) == "hostile"


func _is_player_nearby() -> bool:
	return _player != null and is_instance_valid(_player) \
		and global_position.distance_squared_to(_player.global_position) <= INTERACTION_DISTANCE * INTERACTION_DISTANCE


func _town_type() -> String:
	return String(TownRegistry.get_town(town_id).get("type", "farming"))


func _greeting_text() -> String:
	var stance: String = towns.get_stance(town_id) if _is_configured() else "neutral"
	var by_type: Dictionary = GREETINGS.get(_town_type(), GREETINGS["farming"])
	return String(by_type.get(stance, by_type.get("neutral", "Well met, traveler.")))


func _open_greeting() -> void:
	if _is_configured():
		towns.mark_visited(town_id)
	var stance: String = towns.get_stance(town_id) if _is_configured() else "neutral"
	if stance == "hostile":
		_open_peace_offering()
		return
	var options: Array = []
	if stance != "occupied" and stance != "razed":
		if npc_kind == "priest":
			options.append({"label": "Cleanse Karma", "action": Callable(self, "_cleanse_player_karma")})
		options.append({"label": "Trade", "action": Callable(self, "_open_trade")})
		if not _resolved_quest_id().is_empty():
			options.append({"label": "Quest", "action": Callable(self, "_open_quest")})
	var config := _base_ui_config()
	config["body"] = _greeting_text()
	config["text"] = config["body"]
	config["options"] = options
	config["choices"] = options
	if not _open_ui_panel("open_dialogue", config):
		global.queue_tutorial_text("%s: \"%s\"" % [npc_name, _greeting_text()])


func _cleanse_player_karma(_a: Variant = null, _b: Variant = null) -> void:
	if _player == null or not is_instance_valid(_player) or not _player.has_method("reset_karma_at_church"):
		return
	var previous_karma := int(_player.call("get_karma")) if _player.has_method("get_karma") else 0
	if bool(_player.call("reset_karma_at_church")):
		global.queue_tutorial_text("%s cleanses your Karma. %d -> 0" % [npc_name, previous_karma])
	else:
		global.queue_tutorial_text("%s finds no darkness to cleanse." % npc_name)


## Hostile towns refuse dialogue, trade and quests — the ONE thing they will
## hear is coin. A repeatable peace offering keeps a path to neutral open
## (defending the town from a raid is the other; see the town board hints).
func _open_peace_offering() -> void:
	var cost := _peace_offering_cost()
	var config := _base_ui_config()
	config["subtitle"] = "Hostile"
	config["body"] = "\"%s\"\n\nThey will not trade, and they will not listen — but a purse of %d coins set down in the dirt might buy a little goodwill." % [
		HOSTILE_SHOUTS[_rng.randi() % HOSTILE_SHOUTS.size()], cost]
	config["text"] = config["body"]
	var options: Array = [
		{"label": "Peace offering (%d coins)" % cost, "action": Callable(self, "_give_peace_offering")},
	]
	config["options"] = options
	config["choices"] = options
	if not _open_ui_panel("open_dialogue", config):
		global.queue_tutorial_text("%s glares at you and says nothing." % npc_name)


func _peace_offering_cost() -> int:
	if towns != null:
		return int(towns.PEACE_OFFERING_COST)
	return 25


func _give_peace_offering(_a: Variant = null, _b: Variant = null) -> void:
	if towns == null or town_id.is_empty():
		return
	if not bool(towns.try_peace_offering(town_id)):
		global.queue_tutorial_text("You need %d coins for a peace offering." % _peace_offering_cost())
		return
	if towns.get_stance(town_id) == "hostile":
		global.queue_tutorial_text("%s pockets the coins, grudgingly. (+%d reputation)" % [npc_name, int(towns.PEACE_OFFERING_REP)])


func _open_trade() -> void:
	var stock := _build_trade_stock()
	var config := _base_ui_config()
	config["stock"] = stock
	config["items"] = stock
	config["rows"] = stock
	config["on_trade"] = Callable(self, "_on_trade")
	config["trade_callback"] = config["on_trade"]
	config["callback"] = config["on_trade"]
	if not _open_ui_panel("open_trade", config):
		global.queue_tutorial_text("%s has wares, but the market stalls are not set up yet." % npc_name)


## Home stock at base prices, plus a sell-only row per foreign specialty good at
## its inflated local price (the other half of the DESIGN section 5 trade loop).
func _build_trade_stock() -> Array:
	var town_type := _town_type()
	var stock: Array = (TRADE_STOCK_BY_TYPE.get(town_type, []) as Array).duplicate(true)
	var listed: Dictionary = {}
	for row_variant in stock:
		listed[String((row_variant as Dictionary).get("id", ""))] = true
	for good_variant in SPECIALTY_GOODS:
		var good := good_variant as Dictionary
		var good_id := String(good.get("id", ""))
		if listed.has(good_id) or String(good.get("home", "")) == town_type:
			continue
		var multiplier := float((good.get("bonus", {}) as Dictionary).get(town_type, 0.0))
		if multiplier <= 0.0:
			continue
		stock.append({
			"id": good_id,
			"name": String(good.get("name", good_id.capitalize())),
			"sell": maxi(1, int(round(float(good.get("sell", 1)) * multiplier))),
		})
		listed[good_id] = true
	return stock


## Tolerant of the UI calling back with (value), (id, value) or (id, value, count).
func _on_trade(arg_a: Variant = null, arg_b: Variant = null, _arg_c: Variant = null) -> void:
	var value := 0
	for candidate in [arg_a, arg_b]:
		if candidate is int or candidate is float:
			value = maxi(value, int(candidate))
	if _is_configured():
		towns.record_trade(town_id, value)


func _resolved_quest_id() -> String:
	return quest_id


func _quest_def() -> Dictionary:
	var def := TownRegistry.get_quest(quest_id)
	if not def.is_empty():
		return def
	var fallback: Dictionary = FALLBACK_QUESTS.get(_town_type(), FALLBACK_QUESTS["farming"])
	var merged := (fallback as Dictionary).duplicate(true)
	merged["rep"] = FALLBACK_QUEST_REP
	merged["coins"] = FALLBACK_QUEST_COINS
	merged["xp"] = FALLBACK_QUEST_XP
	merged["_fallback"] = true
	return merged


func _quest_progress(def: Dictionary) -> int:
	var target := int(def.get("target", 1))
	var quest_state: Dictionary = towns.get_quest_state(town_id, quest_id) if towns != null else {}
	var start_value := int(quest_state.get("start_value", 0))
	match String(def.get("type", "item")):
		"item":
			if _player != null and _player.has_method("_get_inventory_item_count"):
				return clampi(int(_player.call("_get_inventory_item_count", String(def.get("item_id", "")))), 0, target)
		"kill_slimes":
			if _player != null:
				var counter: Variant = _player.get("normal_slime_kill_count")
				return clampi(int(counter if counter != null else 0) - start_value, 0, target)
		"kill_barbarians":
			if towns != null:
				return clampi(towns.get_barbarian_kill_count() - start_value, 0, target)
	return 0


func _open_quest() -> void:
	if towns == null or quest_id.is_empty():
		return
	var def := _quest_def()
	var quest_state := towns.get_quest_state(town_id, quest_id)
	var accepted := bool(quest_state.get("accepted", false))
	var completed := bool(quest_state.get("completed", false))
	var progress := _quest_progress(def)
	var target := int(def.get("target", 1))
	if completed:
		var done_config := _base_ui_config()
		done_config["body"] = "You already settled that matter. %s remembers." % npc_name
		done_config["options"] = []
		if not _open_ui_panel("open_dialogue", done_config):
			global.queue_tutorial_text("%s nods — that favor is already settled." % npc_name)
		return
	# Quest view shaped for town_ui.open_quest_offer (state/progress keys).
	var quest_view := def.duplicate(true)
	quest_view["desc"] = String(def.get("text", ""))
	quest_view["target"] = target
	quest_view["progress"] = progress
	if not accepted:
		quest_view["state"] = "offer"
	elif progress >= target:
		quest_view["state"] = "active_complete"
	else:
		quest_view["state"] = "active_incomplete"
	var config := _base_ui_config()
	config["quest_id"] = quest_id
	config["quest"] = quest_view
	config["quest_def"] = quest_view
	config["title"] = String(def.get("title", "A Favor"))
	config["body"] = String(def.get("text", ""))
	config["text"] = config["body"]
	config["progress"] = progress
	config["target"] = target
	config["accepted"] = accepted
	config["completed"] = completed
	config["can_complete"] = accepted and not completed and progress >= target
	config["on_accept"] = Callable(self, "_accept_quest")
	config["on_complete"] = Callable(self, "_complete_quest")
	var options: Array = []
	if not accepted:
		options.append({"label": "Accept quest", "action": Callable(self, "_accept_quest")})
	elif progress >= target:
		options.append({"label": "Complete quest", "action": Callable(self, "_complete_quest")})
	else:
		config["body"] = "%s\n\nProgress: %d / %d" % [String(def.get("text", "")), progress, target]
	config["options"] = options
	config["choices"] = options
	if _open_ui_panel("open_quest_offer", config):
		return
	if _open_ui_panel("open_dialogue", config):
		return
	global.queue_tutorial_text("%s: \"%s\" (%d / %d)" % [npc_name, String(def.get("text", "")), progress, target])


func _accept_quest(_a: Variant = null, _b: Variant = null) -> void:
	if towns == null or quest_id.is_empty():
		return
	var def := _quest_def()
	var start_value := 0
	match String(def.get("type", "item")):
		"kill_slimes":
			if _player != null:
				var counter: Variant = _player.get("normal_slime_kill_count")
				start_value = int(counter if counter != null else 0)
		"kill_barbarians":
			start_value = towns.get_barbarian_kill_count()
	towns.accept_quest(town_id, quest_id, start_value)
	global.queue_tutorial_text("Quest accepted: %s" % String(def.get("title", "A Favor")))


func _complete_quest(_a: Variant = null, _b: Variant = null) -> void:
	if towns == null or quest_id.is_empty():
		return
	var def := _quest_def()
	var quest_state := towns.get_quest_state(town_id, quest_id)
	if bool(quest_state.get("completed", false)):
		return
	var target := int(def.get("target", 1))
	if _quest_progress(def) < target:
		return
	if String(def.get("type", "item")) == "item":
		var item_id := String(def.get("item_id", ""))
		var removed := 0
		if _player != null and _player.has_method("_remove_inventory_loot"):
			removed = int(_player.call("_remove_inventory_loot", item_id, target))
		if removed < target:
			global.queue_tutorial_text("You no longer carry enough %s." % item_id.replace("_", " "))
			return
	towns.complete_quest(town_id, quest_id)
	if _player != null and _player.has_method("register_good_deed"):
		_player.call("register_good_deed")
	if bool(def.get("_fallback", false)):
		# Registry-unknown quest: complete_quest paid the default 10 rep only,
		# so top up to the assignment baseline (15 rep, 40 coins, 120 xp).
		towns.add_reputation(town_id, 5)
		if _player != null:
			if _player.has_method("add_coins"):
				_player.call("add_coins", FALLBACK_QUEST_COINS)
			if _player.has_method("add_xp"):
				_player.call("add_xp", FALLBACK_QUEST_XP)
	global.queue_tutorial_text("Quest complete: %s" % String(def.get("title", "A Favor")))


# ---------------------------------------------------------------------------
# Town UI bridge (duck-typed against scripts/town/town_ui.gd)
# ---------------------------------------------------------------------------

func _base_ui_config() -> Dictionary:
	return {
		"speaker": npc_name,
		"speaker_name": npc_name,
		"npc_name": npc_name,
		"town_id": town_id,
		"town_name": String(TownRegistry.get_town(town_id).get("name", town_id)),
		"accent": Color(0.55, 0.72, 0.45, 1.0),
		"accent_color": Color(0.55, 0.72, 0.45, 1.0),
	}


func _get_town_ui() -> Object:
	if not ResourceLoader.exists(TOWN_UI_SCRIPT_PATH):
		return null
	var script: Script = load(TOWN_UI_SCRIPT_PATH) as Script
	if script == null:
		return null
	for method in script.get_script_method_list():
		if String(method.get("name", "")) == "get_singleton":
			return script.call("get_singleton", get_tree()) as Object
	return null


func _open_ui_panel(method_name: String, config: Dictionary) -> bool:
	var ui := _get_town_ui()
	if ui == null or not ui.has_method(method_name):
		return false
	if ui.has_method("is_open") and bool(ui.call("is_open")):
		return true
	var args_info: Array = []
	for method in ui.get_method_list():
		if String(method.get("name", "")) == method_name:
			args_info = method.get("args", [])
			break
	var call_args: Array = []
	if args_info.size() == 1:
		var only_type := int((args_info[0] as Dictionary).get("type", TYPE_NIL))
		if only_type == TYPE_DICTIONARY or only_type == TYPE_NIL:
			call_args = [config]
		else:
			call_args = [_ui_argument_for(args_info[0] as Dictionary, config)]
	else:
		for arg in args_info:
			call_args.append(_ui_argument_for(arg as Dictionary, config))
	ui.callv(method_name, call_args)
	return true


func _ui_argument_for(arg: Dictionary, config: Dictionary) -> Variant:
	var arg_name := String(arg.get("name", ""))
	if config.has(arg_name):
		return config[arg_name]
	match arg_name:
		"config", "data", "payload", "opts", "settings":
			return config
		"npc", "source", "owner_node", "actor":
			return self
		"tree":
			return get_tree()
	match int(arg.get("type", TYPE_NIL)):
		TYPE_STRING:
			return String(config.get("speaker", ""))
		TYPE_STRING_NAME:
			return StringName(String(config.get("speaker", "")))
		TYPE_DICTIONARY:
			return config
		TYPE_ARRAY:
			return config.get("options", config.get("stock", []))
		TYPE_CALLABLE:
			return config.get("on_trade", config.get("on_accept", Callable()))
		TYPE_INT:
			return 0
		TYPE_FLOAT:
			return 0.0
		TYPE_BOOL:
			return false
		TYPE_COLOR:
			return config.get("accent", Color.WHITE)
	return null
