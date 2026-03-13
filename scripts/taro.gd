extends CharacterBody2D

# =====================
# SETTINGS
# =====================

var base_speed: float = 85.0
var phase2_speed: float = 130.0
var attack_range: float = 45.0
var retreat_range: float = 120.0

# =====================
# STATE
# =====================

var player: Node2D = null
var health: int = 500
var max_health: int = 500

var phase: int = 1
var is_attacking: bool = false
var can_take_damage: bool = true
var is_dead: bool = false

var retreating: bool = false

@onready var anim = $AnimatedSprite2D
@onready var damage_timer = $take_damage_cooldown
@onready var attack_timer = $deal_damage_cooldown
@onready var healthbar = $healthbar


# =====================
# READY
# =====================

func _ready():
	anim.play("front_idle")
	healthbar.max_value = max_health
	healthbar.value = health
	healthbar.visible = false
	
	# Debug: Prüfe ob detection_area existiert
	if has_node("detection_area"):
		print("Enemy: detection_area gefunden")
	else:
		print("FEHLER: detection_area nicht gefunden!")


# =====================
# MAIN LOOP
# =====================

func _physics_process(_delta):

	if is_dead:
		return

	update_health()
	check_phase()

	if player == null:
		if anim.animation != "front_idle":
			anim.play("front_idle")
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if is_attacking:
		move_and_slide()
		return

	var distance = global_position.distance_to(player.global_position)
	var direction = (player.global_position - global_position).normalized()

	match phase:

		1:
			phase_one_behavior(direction, distance)

		2:
			phase_two_behavior(direction, distance)

	move_and_slide()


# =====================
# PHASE SYSTEM
# =====================

func check_phase():

	if health <= max_health / 2 and phase == 1:
		phase = 2
		print("Enemy: Wechsel zu Phase 2!")
		anim.play("back_attack") # kleine Übergangsanimation
		await anim.animation_finished


# =====================
# PHASE 1
# =====================

func phase_one_behavior(direction, distance):

	if distance > attack_range:
		velocity = direction * base_speed
		play_walk_animation(direction)
	else:
		start_attack(direction)


# =====================
# PHASE 2
# =====================

func phase_two_behavior(direction, distance):

	# Zufälliger Wechsel zwischen Retreat und Angriff
	if not retreating and randi() % 120 == 0:
		retreating = true

	if retreating:

		# Weglaufen
		if distance < retreat_range:
			velocity = -direction * phase2_speed
			play_walk_animation(-direction)
		else:
			retreating = false
	else:
		# Aggressiver Angriff
		if distance > attack_range:
			velocity = direction * phase2_speed
			play_walk_animation(direction)
		else:
			start_attack(direction)


# =====================
# ATTACK
# =====================

func start_attack(direction):

	is_attacking = true
	attack_timer.start()

	if abs(direction.x) > abs(direction.y):

		anim.play("side_attack")
		anim.flip_h = direction.x < 0
	else:
		if direction.y < 0:
			anim.play("back_attack")
		else:
			anim.play("front_attack")

	velocity = Vector2.ZERO


func _on_deal_damage_cooldown_timeout():
	is_attacking = false


# =====================
# DAMAGE
# =====================

# WICHTIG: Diese Funktion wird vom Player Script erkannt
func enemy():
	pass

func deal_damage(amount):

	if not can_take_damage:
		return

	health -= amount
	can_take_damage = false
	damage_timer.start()
	
	print("Enemy nimmt Schaden! Health: ", health)

	if health <= 0:
		die()


func _on_take_damage_cooldown_timeout(): 	 	 	
	can_take_damage = true


# =====================
# DEATH
# =====================

func die():

	is_dead = true
	velocity = Vector2.ZERO
	print("Enemy stirbt!")

	# Falls du eine death animation hast
	if anim.sprite_frames.has_animation("death"):
		anim.play("death")
		await anim.animation_finished
	
	queue_free()


# =====================
# ANIMATION
# =====================

func play_walk_animation(direction):

	if abs(direction.x) > abs(direction.y):

		if anim.animation != "side_walk":
			anim.play("side_walk")

		anim.flip_h = direction.x < 0
	else:
		if direction.y < 0:
			if anim.animation != "back_walk":
				anim.play("back_walk")
		else:
			if anim.animation != "front_walk":
				anim.play("front_walk")


# =====================
# DETECTION
# =====================

func _on_detection_area_body_entered(_body):
	print("Detection_area: Körper erkannt: ", _body.name)
	if _body.has_method("player"):
		player = _body
		print("Enemy: Spieler erkannt!")
	else:
		print("Detection_area: Kein Spieler (hat keine player() Methode)")


func _on_detection_area_body_exited(_body):
	print("Detection_area: Körper verlassen: ", _body.name)
	if _body.has_method("player"):
		player = null
		print("Enemy: Spieler verloren!")


# =====================
# PLAYER ATTACK HITBOX
# =====================

# Dieser Signal-Handler muss mit dem enemy_hitbox Area2D verbunden werden
func _on_enemy_hitbox_area_entered(_area):
	print("Enemy_hitbox: Area betreten: ", _area.name)
	print("Player greift an: ", global.player_current_attack)
	
	# Prüft ob der Player gerade angreift
	if global.player_current_attack == true:
		print("Enemy: Angriff erkannt, nehme Schaden!")
		deal_damage(20)
	else:
		print("Enemy: Player greift nicht an")


# Alternative: Falls es ein Body ist statt Area
func _on_enemy_hitbox_body_entered(_body):
	print("Enemy_hitbox: Body betreten: ", _body.name)
	if _body.has_method("player") and global.player_current_attack == true:
		print("Enemy: Angriff von Body erkannt!")
		deal_damage(20)


# =====================
# HEALTHBAR
# =====================

func update_health():

	healthbar.value = health

	if health < max_health:
		healthbar.visible = true
	else:
		healthbar.visible = false
