class_name TrashCopperForMoney extends EffectResource
## Moneylender: you may trash a Copper from your hand for `amount` coins.

@export var amount: int = 0

func on_card_played(player: Player):
	var copper := CardDB.get_card(&"copper")
	if copper not in player.get_hand():
		return
	var chosen: Array[CardData] = await player.choose_cards(
			"Pick the Copper to trash it for %d coins, or skip" % amount, [copper] as Array[CardData], 0, 1, &"yes")
	if not chosen.is_empty():
		await player.trash_from_hand(chosen)
		player.add_money(amount)
