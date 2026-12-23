class_name DrawCards extends EffectResource

@export var amount: int = 0

func on_card_played(manager: Node):
	await manager.draw_cards(amount)
