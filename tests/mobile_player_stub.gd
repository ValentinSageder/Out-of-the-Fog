extends Node

var mobile_attack_requests := 0
var mobile_use_item_requests := 0
var mobile_selected_item_slot := 1
var mobile_equipment_choice_id := ""
var active_bait_id := ""
var extra_tool_owned := false
var mobile_spin_requests := 0
var mobile_dash_requests := 0
var mobile_skill_requests := 0
var mobile_heal_requests := 0
var mobile_bracelet_requests := 0
var mobile_menu_requests := 0
var world_input_enabled := true


func _can_accept_world_input() -> bool:
	return world_input_enabled


func request_mobile_attack() -> void:
	mobile_attack_requests += 1

func request_mobile_use_item() -> void:
	mobile_use_item_requests += 1

func get_mobile_selected_item_slot() -> int:
	return mobile_selected_item_slot

func get_mobile_item_slots() -> Array[Dictionary]:
	return [{"id": "fishing_rod", "name": "Angel", "count": 1}, {"id": "normal_sword", "name": "Schwert", "count": 1}]

func get_active_fishing_bait_id() -> String:
	return active_bait_id

func get_mobile_bait_slot() -> Dictionary:
	return {"id": active_bait_id, "name": "Nebelmade", "count": 2, "active": not active_bait_id.is_empty()}

func get_mobile_equipment_choices(slot: int) -> Array[Dictionary]:
	if slot == 0:
		var tools: Array[Dictionary] = [{"id": "fishing_rod", "name": "Angel"}]
		if extra_tool_owned:
			tools.append({"id": "mining_pickaxe", "name": "Spitzhacke"})
		return tools
	if slot == 8:
		return [{"id": "", "name": "Ohne Köder"}, {"id": "bait_nebelmade", "name": "Nebelmade"}, {"id": "bait_goldflocke", "name": "Goldflocke"}]
	return [{"id": "normal_sword", "name": "Schwert"}, {"id": "taro_sword", "name": "Taro Sword"}]

func choose_mobile_equipment(slot: int, item_id: String) -> void:
	mobile_selected_item_slot = slot
	mobile_equipment_choice_id = item_id
	if slot == 8:
		active_bait_id = item_id

func select_mobile_item_slot(slot: int) -> void:
	mobile_selected_item_slot = slot


func request_mobile_spin_attack() -> void:
	mobile_spin_requests += 1


func request_mobile_dash() -> void:
	mobile_dash_requests += 1


func request_mobile_class_skill() -> void:
	mobile_skill_requests += 1


func request_mobile_heal() -> void:
	mobile_heal_requests += 1


func request_mobile_bracelet_power() -> void:
	mobile_bracelet_requests += 1


func request_mobile_menu() -> void:
	mobile_menu_requests += 1
