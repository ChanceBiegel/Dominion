class_name OpponentDraws extends EffectResource
## Council Room: the other player draws cards.

@export var amount: int = 0

func on_card_played(manager: Node):
	var other: Node = manager.get_opponent()
	if other:
		await other.draw_cards(amount)
