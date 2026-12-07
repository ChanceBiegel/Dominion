extends Node

var basic_cards: Dictionary[StringName, int] = {}
var cards_in_shop: Dictionary[StringName, int] = {}
var starting_stock_slots: Dictionary[StringName, int] = {}
var starting_stock_basic: Dictionary[StringName, int] = {}
signal card_bought(card_id: StringName)

func _ready() -> void:
	basic_cards = {&"copper":60, &"silver":40, &"gold":30, &"estate":8, &"duchy":8, &"province": 8}
	add_card_to_slot(&"laboratory",10)
	starting_stock_slots = cards_in_shop.duplicate()
	starting_stock_basic = basic_cards.duplicate()

func try_buy(card_id: StringName) -> void:
	if CardDb.get_card(card_id) != null:
		var card_cost = CardDb.get_card(card_id).cost
		if card_cost <= GameManager.money:
			if cards_in_shop.has(card_id):
				cards_in_shop[card_id] -= 1
				GameManager.decrease_money(card_cost)
				card_bought.emit(card_id)
			
			elif basic_cards.has(card_id):
				basic_cards[card_id] -= 1
				GameManager.decrease_money(card_cost)
				card_bought.emit(card_id)
		else:
			print("Not enough money")
	else:
		print("Card not in database")

func add_card_to_slot(id: StringName, stock: int):
	cards_in_shop[id] = stock
