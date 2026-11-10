extends Node

@onready var hand_area: Area2D = $"../UI/HandAreaDisplay/HandArea"
const CARD_OFFSET: Vector2 = Vector2(400,0)
var hand_center: Vector2
var cards_in_hand: Array[Card] = []
var cards_hovering: Array[Card]= []
var initial_positions: Dictionary = {}
var hand_size: int
const TWEEN_TIME: float = 0.1

func _ready() -> void:
	hand_center = hand_area.global_position
	
func _process(delta: float) -> void:
	pass

func set_card_positions() -> void:
	hand_size = cards_in_hand.size()
	for i in range(hand_size):
		var card := cards_in_hand[i]
		if card.is_dragging:
			continue  # it follows the mouse; it snaps in when released
		var target = hand_center - ((CARD_OFFSET/hand_size) / 2) * (hand_size - 1) + (CARD_OFFSET/hand_size) * i
		card.z_index = i
		if card.move_tween:
			card.move_tween.kill()
		card.move_tween = card.create_tween()
		card.move_tween.tween_property(card, "global_position",target, TWEEN_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func register_card(card: Card) -> void:
	card.card_entered_hand.connect(_on_card_entered_hand)
	card.card_left_hand_area.connect(_on_card_left_hand_area)
	card.card_released.connect(on_card_released)
	card.hovered.connect(on_card_hovered)
	card.unhovered.connect(on_card_unhovered)
	print("Card signals connected")

func get_top_card() -> Card:
	var top_card: Card = null
	for c in cards_hovering:
		if top_card == null or c.z_index > top_card.z_index or (c.get_index() > top_card.get_index() and c.z_index == top_card.z_index):
			top_card = c
			top_card.set_highlight()
	for c in cards_in_hand:
		if c != top_card:
			c.stop_highlight()
	return top_card
			

func _on_card_entered_hand(card: Card) -> void:
	if card in cards_in_hand:
		return
	cards_in_hand.append(card)

func _on_card_left_hand_area(card: Card) -> void:
	if card not in cards_in_hand:
		return
	cards_in_hand.erase(card)
	set_card_positions.call_deferred() #close the gap in hand when dragged out
	
func on_card_released(card: Card) -> void:
	if card in cards_in_hand:
		set_card_positions()
	else:
		cards_in_hand.append(card)
		set_card_positions()
		
func on_card_hovered(card: Card):
	cards_hovering.append(card)
	get_top_card()
	
func on_card_unhovered(card: Card):
	cards_hovering.erase(card)
	get_top_card()
