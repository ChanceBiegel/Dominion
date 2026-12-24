class_name BanditAttack extends EffectResource
## The other player reveals the top 2 cards of their deck, trashes a Treasure other than
## Copper and discards the rest.

func on_card_played(player: Player):
	var victim: Player = await get_victim(player)
	if victim == null:
		return
	var revealed: Array[CardData] = await victim.reveal_top_cards(2)
	var options: Array[CardData] = []
	for card in revealed:
		if card.type == CardData.CardType.TREASURE and card.id != &"copper":
			options.append(card)
	var lost: Array[CardData] = []
	if not options.is_empty():
		lost = await victim.choose_cards(
				"Bandit: choose which Treasure you lose", options, 1, 1, &"lose")
	await victim.finish_reveal(lost)
