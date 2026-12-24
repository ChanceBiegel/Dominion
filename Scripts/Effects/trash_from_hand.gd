class_name TrashFromHand extends EffectResource
## Chapel: trash up to `amount` cards from your hand. Trashed cards leave the game.

@export var amount: int = 0

func on_card_played(player: Player):
	var chosen: Array[CardData] = await player.choose_cards(
			"Trash up to %d cards from your hand" % amount, player.get_hand(), 0, amount, &"trash")
	if not chosen.is_empty():
		await player.trash_from_hand(chosen)
