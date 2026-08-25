extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const TARO_SCENE := preload("res://scenes/World/Taro.tscn")

var _failed := false

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	_failed = true
	printerr("GREAT_FOG_FINALE_SMOKE_TEST_FAIL: %s" % message)

func _ready() -> void:
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame
	var full: Dictionary = player.call("get_great_fog_stat_snapshot")
	player.call("begin_great_fog_split")
	_check(player.current_max_health == maxi(1, int(round(float(full.max_health) * 0.5))), "player health was not halved")
	_check(player.current_attack == maxi(1, int(round(float(full.attack) * 0.5))), "player attack was not halved")
	_check(is_equal_approx(player.current_speed, maxf(1.0, float(full.speed) * 0.5)), "player speed was not halved")

	var taro := TARO_SCENE.instantiate()
	taro.is_scarlet_endboss = true
	add_child(taro)
	await get_tree().process_frame
	taro.call("configure_scarlet_from_stat_snapshot", full)
	_check(taro.current_max_health == maxi(1, int(round(float(full.max_health) * 0.5))), "Great Fog health does not mirror half the hero")
	_check(taro.current_attack == maxi(1, int(round(float(full.attack) * 0.5))), "Great Fog attack does not mirror half the hero")

	player.call("end_great_fog_split", true)
	_check(player.current_max_health == int(full.max_health), "player max health did not restore")
	_check(player.current_health == player.current_max_health, "player did not heal after the finale")
	player.queue_free()
	taro.queue_free()
	await get_tree().process_frame
	if _failed:
		get_tree().quit(1)
		return
	print("GREAT_FOG_FINALE_SMOKE_TEST_OK")
	get_tree().quit(0)
