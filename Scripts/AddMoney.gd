class_name AddMoney extends EffectResource
@export var amount: int = 0

func on_card_played(manager: Node):
	manager.add_money(amount)
	#print("Money added: " + str(amount))
