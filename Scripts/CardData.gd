class_name CardData extends Resource

enum CardType {ACTION, ATTACK, CURSE, REACTION, TREASURE, VICTORY}
@export var id: StringName
@export var cost: int = 0
@export var type: CardType
@export var victory_points: int = 0
@export var image: Texture2D
@export var play_sound: AudioStream  ## Plays when this card is played. Treasures use the coin sound instead.
@export var effects: Array[EffectResource]

func play(manager: Node) -> void:
	for e in effects:
		e.on_card_played(manager)
