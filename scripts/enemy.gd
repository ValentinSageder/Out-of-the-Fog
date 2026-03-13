extends CharacterBody2D

var speed = 35
var player_chase = false
var player = null
var can_take_damage = true

var health = 100
var player_inattack_zone = false

@onready var anim = $AnimatedSprite2D

func _physics_process(delta):
	deal_with_damage() 
	update_health()
	
	if player_chase and player != null:
		var direction = (player.position - position).normalized()
		position += direction * speed * delta
		
		
		if abs(direction.x) > abs(direction.y):
			
			anim.play("walk_side")
			if direction.x < 0:
				anim.flip_h = true
			else:
				anim.flip_h = false
		else:
			
			if direction.y < 0:
				anim.play("walk_back")
			else:
				anim.play("walk_front")
	else:
		anim.play("Idle")

func _on_detection_area_body_entered(body: Node2D) -> void:
	player = body
	player_chase = true

func _on_detection_area_body_exited(body: Node2D) -> void:
	player = null
	player_chase = false

func enemy():
	pass


func _on_enemy_hitbox_body_entered(body: Node2D) -> void:
	if body.has_method("player"):
		player_inattack_zone = true


func _on_enemy_hitbox_body_exited(body: Node2D) -> void:
	if body.has_method("player"):
		player_inattack_zone = false
		
func deal_with_damage():
	if player_inattack_zone and global.player_current_attack == true:
		if can_take_damage == true:
				health = health - 20
				$take_damage_cooldown.start()
				can_take_damage = false
				if health <= 0:
					anim.play("death")
					self.queue_free()


func _on_take_damage_cooldown_timeout() -> void:
	can_take_damage = true

func update_health():
	var healthbar = $healthbar
	
	healthbar.value = health
	
	if health >= 100:
		healthbar.visible = false
	else:
		healthbar.visible = true
