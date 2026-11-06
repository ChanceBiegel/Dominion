class_name AddMoney extends EffectResource
@export var amount: int = 1

func on_card_played(manager: Node):
	manager.money += amount
	#print("Money added: " + str(amount))
