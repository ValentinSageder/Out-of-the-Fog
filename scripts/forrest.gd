extends Node2D

func _ready():
	pass

func _on_transition_point_path_1_body_entered(body: Node2D) -> void:
	print("entered Transition")
	if body.name == "player":
		print("Transition wird ausgeführt")
		global.transition_scene = true
		get_tree().change_scene_to_file("res://scenes/World/path_1.tscn")

func _on_transition_point_path_1_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		global.transition_scene = false
		
func change_scene() -> void:
	if global.transition_scene == true:
		if global.current_scene == global.current_scene.FOREST:
			get_tree().change_scene_to_file("res://scenes/World/path_1.tscn")
			global.finish_changescenes()
			
