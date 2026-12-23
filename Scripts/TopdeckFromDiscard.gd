class_name TopdeckFromDiscard extends EffectResource
## Harbinger: look through your discard pile and put one card from it onto your deck.

func on_card_played(manager: Node):
	var options: Array[CardData] = []
	for card: CardData in manager.get_discard_pile():
		if card not in options:
			options.append(card)  # show every kind of card once
	if options.is_empty():
		return
	var chosen: Array[CardData] = await manager.choose_cards(
			"You may put a card from your discard pile onto your deck", options, 0, 1, &"best")
	if not chosen.is_empty():
		await manager.put_discard_on_deck(chosen[0])
