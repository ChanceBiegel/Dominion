class_name DiscardPerEmptyPile extends EffectResource
## Poacher: discard a card for every pile in the shop that is sold out.

func on_card_played(player: Player):
	var hand: Array[CardData] = player.get_hand()
	var count := mini(ShopManager.count_empty_piles(), hand.size())
	if count == 0:
		return
	var chosen: Array[CardData] = await player.choose_cards(
			"Discard %d of your cards (one per empty pile)" % count, hand, count, count, &"discard")
	await player.discard_from_hand(chosen)
