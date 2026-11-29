extends Node

const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const ROLL_COUNT := 200000
const EXPECTED_CHANCES := [0.29, 0.40, 0.20, 0.10, 0.01]
const CHANCE_TOLERANCE := 0.002
const SPECIAL_DROP_EXPECTED_CHANCES := [0.50, 0.40, 0.10]

func _ready() -> void:
	var player := PLAYER_SCRIPT.new()
	player._floor_reward_rng.seed = 4815162342
	var totals := [0, 0, 0, 0, 0]
	for _roll_index in range(ROLL_COUNT):
		var outcome := int(player.call("_roll_game_of_mysteries_outcome"))
		totals[outcome] += 1
		_verify_card_pattern(player, outcome)
	for outcome_index in range(totals.size()):
		var observed := float(totals[outcome_index]) / float(ROLL_COUNT)
		_require(absf(observed - EXPECTED_CHANCES[outcome_index]) <= CHANCE_TOLERANCE, "Unexpected odds for outcome %d: %.4f" % [outcome_index, observed])
	var special_totals := [0, 0, 0]
	for _roll_index in range(ROLL_COUNT):
		var outcome := int(player.call("_roll_special_drop_outcome"))
		_require(outcome >= 2 and outcome <= 4, "Special Drop must guarantee at least three equal cards")
		special_totals[outcome - 2] += 1
	for outcome_index in range(special_totals.size()):
		var observed := float(special_totals[outcome_index]) / float(ROLL_COUNT)
		_require(absf(observed - SPECIAL_DROP_EXPECTED_CHANCES[outcome_index]) <= CHANCE_TOLERANCE, "Unexpected Special Drop odds for outcome %d: %.4f" % [outcome_index, observed])
	print("Game of Mysteries odds smoke test passed: %s" % [totals])
	print("Special Drop odds smoke test passed: %s" % [special_totals])
	player.free()
	get_tree().quit()

func _verify_card_pattern(player: Node, outcome: int) -> void:
	var cards: Array[int] = player.call("_get_floor_reward_card_symbols", 0, outcome)
	match outcome:
		0:
			_require(cards.size() == 4 and _max_repetitions(cards) == 1, "No-match hand contains a duplicate")
		1:
			_require(cards.size() == 4 and _max_repetitions(cards) == 2, "Two-of-a-kind hand is invalid")
		2:
			_require(cards.size() == 4 and _max_repetitions(cards) == 3, "Three-of-a-kind hand is invalid")
		3:
			_require(cards.size() == 4 and _max_repetitions(cards) == 4, "Four-of-a-kind hand is invalid")
		4:
			_require(cards.size() == 5 and _max_repetitions(cards) == 4 and cards[4] == -1, "Ultra hand must reveal four matching cards and the Golden Joker")

func _max_repetitions(cards: Array[int]) -> int:
	var counts := {}
	var highest := 0
	for card in cards:
		counts[card] = int(counts.get(card, 0)) + 1
		highest = maxi(highest, int(counts[card]))
	return highest

func _require(condition: bool, message: String) -> void:
	if condition:
		return
	push_error(message)
	get_tree().quit(1)
