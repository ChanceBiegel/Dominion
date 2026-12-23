class_name PlayTwice extends EffectResource
## Throne Room: you may play an Action card from your hand twice.

func on_card_played(manager: Node):
	var options: Array[CardData] = []
	for card: CardData in manager.get_hand():
		if card.type == CardData.CardType.ACTION:
			options.append(card)
	if options.is_empty():
		return
	var chosen: Array[CardData] = await manager.choose_cards(
			"Choose an Action card to play twice", options, 0, 1, &"throne")
	if not chosen.is_empty():
		await manager.play_extra(chosen[0], 2)
