extends "res://scripts/combatant.gd"

## City-ruling knight (CONTRACTS section 5). Stands at his post while RULING
## and offers a duel (conquest) or, at 75+ town reputation, an honor "oath"
## duel to 35% HP. Defeat in a full duel yields the town (knight survives at
## 25% HP, state DEFEATED); winning the oath duel makes him the player's
## SUBORDINATE (patrols his post, fights barbarian raiders). All persistent
## state is read/written through the `towns` autoload — nothing local.

const TownRegistry := preload("res://scripts/town/town_registry.gd")
const TownSprites := preload("res://scripts/town/town_sprites.gd")

const TOWN_UI_SCRIPT_PATH := "res://scripts/town/town_ui.gd"

const STATE_RULING := "ruling"
const STATE_DUEL := "duel"
const STATE_DEFEATED := "defeated"
const STATE_SUBORDINATE := "subordinate"

const INTERACTION_DISTANCE := 92.0
const DUEL_SWING_INTERVAL := 1.1
const DUEL_SWING_RANGE := 60.0
const DUEL_LEASH_RADIUS := 700.0
const OATH_END_HEALTH_RATIO := 0.35
const DEFEAT_RESTORE_RATIO := 0.25
const SUBORDINATE_PATROL_RADIUS := 160.0
const SUBORDINATE_ENGAGE_RADIUS := 400.0
const SUBORDINATE_SWING_RANGE := 48.0
const ATTACK_ANIM_DURATION := 0.45
const KNIGHT_XP_REWARD := 800

# Militia defenders (the "hire militia" edict) reuse this actor with levies'
# stats: they fight raiders like a subordinate knight but they can actually die.
const MILITIA_LEVEL := 6
const MILITIA_HEALTH := 420
const MILITIA_ATTACK := 26
const MILITIA_DEFENSE := 6
const MILITIA_SPEED := 78.0
const MILITIA_DEATH_CLEANUP_DELAY := 0.9

var town_id: String = ""
var knight_id: String = "knight"
var display_name: String = "The Knight"
var post_position := Vector2.ZERO

var _state := STATE_RULING
var _oath_duel := false
var _swing_cooldown := 0.0
var _player: Node2D
var _name_label: Label
var _facing := Vector2.DOWN
var _attack_anim_until := -1000.0
var _patrol_target := Vector2.ZERO
var _patrol_wait := 0.0
var _duel_target: Node2D = null
var _knight_rng := RandomNumberGenerator.new()
var _is_militia := false


func _ready() -> void:
	_knight_rng.randomize()
	team_tag = &"neutral"
	base_max_health = 1400
	health_growth = 100
	base_attack = 66
	attack_growth = 3
	base_defense = 18
	defense_growth = 2
	base_speed = 74.0
	speed_growth = 1.0
	base_crit_chance = 0.08
	if level < 9:
		level = 9
	xp_reward = KNIGHT_XP_REWARD
	invulnerability_duration = 0.3
	super._ready()
	current_health = current_max_health
	collision_layer = PHYSICS_LAYERS.ACTORS
	collision_mask = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
	_configure_npc_collision_perception()
	add_to_group("town_knight")
	_ensure_children()
	post_position = global_position
	_patrol_target = post_position
	call_deferred("_resolve_player")


func configure(p_town_id: String, knight_def: Dictionary) -> void:
	town_id = p_town_id
	knight_id = String(knight_def.get("id", "knight"))
	display_name = String(knight_def.get("name", "The Knight"))
	level = maxi(1, int(knight_def.get("level", 9)))
	name = "Knight_%s" % knight_id
	if is_inside_tree():
		post_position = global_position
		_patrol_target = post_position
	_recalculate_stats(true)
	current_health = current_max_health
	_restore_state_from_towns()
	if _name_label != null:
		_name_label.text = display_name


## Militia defender variant used by the "hire militia" edict (raid_director
## spawns these at the anchor while a raid runs). Unlike a sworn knight this
## actor is mortal, holds no town office, and never opens dialogue — it just
## fights raiders on the player's side.
func setup_militia(p_town_id: String, display_label: String = "Town Militia") -> void:
	_is_militia = true
	town_id = p_town_id
	display_name = display_label
	knight_id = "militia"
	name = "Militia_%s" % p_town_id
	level = MILITIA_LEVEL
	base_max_health = MILITIA_HEALTH
	base_attack = MILITIA_ATTACK
	base_defense = MILITIA_DEFENSE
	base_speed = MILITIA_SPEED
	xp_reward = 0
	_recalculate_stats(true)
	current_health = current_max_health
	if is_inside_tree():
		post_position = global_position
		_patrol_target = post_position
	_enter_subordinate(false)
	if _name_label != null:
		_name_label.text = display_name


func is_militia() -> bool:
	return _is_militia


func _ensure_children() -> void:
	var sprite := get_node_or_null("sprite") as AnimatedSprite2D
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		sprite.name = "sprite"
		sprite.position = Vector2(0, -14)
		add_child(sprite)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frames: SpriteFrames = TownSprites.build_frames(TownSprites.character_sheet("knight"))
	if frames != null:
		sprite.sprite_frames = frames
		if frames.has_animation(&"front_idle"):
			sprite.play(&"front_idle")
	_sprite = sprite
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
		_name_label.text = display_name
		_name_label.add_theme_font_size_override("font_size", 10)
		_name_label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
		_name_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		_name_label.add_theme_constant_override("shadow_offset_x", 1)
		_name_label.add_theme_constant_override("shadow_offset_y", 1)
		add_child(_name_label)


func _restore_state_from_towns() -> void:
	if town_id.is_empty():
		return
	match towns.get_knight_status(town_id):
		"subordinate":
			_enter_subordinate(false)
		"defeated":
			_state = STATE_DEFEATED
			team_tag = &"neutral"
		_:
			_state = STATE_RULING
			team_tag = &"neutral"


func _resolve_player() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var node := tree.get_first_node_in_group("player")
	if node is Node2D:
		_player = node


func is_subordinate() -> bool:
	return _state == STATE_SUBORDINATE


func get_knight_state() -> String:
	return _state


# ---------------------------------------------------------------------------
# Behavior
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not alive:
		velocity = Vector2.ZERO
		return
	if _player == null or not is_instance_valid(_player):
		_resolve_player()
	_swing_cooldown = maxf(0.0, _swing_cooldown - delta)
	match _state:
		STATE_DUEL:
			_process_duel()
		STATE_SUBORDINATE:
			_process_subordinate(delta)
		_:
			_process_stand_post()
	var focus: Node2D = _duel_target if _state == STATE_DUEL else null
	_move_npc_and_slide(focus)
	_update_animation()


func _process_stand_post() -> void:
	if _player != null and is_instance_valid(_player) and _player.has_method("makes_humans_uneasy") \
			and bool(_player.call("makes_humans_uneasy")) and global_position.distance_to(_player.global_position) < 92.0:
		var away := global_position - _player.global_position
		if away.length_squared() < 0.01:
			away = Vector2.RIGHT
		velocity = away.normalized() * current_speed * 0.45
		_facing = -away.normalized()
		return
	var to_post := post_position - global_position
	if to_post.length() > 8.0:
		velocity = _get_world_path_direction(post_position) * current_speed * 0.6
		return
	velocity = Vector2.ZERO
	if _player != null and is_instance_valid(_player) \
			and global_position.distance_squared_to(_player.global_position) <= INTERACTION_DISTANCE * INTERACTION_DISTANCE:
		_facing = (_player.global_position - global_position).normalized()


func _process_duel() -> void:
	if _player == null or not is_instance_valid(_player) \
			or (_player.has_method("is_alive") and not bool(_player.call("is_alive"))):
		_end_duel_return_to_post("The duel is over. %s returns to his post." % display_name)
		return
	_duel_target = _player
	if _player.global_position.distance_to(post_position) > DUEL_LEASH_RADIUS:
		_end_duel_return_to_post("%s sheathes his blade — the duel ground stands empty." % display_name)
		return
	if _oath_duel:
		if current_health <= int(ceil(float(current_max_health) * OATH_END_HEALTH_RATIO)):
			_finish_oath(true)
			return
		if _player_health_ratio() <= OATH_END_HEALTH_RATIO:
			_finish_oath(false)
			return
	var to_player := _player.global_position - global_position
	var distance := to_player.length()
	if distance <= DUEL_SWING_RANGE:
		velocity = Vector2.ZERO
		_facing = to_player.normalized()
		if _swing_cooldown <= 0.0:
			_swing_cooldown = DUEL_SWING_INTERVAL
			_attack_anim_until = _now() + ATTACK_ANIM_DURATION
			if _player.has_method("take_damage"):
				_player.call("take_damage", make_damage_payload(_player, 0, 40.0))
	else:
		velocity = _get_world_path_direction(_player.global_position, _player) * current_speed


func _process_subordinate(delta: float) -> void:
	var raider := _nearest_barbarian(SUBORDINATE_ENGAGE_RADIUS)
	if raider != null:
		var to_raider := raider.global_position - global_position
		if to_raider.length() <= SUBORDINATE_SWING_RANGE:
			velocity = Vector2.ZERO
			_facing = to_raider.normalized()
			if _swing_cooldown <= 0.0:
				_swing_cooldown = DUEL_SWING_INTERVAL
				_attack_anim_until = _now() + ATTACK_ANIM_DURATION
				if raider.has_method("take_damage"):
					raider.call("take_damage", make_damage_payload(raider, 0, 40.0))
		else:
			velocity = _get_world_path_direction(raider.global_position, raider) * current_speed
		return
	# Patrol the post.
	var to_target := _patrol_target - global_position
	if to_target.length() <= 8.0:
		velocity = Vector2.ZERO
		_patrol_wait -= delta
		if _patrol_wait <= 0.0:
			_patrol_wait = _knight_rng.randf_range(2.0, 4.5)
			var angle := _knight_rng.randf_range(0.0, TAU)
			var radius := _knight_rng.randf_range(SUBORDINATE_PATROL_RADIUS * 0.2, SUBORDINATE_PATROL_RADIUS)
			_patrol_target = post_position + Vector2.RIGHT.rotated(angle) * radius
	else:
		velocity = _get_world_path_direction(_patrol_target) * current_speed * 0.45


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


# ---------------------------------------------------------------------------
# Damage rules
# ---------------------------------------------------------------------------

func take_damage(damage_info: Dictionary) -> int:
	var source: Node = damage_info.get("source", null)
	var from_player := _is_player_source(source)
	match _state:
		STATE_RULING:
			if not from_player:
				return 0
			global.queue_tutorial_text("%s: \"You raise arms against the town's protector? Then we duel — here and now!\"" % display_name)
			_start_duel(false)
			return super.take_damage(damage_info)
		STATE_DUEL:
			if not from_player:
				return 0
			return super.take_damage(damage_info)
		STATE_DEFEATED:
			return 0
		STATE_SUBORDINATE:
			return super.take_damage(damage_info)
	return super.take_damage(damage_info)


func _is_player_source(source: Node) -> bool:
	if source == null or not is_instance_valid(source) or source == self:
		return false
	return source.is_in_group("player")


## Knights never truly die. Combatant._die() already granted xp_reward to the
## killer and emitted `died`; this resurrects and resolves the outcome.
func _on_died(killer: Node) -> void:
	if _is_militia:
		# Levies are mortal — no knightly second wind.
		velocity = Vector2.ZERO
		collision_layer = 0
		collision_mask = 0
		var sprite := get_node_or_null("sprite") as AnimatedSprite2D
		if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"death"):
			sprite.play(&"death")
		var tree := get_tree()
		if tree != null:
			tree.create_timer(MILITIA_DEATH_CLEANUP_DELAY).timeout.connect(queue_free)
		else:
			queue_free()
		return
	alive = true
	if _state == STATE_DUEL:
		if _oath_duel:
			_finish_oath(true)
		else:
			_finish_conquest_defeat(killer)
	elif _state == STATE_SUBORDINATE:
		current_health = maxi(1, int(round(float(current_max_health) * DEFEAT_RESTORE_RATIO)))
		global.queue_tutorial_text("%s staggers, then plants his blade and stands again!" % display_name)
	else:
		current_health = current_max_health
	emit_signal("health_changed", current_health, current_max_health)
	_update_healthbar(false)


# ---------------------------------------------------------------------------
# Duel state machine
# ---------------------------------------------------------------------------

func _start_duel(oath: bool) -> void:
	if _state == STATE_DUEL:
		return
	_state = STATE_DUEL
	_oath_duel = oath
	team_tag = &"enemy"
	if not is_in_group("damageable_enemy"):
		add_to_group("damageable_enemy")
	xp_reward = KNIGHT_XP_REWARD
	current_health = current_max_health
	_swing_cooldown = 0.6
	emit_signal("health_changed", current_health, current_max_health)
	if oath:
		global.queue_tutorial_text("Honor duel! First blade to force the other to 35%% wins. %s salutes you." % display_name)
	else:
		global.queue_tutorial_text("%s draws steel! Defeat him and the town is yours." % display_name)


func _end_duel_return_to_post(message: String) -> void:
	_state = STATE_RULING
	_oath_duel = false
	_duel_target = null
	team_tag = &"neutral"
	if is_in_group("damageable_enemy"):
		remove_from_group("damageable_enemy")
	current_health = current_max_health
	emit_signal("health_changed", current_health, current_max_health)
	_update_healthbar(false)
	if not message.is_empty():
		global.queue_tutorial_text(message)


func _finish_conquest_defeat(killer: Node) -> void:
	_state = STATE_DEFEATED
	_oath_duel = false
	_duel_target = null
	team_tag = &"neutral"
	if is_in_group("damageable_enemy"):
		remove_from_group("damageable_enemy")
	current_health = maxi(1, int(round(float(current_max_health) * DEFEAT_RESTORE_RATIO)))
	if not town_id.is_empty():
		towns.set_ruler_player(town_id, true)
		towns.set_knight_status(town_id, "defeated")
	if killer != null and is_instance_valid(killer) and killer.has_method("add_coins"):
		killer.call("add_coins", 150)
	global.queue_tutorial_text("%s yields. \"The town is yours.\"" % display_name)


func _finish_oath(player_won: bool) -> void:
	_oath_duel = false
	_duel_target = null
	if is_in_group("damageable_enemy"):
		remove_from_group("damageable_enemy")
	if player_won:
		_enter_subordinate(true)
		if not town_id.is_empty():
			towns.set_knight_status(town_id, "subordinate")
			towns.set_ruler_player(town_id, false)
	else:
		_state = STATE_RULING
		team_tag = &"neutral"
		global.queue_tutorial_text("%s: \"Yield! You fought with honor — return when your arm is stronger.\"" % display_name)
	current_health = current_max_health
	emit_signal("health_changed", current_health, current_max_health)
	_update_healthbar(false)


func _enter_subordinate(announce: bool) -> void:
	_state = STATE_SUBORDINATE
	team_tag = &"player"
	xp_reward = 0
	if is_in_group("damageable_enemy"):
		remove_from_group("damageable_enemy")
	_patrol_target = post_position
	_patrol_wait = 1.0
	if announce:
		global.queue_tutorial_text("%s kneels: \"My oath is given. My sword guards this town in your name.\"" % display_name)


func _player_health_ratio() -> float:
	if _player == null or not is_instance_valid(_player):
		return 1.0
	var health_variant: Variant = _player.get("current_health")
	var max_variant: Variant = _player.get("current_max_health")
	if health_variant == null or max_variant == null:
		return 1.0
	var max_health := maxf(1.0, float(max_variant))
	return clampf(float(health_variant) / max_health, 0.0, 1.0)


# ---------------------------------------------------------------------------
# Interaction & dialogue
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event == null or not alive or _state == STATE_DUEL or _is_militia:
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
		_open_dialogue()
		get_viewport().set_input_as_handled()


func _is_player_nearby() -> bool:
	return _player != null and is_instance_valid(_player) \
		and global_position.distance_squared_to(_player.global_position) <= INTERACTION_DISTANCE * INTERACTION_DISTANCE


func _town_name() -> String:
	return String(TownRegistry.get_town(town_id).get("name", town_id.capitalize()))


func _open_dialogue() -> void:
	var ui := _get_town_ui()
	if ui == null or not ui.has_method("open_dialogue"):
		global.queue_tutorial_text("%s regards you in silence." % display_name)
		return
	var config := {
		"speaker": display_name,
		"subtitle": "Knight-Protector of %s" % _town_name(),
	}
	match _state:
		STATE_DEFEATED:
			config["body"] = "The town is yours. I keep only my sword and what remains of my honor."
			config["options"] = []
		STATE_SUBORDINATE:
			config["body"] = "My liege. The walls of %s stand watch under your banner — and so do I. Raiders will find my blade waiting." % _town_name()
			config["options"] = []
		_:
			config["body"] = "I am %s, Knight-Protector of %s. As long as I draw breath, this city bows to no wanderer. If you would rule here, prove it — steel speaks plainer than words." % [display_name, _town_name()]
			var options: Array = [
				{"label": "Challenge to a duel", "action": Callable(self, "_confirm_full_duel"), "keep_open": true},
			]
			# DESIGN section 3.4: the oath is earned by a challenge quest FIRST,
			# and only then the honor duel. Knights placed without a town id
			# (the Hohenfels throne-room boss) own no town, so no oath path.
			if town_id.is_empty():
				pass
			elif towns.can_offer_knight_challenge(town_id):
				options.append({"label": "Ask how to earn his oath", "action": Callable(self, "_offer_challenge"), "keep_open": true})
			elif towns.can_offer_knight_oath(town_id):
				options.append({"label": "Claim the honor duel (oath)", "action": Callable(self, "_confirm_oath_duel"), "keep_open": true})
			elif towns.is_knight_challenge_accepted(town_id) and not towns.is_knight_challenge_complete(town_id):
				options.append({"label": "Report on the challenge", "action": Callable(self, "_report_challenge"), "keep_open": true})
			config["options"] = options
	ui.call("open_dialogue", self, config)


# ---------------------------------------------------------------------------
# Oath stage 1 — the challenge quest (slay raiders), tracked in the town state
# ---------------------------------------------------------------------------

func _challenge_body() -> String:
	return "%s measures you. \"Words buy no walls. The warbands bleed us every season — put %d of them in the dirt, anywhere in these lands, and I will believe your arm is worth an oath.\"" % [display_name, towns.KNIGHT_CHALLENGE_TARGET]


func _offer_challenge() -> void:
	var ui := _get_town_ui()
	if ui == null or not ui.has_method("open_dialogue"):
		_accept_challenge()
		return
	ui.call("open_dialogue", self, {
		"speaker": display_name,
		"subtitle": "The Knight's Challenge",
		"body": _challenge_body(),
		"options": [{"label": "Accept the challenge", "action": Callable(self, "_accept_challenge")}],
		"leave_label": "Not yet",
	})


func _accept_challenge() -> void:
	if town_id.is_empty():
		return
	towns.accept_knight_challenge(town_id)
	global.queue_tutorial_text("Challenge accepted: slay %d barbarians for %s." % [towns.KNIGHT_CHALLENGE_TARGET, display_name])


func _report_challenge() -> void:
	if town_id.is_empty():
		return
	var completed: bool = towns.try_complete_knight_challenge(town_id)
	var ui := _get_town_ui()
	var body := ""
	if completed:
		body = "\"%d of them, and you still stand.\" %s inclines his head. \"Then come — meet me blade to blade, and my oath follows.\"" % [towns.KNIGHT_CHALLENGE_TARGET, display_name]
	else:
		body = "\"Not yet.\" %s nods at the road. \"%d of %d raiders down. Finish it.\"" % [
			display_name, towns.get_knight_challenge_progress(town_id), towns.KNIGHT_CHALLENGE_TARGET]
	if ui == null or not ui.has_method("open_dialogue"):
		global.queue_tutorial_text(body)
		return
	var options: Array = []
	if completed:
		options.append({"label": "Begin the honor duel", "action": Callable(self, "_begin_oath_duel")})
	ui.call("open_dialogue", self, {
		"speaker": display_name,
		"subtitle": "The Knight's Challenge",
		"body": body,
		"options": options,
	})


func _confirm_full_duel() -> void:
	var ui := _get_town_ui()
	if ui == null or not ui.has_method("open_dialogue"):
		_begin_full_duel()
		return
	ui.call("open_dialogue", self, {
		"speaker": display_name,
		"subtitle": "Duel of Conquest",
		"body": "A duel to the yielding, then. Defeat me and %s is yours by right of arms — though the people will not love a conqueror. Ready your blade." % _town_name(),
		"options": [{"label": "Begin the duel", "action": Callable(self, "_begin_full_duel")}],
		"leave_label": "Not yet",
	})


func _confirm_oath_duel() -> void:
	var ui := _get_town_ui()
	if ui == null or not ui.has_method("open_dialogue"):
		_begin_oath_duel()
		return
	ui.call("open_dialogue", self, {
		"speaker": display_name,
		"subtitle": "Honor Duel",
		"body": "The town speaks well of you, and I hear it. Face me in an honor duel — first blade to force the other to a third of their strength. Best me fairly and my oath, and this city, are yours.",
		"options": [{"label": "Begin the honor duel", "action": Callable(self, "_begin_oath_duel")}],
		"leave_label": "Not yet",
	})


func _begin_full_duel() -> void:
	_close_town_ui()
	_start_duel(false)


func _begin_oath_duel() -> void:
	_close_town_ui()
	_start_duel(true)


func _close_town_ui() -> void:
	var ui := _get_town_ui()
	if ui == null:
		return
	if ui.has_method("close_active"):
		ui.call("close_active")
	elif ui.has_method("close_active_panel"):
		ui.call("close_active_panel")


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


# ---------------------------------------------------------------------------
# Animation
# ---------------------------------------------------------------------------

func _update_animation() -> void:
	var sprite := get_node_or_null("sprite") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return
	if _now() < _attack_anim_until:
		_play_directional(sprite, "attack", _facing)
		return
	var moving := velocity.length_squared() > 4.0
	if moving:
		_facing = velocity.normalized()
	_play_directional(sprite, "walk" if moving else "idle", _facing)


func _play_directional(sprite: AnimatedSprite2D, base: String, direction: Vector2) -> void:
	var animation_name := "front_" + base
	var flip := false
	if absf(direction.x) >= absf(direction.y) and direction.length_squared() > 0.0001:
		animation_name = "side_" + base
		flip = direction.x < 0.0
	elif direction.y < 0.0:
		animation_name = "back_" + base
	if not sprite.sprite_frames.has_animation(StringName(animation_name)):
		return
	sprite.flip_h = flip
	if sprite.animation != StringName(animation_name) or not sprite.is_playing():
		sprite.play(StringName(animation_name))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
