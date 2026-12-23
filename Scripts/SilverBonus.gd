class_name SilverBonus extends EffectResource
## Merchant: the first Silver you play this turn gives extra coins.

@export var amount: int = 0

func on_card_played(manager: Node):
	manager.add_silver_bonus(amount)
