extends Node

const RELIC_SCENE := preload("res://scenes/Enemies/unholy_relic.tscn")
const RELIC_SCRIPT := preload("res://scripts/unholy_relic.gd")

class TestPlayer extends Node2D:
	var current_max_health := 1000
	var received: Array[int] = []
	var slow_applications := 0
	var last_slow_duration := 0.0
	var simulate_invulnerability := false
	var invulnerable_until := 0.0
	var small_hits := 0
	var large_hits := 0

	func take_damage(payload: Dictionary) -> int:
		var now := Time.get_ticks_msec() / 1000.0
		if simulate_invulnerability and now < invulnerable_until:
			return 0
		var damage := int(payload.get("base_damage", 0))
		received.append(damage)
		if String(payload.get("relic_sword_size", "")) == "small":
			small_hits += 1
		else:
			large_hits += 1
		if simulate_invulnerability:
			invulnerable_until = now + 0.35
		return damage

	func is_alive() -> bool:
		return true

	func apply_unholy_relic_slow(duration_seconds: float) -> void:
		slow_applications += 1
		last_slow_duration = duration_seconds

func _ready() -> void:
	var relic := RELIC_SCENE.instantiate()
	add_child(relic)
	relic.set_physics_process(false)
	assert(relic.get_combo_damage_for_hit(1, false, 1000) == 5, "Small combo 1 must deal 0.5% max health")
	assert(relic.get_combo_damage_for_hit(2, false, 1000) == 10, "Small combo 2 must deal 1% max health")
	assert(relic.get_combo_damage_for_hit(20, false, 1000) == 100, "Small combo 20 must deal 10% max health")
	assert(relic.get_combo_damage_for_hit(21, false, 1000) == 100, "Small combo damage must cap at hit 20")
	assert(relic.get_combo_damage_for_hit(1, true, 1000) == 100, "Large combo 1 must deal 10% max health")
	assert(relic.get_combo_damage_for_hit(20, true, 1000) == 200, "Large combo 20 must deal 20% max health")
	assert(relic.get_combo_damage_for_hit(21, true, 1000) == 200, "Large combo damage must cap at hit 20")
	relic.call("_update_sword_summons", 0.36)
	var eye_swords: Array = relic.get("_swords")
	assert(eye_swords.size() == 4, "Relic must summon from four eyes")
	assert((relic.get("_flying_swords") as Array).is_empty(), "Swords fired before the 0.4s volley")
	for sword in eye_swords:
		assert(sword.visible, "All four eye swords should animate together")
		assert(sword.texture == (relic.get("_sword_frames") as Array)[RELIC_SCRIPT.SWORD_HOLD_FRAME - RELIC_SCRIPT.SWORD_FIRST_FRAME], "Eye swords should hold Aseprite frame 23 before firing")
	relic.call("_update_sword_summons", 0.05)
	assert((relic.get("_flying_swords") as Array).size() == 4, "The first volley must fire four swords simultaneously")
	var aimed_sword: Dictionary = (relic.get("_flying_swords") as Array)[0]
	var aimed_sprite := aimed_sword.get("node") as Sprite2D
	var blade_axis := Vector2(-1.0, -1.0).normalized()
	assert(blade_axis.rotated(aimed_sprite.rotation).dot(aimed_sword.get("direction") as Vector2) > 0.99, "Large swords must fly blade-first, not handle-first")
	relic.call("_update_sword_summons", 0.4)
	assert((relic.get("_flying_swords") as Array).size() == 8, "The next four-sword volley must fire after 0.4s")
	relic.call("_set_phase", 1) # Slow spin must retain the same synchronized firing clock.
	assert((relic.get_node("AnimatedSprite2D") as AnimatedSprite2D).speed_scale <= 0.2, "Slow spin animation is still too fast")
	assert(RELIC_SCRIPT.SLOW_SPIN_START_REVOLUTIONS_PER_SECOND <= 0.1, "Slow spin rotation is still too fast")
	relic.call("_update_sword_summons", 0.4)
	assert((relic.get("_flying_swords") as Array).size() == 12, "Slow spin must keep firing four swords every 0.4s")
	for wave in range(46):
		relic.set("_barrage_elapsed", float(wave + 1) * RELIC_SCRIPT.BARRAGE_INTERVAL)
		relic.call("_emit_barrage_wave")
	assert((relic.get("_barrage_positions") as Array).size() == 4 * 506, "Each of the four eyes must fire about 500 small swords per spin cycle")
	relic.call("_refresh_barrage_visual")
	var barrage_mesh := relic.get("_barrage_mesh") as MultiMesh
	assert(barrage_mesh.visible_instance_count == 4 * 506, "The complete barrage must be drawn in one batch")
	var small_direction: Vector2 = (relic.get("_barrage_directions") as Array)[0]
	assert(blade_axis.rotated(small_direction.angle() + RELIC_SCRIPT.SWORD_BLADE_ROTATION_OFFSET).dot(small_direction) > 0.99, "Small swords must also fly blade-first")
	assert(RELIC_SCRIPT.BARRAGE_HIT_RADIUS >= 10.0, "Small sword hits must cover the visible player body")
	assert(relic.get_node_or_null("SafePathCore") == null, "There must be no visible safe line")
	var player := TestPlayer.new()
	add_child(player)
	relic.set("_player", player)
	var bullet_start: Vector2 = (relic.get("_barrage_positions") as Array)[0]
	var bullet_direction: Vector2 = (relic.get("_barrage_directions") as Array)[0]
	player.global_position = bullet_start + bullet_direction * 20.0 + bullet_direction.orthogonal() * 10.0
	relic.call("_move_barrage_bullets", 0.2)
	assert(player.received.size() > 0, "Small swords must actually damage the player")
	assert(player.received[0] == 5 and relic.get_successful_sword_hits() == 1, "The first real small hit must deal 0.5% max health")
	assert((relic.get("_barrage_positions") as Array).size() == 4 * 506 - 1, "Small swords blocked by the hit cooldown must not silently disappear")
	var first_large: Dictionary = (relic.get("_flying_swords") as Array)[0]
	var first_large_node := first_large.get("node") as Sprite2D
	player.global_position = first_large_node.global_position + (first_large.get("direction") as Vector2) * 20.0
	relic.set("_next_sword_hit_at", 0.0)
	var hits_before_large := player.received.size()
	relic.call("_update_flying_swords", 0.2)
	assert(player.received.size() > hits_before_large, "Large swords must actually damage the player")
	assert(player.received[player.received.size() - 1] == relic.get_combo_damage_for_hit(2, true, 1000), "The second real hit must use large-sword combo scaling")
	for hit in range(3, 10):
		relic.set("_next_sword_hit_at", 0.0)
		relic.call("_deal_sword_damage", false)
	assert(relic.get_successful_sword_hits() == 9 and player.slow_applications == 0, "The slow must not start before combo 10")
	relic.set("_next_sword_hit_at", 0.0)
	relic.call("_deal_sword_damage", false)
	assert(relic.get_successful_sword_hits() == 10 and player.received[player.received.size() - 1] == 50, "Small combo 10 must deal 5% max health")
	assert(player.slow_applications == 1 and is_equal_approx(player.last_slow_duration, RELIC_SCRIPT.COMBO_SLOW_SECONDS), "Combo 10 must apply the timed speed slow")
	for hit in range(11, 22):
		relic.set("_next_sword_hit_at", 0.0)
		relic.call("_deal_sword_damage", true)
	assert(relic.get_successful_sword_hits() == 20 and player.received[player.received.size() - 1] == 200, "Large combo damage must stop growing at hit 20")
	player.global_position = relic.global_position + Vector2(0.0, 300.0)
	relic.call("_set_phase", 2)
	assert((relic.get("_barrage_positions") as Array).is_empty(), "The barrage must disappear for the vulnerable phase")
	assert(barrage_mesh.visible_instance_count == 0, "The barrage draw batch must be cleared")
	assert(relic.is_exposed() and relic.exposed_seconds >= 9.0, "The still phase must last nine seconds")
	var homing_swords: Array = relic.get("_flying_swords")
	assert(homing_swords.size() >= 4, "Four fresh large swords must chase during the still phase")
	var homing_entry: Dictionary = homing_swords[homing_swords.size() - 1]
	assert(bool(homing_entry.get("homing", false)) and float(homing_entry.get("destroy_elapsed", -1.0)) < 0.0, "Large swords must remain active instead of despawning")
	var initial_direction := homing_entry.get("direction") as Vector2
	relic.call("_update_flying_swords", 0.1)
	homing_swords = relic.get("_flying_swords")
	homing_entry = homing_swords[homing_swords.size() - 1]
	var turned_direction := homing_entry.get("direction") as Vector2
	var turn_amount := absf(wrapf(turned_direction.angle() - initial_direction.angle(), -PI, PI))
	assert(turn_amount > 0.0 and turn_amount <= RELIC_SCRIPT.HOMING_SWORD_TURN_RADIANS_PER_SECOND * 0.1 + 0.001, "Homing swords must turn toward the player gradually")
	relic.set("_player", null)
	relic.call("_set_phase", 0)
	assert(relic.current_speed > 0.0, "The relic must be able to move again after standing still")
	for projectile in relic.get("_flying_swords"):
		if bool(projectile.get("homing", false)):
			assert(float(projectile.get("destroy_elapsed", -1.0)) >= 0.0, "Homing swords must stop after the still phase")
	for tick in range(276):
		relic.call("_update_barrage", 1.0 / 60.0)
	var live_bullets := (relic.get("_barrage_positions") as Array).size()
	assert(live_bullets > 800 and live_bullets <= RELIC_SCRIPT.MAX_BARRAGE_BULLETS, "A full spinning barrage must stay dense without exceeding its memory cap")
	assert(barrage_mesh.visible_instance_count == live_bullets, "The batched graphics must match active projectiles")
	relic.set("_player", player)
	player.global_position = relic.global_position + Vector2(300.0, 0.0)
	await get_tree().physics_frame
	var before_move: Vector2 = relic.global_position
	relic.call("_update_relic_movement")
	assert(relic.global_position.distance_to(before_move) > 0.01, "The relic must chase the player after the still phase")
	relic.call("_set_phase", 2)
	var before_still: Vector2 = relic.global_position
	relic.call("_update_relic_movement")
	assert(relic.global_position.distance_to(before_still) < 0.001, "The relic must stand still during the vulnerable phase")
	relic.queue_free()
	player.queue_free()
	await get_tree().process_frame
	var live_relic := RELIC_SCENE.instantiate()
	add_child(live_relic)
	live_relic.global_position = Vector2(700.0, 700.0)
	var live_player := TestPlayer.new()
	live_player.simulate_invulnerability = true
	live_player.add_to_group("player")
	add_child(live_player)
	live_player.global_position = Vector2(780.0, 700.0)
	await get_tree().create_timer(6.0).timeout
	assert(live_player.small_hits > 0, "Real-time small sword volleys must damage a player with normal hit invulnerability")
	live_relic.queue_free()
	live_player.queue_free()
	await get_tree().process_frame
	print("UNHOLY_RELIC_VOLLEY_SMOKE_TEST_OK")
	get_tree().quit(0)
