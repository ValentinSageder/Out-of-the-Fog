extends CharacterBody2D


@export var speed: float = 25
@export var max_health: int = 1200
@export var attack_damage: int = 12
@export var rage_threshold: int = 300


var health: int
var enraged: bool = false

var player_chase: bool = false
var player: Node2D = null

var can_take_damage: bool = true
var player_inattack_zone: bool = false
var attack_on_cooldown: bool = false

var take_damage_timer: Timer
var attack_timer: Timer
var death_timer: Timer

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var healthbar = null

func _ready() -> void:
	health = max_health

	if has_node("healthbar"):
		healthbar = $healthbar

	# Timer: Damage cooldown
	if has_node("take_damage_cooldown"):
		take_damage_timer = $take_damage_cooldown
	else:
		take_damage_timer = Timer.new()
		take_damage_timer.one_shot = true
		take_damage_timer.wait_time = 0.4
		add_child(take_damage_timer)
	take_damage_timer.connect("timeout", Callable(self, "_on_take_damage_cooldown_timeout"))

	# Timer: Attack cooldown
	if has_node("attack_cooldown"):
		attack_timer = $attack_cooldown
	else:
		attack_timer = Timer.new()
		attack_timer.one_shot = true
		attack_timer.wait_time = 1.2
		add_child(attack_timer)
	attack_timer.connect("timeout", Callable(self, "_on_attack_cooldown_timeout"))

	# Timer: Death delay
	death_timer = Timer.new()
	death_timer.one_shot = true
	death_timer.wait_time = 0.8
	add_child(death_timer)
	death_timer.connect("timeout", Callable(self, "_on_death_timer_timeout"))

	deal_with_damage()
	update_health()

	if player_chase and player != null and health > 0:
		var direction = (player.global_position - global_position)
		if direction.length() > 0:
			direction = direction.normalized()



		# Animation wählen
		if abs(direction.x) > abs(direction.y):
			anim.play("walk_side")
			anim.flip_h = direction.x < 0
		else:
			if direction.y < 0:
				anim.play("walk_back")
			else:
				anim.play("walk_front")
	else:
		if health > 0:
			anim.play("Idle")


# === Spieler-Erkennung ===
func _on_detection_area_body_entered(body: Node) -> void:
	if body == null:
		return
	if body.has_method("take_damage") or body.name.to_lower().find("player") != -1:
		player = body
		player_chase = true

func _on_detection_area_body_exited(body: Node) -> void:
	if body == player:
		player = null
		player_chase = false


# === Treffer-Zone ===
func _on_enemy_hitbox_body_entered(body: Node) -> void:
	if body == null:
		return
	if body == player or body.has_method("take_damage") or body.name.to_lower().find("player") != -1:
		player_inattack_zone = true
		try_attack(body)

func _on_enemy_hitbox_body_exited(body: Node) -> void:
	if body == player or body.has_method("take_damage") or body.name.to_lower().find("player") != -1:
		player_inattack_zone = false


# === Angriff ===
func try_attack(target: Node) -> void:
	if attack_on_cooldown or not player_inattack_zone or health <= 0:
		return
	anim.play("attack")

	if target != null and target.has_method("take_damage"):
		target.take_damage(attack_damage)
	else:
		print("Boss: Spieler hat keine take_damage()-Methode – bitte anpassen!")

	attack_timer.start()
	attack_on_cooldown = true

func _on_attack_cooldown_timeout() -> void:
	attack_on_cooldown = false


# === Schaden erhalten ===
func deal_with_damage() -> void:
	# 1) Global-Autoload prüfen (optional)
	var g = null
	if Engine.has_singleton("Global"):
		g = Engine.get_singleton("Global")
	elif Engine.has_singleton("global"):
		g = Engine.get_singleton("global")

	# 2) Prüfen, ob Spieler gerade angreift
	var player_attacking: bool = false
	if g != null:
		if g.has_property("player_current_attack"):
			player_attacking = bool(g.get("player_current_attack"))
		elif g.has_method("is_player_attacking"):
			player_attacking = bool(g.is_player_attacking())
	elif player != null:
		if player.has_method("is_attacking"):
			player_attacking = bool(player.is_attacking())
		elif player.has_property("current_attack"):
			player_attacking = bool(player.get("current_attack"))

	# 3) Schaden anwenden
	if player_inattack_zone and player_attacking:
		if can_take_damage and health > 0:
			health -= 40
			can_take_damage = false
			if take_damage_timer != null:
				take_damage_timer.start()
			if anim != null and anim.has_animation("hurt"):
				anim.play("hurt")

			# Rückstoß
			if player != null and player is Node2D:
				var kb := (global_position - player.global_position)
				if kb.length() > 0:
					global_position += kb.normalized() * 30

			# Rage aktivieren
			if health <= rage_threshold and not enraged:
				activate_rage_mode()

			# Tod prüfen
			if health <= 0:
				die()


func _on_take_damage_cooldown_timeout() -> void:
	can_take_damage = true


# === Rage Mode ===
func activate_rage_mode() -> void:
	enraged = true
	speed *= 1.35
	attack_damage = int(attack_damage * 1.6)
	if anim.has_animation("rage_start"):
		anim.play("rage_start")
	elif anim.has_animation("rage_idle"):
		anim.play("rage_idle")


# === Tod ===
func die() -> void:
	if anim.has_animation("death"):
		anim.play("death")
	death_timer.start()

func _on_death_timer_timeout() -> void:
	queue_free()


# === Lebensanzeige ===
func update_health() -> void:
	if healthbar != null:
		healthbar.value = health
		healthbar.visible = health < max_health
