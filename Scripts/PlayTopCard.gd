class_name PlayTopCard extends EffectResource
## Vassal: discard the top card of your deck. If it is an Action card, you may play it.

func on_card_played(manager: Node):
	var revealed: Array[CardData] = await manager.reveal_top_cards(1)
	if revealed.is_empty():
		return
	var card := revealed[0]
	if card.type == CardData.CardType.ACTION:
		var chosen: Array[CardData] = await manager.choose_cards(
				"Pick %s to play it, or skip to discard it" % card.get_title(), revealed, 0, 1, &"yes")
		if not chosen.is_empty():
			await manager.play_extra(card, 1)
			return
	await manager.finish_reveal([] as Array[CardData])
