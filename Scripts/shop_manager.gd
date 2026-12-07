extends Node

var basic_cards: Dictionary[StringName, int] = {}
var cards_in_shop: Dictionary[StringName, int] = {}
signal card_bought(card_id: StringName)

func _ready() -> void:
	basic_cards = {&"copper":50, &"silver":50, &"gold":50, &"estate":20, &"duchy":10, &"province": 8}
	cards_in_shop = {&"laboratory":10}
	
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
