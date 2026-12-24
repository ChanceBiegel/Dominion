class_name CardManager extends Node
## Your cards on the table: hand, deck, discard pile and the played cards.

# Set in the Inspector (select CardManager), so renaming or moving these nodes is safe.
# The first three are Control, so any kind of rect or panel works.
@export var discard_area: Control
@export var play_stack_area: Control
@export var deck_area: Control
@export var hand_area: Area2D
@export var choice_layer: ChoiceLayer
const CARD_SCENE: PackedScene = preload("res://Scenes/card.tscn")
var hand_center: Vector2
var discard_center: Vector2
var deck_center: Vector2
var cards_in_hand: Array[Card] = []
var cards_hovering: Array[Card]= []
var cards_in_discard_pile: Array[Card] = []
var cards_in_deck: Array[Card] = []
var cards_in_play_stack: Array[Card] = []
var play_row: Array[Card] = []  # played cards that are on the board already, from left to right
var hand_size: int
const HAND_TWEEN_TIME: float = 0.1
const MOVE_TWEEN_TIME: float = 0.3
@export var move_stagger: float = 0.05  # seconds between cards going back into the deck
@export var deal_stagger: float = 0.1  # seconds between cards being drawn or discarded
const PLAY_SPACING: float = 120.0  # distance between played cards, as long as they fit on the board
const PLAY_MARGIN: float = 26.0  # space kept free at both ends of the board for its frame
const PLAY_Z_INDEX: int = 20  # played cards fly over the cards in your hand
const CARDBACK: Texture2D = preload("uid://c17uk8yrl7p5y")
const GAIN_SPOT := Vector2(640, 300)  # a card you gain is shown here before it moves on
const REVEAL_SPOT := Vector2(75, 345)  # cards revealed from your deck lie here, side by side
const REVEAL_SPACING := Vector2(115, 0)
var revealed: Array[Card] = []
var draws_waiting: int = 0  # draws that are waiting for the discard pile to be reshuffled
signal piles_changed(deck_size: int, discard_size: int)
signal playable_cards_updated  # your hand, or which cards in it you can play, may have changed

func _ready() -> void:
	GameManager.human.card_manager = self
	GameManager.busy_changed.connect(update_playable_glow)
	GameManager.cleanup_started.connect(clean_up_cards)
	GameManager.phase_entered.connect(update_playable_glow.unbind(1))
	GameManager.human.actions_changed.connect(update_playable_glow.unbind(1))
	ShopManager.card_bought.connect(_on_card_bought)
	hand_center = hand_area.global_position
	discard_center = discard_area.global_position + discard_area.size / 2
	deck_center  = deck_area.global_position + deck_area.size / 2
	for i in range(7):
		var c = spawn_card(&"copper")
		move_card_to_deck(c)
		cards_in_deck.append(c)
	for i in range(3):
		var c = spawn_card(&"estate")
		move_card_to_deck(c)
		cards_in_deck.append(c)
	for c in cards_in_deck:
		c.global_position = deck_center  # the starting deck is simply there, it doesn't fly in
	_update_piles()
	cards_in_deck.shuffle()
	GameManager.human.set_vp(count_victory_points())
	await get_tree().create_timer(0.5).timeout  # let the game finish loading before dealing
	draw_cards(5)

func spawn_card(id: StringName, _position: Vector2 = Vector2.ZERO) -> Card:
	var data := CardDB.get_card(id)
	if data == null:
		return null  # get_card already pushed an error
	var card: Card = CARD_SCENE.instantiate()
	card.card_data = data
	card.hand_area = hand_area
	add_child(card)
	return card

func set_card_positions(new_cards: Array[Card] = []) -> void:
	hand_size = cards_in_hand.size()
	for i in range(hand_size):
		var card := cards_in_hand[i]
		if card.is_dragging:
			continue
		var target := hand_center + HandFan.get_offset(i, hand_size)
		var angle := HandFan.get_angle(i, hand_size)
		card.z_index = i
		var new_index := new_cards.find(card)
		if new_index >= 0:
			# Dealt one by one: each card waits at the deck for its turn, then turns over and flies.
			var progress: float = AudioManager.row_progress(new_index, new_cards.size())
			card.card_image.texture = CARDBACK
			move_card(card, target, MOVE_TWEEN_TIME, angle, new_index * deal_stagger, AudioManager.play_card_flick.bind(progress))
		else:
			move_card(card, target, HAND_TWEEN_TIME, angle)
	update_playable_glow()

func register_card(card: Card) -> void:
	card.card_entered_hand.connect(_on_card_entered_hand)
	card.card_left_hand_area.connect(_on_card_left_hand_area)
	card.card_released.connect(on_card_released)
	card.hovered.connect(on_card_hovered)
	card.unhovered.connect(on_card_unhovered)
	print("Card signals connected")

func get_top_card() -> Card:
	cards_hovering = cards_hovering.filter(is_instance_valid)
	var top_card: Card = null
	for c in cards_hovering:
		if top_card == null or c.z_index > top_card.z_index or (c.get_index() > top_card.get_index() and c.z_index == top_card.z_index):
			top_card = c
	return top_card

func update_highlights() -> void:
	var top_card = get_top_card()
	for c in cards_hovering:
		if c == top_card and can_drag(c):
			c.set_highlight()
		else:
			c.stop_highlight()
			
func _on_card_entered_hand(card: Card) -> void:
	if card in cards_in_hand or not card.is_dragging:
		return  # cards that only fly past, for example to the discard pile, don't join your hand
	cards_in_hand.append(card)
	set_card_positions.call_deferred() #open a gap again when dragged back in

func _on_card_left_hand_area(card: Card) -> void:
	if card not in cards_in_hand or not card.is_dragging:
		return  # already let go: a quick flick can report this late, while the card flies back
	cards_in_hand.erase(card)
	set_card_positions.call_deferred() #close the gap in hand when dragged out
	
func on_card_released(card: Card) -> void:
	if is_over_play_stack(card) and can_play(card):
		play_card(card)
	else:
		return_to_hand(card)

## True when the card's center or the mouse pointer is over the play area on the mat.
func is_over_play_stack(card: Card) -> bool:
	var board := play_stack_area.get_global_rect()
	return board.has_point(card.global_position) or board.has_point(card.get_global_mouse_position())

## Only cards sitting in your hand can be picked up. Cards already played, or lying in
## the deck or discard pile, stay where they are.
func can_drag(card: Card) -> bool:
	return card in cards_in_hand and not GameManager.busy

func can_play(card: Card) -> bool:
	if GameManager.busy:
		return false  # the previous card isn't finished yet
	if GameManager.current_phase == GameManager.Phase.ACTION:
		return card.card_type == CardData.CardType.ACTION and GameManager.human.actions > 0
	if GameManager.current_phase == GameManager.Phase.BUY:
		return card.card_type == CardData.CardType.TREASURE
	return false  # cleanup phase: nothing can be played

## Puts the yellow border on every card you could play right now, and takes it off the rest.
## A card being dragged has already left cards_in_hand, but should keep its border.
func update_playable_glow() -> void:
	for child in get_children():
		var card := child as Card
		if card:
			card.set_playable(_is_playable_now(card))
	playable_cards_updated.emit()

func _is_playable_now(card: Card) -> bool:
	return (card in cards_in_hand or card.is_dragging) and can_play(card)

## True if you can still play a card, or new cards are on their way to your hand.
func has_playable_card() -> bool:
	if draws_waiting > 0:
		return true
	return get_children().any(func(child): return child is Card and _is_playable_now(child))

## Dropped on your hand: the card takes the slot it was let go over.
## Dropped anywhere else: it goes back to the slot it came from.
func return_to_hand(card: Card) -> void:
	cards_in_hand.erase(card)
	var slot := card.hand_slot
	if card.in_hand_area:
		slot = nearest_hand_slot(card.global_position.x, cards_in_hand.size() + 1)
	cards_in_hand.insert(clampi(slot, 0, cards_in_hand.size()), card)
	set_card_positions()

## Called while a card is dragged over your hand: the other cards move aside straight away,
## leaving a gap where the card would land. Only does something when that slot changes.
func make_room_for(card: Card) -> void:
	var current := cards_in_hand.find(card)
	if current == -1:
		return  # not over the hand; _on_card_entered_hand adds it once it is
	var slot := nearest_hand_slot(card.global_position.x, cards_in_hand.size())
	if slot == current:
		return
	cards_in_hand.remove_at(current)
	cards_in_hand.insert(slot, card)
	set_card_positions()

## Which slot is closest to x in a hand of `count` cards (same spacing as set_card_positions).
func nearest_hand_slot(x: float, count: int) -> int:
	var spacing := HandFan.get_spacing(count)
	var first_x := hand_center.x - spacing / 2 * (count - 1)
	return clampi(roundi((x - first_x) / spacing), 0, count - 1)

## delay only holds back the picture; the card counts as played straight away.
func play_card(card: Card, delay: float = 0.0) -> void:
	_put_in_play(card, delay)
	GameManager.human.play(card.card_data)
	update_highlights()

func _put_in_play(card: Card, delay: float = 0.0) -> void:
	cards_in_hand.erase(card)
	cards_in_play_stack.append(card)
	set_card_positions()
	if delay > 0.0:
		if card.move_tween:
			card.move_tween.kill()
		card.move_tween = card.create_tween()
		card.move_tween.tween_interval(delay)
		card.move_tween.tween_callback(_add_to_play_row.bind(card))
	else:
		_add_to_play_row(card)
	if card.card_type == CardData.CardType.TREASURE:
		AudioManager.play_coin()
	else:
		AudioManager.play_action_card(card.card_data)

func _add_to_play_row(card: Card) -> void:
	if card not in cards_in_play_stack:
		return  # the turn ended while this card was still waiting to move
	play_row.append(card)
	_layout_play_row()

## Spreads the played cards over the middle of the board, the newest on the right.
## They move closer together, and start to overlap, once they no longer fit side by side.
func _layout_play_row() -> void:
	var board := play_stack_area.get_global_rect()
	var picture: Sprite2D = play_row[0].card_image
	var card_width := picture.get_rect().size.x * picture.global_scale.x
	var room := board.size.x - 2 * PLAY_MARGIN - card_width
	var spacing := minf(PLAY_SPACING, room / maxf(play_row.size() - 1, 1))
	var first_x := board.get_center().x - spacing * (play_row.size() - 1) / 2
	for i in play_row.size():
		play_row[i].z_index = PLAY_Z_INDEX + i
		move_card(play_row[i], Vector2(first_x + spacing * i, board.get_center().y), MOVE_TWEEN_TIME)

func on_card_hovered(card: Card):
	cards_hovering.append(card)
	update_highlights()
	
func on_card_unhovered(card: Card):
	cards_hovering.erase(card)
	update_highlights()

func move_card_to_discard(card: Card, flick_progress: float = 0.5):
	AudioManager.play_card_flick(flick_progress)
	card.z_index = cards_in_discard_pile.find(card)  # the last one ends up on top
	move_card(card,discard_center, MOVE_TWEEN_TIME)

func move_card_to_deck(card: Card):
	card.z_index = 0
	move_card(card,deck_center,MOVE_TWEEN_TIME)
	card.card_image.texture = CARDBACK  # after move_card, which turns the card face up
	
## Flies a card to target, face up. The angle is only for cards in your hand; everywhere else
## they lie straight. With a delay it waits first; on_start runs as it leaves.
func move_card(card: Card, target: Vector2, tween_time: float, angle: float = 0.0, delay: float = 0.0, on_start: Callable = Callable()) -> void:
	if card.move_tween:
		card.move_tween.kill()
	card.move_tween = card.create_tween()
	if delay > 0.0:
		card.move_tween.tween_interval(delay)
		card.move_tween.tween_callback(_start_move.bind(card, on_start))
	else:
		_start_move(card, on_start)
	var t := card.move_tween.tween_property(card, "global_position", target, tween_time)
	t.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var turn := card.move_tween.parallel().tween_property(card, "rotation", angle, tween_time)
	turn.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	card.move_tween.tween_callback(_update_piles)

func _start_move(card: Card, on_start: Callable) -> void:
	card.card_image.texture = card.card_data.image
	card.shadow.visible = true
	_update_piles()
	if on_start.is_valid():
		on_start.call()

## Runs whenever a card leaves or lands. UIManager shows the numbers.
## Only one card in each pile keeps its shadow: all of them together would be pitch black.
func _update_piles() -> void:
	piles_changed.emit(cards_in_deck.size(), cards_in_discard_pile.size())
	_update_pile_shadow(cards_in_deck, deck_center)
	_update_pile_shadow(cards_in_discard_pile, discard_center)

func _update_pile_shadow(pile: Array[Card], center: Vector2) -> void:
	var has_shadow := false
	for card in pile:
		if card.global_position.distance_to(center) < 1.0:  # cards still flying there keep theirs
			card.shadow.visible = not has_shadow
			has_shadow = true

func draw_cards(amount: int) -> void:
	if cards_in_deck.size() < amount and cards_in_discard_pile.size() > 0:
		draws_waiting += 1
		playable_cards_updated.emit()  # so the next phase button doesn't glow while you wait
		await reshuffle_discard_into_deck()
		draws_waiting -= 1

	var drawn: Array[Card] = []
	var to_draw: int = mini(amount, cards_in_deck.size())
	for i in to_draw:
		var c: Card = cards_in_deck.pop_front()
		cards_in_hand.append(c)
		drawn.append(c)
	set_card_positions(drawn)

func reshuffle_discard_into_deck() -> void:
	var to_move: Array[Card] = cards_in_discard_pile.duplicate()
	to_move.shuffle()
	cards_in_discard_pile.clear()
	cards_in_deck.append_array(to_move)

	for i in to_move.size():
		if i % 2 == 0:  # every other card: they go too fast for a sound each
			AudioManager.play_card_flick(AudioManager.row_progress(i, to_move.size()))
		move_card_to_deck(to_move[i])
		await get_tree().create_timer(move_stagger).timeout
	await get_tree().create_timer(MOVE_TWEEN_TIME).timeout

func clean_up_cards() -> void:
	var to_discard: Array[Card] = []
	to_discard.append_array(cards_in_play_stack)
	to_discard.append_array(cards_in_hand)

	# State first: nothing is "in hand" or "in play" anymore
	cards_in_play_stack.clear()
	play_row.clear()
	cards_in_hand.clear()
	cards_in_discard_pile.append_array(to_discard)

	# Then animate, iterating over the local copy
	for i in to_discard.size():
		move_card_to_discard(to_discard[i], 1.0 - AudioManager.row_progress(i, to_discard.size()))
		await get_tree().create_timer(deal_stagger).timeout

	await get_tree().create_timer(MOVE_TWEEN_TIME).timeout  # let the last card land
	await draw_cards(5)
	GameManager.next_phase()

func _on_card_bought(id) -> void:
	var card = spawn_card(id)
	if card == null:
		return
	move_card(card, discard_center, MOVE_TWEEN_TIME)  # no card flick: AudioManager plays the buy sound
	cards_in_discard_pile.append(card)
	card.z_index = cards_in_discard_pile.size() - 1
	GameManager.human.set_vp(count_victory_points())

# --- used by card effects, through HumanPlayer ----------------------------------------
# Effects only know the CardData; here we find a real card in your hand that matches it.

func get_hand() -> Array[CardData]:
	var result: Array[CardData] = []
	for card in cards_in_hand:
		result.append(card.card_data)
	return result

## Lets you pick cards. Skips the question when there is nothing to choose.
func choose_cards(prompt: String, cards: Array[CardData], least: int, most: int) -> Array[CardData]:
	var all_the_same := cards.all(func(card): return card == cards[0])
	if cards.size() <= least or (all_the_same and least == most):
		return cards.slice(0, least)
	return await choice_layer.choose(prompt, cards, least, most)

func _take_from_hand(data: CardData) -> Card:
	return _take_from(cards_in_hand, data)

## Removes one card with this data from the pile and returns it, or null if there is none.
func _take_from(pile: Array[Card], data: CardData) -> Card:
	for card in pile:
		if card.card_data == data:
			pile.erase(card)
			return card
	return null

func discard_from_hand(cards: Array[CardData]) -> void:
	var moving: Array[Card] = []
	for data in cards:
		var card := _take_from_hand(data)
		if card:
			moving.append(card)
	cards_in_discard_pile.append_array(moving)
	set_card_positions()
	for i in moving.size():
		move_card_to_discard(moving[i], 1.0 - AudioManager.row_progress(i, moving.size()))
		await get_tree().create_timer(deal_stagger).timeout
	await get_tree().create_timer(MOVE_TWEEN_TIME).timeout

func trash_from_hand(cards: Array[CardData]) -> void:
	for data in cards:
		var card := _take_from_hand(data)
		if card:
			_trash(card)
	set_card_positions()
	GameManager.human.set_vp(count_victory_points())
	await get_tree().create_timer(MOVE_TWEEN_TIME).timeout

## The card turns red, fades away and is gone for good.
func _trash(card: Card) -> void:
	AudioManager.play_card_flick(0.0)
	card.z_index = 60
	if card.move_tween:
		card.move_tween.kill()
	card.move_tween = card.create_tween()
	card.move_tween.tween_property(card, "modulate", Color(1.0, 0.4, 0.35), 0.2)
	card.move_tween.tween_interval(0.4)
	card.move_tween.tween_property(card, "modulate:a", 0.0, MOVE_TWEEN_TIME)
	card.move_tween.set_parallel()
	card.move_tween.tween_property(card, "global_position:y", card.global_position.y - 70.0, MOVE_TWEEN_TIME)
	card.move_tween.chain().tween_callback(card.queue_free)

func put_on_deck(cards: Array[CardData]) -> void:
	for data in cards:
		var card := _take_from_hand(data)
		if card:
			cards_in_deck.push_front(card)  # the front of the list is the top of the deck
			AudioManager.play_card_flick()
			move_card_to_deck(card)
	set_card_positions()
	await get_tree().create_timer(MOVE_TWEEN_TIME).timeout

## Takes a card from the shop for free, if there is one left.
func gain_card(id: StringName, place: EffectResource.Place) -> void:
	if not ShopManager.take_from_supply(id):
		return
	var card := spawn_card(id)
	card.global_position = GAIN_SPOT
	card.z_index = 60
	await get_tree().create_timer(0.6).timeout  # show it for a moment
	match place:
		EffectResource.Place.HAND:
			cards_in_hand.append(card)
			set_card_positions()
		EffectResource.Place.DECK:
			cards_in_deck.push_front(card)
			move_card_to_deck(card)
		_:
			cards_in_discard_pile.append(card)
			move_card_to_discard(card)
	GameManager.human.set_vp(count_victory_points())
	await get_tree().create_timer(MOVE_TWEEN_TIME).timeout

## Turns over the top cards of your deck. Always call finish_reveal() afterwards.
func reveal_top_cards(amount: int) -> Array[CardData]:
	if cards_in_deck.size() < amount and cards_in_discard_pile.size() > 0:
		await reshuffle_discard_into_deck()
	var result: Array[CardData] = []
	for i in mini(amount, cards_in_deck.size()):
		var card: Card = cards_in_deck.pop_front()
		revealed.append(card)
		result.append(card.card_data)
		card.z_index = 40 + i
		AudioManager.play_card_flick()
		move_card(card, REVEAL_SPOT + REVEAL_SPACING * i, MOVE_TWEEN_TIME)
	await get_tree().create_timer(1.2).timeout  # time to see them
	return result

## Trashes some of the revealed cards, puts some back on the deck (the last one ends up on
## top) and discards the others.
func finish_reveal(trashed: Array[CardData], put_back: Array[CardData] = []) -> void:
	for data in trashed:
		var card := _take_from(revealed, data)
		if card:
			_trash(card)
	for data in put_back:
		var card := _take_from(revealed, data)
		if card:
			cards_in_deck.push_front(card)
			move_card_to_deck(card)
	for card in revealed:
		cards_in_discard_pile.append(card)
		move_card_to_discard(card)
	revealed.clear()
	GameManager.human.set_vp(count_victory_points())
	await get_tree().create_timer(MOVE_TWEEN_TIME).timeout

## Lays a card from your hand with the revealed cards, until finish_reveal() (Library).
func set_aside(data: CardData) -> void:
	var card := _take_from_hand(data)
	if card == null:
		return
	card.z_index = 40 + revealed.size()
	move_card(card, REVEAL_SPOT + REVEAL_SPACING * mini(revealed.size(), 1) + Vector2(0, -25) * maxi(revealed.size() - 1, 0), MOVE_TWEEN_TIME)
	revealed.append(card)
	set_card_positions()
	await get_tree().create_timer(MOVE_TWEEN_TIME).timeout

func get_discard_pile() -> Array[CardData]:
	var result: Array[CardData] = []
	for card in cards_in_discard_pile:
		result.append(card.card_data)
	return result

func put_discard_on_deck(data: CardData) -> void:
	var card := _take_from(cards_in_discard_pile, data)
	if card == null:
		return
	cards_in_deck.push_front(card)
	AudioManager.play_card_flick()
	move_card_to_deck(card)
	await get_tree().create_timer(MOVE_TWEEN_TIME).timeout

## Plays a revealed card or one from your hand without using an action (Vassal, Throne Room).
func play_extra(data: CardData, times: int) -> void:
	var card := _take_from(revealed, data)
	if card == null:
		card = _take_from_hand(data)
	if card == null:
		return
	_put_in_play(card)
	for i in times:
		if i > 0:
			AudioManager.play_action_card(data)
		await get_tree().create_timer(0.4).timeout  # time to see what is being played
		await data.play(GameManager.human)

# ----------------------------------------------------------------------------------------

func count_victory_points() -> int:
	var owned: Array[Card] = cards_in_deck + cards_in_hand + cards_in_discard_pile + cards_in_play_stack + revealed
	var total := 0
	for card in owned:
		total += card.card_data.get_points(owned.size())
	return total

#debugging
func _on_btn_debug_pressed() -> void:
	print("Cards in hand: " + str(cards_in_hand.size()))
	print("Cards in discard: " + str(cards_in_discard_pile.size()))
	print("Cards in deck: " + str(cards_in_deck.size()))


func _on_btn_play_all_money_pressed() -> void:
	if GameManager.current_phase == GameManager.Phase.BUY:
		var played := 0
		for card in cards_in_hand.duplicate():
			if card.card_data.type == CardData.CardType.TREASURE:
				play_card(card, played * AudioManager.coin_gap)  # in step with the coin sounds
				played += 1
