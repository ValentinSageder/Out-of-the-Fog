extends CharacterBody2D

const SPEED = 120
const DASH_DURATION = 0.2     
const DASH_COOLDOWN = 2.0   

var current_dir = "none" 
var enemy_inattack_range = false
var enemy_attack_cooldown = true
var health = 100
var player_alive = true
var attack_ip = false

# Dash-Variablen
var can_dash = true
var is_dashing = false
var dash_velocity = Vector2.ZERO

func _ready() -> void:
	$AnimatedSprite2D.play("front_idle") 
	$regen.start()
	


func _physics_process(_delta: float) -> void:
	if not is_dashing:
		player_movement()
	else:
		velocity = dash_velocity
	
	move_and_slide()
	enemy_attack()
	attack()
	update_health()

	
	if health <= 0:
		player_alive = false
		health = 0
		$regen.stop()
		queue_free()

func player_movement() -> void:
	if attack_ip or is_dashing:
		velocity = Vector2.ZERO
		return
	
	if Input.is_action_pressed("ui_right"):
		current_dir = "right"
		play_anim(1)
		velocity = Vector2(SPEED, 0)
	elif Input.is_action_pressed("ui_left"):
		current_dir = "left"
		play_anim(1)
		velocity = Vector2(-SPEED, 0)
	elif Input.is_action_pressed("ui_down"):
		current_dir = "down"
		play_anim(1)
		velocity = Vector2(0, SPEED)
	elif Input.is_action_pressed("ui_up"):
		current_dir = "up"
		play_anim(1)
		velocity = Vector2(0, -SPEED)
	else:
		play_anim(0)
		velocity = Vector2.ZERO



func play_anim(movement: int) -> void:
	var dir = current_dir
	var anim = $AnimatedSprite2D  

	if dir == "right":
		anim.flip_h = false
		anim.play("side_walk" if movement == 1 else "side_idle")
	elif dir == "left":
		anim.flip_h = true
		anim.play("side_walk" if movement == 1 else "side_idle")
	elif dir == "down":
		anim.flip_h = false
		anim.play("front_walk" if movement == 1 else "front_idle")
	elif dir == "up":
		anim.flip_h = false
		anim.play("back_walk" if movement == 1 else "back_idle")

func player() -> void:
	pass

func _on_player_hitbox_body_entered(body: Node2D) -> void:
	if body.has_method("enemy"):
		enemy_inattack_range = true

func _on_player_hitbox_body_exited(body: Node2D) -> void:
	if body.has_method("enemy"):
		enemy_inattack_range = false

func enemy_attack() -> void:
	if enemy_inattack_range and enemy_attack_cooldown:
		health -= 10
		enemy_attack_cooldown = false
		$attack_cooldown.start()
		print(health)

func _on_attack_cooldown_timeout() -> void:
	enemy_attack_cooldown = true

func attack() -> void:
	var dir = current_dir
	
	if Input.is_action_just_pressed("attack") and not attack_ip:
		attack_ip = true
		global.player_current_attack = true
		
		$deal_attack_timer.start()
		
		if dir == "right":
			$AnimatedSprite2D.flip_h = false
			$AnimatedSprite2D.play("side_attack")
		elif dir == "left":
			$AnimatedSprite2D.flip_h = true
			$AnimatedSprite2D.play("side_attack")
		elif dir == "down":
			$AnimatedSprite2D.play("front_attack")
		elif dir == "up":
			$AnimatedSprite2D.play("back_attack")

func _on_deal_attack_timer_timeout() -> void:
	$deal_attack_timer.stop()
	global.player_current_attack = false
	attack_ip = false

func update_health() -> void:
	var healthbar = $healthbar
	healthbar.value = health
	
	if health >= 100:
		healthbar.visible = false
	else:
		healthbar.visible = true

func _on_regen_timeout() -> void:
	if health > 0 and health < 100:
		health += 20
		if health > 100:
			health = 100

#Funktioniert noch nicht da es einen 2/1 Fehler hat sprich man hat jedes zweite mal bei einem sceene change einen camara change
