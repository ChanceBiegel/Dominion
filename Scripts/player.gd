class_name Player extends Node
## Everything a card effect can ask of the player who plays the card.
##
## There are two players: HumanPlayer is you, and AIPlayer is the opponent. Both extend this
## script, so every effect works for both.
##
## To give effects something new to do: add the function here, and then your own version of it
## in human_player.gd and in ai_player.gd.

# Sent after every change, with the new amount. UIManager uses yours to update the labels.
signal money_changed(amount: int)
signal actions_changed(amount: int)
signal purchases_changed(amount: int)
signal vp_changed(amount: int)

var money: int = 0
var actions: int = 1
var purchases: int = 1
var vp: int = 0  # victory points on all cards of this player together
var silver_bonus: int = 0  # extra coins for the first Silver played this turn (Merchant)
var silver_played: bool = false


# --- money, actions and buys: these work straight away, no await needed ------------------

func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)

func decrease_money(amount: int) -> void:
	money -= amount
	money_changed.emit(money)

func add_actions(amount: int) -> void:
	actions += amount
	actions_changed.emit(actions)

func decrease_actions(amount: int) -> void:
	actions -= amount
	actions_changed.emit(actions)

func increase_purchases(amount: int) -> void:
	purchases += amount
	purchases_changed.emit(purchases)

func decrease_purchases(amount: int) -> void:
	purchases -= amount
	purchases_changed.emit(purchases)

func set_vp(amount: int) -> void:
	vp = amount
	vp_changed.emit(vp)

## The first Silver this turn gives this many extra coins (Merchant).
func add_silver_bonus(amount: int) -> void:
	silver_bonus += amount

## Pays out the Merchant's extra coins if this is the first Silver this turn. Call it for
## every card that was played.
func check_silver_bonus(card: CardData) -> void:
	if card.id != &"silver" or silver_played:
		return
	silver_played = true
	if silver_bonus > 0:
		add_money(silver_bonus)

## Back to 0 coins, 1 action and 1 buy, for the next turn.
func reset_turn_resources() -> void:
	money = 0
	actions = 1
	purchases = 1
	silver_bonus = 0
	silver_played = false
	money_changed.emit(money)
	actions_changed.emit(actions)
	purchases_changed.emit(purchases)


# HumanPlayer and AIPlayer each have their own version of everything below. The versions here
# only report that one of them forgot to add it.
@warning_ignore_start("unused_parameter")
@warning_ignore_start("redundant_await")

# --- looking at cards: no await needed -----------------------------------------------------

## The cards in this player's hand. It is a copy: changing it does not change the hand.
func get_hand() -> Array[CardData]:
	_missing("get_hand")
	return []

## The cards in this player's discard pile, the last one discarded at the end.
func get_discard_pile() -> Array[CardData]:
	_missing("get_discard_pile")
	return []

## The other player, or null when you play alone.
func get_opponent() -> Player:
	_missing("get_opponent")
	return null


# --- choosing and moving cards: always use await -------------------------------------------

## Draws cards from the deck.
func draw_cards(amount: int) -> void:
	await _missing("draw_cards")

## Lets this player pick at least `least` and at most `most` of the cards. `purpose` helps the
## opponent pick sensibly: see choose_cards() in ai_player.gd for the ones it knows.
func choose_cards(prompt: String, cards: Array[CardData], least: int, most: int, purpose: StringName) -> Array[CardData]:
	await _missing("choose_cards")
	return []

func discard_from_hand(cards: Array[CardData]) -> void:
	await _missing("discard_from_hand")

## Trashed cards leave the game.
func trash_from_hand(cards: Array[CardData]) -> void:
	await _missing("trash_from_hand")

## Puts cards from the hand on top of the deck. The last one ends up on top.
func put_on_deck(cards: Array[CardData]) -> void:
	await _missing("put_on_deck")

## Takes a card from the shop for free, if there is one left.
func gain_card(id: StringName, place: EffectResource.Place) -> void:
	await _missing("gain_card")

## Turns over the top cards of the deck. Always call finish_reveal() afterwards.
func reveal_top_cards(amount: int) -> Array[CardData]:
	await _missing("reveal_top_cards")
	return []

## Trashes some of the revealed cards, puts some back on the deck (the last one ends up on
## top) and discards the others.
func finish_reveal(trashed: Array[CardData], put_back: Array[CardData] = []) -> void:
	await _missing("finish_reveal")

## Keeps a card from the hand apart until finish_reveal() (Library).
func set_aside(card: CardData) -> void:
	await _missing("set_aside")

func put_discard_on_deck(card: CardData) -> void:
	await _missing("put_discard_on_deck")

## Plays a revealed card or one from the hand without using an action (Vassal, Throne Room).
func play_extra(card: CardData, times: int) -> void:
	await _missing("play_extra")

## Shows that a card in the hand stopped an attack (Moat).
func block_attack(card: CardData) -> void:
	await _missing("block_attack")

## Shows the whole hand (Bureaucrat). The text tells why.
func reveal_hand(text: String) -> void:
	await _missing("reveal_hand")

@warning_ignore_restore("redundant_await")
@warning_ignore_restore("unused_parameter")


func _missing(function_name: String) -> void:
	push_error("%s has no %s() of its own yet" % [name, function_name])
