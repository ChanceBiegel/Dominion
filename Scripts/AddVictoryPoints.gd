class_name AddVictoryPoints extends EffectResource

@export var amount: int = 0

func on_card_bought(manager: Node):
	manager.add_vp(amount)
