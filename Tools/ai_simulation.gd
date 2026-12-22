extends Node
## Headless "solitaire" test of the opponent's buying rules: the AI plays alone and we
## count how many turns it needs to own 4 Provinces. No window, no animations, just the rules.
##
## Run it from a terminal (adjust the Godot path and project path):
##   godot --headless --path <your project folder> res://Tools/ai_simulation.tscn
##
## For orientation: a plain "Big Money" deck needs roughly 17 turns to reach 4 Provinces.
## Change numbers in AIPlayer.choose_buy(), run again, and see if the average goes down.

const GAMES := 300
const MAX_TURNS := 40


func _ready() -> void:
	var results: Array[int] = []
	var never := 0
	for _g in GAMES:
		var turns := _play_game()
		if turns < 0:
			never += 1
		else:
			results.append(turns)
	results.sort()
	var sum := 0
	for t in results:
		sum += t
	var average := float(sum) / maxf(results.size(), 1.0)
	print("games: %d   reached 4 Provinces within %d turns: %d   never: %d" % [GAMES, MAX_TURNS, results.size(), never])
	print("average turns to 4 Provinces: %.1f" % average)
	if not results.is_empty():
		print("fastest: %d   median: %d   slowest: %d" % [results[0], results[results.size() / 2], results[-1]])
	get_tree().quit()


func _play_game() -> int:
	ShopManager._ready()  # fresh supply
	GameManager.reset()
	var ai := AIPlayer.new()
	ai.setup_starting_deck()
	var finished_in := -1
	for turn in range(1, MAX_TURNS + 1):
		_play_turn(ai)
		if ai.count_owned(&"province") >= 4:
			finished_in = turn
			break
	ai.free()
	return finished_in


## The same sequence OpponentController.take_turn() follows, minus the animations.
func _play_turn(ai: AIPlayer) -> void:
	while true:
		var card := ai.pick_action()
		if card == null:
			break
		ai.play(card)
	for treasure in ai.treasures_in_hand():
		ai.play(treasure)
	while ai.purchases > 0:
		var id := ai.choose_buy(ai.money)
		if id == &"" or not ShopManager.take_from_supply(id):
			break
		ai.record_purchase(id)
	ai.cleanup()
