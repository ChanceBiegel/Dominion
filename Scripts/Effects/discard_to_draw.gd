class_name DiscardToDraw extends EffectResource
## Cellar: discard any number of cards, then draw as many.

func on_card_played(player: Player):
	var hand: Array[CardData] = player.get_hand()
	var chosen: Array[CardData] = await player.choose_cards(
			"Discard any number of cards to draw as many", hand, 0, hand.size(), &"discard")
	if chosen.is_empty():
		return
	await player.discard_from_hand(chosen)
	await player.draw_cards(chosen.size())
