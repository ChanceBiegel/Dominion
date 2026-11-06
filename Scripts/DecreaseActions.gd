class_name DecreaseActions extends EffectResource

@export var amount: int = 0

func on_card_played(manager: Node):
	manager.decrease_actions(amount)
