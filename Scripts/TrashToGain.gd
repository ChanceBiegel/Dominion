class_name TrashToGain extends EffectResource
## Trash a card from your hand and gain one that costs at most `extra_cost` more.
## Mine: only Treasures, to your hand, and you may skip it. Remodel: any card, no skipping.

@export var extra_cost: int = 0
@export var only_treasures: bool = false
@export var optional: bool = false
@export var place: Place = Place.DISCARD  ## Where the new card goes.

func on_card_played(manager: Node):
	var options: Array[CardData] = _allowed(manager.get_hand())
	if options.is_empty():
		return
	var trashed: Array[CardData] = await manager.choose_cards(
			"Trash a card to gain one costing up to %d more" % extra_cost, options,
			0 if optional else 1, 1, &"upgrade" if only_treasures else &"remodel")
	if trashed.is_empty():
		return
	await manager.trash_from_hand(trashed)
	var max_cost := trashed[0].cost + extra_cost
	var gains: Array[CardData] = _allowed(ShopManager.get_available_cards(max_cost))
	if gains.is_empty():
		return
	var chosen: Array[CardData] = await manager.choose_cards(
			"Gain a card costing up to %d" % max_cost, gains, 1, 1, &"gain")
	await manager.gain_card(chosen[0].id, place)

func _allowed(cards: Array[CardData]) -> Array[CardData]:
	var result: Array[CardData] = []
	for card in cards:
		if not only_treasures or card.type == CardData.CardType.TREASURE:
			result.append(card)
	return result
