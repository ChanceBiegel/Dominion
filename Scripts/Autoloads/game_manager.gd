extends Node

enum Phase {ACTION, BUY, CLEANUP, OPPONENT}

var money: int = 0
var vp: int = 3
var opponent_vp: int = 3
var has_opponent: bool = false  # set by OpponentController; without one, turns skip the opponent
var actions: int = 1
var purchases: int = 1
var game_end_triggered: bool = false
signal money_changed(amount: int)
signal actions_changed(amount: int)
signal vp_changed(amount: int)
signal purchases_changed(amount: int)
var current_phase: Phase = Phase.ACTION
signal phase_entered(phase: Phase)
var silver_bonus: int = 0  # extra coins for the first Silver you play this turn (Merchant)
var silver_played: bool = false
signal busy_changed
var busy: bool = false  # true while an action card you played is still doing its work
var human: Node  # your cards: CardManager puts itself here
var opponent: Node  # the opponent's cards: OpponentController puts its AIPlayer here
var announcer: Callable  # shows a short message; set by OpponentController
signal cleanup_started
signal game_over
signal opponent_turn_started
signal opponent_turn_finished


func _ready() -> void:
	reset()

func reset() -> void:
	current_phase = Phase.ACTION
	money = 0
	vp = 3
	opponent_vp = 3
	actions = 1
	purchases = 1
	game_end_triggered = false
	busy = false
	silver_bonus = 0
	silver_played = false

func _on_card_played(card: Card):
	if card.card_data.type != CardData.CardType.ACTION:
		card.card_data.play(self)
		if card.card_data.id == &"silver" and not silver_played:
			silver_played = true
			if silver_bonus > 0:
				add_money(silver_bonus)
		return
	decrease_actions(1)
	_set_busy(true)
	await card.card_data.play(self)
	_set_busy(false)

func _set_busy(value: bool) -> void:
	busy = value
	busy_changed.emit()

func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)
	
func decrease_money(amount: int) -> void:
	money -= amount
	money_changed.emit(money)
	
func set_vp(amount: int) -> void:
	vp = amount
	vp_changed.emit(vp)

func set_opponent_vp(amount: int) -> void:
	opponent_vp = amount
	
func add_actions(amount: int) -> void:
	actions += amount
	actions_changed.emit(actions)
	print("actions increased with " + str(amount) + ", total actions: " + str(actions))

func decrease_actions(amount: int) -> void:
	actions -= amount
	actions_changed.emit(actions)
	print("actions decreased with " + str(amount) + ", total actions: " + str(actions))

func increase_purchases(amount: int) -> void:
	purchases += amount
	purchases_changed.emit(purchases)
	print("Purchases increased with " + str(amount) + ", total purchases: " + str(purchases))

func decrease_purchases(amount: int) -> void:
	purchases -= amount
	purchases_changed.emit(purchases)
	print("Purchases increased with " + str(amount) + ", total purchases: " + str(purchases))

# --- what card effects can do with your cards ----------------------------------------
# AIPlayer has functions with the same names, so every effect works for both players.
# Always call them with await: they finish when you have chosen and the cards have moved.

func draw_cards(amount: int) -> void:
	await human.draw_cards(amount)

func get_hand() -> Array[CardData]:
	return human.get_hand()

func choose_cards(prompt: String, cards: Array[CardData], least: int, most: int, _purpose: StringName) -> Array[CardData]:
	return await human.choose_cards(prompt, cards, least, most)

func discard_from_hand(cards: Array[CardData]) -> void:
	await human.discard_from_hand(cards)

func trash_from_hand(cards: Array[CardData]) -> void:
	await human.trash_from_hand(cards)

func put_on_deck(cards: Array[CardData]) -> void:
	await human.put_on_deck(cards)

func gain_card(id: StringName, place: EffectResource.Place) -> void:
	await human.gain_card(id, place)

func reveal_top_cards(amount: int) -> Array[CardData]:
	return await human.reveal_top_cards(amount)

func finish_reveal(trashed: Array[CardData], put_back: Array[CardData] = []) -> void:
	await human.finish_reveal(trashed, put_back)

func set_aside(card: CardData) -> void:
	await human.set_aside(card)

func get_discard_pile() -> Array[CardData]:
	return human.get_discard_pile()

func put_discard_on_deck(card: CardData) -> void:
	await human.put_discard_on_deck(card)

func play_extra(card: CardData, times: int) -> void:
	await human.play_extra(card, times)

func add_silver_bonus(amount: int) -> void:
	silver_bonus += amount

## A card in your hand stopped an attack (Moat).
func block_attack(card: CardData) -> void:
	await announce("Your %s blocks the attack" % card.get_title())

## You have to show your hand (Bureaucrat). The opponent only needs to know why.
func reveal_hand(text: String) -> void:
	await announce(text)

## The player that your attacks hit, or null when you play alone.
func get_opponent() -> Node:
	return opponent if is_instance_valid(opponent) else null

## Shows a short message in the middle of the screen and waits until it is gone.
func announce(text: String) -> void:
	if announcer.is_valid():
		await announcer.call(text)

# ----------------------------------------------------------------------------------------

func next_phase() -> void:
	if busy:
		return  # first finish the card you played
	match current_phase:
		Phase.ACTION:
			current_phase = Phase.BUY
		Phase.BUY:
			current_phase = Phase.CLEANUP
			reset_turn_resources()
			cleanup_started.emit()
		Phase.CLEANUP:
			if game_end_triggered:
				game_over.emit()
				return
			if has_opponent:
				current_phase = Phase.OPPONENT
				phase_entered.emit(current_phase)
				opponent_turn_started.emit()
				await opponent_turn_finished
				if game_end_triggered:  # the opponent's last buy may have ended the game
					game_over.emit()
					return
			current_phase = Phase.ACTION
		Phase.OPPONENT:
			return  # the button is disabled anyway; nothing to advance while the opponent plays
	phase_entered.emit(current_phase)

func trigger_game_end() -> void:
	game_end_triggered = true

func reset_turn_resources() -> void:
	money = 0
	actions = 1
	purchases = 1
	silver_bonus = 0
	silver_played = false
	money_changed.emit(money)
	actions_changed.emit(actions)
	purchases_changed.emit(purchases)
