class_name PutOnDeck extends EffectResource
## Artisan: put cards from your hand on top of your deck.

@export var amount: int = 1

func on_card_played(player: Player):
	var hand: Array[CardData] = player.get_hand()
	var count := mini(amount, hand.size())
	if count == 0:
		return
	var chosen: Array[CardData] = await player.choose_cards(
			"Put a card from your hand onto your deck", hand, count, count, &"topdeck")
	await player.put_on_deck(chosen)
