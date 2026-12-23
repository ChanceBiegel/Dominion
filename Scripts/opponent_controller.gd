extends Node
## Runs the opponent's turn: changes the AIPlayer's state, then waits for the
## OpponentView to show it. Add this script to ONE plain Node named "OpponentController"
## in the Main scene. It creates the AIPlayer itself; drag the OpponentArea node onto its
## View slot in the Inspector.

const TREASURE_PAUSE := 0.15

var ai: AIPlayer

@export var view: OpponentView  # set in the Inspector


func _ready() -> void:
	ai = AIPlayer.new()
	add_child(ai)
	ai.setup_starting_deck()
	view.setup(ai)
	GameManager.has_opponent = true
	GameManager.opponent = ai
	ai.show_card = func(card: CardData, from_hand: bool): await view.play_card(card, view.STEP_PAUSE, from_hand)
	ai.show_cards = view.show_cards
	ai.send_cards = _send_cards
	GameManager.announcer = _announce
	GameManager.busy_changed.connect(_on_busy_changed)
	GameManager.set_opponent_vp(ai.count_victory_points())
	GameManager.opponent_turn_started.connect(take_turn)


## Shows a message about a card effect, with the opponent's cards up to date.
func _announce(text: String) -> void:
	view.sync(ai)
	await view.show_banner(text, 1.3)


## Cards the opponent showed move on; afterwards the piles and counters are up to date.
func _send_cards(cards: Array[CardData], to: StringName, text: String) -> void:
	await view.send_cards(cards, to, text)
	view.sync(ai)


## A card you played may have changed the opponent's hand (Council Room, Bureaucrat).
func _on_busy_changed() -> void:
	if not GameManager.busy:
		view.sync(ai)


func take_turn() -> void:
	await view.show_banner("Opponent's turn")

	# Action phase: play action cards while there are actions left.
	while true:
		var card := ai.pick_action()
		if card == null:
			break
		await view.play_card(card)  # first show the card, then what it does
		await ai.play(card)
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
