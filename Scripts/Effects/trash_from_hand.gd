class_name TrashFromHand extends EffectResource
## Chapel: trash up to `amount` cards from your hand. Trashed cards leave the game.

@export var amount: int = 0

func on_card_played(manager: Node):
	var chosen: Array[CardData] = await manager.choose_cards(
			"Trash up to %d cards from your hand" % amount, manager.get_hand(), 0, amount, &"trash")
	if not chosen.is_empty():
		await manager.trash_from_hand(chosen)
