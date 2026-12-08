extends Node

var basic_cards: Dictionary[StringName, int] = {}
var cards_in_shop: Dictionary[StringName, int] = {}
var starting_stock_slots: Dictionary[StringName, int] = {}
var starting_stock_basic: Dictionary[StringName, int] = {}
signal card_bought(card_id: StringName)

func _ready() -> void:
	reset()
	basic_cards = {&"copper":2, &"silver":40, &"gold":30, &"estate":8, &"duchy":8, &"province": 8}
	add_card_to_slot(&"laboratory",10)
	starting_stock_basic = basic_cards.duplicate()

func try_buy(card_id: StringName) -> void:
	if GameManager.current_phase != GameManager.Phase.BUY:
		print("Not in buy phase")
		return
	if GameManager.purchases < 1:
		print("No more purchases")
		return
	var card := CardDB.get_card(card_id)
	if card == null:
		return
	var supply := cards_in_shop if cards_in_shop.has(card_id) else basic_cards
	if not supply.has(card_id) or supply[card_id] <= 0:
		print("No more stock of " + str(card_id))
		return
	if card.cost > GameManager.money:
		print("Not enough money")
		return
	supply[card_id] -= 1
	GameManager.decrease_money(card.cost)
	GameManager.decrease_purchases(1)
	card_bought.emit(card_id)

func add_card_to_slot(id: StringName, stock: int):
	cards_in_shop[id] = stock
	starting_stock_slots[id] = stock

func reset() -> void:
	basic_cards.clear()
	cards_in_shop.clear()
	starting_stock_slots.clear()
	starting_stock_basic.clear()
