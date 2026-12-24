class_name DrawCards extends EffectResource

@export var amount: int = 0

func on_card_played(player: Player):
	await player.draw_cards(amount)
