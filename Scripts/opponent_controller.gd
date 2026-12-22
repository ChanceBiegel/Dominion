extends Node
## Runs the opponent's turn: changes the AIPlayer's state, then waits for the
## OpponentView to show it. Add this script to ONE plain Node named "OpponentController"
## directly under Main, below UI. It creates the AIPlayer itself; the OpponentView is
## the UI/OpponentArea node in the scene.

const TREASURE_PAUSE := 0.15

var ai: AIPlayer

@onready var view: OpponentView = $"../UI/OpponentArea"


func _ready() -> void:
	ai = AIPlayer.new()
	add_child(ai)
	ai.setup_starting_deck()
	view.setup(ai)
	GameManager.has_opponent = true
	GameManager.set_opponent_vp(ai.count_victory_points())
	GameManager.opponent_turn_started.connect(take_turn)


func take_turn() -> void:
	await view.show_banner("Opponent's turn")

	# Action phase: play action cards while there are actions left.
	while true:
		var card := ai.pick_action()
		if card == null:
			break
		ai.play(card)
		await view.play_card(card)
		view.sync(ai)  # e.g. a Smithy just added three cards to the hand

	# Buy phase, step 1: play every treasure (their effects add the coins).
	for treasure in ai.treasures_in_hand():
		ai.play(treasure)
		await view.play_card(treasure, TREASURE_PAUSE)
	view.sync(ai)

	# Buy phase, step 2: buy while there are purchases and something worth buying.
	while ai.purchases > 0:
		var id := ai.choose_buy(ai.money)
		if id == &"":
			break
		if not ShopManager.take_from_supply(id):
			break
		var bought := ai.record_purchase(id)
		GameManager.set_opponent_vp(ai.count_victory_points())
		await view.buy_card(bought)
		view.sync(ai)

	# Cleanup: discard everything and draw the next hand.
	ai.cleanup()
	await view.cleanup_and_draw(ai)
	GameManager.opponent_turn_finished.emit()
