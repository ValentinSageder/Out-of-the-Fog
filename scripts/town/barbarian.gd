extends "res://scripts/enemy.gd"

## Barbarian raider (CONTRACTS section 5). Extends the base enemy for aggro,
## pathing and combat plumbing, adds raid behavior: march to a town, torch its
## buildings via towns.damage_building, and prioritize defenders over stone.
## Target priority (recomputed every 0.5 s): subordinate town knight >
## town NPCs > player-if-close > nearest un-charred building.

const TownRegistry := preload("res://scripts/town/town_registry.gd")
const TownSprites := preload("res://scripts/town/town_sprites.gd")

const RETARGET_INTERVAL := 0.5
const PLAYER_ENGAGE_RADIUS := 260.0
const ACTOR_LEASH_RADIUS := 420.0
const MELEE_RANGE := 30.0
const MARCH_ARRIVE_RADIUS := 24.0
const TORCH_RANGE := 40.0
const TORCH_INTERVAL := 1.0
const TORCH_DAMAGE := 0.08
const WAR_HORN_DAMAGE_MULTIPLIER := 1.25
const DEATH_CLEANUP_DELAY := 0.6
const ATTACK_ANIM_DURATION := 0.4

@export var barbarian_base_health: int = 420
@export var barbarian_base_attack: int = 30
@export var barbarian_base_defense: int = 8
@export var barbarian_speed: float = 70.0
@export var barbarian_xp_reward: int = 140
@export var barbarian_coin_reward: int = 15
@export var barbarian_kind: String = "barbarian"

var raid_town_id: String = ""
var raid_buildings: Array = []

var _march_target := Vector2.ZERO
var _has_march_target := false
var _retarget_left := 0.0
var _actor_target: Node2D = null
var _torch_left := 0.0
var _town_facing := Vector2.DOWN
var _town_attack_anim_until := -1000.0


func _ready() -> void:
	super._ready()
	add_to_group("barbarian")
	_sprite = get_node_or_null("sprite") as AnimatedSprite2D
	_setup_town_sprite()
	# enemy.gd _ready() overwrote base stats with slime values; restore ours.
	base_max_health = barbarian_base_health
	base_attack = barbarian_base_attack
	base_defense = barbarian_base_defense
	base_speed = barbarian_speed
	xp_reward = barbarian_xp_reward
	attack_range = 28.0
	_recalculate_stats(true)
	_player_strength_scaled = false
	apply_player_strength_scaling(true)
	current_health = current_max_health
	_update_healthbar(false)
	_retarget_left = randf_range(0.0, RETARGET_INTERVAL)


func _setup_town_sprite() -> void:
	var sprite := _get_anim_sprite()
	if sprite == null:
		return
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frames: SpriteFrames = TownSprites.build_frames(TownSprites.character_sheet(barbarian_kind))
	if frames == null:
		push_warning("barbarian: could not build frames for kind %s" % barbarian_kind)
		return
	sprite.sprite_frames = frames
	if frames.has_animation(&"front_idle"):
		sprite.play(&"front_idle")


func _get_anim_sprite() -> AnimatedSprite2D:
	var town_sprite := get_node_or_null("sprite") as AnimatedSprite2D
	if town_sprite != null:
		return town_sprite
	return super._get_anim_sprite()


# ---------------------------------------------------------------------------
# Raid configuration (called by raid_director)
# ---------------------------------------------------------------------------

## entries: Array of {"index": int, "position": Vector2} (world positions).
func configure_raid(p_town_id: String, building_entries: Array) -> void:
	raid_town_id = p_town_id
	raid_buildings = building_entries.duplicate(true)


## Long-range march mode: walk to pos until any real target appears.
func set_march_target(pos: Vector2) -> void:
	_march_target = pos
	_has_march_target = true


# ---------------------------------------------------------------------------
# Brain
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not alive:
		velocity = Vector2.ZERO
		return
	_retarget_left -= delta
	if _retarget_left <= 0.0:
		_retarget_left = RETARGET_INTERVAL
		_actor_target = _pick_actor_target()
	if _actor_target != null and (not is_instance_valid(_actor_target)
			or (_actor_target.has_method("is_alive") and not bool(_actor_target.call("is_alive")))):
		_actor_target = null
	if _actor_target != null:
		_process_actor_chase()
		_update_town_animation()
		return
	if _has_march_target:
		if global_position.distance_to(_march_target) <= MARCH_ARRIVE_RADIUS:
			_has_march_target = false
		else:
			velocity = _get_world_path_direction(_march_target) * current_speed
			_move_npc_and_slide()
			_update_town_animation()
			return
	var building := _pick_building_target()
	if not building.is_empty():
		_process_building_attack(building, delta)
		_update_town_animation()
		return
	# No raid duties: fall back to the inherited chase-the-player behavior.
	super._physics_process(delta)


func _pick_actor_target() -> Node2D:
	var best: Node2D = null
	var best_distance_sq := ACTOR_LEASH_RADIUS * ACTOR_LEASH_RADIUS
	var tree := get_tree()
	if tree == null:
		return null
	for node in tree.get_nodes_in_group("town_knight"):
		var knight := node as Node2D
		if knight == null or not is_instance_valid(knight):
			continue
		if not knight.has_method("is_subordinate") or not bool(knight.call("is_subordinate")):
			continue
		if knight.has_method("is_alive") and not bool(knight.call("is_alive")):
			continue
		var knight_distance_sq := global_position.distance_squared_to(knight.global_position)
		if knight_distance_sq < best_distance_sq:
			best_distance_sq = knight_distance_sq
			best = knight
	for node in tree.get_nodes_in_group("town_npc"):
		var npc := node as Node2D
		if npc == null or not is_instance_valid(npc):
			continue
		if npc.has_method("is_alive") and not bool(npc.call("is_alive")):
			continue
		var npc_distance_sq := global_position.distance_squared_to(npc.global_position)
		if npc_distance_sq < best_distance_sq:
			best_distance_sq = npc_distance_sq
			best = npc
	var player_node := tree.get_first_node_in_group("player") as Node2D
	if player_node != null and is_instance_valid(player_node):
		var player_alive: bool = not player_node.has_method("is_alive") or bool(player_node.call("is_alive"))
		if player_alive:
			var player_distance_sq := global_position.distance_squared_to(player_node.global_position)
			if player_distance_sq <= PLAYER_ENGAGE_RADIUS * PLAYER_ENGAGE_RADIUS and player_distance_sq < best_distance_sq:
				best = player_node
	return best


func _process_actor_chase() -> void:
	var distance := global_position.distance_to(_actor_target.global_position)
	if distance <= MELEE_RANGE:
		velocity = Vector2.ZERO
		_melee_attack(_actor_target)
	else:
		velocity = _get_world_path_direction(_actor_target.global_position, _actor_target) * current_speed
	_move_npc_and_slide(_actor_target)


func _melee_attack(target: Node2D) -> void:
	if target == null or not is_instance_valid(target):
		return
	if _attack_timer == null or not _attack_timer.is_stopped():
		return
	var to_target := target.global_position - global_position
	if to_target.length_squared() > 0.0001:
		_town_facing = to_target.normalized()
	_town_attack_anim_until = _town_now() + ATTACK_ANIM_DURATION
	if target.has_method("take_damage"):
		target.call("take_damage", make_damage_payload(target, 0, 24.0))
	_attack_timer.start()


func _pick_building_target() -> Dictionary:
	if raid_town_id.is_empty() or raid_buildings.is_empty():
		return {}
	var best: Dictionary = {}
	var best_distance_sq := INF
	for entry_variant in raid_buildings:
		if not (entry_variant is Dictionary):
			continue
		var entry: Dictionary = entry_variant
		var index := int(entry.get("index", -1))
		if index < 0:
			continue
		if towns.get_building_damage(raid_town_id, index) >= 0.999:
			continue
		var pos: Vector2 = entry.get("position", Vector2.ZERO)
		var entry_distance_sq := global_position.distance_squared_to(pos)
		if entry_distance_sq < best_distance_sq:
			best_distance_sq = entry_distance_sq
			best = entry
	return best


func _process_building_attack(entry: Dictionary, delta: float) -> void:
	var pos: Vector2 = entry.get("position", Vector2.ZERO)
	var to_building := pos - global_position
	if to_building.length() <= TORCH_RANGE:
		velocity = Vector2.ZERO
		if to_building.length_squared() > 0.0001:
			_town_facing = to_building.normalized()
		_torch_left -= delta
		if _torch_left <= 0.0:
			_torch_left = TORCH_INTERVAL
			towns.damage_building(raid_town_id, int(entry.get("index", 0)), TORCH_DAMAGE)
			_town_attack_anim_until = _town_now() + ATTACK_ANIM_DURATION
	else:
		velocity = _get_world_path_direction(pos) * current_speed
	_move_npc_and_slide()


# ---------------------------------------------------------------------------
# War-horn buff (set as meta by the chief's aura pulse)
# ---------------------------------------------------------------------------

func _is_war_horn_active() -> bool:
	if not has_meta("war_horn_until"):
		return false
	return _town_now() < float(get_meta("war_horn_until"))


func make_damage_payload(target: Node = null, bonus_damage: int = 0, knockback_strength: float = 26.0, forced_crit: bool = false) -> Dictionary:
	var payload := super.make_damage_payload(target, bonus_damage, knockback_strength, forced_crit)
	if _is_war_horn_active():
		var boosted := float(_coerce_combat_int(payload.get("base_damage", 1), 1)) * WAR_HORN_DAMAGE_MULTIPLIER
		payload["base_damage"] = _clamp_positive_combat_int(boosted, 1)
	return payload


# ---------------------------------------------------------------------------
# Animation (town character sheet layout)
# ---------------------------------------------------------------------------

func _update_town_animation() -> void:
	if _town_now() < _town_attack_anim_until:
		_play_town_directional("attack", _town_facing)
		return
	var moving := velocity.length_squared() > 4.0
	if moving:
		_town_facing = velocity.normalized()
	_play_town_directional("walk" if moving else "idle", _town_facing)


func _play_town_directional(base: String, direction: Vector2) -> void:
	var sprite := _get_anim_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return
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


func _play_idle_animation() -> void:
	_play_town_directional("idle", _town_facing)


func _play_walk_animation(direction: Vector2) -> void:
	if direction.length_squared() > 0.0001:
		_town_facing = direction.normalized()
	_play_town_directional("walk", _town_facing)


func _try_attack_target(target: Node2D) -> void:
	if target != null and is_instance_valid(target) and _attack_timer != null and _attack_timer.is_stopped():
		var to_target := target.global_position - global_position
		if to_target.length_squared() > 0.0001:
			_town_facing = to_target.normalized()
		_town_attack_anim_until = _town_now() + ATTACK_ANIM_DURATION
	super._try_attack_target(target)


func _town_now() -> float:
	return Time.get_ticks_msec() / 1000.0


# ---------------------------------------------------------------------------
# Death (skips slime-specific drops/counters)
# ---------------------------------------------------------------------------

func _on_died(killer: Node) -> void:
	velocity = Vector2.ZERO
	collision_layer = 0
	if killer != null and is_instance_valid(killer):
		if killer.has_method("add_coins"):
			killer.call("add_coins", barbarian_coin_reward)
		var killer_is_player_side: bool = killer.is_in_group("player") \
			or (killer.has_method("get_team") and killer.get_team() == &"player")
		if killer_is_player_side and towns.has_method("register_barbarian_kill"):
			towns.register_barbarian_kill()
	var sprite := _get_anim_sprite()
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"death"):
		sprite.play(&"death")
	var tree := get_tree()
	if tree != null:
		tree.create_timer(DEATH_CLEANUP_DELAY).timeout.connect(queue_free)
	else:
		queue_free()
