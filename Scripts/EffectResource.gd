class_name EffectResource extends Resource
enum Place {DISCARD, HAND, DECK}  # where a gained card can go
@export var effect_name: String

func on_card_played(_manager: Node):
	pass

## For attacks: the player who is hit, or null if there is none or a Moat protects them.
func get_victim(manager: Node) -> Node:
	var victim: Node = manager.get_opponent()
	if victim == null:
		return null
	for card: CardData in victim.get_hand():
		if card.blocks_attacks:
			await victim.block_attack(card)
			return null
	return victim

func on_card_bought(_manager: Node):
	pass
