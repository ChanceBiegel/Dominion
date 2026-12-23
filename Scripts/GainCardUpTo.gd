class_name GainCardUpTo extends EffectResource
## Artisan: choose a card from the shop that costs at most `max_cost` and take it for free.

@export var max_cost: int = 0
@export var place: Place = Place.HAND  ## Where the card goes.

func on_card_played(manager: Node):
	var options: Array[CardData] = ShopManager.get_available_cards(max_cost)
	if options.is_empty():
		return
	var chosen: Array[CardData] = await manager.choose_cards(
			"Gain a card costing up to %d" % max_cost, options, 1, 1, &"gain")
	await manager.gain_card(chosen[0].id, place)
