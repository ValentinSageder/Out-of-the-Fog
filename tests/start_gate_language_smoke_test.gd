extends Node

const START_GATE_SCENE := preload("res://scenes/start_gate.tscn")

func _ready() -> void:
	var menu := START_GATE_SCENE.instantiate()
	add_child(menu)
	await get_tree().process_frame

	var title := menu.find_child("Title", true, false) as Label
	var name_label := menu.find_child("NameLabel", true, false) as Label
	var name_input := menu.find_child("NameInput", true, false) as LineEdit
	var start_button := menu.find_child("StartGameButton", true, false) as Button
	var new_game_button := menu.find_child("NewGameButton", true, false) as Button
	var language_button := menu.find_child("LanguageButton", true, false) as Button
	assert(title != null and name_label != null and name_input != null, "Localized menu labels are missing")
	assert(start_button != null and new_game_button != null and language_button != null, "Localized menu buttons are missing")

	menu.call("_set_language", "de", false)
	assert(title.text == "Aus dem Nebel heraus", "German title was not applied")
	assert(name_label.text == "SPIELERNAME", "German player-name label was not applied")
	assert(name_input.placeholder_text == "spielername", "German input placeholder was not applied")
	assert(start_button.text.contains("SPIEL STARTEN"), "German start button was not applied")
	assert(new_game_button.text == "NEUES SPIEL", "German new-game button was not applied")
	assert(language_button.text == "[DEUTSCH] / ENGLISH", "German selection is not marked on the language button")

	name_input.text = "!"
	assert(not bool(menu.call("_apply_profile_or_error")), "Invalid name unexpectedly passed validation")
	var status_label: Label = menu.get("_status_label") as Label
	assert(status_label.text.begins_with("Ungültiger Spielername"), "German validation message was not applied")

	menu.call("_set_language", "en", false)
	assert(title.text == "Out of the Fog", "English title was not restored")
	assert(start_button.text.contains("START GAME"), "English start button was not restored")
	assert(language_button.text == "DEUTSCH / [ENGLISH]", "English selection is not marked on the language button")
	assert(status_label.text.begins_with("Invalid Gamertag"), "Visible status did not update with the language")

	print("START_GATE_LANGUAGE_SMOKE_TEST_OK")
	get_tree().quit(0)
