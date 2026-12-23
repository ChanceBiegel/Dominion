class_name BureaucratAttack extends EffectResource
## The other player puts a Victory card from their hand onto their deck, if they have one.

func on_card_played(manager: Node):
	var victim: Node = await get_victim(manager)
	if victim == null:
		return
	var options: Array[CardData] = []
	for card: CardData in victim.get_hand():
		if card.type == CardData.CardType.VICTORY:
			options.append(card)
	if options.is_empty():
		await GameManager.announce("No Victory cards in hand")
		return
	var chosen: Array[CardData] = await victim.choose_cards(
			"Bureaucrat: put a Victory card onto your deck", options, 1, 1, &"topdeck")
	await victim.put_on_deck(chosen)
