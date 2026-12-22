extends Node

var basic_cards: Dictionary[StringName, int] = {}
var cards_in_shop: Dictionary[StringName, int] = {}
var starting_stock_slots: Dictionary[StringName, int] = {}
var starting_stock_basic: Dictionary[StringName, int] = {}
signal card_bought(card_id: StringName)      # only when the HUMAN buys: CardManager spawns the card
signal supply_changed(card_id: StringName)   # whenever any pile shrinks (shop labels listen to this)

func _ready() -> void:
	reset()
	basic_cards = {&"copper":60, &"silver":40, &"gold":30, &"estate":8, &"duchy":8, &"province": 8}
	add_card_to_slot(&"laboratory",10)
	add_card_to_slot(&"smithy",10)
	add_card_to_slot(&"market",10)
	starting_stock_basic = basic_cards.duplicate()

func try_buy(card_id: StringName) -> void:
	var problem := why_not_buy(card_id)
	if problem != "":
		print(problem)
		return
	take_from_supply(card_id)
	GameManager.decrease_money(CardDB.get_card(card_id).cost)
	GameManager.decrease_purchases(1)
	card_bought.emit(card_id)

## The one place with the buying rules: used by try_buy and by the glow in the shop.
func can_buy(card_id: StringName) -> bool:
	return why_not_buy(card_id) == ""

## The reason you can't buy this card right now, or "" if you can.
func why_not_buy(card_id: StringName) -> String:
	if GameManager.current_phase != GameManager.Phase.BUY:
		return "Not in buy phase"
	if GameManager.purchases < 1:
		return "No more purchases"
	var card := CardDB.get_card(card_id)
	if card == null:
		return "Unknown card"
	if not has_stock(card_id):
		return "No more stock of " + str(card_id)
	if card.cost > GameManager.money:
		return "Not enough money"
	return ""

## True if your money can still buy something. Free cards (Copper) don't count, because
## those can always be bought.
func can_spend_money() -> bool:
	for id: StringName in basic_cards.keys() + cards_in_shop.keys():
		if can_buy(id) and CardDB.get_card(id).cost > 0:
			return true
	return false

func has_stock(card_id: StringName) -> bool:
	if cards_in_shop.has(card_id):
		return cards_in_shop[card_id] > 0
	if basic_cards.has(card_id):
		return basic_cards[card_id] > 0
	return false

## Removes one card from its pile. Used by the human (via try_buy) and by the opponent.
## It does not charge anyone: each buyer pays from their own coins.
func take_from_supply(card_id: StringName) -> bool:
	if not has_stock(card_id):
		return false
	var supply := cards_in_shop if cards_in_shop.has(card_id) else basic_cards
	supply[card_id] -= 1
	supply_changed.emit(card_id)
	if check_game_end():
		GameManager.trigger_game_end()
	return true

func add_card_to_slot(id: StringName, stock: int):
	cards_in_shop[id] = stock
	starting_stock_slots[id] = stock

func check_game_end() -> bool:
	if basic_cards.get(&"province", 1) <= 0:
		return true
	var empty_piles := 0
	for stock in cards_in_shop.values():
		if stock <= 0:
			empty_piles += 1
	for stock in basic_cards.values():
		if stock <= 0:
			empty_piles += 1
	return empty_piles >= 3
	

func reset() -> void:
	basic_cards.clear()
	cards_in_shop.clear()
	starting_stock_slots.clear()
	starting_stock_basic.clear()
