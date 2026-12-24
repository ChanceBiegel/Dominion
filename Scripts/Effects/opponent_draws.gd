class_name OpponentDraws extends EffectResource
## Council Room: the other player draws cards.

@export var amount: int = 0

func on_card_played(player: Player):
	var other: Player = player.get_opponent()
	if other:
		await other.draw_cards(amount)
