extends CharacterBody2D

## Traveling merchant (CONTRACTS section 5): walks town anchor to anchor
## (80 px/s, 30 s stop at each), sells a premium rotating stock (set rotates
## with the world clock, 1.4x markup) and buys common goods at standard value.
## Flees barbarians at a speed burst; if the player saves him (kills a nearby
## barbarian while close), he grants a once-per-day 0.85x price discount and
## a little reputation in the nearest town.

const CollisionLayersLib := preload("res://scripts/collision_layers.gd")
const TownRegistry := preload("res://scripts/town/town_registry.gd")
const TownSprites := preload("res://scripts/town/town_sprites.gd")

const TOWN_UI_SCRIPT_PATH := "res://scripts/town/town_ui.gd"

const INTERACTION_DISTANCE := 92.0
const WALK_SPEED := 80.0
const FLEE_SPEED_MULTIPLIER := 1.5
const WAYPOINT_WAIT_SECONDS := 30.0
const ARRIVE_RADIUS := 14.0
const FLEE_RADIUS := 240.0
const RESCUE_PLAYER_RADIUS := 400.0
const RESCUE_BARBARIAN_RADIUS := 300.0
const RESCUE_TRACK_DROP_RADIUS := 340.0
const PRICE_MARKUP := 1.4
const DISCOUNT_MULTIPLIER := 0.85
const GAME_DAY_SECONDS := 1200.0
const MERCHANT_MAX_HP := 120
const STUCK_SKIP_SECONDS := 3.5
const RESCUE_POLL_INTERVAL := 0.5
const MONSTER_RING_UNEASE_RADIUS := 170.0

const STOCK_SETS := [
	{"label": "Potions", "rows": [
		{"id": "small_heal_potion", "name": "Small Healing Potion", "base": 32},
		{"id": "medium_heal_potion", "name": "Medium Healing Potion", "base": 100},
		{"id": "big_heal_potion", "name": "Big Healing Potion", "base": 250},
		{"id": "mana_potion", "name": "Mana Potion", "base": 42},
	]},
	{"label": "Tonics", "rows": [
		{"id": "power_tonic", "name": "Power Tonic", "base": 120},
		{"id": "mana_potion", "name": "Mana Potion", "base": 42},
		{"id": "medium_heal_potion", "name": "Medium Healing Potion", "base": 100},
		{"id": "cooked_deer", "name": "Cooked Deer", "base": 100},
	]},
	{"label": "Trinkets", "rows": [
		{"id": "bronze_charm", "name": "Bronze Charm", "base": 480},
		{"id": "swift_feather", "name": "Swift Feather", "base": 850},
		{"id": "fox_pelt", "name": "Fox Pelt", "base": 75},
		{"id": "dungeon_slime_core", "name": "Dungeon Slime Core", "base": 400},
	]},
]

const SELL_ROWS := [
	{"id": "wheat", "name": "Wheat", "sell": 2},
	{"id": "deer_meat", "name": "Deer Meat", "sell": 6},
	{"id": "cooked_deer", "name": "Cooked Deer", "sell": 15},
	{"id": "turkey_drumstick", "name": "Turkey Drumstick", "sell": 7},
	{"id": "fox_pelt", "name": "Fox Pelt", "sell": 12},
	{"id": "dungeon_slime_gel", "name": "Dungeon Slime Gel", "sell": 4},
	{"id": "dungeon_slime_core", "name": "Dungeon Slime Core", "sell": 30},
	{"id": "small_heal_potion", "name": "Small Healing Potion", "sell": 5},
	{"id": "mana_potion", "name": "Mana Potion", "sell": 12},
	{"id": "power_tonic", "name": "Power Tonic", "sell": 20},
]

var merchant_name: String = "Merchant Odo"

var _anchors: Array = []
var _waypoint_index := 0
var _waiting_left := 0.0
var _player: Node2D
var _sprite: AnimatedSprite2D
var _name_label: Label
var _alive := true
var _hp := MERCHANT_MAX_HP
var _facing := Vector2.DOWN
var _stuck_time := 0.0
var _last_position := Vector2.ZERO
var _discount_until := -1.0
var _last_rescue_at := -100000.0
var _rescue_poll_left := 0.0
var _tracked_barbarians: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	add_to_group("town_npc")
	collision_layer = CollisionLayersLib.ACTORS
	collision_mask = CollisionLayersLib.WORLD | CollisionLayersLib.ACTORS
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_ensure_children()
	_last_position = global_position
	call_deferred("_resolve_player")


## anchor_list: Array of {"town_id": String, "position": Vector2}.
func configure(anchor_list: Array) -> void:
	_anchors = anchor_list.duplicate(true)
	_waypoint_index = 0
	if not _anchors.is_empty() and is_inside_tree():
		# Start the route at the nearest anchor so spawns anywhere make sense.
		var best_index := 0
		var best_distance := INF
		for index in range(_anchors.size()):
			var pos := _anchor_position(index)
			var distance := global_position.distance_to(pos)
			if distance < best_distance:
				best_distance = distance
				best_index = index
		_waypoint_index = best_index


func _ensure_children() -> void:
	_sprite = get_node_or_null("sprite") as AnimatedSprite2D
	if _sprite == null:
		_sprite = AnimatedSprite2D.new()
		_sprite.name = "sprite"
		_sprite.position = Vector2(0, -14)
		add_child(_sprite)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frames: SpriteFrames = TownSprites.build_frames(TownSprites.character_sheet("merchant"))
	if frames != null:
		_sprite.sprite_frames = frames
		if frames.has_animation(&"front_idle"):
			_sprite.play(&"front_idle")
	if get_node_or_null("CollisionShape2D") == null:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(10, 14)
		shape.shape = rect
		shape.position = Vector2(0, -7)
		add_child(shape)
	if _name_label == null:
		_name_label = Label.new()
		_name_label.position = Vector2(-70, -54)
		_name_label.size = Vector2(140, 18)
		_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_label.text = merchant_name
		_name_label.add_theme_font_size_override("font_size", 10)
		_name_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.70, 1.0))
		_name_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		_name_label.add_theme_constant_override("shadow_offset_x", 1)
		_name_label.add_theme_constant_override("shadow_offset_y", 1)
		add_child(_name_label)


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


func take_damage(damage_info: Dictionary) -> int:
	if not _alive:
		return 0
	var dealt := maxi(1, int(damage_info.get("base_damage", 1)))
	_hp -= dealt
	if _sprite != null:
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate", Color(1.0, 0.45, 0.45), 0.06)
		tween.tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	if _hp <= 0:
		_alive = false
		velocity = Vector2.ZERO
		collision_layer = 0
		collision_mask = 0
		if _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(&"death"):
			_sprite.play(&"death")
		var tree := get_tree()
		if tree != null:
			tree.create_timer(0.9).timeout.connect(queue_free)
		else:
			queue_free()
	return dealt


# ---------------------------------------------------------------------------
# Movement
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _alive:
		velocity = Vector2.ZERO
		return
	if _player == null or not is_instance_valid(_player):
		_resolve_player()
	_rescue_poll_left -= delta
	if _rescue_poll_left <= 0.0:
		_rescue_poll_left = RESCUE_POLL_INTERVAL
		_poll_rescue()

	var threat := _nearest_barbarian(FLEE_RADIUS)
	if _is_uneasy_near_ring_bearer():
		var away_from_player := global_position - _player.global_position
		if away_from_player.length_squared() < 0.01:
			away_from_player = Vector2.RIGHT
		velocity = away_from_player.normalized() * WALK_SPEED * FLEE_SPEED_MULTIPLIER
		_facing = -away_from_player.normalized()
	elif threat != null:
		var away := global_position - threat.global_position
		if away.length_squared() < 0.01:
			away = Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU))
		velocity = away.normalized() * WALK_SPEED * FLEE_SPEED_MULTIPLIER
	elif _anchors.is_empty():
		velocity = Vector2.ZERO
		_face_player_if_near()
	elif _waiting_left > 0.0:
		_waiting_left -= delta
		velocity = Vector2.ZERO
		_face_player_if_near()
		if _waiting_left <= 0.0:
			_waypoint_index = (_waypoint_index + 1) % _anchors.size()
	else:
		var target := _anchor_position(_waypoint_index)
		var to_target := target - global_position
		if to_target.length() <= ARRIVE_RADIUS:
			velocity = Vector2.ZERO
			_waiting_left = WAYPOINT_WAIT_SECONDS
		else:
			velocity = to_target.normalized() * WALK_SPEED
			_check_stuck(delta)
	move_and_slide()
	_update_animation()

func _is_uneasy_near_ring_bearer() -> bool:
	return _player != null and is_instance_valid(_player) \
		and _player.has_method("makes_humans_uneasy") and bool(_player.call("makes_humans_uneasy")) \
		and global_position.distance_to(_player.global_position) <= MONSTER_RING_UNEASE_RADIUS


func _anchor_position(index: int) -> Vector2:
	if index < 0 or index >= _anchors.size():
		return global_position
	var entry_variant: Variant = _anchors[index]
	if entry_variant is Dictionary:
		return (entry_variant as Dictionary).get("position", global_position)
	if entry_variant is Vector2:
		return entry_variant
	return global_position


func _check_stuck(delta: float) -> void:
	if global_position.distance_to(_last_position) < 0.4:
		_stuck_time += delta
		if _stuck_time >= STUCK_SKIP_SECONDS:
			_stuck_time = 0.0
			# Give up on an unreachable leg; move on to the next stop.
			_waypoint_index = (_waypoint_index + 1) % maxi(1, _anchors.size())
			_waiting_left = 2.0
	else:
		_stuck_time = 0.0
	_last_position = global_position


func _face_player_if_near() -> void:
	if _player != null and is_instance_valid(_player) \
			and global_position.distance_squared_to(_player.global_position) <= INTERACTION_DISTANCE * INTERACTION_DISTANCE:
		_facing = (_player.global_position - global_position).normalized()


func _nearest_barbarian(max_radius: float) -> Node2D:
	var tree := get_tree()
	if tree == null:
		return null
	var nearest: Node2D = null
	var nearest_distance_sq := max_radius * max_radius
	for node in tree.get_nodes_in_group("barbarian"):
		var raider := node as Node2D
		if raider == null or not is_instance_valid(raider):
			continue
		if raider.has_method("is_alive") and not bool(raider.call("is_alive")):
			continue
		var distance_sq := global_position.distance_squared_to(raider.global_position)
		if distance_sq < nearest_distance_sq:
			nearest_distance_sq = distance_sq
			nearest = raider
	return nearest


func _update_animation() -> void:
	if _sprite == null or _sprite.sprite_frames == null or not _alive:
		return
	var moving := velocity.length_squared() > 4.0
	if moving:
		_facing = velocity.normalized()
	var base := "walk" if moving else "idle"
	var animation_name := "front_" + base
	var flip := false
	if absf(_facing.x) >= absf(_facing.y) and _facing.length_squared() > 0.0001:
		animation_name = "side_" + base
		flip = _facing.x < 0.0
	elif _facing.y < 0.0:
		animation_name = "back_" + base
	if not _sprite.sprite_frames.has_animation(StringName(animation_name)):
		return
	_sprite.flip_h = flip
	if _sprite.animation != StringName(animation_name) or not _sprite.is_playing():
		_sprite.play(StringName(animation_name))


# ---------------------------------------------------------------------------
# Rescue tracking (player saves the merchant from a barbarian)
# ---------------------------------------------------------------------------

func _poll_rescue() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var player_near: bool = _player != null and is_instance_valid(_player) \
		and global_position.distance_squared_to(_player.global_position) <= RESCUE_PLAYER_RADIUS * RESCUE_PLAYER_RADIUS
	# A tracked nearby barbarian that has died (or been freed) counts as a save.
	for id in _tracked_barbarians.keys().duplicate():
		var raider: Variant = _tracked_barbarians[id]
		var raider_node := raider as Node2D
		var died: bool = raider_node == null or not is_instance_valid(raider_node) \
			or (raider_node.has_method("is_alive") and not bool(raider_node.call("is_alive")))
		if died:
			_tracked_barbarians.erase(id)
			if player_near:
				_grant_rescue_reward()
			continue
		if global_position.distance_to(raider_node.global_position) > RESCUE_TRACK_DROP_RADIUS:
			_tracked_barbarians.erase(id)
	for node in tree.get_nodes_in_group("barbarian"):
		var raider := node as Node2D
		if raider == null or not is_instance_valid(raider):
			continue
		if raider.has_method("is_alive") and not bool(raider.call("is_alive")):
			continue
		if global_position.distance_squared_to(raider.global_position) <= RESCUE_BARBARIAN_RADIUS * RESCUE_BARBARIAN_RADIUS:
			_tracked_barbarians[raider.get_instance_id()] = raider


func _grant_rescue_reward() -> void:
	var now := _play_time_now()
	if now - _last_rescue_at < GAME_DAY_SECONDS:
		return
	_last_rescue_at = now
	_discount_until = now + GAME_DAY_SECONDS
	towns.add_reputation(_nearest_town_id(), 5)
	global.queue_tutorial_text("%s: \"You saved my hide! Today my prices are kinder to you, friend.\"" % merchant_name)


func _is_discount_active() -> bool:
	return _discount_until > 0.0 and _play_time_now() < _discount_until


func _play_time_now() -> float:
	return float(global.total_play_time_seconds)


func _nearest_town_id() -> String:
	var best_id := "halmstead"
	var best_distance := INF
	for entry_variant in _anchors:
		if not (entry_variant is Dictionary):
			continue
		var entry: Dictionary = entry_variant
		var pos: Vector2 = entry.get("position", Vector2.ZERO)
		var distance := global_position.distance_to(pos)
		if distance < best_distance:
			best_distance = distance
			best_id = String(entry.get("town_id", best_id))
	return best_id


# ---------------------------------------------------------------------------
# Interaction & trade
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event == null or not _alive:
		return
	if get_viewport() != null and get_viewport().is_input_handled():
		return
	if _nearest_barbarian(FLEE_RADIUS) != null:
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
		_open_trade()
		get_viewport().set_input_as_handled()


func _is_player_nearby() -> bool:
	return _player != null and is_instance_valid(_player) \
		and global_position.distance_squared_to(_player.global_position) <= INTERACTION_DISTANCE * INTERACTION_DISTANCE


func _current_stock_set() -> Dictionary:
	var index := int(global.get_world_clock_hour()) % STOCK_SETS.size()
	return STOCK_SETS[index]


func _build_stock_rows() -> Array:
	var rows_by_id: Dictionary = {}
	var order: Array = []
	var discount := _is_discount_active()
	var stock_set := _current_stock_set()
	for row_variant in (stock_set.get("rows", []) as Array):
		var row: Dictionary = row_variant
		var id := String(row.get("id", ""))
		var price := float(row.get("base", 10)) * PRICE_MARKUP
		if discount:
			price *= DISCOUNT_MULTIPLIER
		rows_by_id[id] = {"id": id, "name": String(row.get("name", id.capitalize())), "buy": maxi(1, int(round(price)))}
		order.append(id)
	for sell_variant in SELL_ROWS:
		var sell_row: Dictionary = sell_variant
		var sell_id := String(sell_row.get("id", ""))
		if rows_by_id.has(sell_id):
			(rows_by_id[sell_id] as Dictionary)["sell"] = int(sell_row.get("sell", 1))
		else:
			rows_by_id[sell_id] = {"id": sell_id, "name": String(sell_row.get("name", sell_id.capitalize())), "sell": int(sell_row.get("sell", 1))}
			order.append(sell_id)
	var out: Array = []
	for id in order:
		out.append(rows_by_id[id])
	return out


func _open_trade() -> void:
	var ui := _get_town_ui()
	if ui == null or not ui.has_method("open_trade"):
		global.queue_tutorial_text("%s pats his pack: \"Another time, friend — the stall is not set.\"" % merchant_name)
		return
	var set_label := String(_current_stock_set().get("label", "Wares"))
	var title := "%s — %s" % [merchant_name, set_label]
	if _is_discount_active():
		title += " (rescue discount!)"
	ui.call("open_trade", self, {
		"title": title,
		# The town he is standing in: lets the trade panel apply the ruler's
		# extra discount (and matches where record_trade credits the sale).
		"town_id": _nearest_town_id(),
		"stock": _build_stock_rows(),
		"on_trade": Callable(self, "_on_trade"),
	})


func _on_trade(value: Variant = null) -> void:
	var coins_value := 0
	if value is int or value is float:
		coins_value = int(value)
	towns.record_trade(_nearest_town_id(), coins_value)


func _get_town_ui() -> Object:
	if not ResourceLoader.exists(TOWN_UI_SCRIPT_PATH):
		return null
	var script := load(TOWN_UI_SCRIPT_PATH) as GDScript
	if script == null:
		return null
	for method in script.get_script_method_list():
		if String(method.get("name", "")) == "get_singleton":
			return script.call("get_singleton", get_tree()) as Object
	return null
