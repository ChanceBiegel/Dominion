class_name AddPurchases extends EffectResource

@export var amount: int = 0
# Called when the node enters the scene tree for the first time.
func on_card_played(manager: Node):
	manager.increase_purchases(amount)
