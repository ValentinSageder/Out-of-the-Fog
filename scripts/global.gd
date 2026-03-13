extends Node


var player_current_attack = false


enum SceneType {
	FORREST,
	PATH_1
}

var current_scene = SceneType.FORREST
var transition_scene = false


var player_exit_path_1_posx = 0
var player_exit_path_1_posy = 0

var player_start_path_1_posx = 0
var player_start_path_1_posy = 0

var game_first_loadin = true

func finish_changescenes() -> void:
	if transition_scene == true:
		transition_scene = false
		match current_scene:
			SceneType.FORREST:
				current_scene = SceneType.PATH_1
			SceneType.PATH_1:
				current_scene = SceneType.FORREST
