class_name GainCard extends EffectResource
## Take a certain card from the shop for free (Bandit: a Gold, Bureaucrat: a Silver).

@export var card_id: StringName
@export var place: Place = Place.DISCARD  ## Where the card goes.

func on_card_played(manager: Node):
	await manager.gain_card(card_id, place)
