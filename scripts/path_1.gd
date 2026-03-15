extends Node2D

func _ready() -> void:
	if not global.tutorial_path1_shown:
		global.tutorial_path1_shown = true
		global.queue_tutorial_text("Your adventure start's here")

func _on_forrest_transition_point_body_entered(body: Node2D) -> void:
	if body.name == "player":
		global.in_rimuru_trial = false
		print("Transition wird ausgeführt")
		global.transition_scene = true
		get_tree().call_deferred("change_scene_to_file", "res://scenes/World/forrest.tscn")
		global.finish_changescenes()
		print("result")

func _on_forrest_transition_point_body_exited(body: Node2D) -> void:
	if body.name == "player":  # oder body.is_in_group("player")
		global.transition_scene = false
