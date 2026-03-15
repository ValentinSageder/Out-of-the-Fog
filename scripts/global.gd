extends Node


var player_current_attack = false
var player_state: Dictionary = {}
var rimuru_phase3_defeated: bool = false
var rimuru_trial_completed: bool = false
var in_rimuru_trial: bool = false
var tutorial_intro_shown: bool = false
var tutorial_level4_shown: bool = false
var tutorial_rimuru_shown: bool = false
var tutorial_path1_shown: bool = false
var tutorial_slime_killed: bool = false
var tutorial_queue: Array[String] = []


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

func save_player_state(state: Dictionary) -> void:
	player_state = state.duplicate(true)

func load_player_state() -> Dictionary:
	return player_state.duplicate(true)

func queue_tutorial_text(text: String) -> void:
	var trimmed := text.strip_edges()
	if trimmed.is_empty():
		return
	tutorial_queue.append(trimmed)

func pop_tutorial_text() -> String:
	if tutorial_queue.is_empty():
		return ""
	return tutorial_queue.pop_front()
