class_name DrawUpTo extends EffectResource
## Library: draw until you have `hand_size` cards. Action cards may be skipped; those are
## set aside and discarded at the end.

@export var hand_size: int = 7

func on_card_played(player: Player):
	while player.get_hand().size() < hand_size:
		var before: int = player.get_hand().size()
		await player.draw_cards(1)
		var hand: Array[CardData] = player.get_hand()
		if hand.size() == before:
			break  # no cards left to draw
		var card: CardData = hand.back()
		if card.type != CardData.CardType.ACTION:
			continue
		var kept: Array[CardData] = await player.choose_cards(
				"Pick %s to keep it, or skip it" % card.get_title(), [card] as Array[CardData], 0, 1, &"library")
		if kept.is_empty():
			await player.set_aside(card)
	await player.finish_reveal([] as Array[CardData])
