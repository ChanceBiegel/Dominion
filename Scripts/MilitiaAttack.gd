class_name MilitiaAttack extends EffectResource
## The other player discards until they have `hand_size` cards left.

@export var hand_size: int = 3

func on_card_played(manager: Node):
	var victim: Node = await get_victim(manager)
	if victim == null:
		return
	var hand: Array[CardData] = victim.get_hand()
	var count := hand.size() - hand_size
	if count <= 0:
		return
	var chosen: Array[CardData] = await victim.choose_cards(
			"Militia: discard %d of your cards" % count, hand, count, count, &"discard")
	await victim.discard_from_hand(chosen)
