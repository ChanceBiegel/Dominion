class_name CardData extends Resource

enum CardType {ACTION, ATTACK, CURSE, REACTION, TREASURE, VICTORY}
@export var id: StringName
@export var cost: int = 0
@export var type: CardType
@export var victory_points: int = 0
@export var cards_per_point: int = 0  ## Gardens: worth 1 point for every this many cards you own.
@export var blocks_attacks: bool = false  ## Moat: attacks do nothing while this is in your hand.
@export var is_attack: bool = false  ## Militia, Witch and so on: "Action - Attack" on the card.
@export var image: Texture2D
@export var play_sound: AudioStream  ## Plays when this card is played. Treasures use the coin sound instead.
@export var effects: Array[EffectResource]

## The name as you'd write it: &"council_room" becomes "Council Room".
func get_title() -> String:
	return str(id).capitalize()

## The type as printed at the bottom of the card, for example "Action - Attack".
func get_type_text() -> String:
	if is_attack:
		return "Action - Attack"
	if blocks_attacks:
		return "Action - Reaction"
	return str(CardType.find_key(type)).capitalize()

## What this card is worth for a player who owns card_count cards in total.
func get_points(card_count: int) -> int:
	if cards_per_point > 0:
		return victory_points + floori(float(card_count) / cards_per_point)
	return victory_points

func play(manager: Node) -> void:
	for e in effects:
		@warning_ignore("redundant_await")
		await e.on_card_played(manager)  # some effects wait for you to choose cards
