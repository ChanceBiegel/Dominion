class_name PutOnDeck extends EffectResource
## Artisan: put cards from your hand on top of your deck.

@export var amount: int = 1

func on_card_played(manager: Node):
	var hand: Array[CardData] = manager.get_hand()
	var count := mini(amount, hand.size())
	if count == 0:
		return
	var chosen: Array[CardData] = await manager.choose_cards(
			"Put a card from your hand onto your deck", hand, count, count, &"topdeck")
	await manager.put_on_deck(chosen)
