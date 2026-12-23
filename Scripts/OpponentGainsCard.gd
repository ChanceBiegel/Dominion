class_name OpponentGainsCard extends EffectResource
## Witch: the other player gains a card they don't want, a Curse.

@export var card_id: StringName = &"curse"

func on_card_played(manager: Node):
	var victim: Node = await get_victim(manager)
	if victim:
		await victim.gain_card(card_id, Place.DISCARD)
