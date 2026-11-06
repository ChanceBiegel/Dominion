class_name AddActions extends EffectResource

@export var amount: int

func on_card_played(manager: Node):
	manager.add_actions(amount)
