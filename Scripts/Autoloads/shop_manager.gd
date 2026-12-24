extends Node

var basic_cards: Dictionary[StringName, int] = {}
var cards_in_shop: Dictionary[StringName, int] = {}
var starting_stock_slots: Dictionary[StringName, int] = {}
var starting_stock_basic: Dictionary[StringName, int] = {}
signal card_bought(card_id: StringName)      # only when the HUMAN buys: CardManager spawns the card
signal supply_changed(card_id: StringName)   # whenever any pile shrinks (shop labels listen to this)

## The cards in the shop when nothing else is chosen: when you run Game.tscn directly, and
## the ones that are already picked when you open the new game menu.
const DEFAULT_CARDS: Array[StringName] = [
	&"laboratory", &"militia", &"market", &"chapel", &"cellar",
	&"bandit", &"bureaucrat", &"council_room", &"mine", &"witch",
]

func _ready() -> void:
	new_game(DEFAULT_CARDS)

## Fills the shop for a new game: the basic cards plus these (at most 10) cards.
func new_game(kingdom_cards: Array[StringName]) -> void:
	reset()
	basic_cards = {&"copper":60, &"silver":40, &"gold":30, &"estate":8, &"duchy":8, &"province": 8}
	basic_cards[&"curse"] = 10  # handed out by the Witch; the shop screen only shows the six above
	for id in kingdom_cards:
		add_card_to_slot(id, 10)
	starting_stock_basic = basic_cards.duplicate()

func try_buy(card_id: StringName) -> void:
	var problem := why_not_buy(card_id)
	if problem != "":
		print(problem)
		return
	take_from_supply(card_id)
	GameManager.human.decrease_money(CardDB.get_card(card_id).cost)
	GameManager.human.decrease_purchases(1)
	card_bought.emit(card_id)

## The one place with the buying rules: used by try_buy and by the glow in the shop.
func can_buy(card_id: StringName) -> bool:
	return why_not_buy(card_id) == ""

## The reason you can't buy this card right now, or "" if you can.
func why_not_buy(card_id: StringName) -> String:
	if GameManager.current_phase != GameManager.Phase.BUY:
		return "Not in buy phase"
	if GameManager.human.purchases < 1:
		return "No more purchases"
	var card := CardDB.get_card(card_id)
	if card == null:
		return "Unknown card"
	if not has_stock(card_id):
		return "No more stock of " + str(card_id)
	if card.cost > GameManager.human.money:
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

## Every card in the shop that costs at most max_cost, cheapest first.
func get_available_cards(max_cost: int) -> Array[CardData]:
	var result: Array[CardData] = []
	for id: StringName in basic_cards.keys() + cards_in_shop.keys():
		var card := CardDB.get_card(id)
		if card and has_stock(id) and card.cost <= max_cost:
			result.append(card)
	result.sort_custom(func(a: CardData, b: CardData): return a.cost < b.cost)
	return result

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
	return basic_cards.get(&"province", 1) <= 0 or count_empty_piles() >= 3

func count_empty_piles() -> int:
	var empty_piles := 0
	for stock in cards_in_shop.values() + basic_cards.values():
		if stock <= 0:
			empty_piles += 1
	return empty_piles
	

func reset() -> void:
	basic_cards.clear()
	cards_in_shop.clear()
	starting_stock_slots.clear()
	starting_stock_basic.clear()
