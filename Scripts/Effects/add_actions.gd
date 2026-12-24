class_name AddActions extends EffectResource

@export var amount: int

func on_card_played(player: Player):
	player.add_actions(amount)
