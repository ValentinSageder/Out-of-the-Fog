extends Node

func _ready() -> void:
	var saved_rebirths := global.dungeon_rebirth_count
	var saved_day_mode := global.day_cycle_mode
	var saved_weather_override := global.weather_override
	global.dungeon_rebirth_count = 0
	global.day_cycle_mode = global.DAY_CYCLE_MODE_NIGHT
	global.weather_override = global.WEATHER_THUNDERSTORM
	assert(not global.is_environment_cycle_unlocked(), "Environment cycle starts unlocked before Rebirth")
	assert(float(global.get_current_world_day_cycle_state().get("night", 1.0)) == 0.0, "Night is active before Rebirth")
	assert(String(global.get_current_world_weather_state().get("type", "")) == global.WEATHER_CLEAR, "Weather is active before Rebirth")

	global.dungeon_rebirth_count = 1
	assert(global.is_environment_cycle_unlocked(), "Environment cycle did not unlock after first Rebirth")
	assert(float(global.get_current_world_day_cycle_state().get("night", 0.0)) == 1.0, "Night mode did not unlock after Rebirth")
	assert(String(global.get_current_world_weather_state().get("type", "")) == global.WEATHER_THUNDERSTORM, "Weather override did not unlock after Rebirth")

	global.dungeon_rebirth_count = saved_rebirths
	global.day_cycle_mode = saved_day_mode
	global.weather_override = saved_weather_override
	print("ENVIRONMENT_REBIRTH_UNLOCK_SMOKE_TEST_OK")
	get_tree().quit()
