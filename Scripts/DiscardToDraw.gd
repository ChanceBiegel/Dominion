class_name DiscardToDraw extends EffectResource
## Cellar: discard any number of cards, then draw as many.

func on_card_played(manager: Node):
	var hand: Array[CardData] = manager.get_hand()
	var chosen: Array[CardData] = await manager.choose_cards(
			"Discard any number of cards to draw as many", hand, 0, hand.size(), &"discard")
	if chosen.is_empty():
		return
	await manager.discard_from_hand(chosen)
	await manager.draw_cards(chosen.size())
