class_name OpponentView extends Control
## Draws the opponent's side of the table: a mirror image of yours, at the top of the screen.
## Only visuals: it never decides anything, it just animates what the controller tells it.
##
## The layout lives in Game.tscn, under UI/OpponentArea: move the areas there.
## Cards are played on the same board as yours (UI/PlayStackArea).
## Only the moving cards themselves are created in code.

# The same numbers as in CardManager, so both sides look and move alike.
const MOVE_TIME := 0.3
const PLAY_SPACING := 120.0  # distance between played cards, as long as they fit on the board
const PLAY_MARGIN := 26.0  # space kept free at both ends of the board for its frame
const REVEAL_SPOT := Vector2(75, 345)  # cards revealed from the deck lie here, side by side
const REVEAL_SPACING := Vector2(115, 0)

# How high cards lie on the table. OpponentArea has its own Z Index on top of this.
const Z_PLAYED := 1
const Z_SHOWN := 30
const Z_BOUGHT := 50

const BANNER_MARGIN := 30.0  # messages stay at least this far from the sides of the screen

# Set in the Inspector (select OpponentArea), so renaming or moving these nodes is safe.
@export var hand_area: Control
@export var deck_area: TextureRect
@export var discard_area: TextureRect
@export var play_area: Control
@export var deck_label: Label
@export var discard_label: Label
@export var actions_label: Label
@export var money_label: Label
@export var buys_label: Label
@export var banner: Label

@export_group("Cards")
@export var card_height: float = 179.2  ## The same size as your cards.
@export var show_distance: float = 75.0  ## How far cards slide out of the hand to show them.
@export var bought_size: float = 1.25  ## A bought or gained card is this much larger for a moment.

## The speed of the opponent, in seconds. Higher numbers are slower.
@export_group("Speed")
@export var play_pause: float = 0.7  ## After playing an action card.
@export var treasure_pause: float = 0.3  ## After each treasure.
@export var show_time: float = 1.0  ## How long cards stay visible that are discarded, trashed ...
@export var buy_time: float = 1.2  ## How long a bought card stays visible.
@export var step_pause: float = 0.4  ## Rest between two parts of the turn.
@export var deal_stagger: float = 0.1  ## Between cards being drawn or discarded.

var _hand: Array[CardVisual] = []
var _played: Array[CardVisual] = []
var _shown: Array[CardVisual] = []  # cards you get to see, on their way to somewhere else
var _deck_shadow: Panel
var _discard_shadow: Panel

@onready var _banner_font_size: int = banner.get_theme_font_size("font_size")


func _ready() -> void:
	banner.visible = false  # visible in the editor, so it is easy to place
	_deck_shadow = CardVisual.make_shadow(Rect2(Vector2.ZERO, deck_area.size))
	_discard_shadow = CardVisual.make_shadow(Rect2(Vector2.ZERO, discard_area.size))
	deck_area.add_child(_deck_shadow)
	discard_area.add_child(_discard_shadow)


## Call once after the AIPlayer has its starting hand.
func setup(ai: AIPlayer) -> void:
	sync(ai, true)  # silent, so only your own first hand is heard


## Makes the picture match the AIPlayer's state: right number of card backs in hand,
## and up-to-date piles and tokens. Call it after anything that changes the hand (for example
## a Smithy drawing cards), instead of tracking every single card by hand.
func sync(ai: AIPlayer, silent: bool = false) -> void:
	var first_new := _hand.size()  # cards from here on are being drawn now
	while _hand.size() < ai.hand.size():
		_hand.append(_make_card(_center(deck_area)))  # appears at the deck, then flies into place
	while _hand.size() > ai.hand.size():
		var extra: CardVisual = _hand.pop_back()
		extra.queue_free()
	if silent:
		_layout_hand()
	else:
		_layout_hand(first_new)
	deck_label.text = str(ai.deck.size())
	discard_label.text = str(ai.discard.size())
	money_label.text = str(ai.money)
	actions_label.text = str(ai.actions)
	buys_label.text = str(ai.purchases)
	# self_modulate, so an empty pile disappears but its label stays.
	deck_area.self_modulate.a = 0.0 if ai.deck.is_empty() else 1.0
	discard_area.self_modulate.a = 0.0 if ai.discard.is_empty() else 1.0
	_deck_shadow.visible = not ai.deck.is_empty()
	_discard_shadow.visible = not ai.discard.is_empty()
	if not ai.discard.is_empty():
		discard_area.texture = ai.discard.back().image  # the last card lies face up, like yours


func show_banner(text: String, hold: float = 0.7) -> void:
	_fit_banner(text)
	banner.modulate.a = 0.0
	banner.visible = true
	var tween := create_tween()
	tween.tween_property(banner, "modulate:a", 1.0, 0.25)
	tween.tween_interval(hold)
	tween.tween_property(banner, "modulate:a", 0.0, 0.25)
	await tween.finished
	banner.visible = false


## Long messages grow to both sides of the Banner box, and get smaller letters if they
## would not fit on the screen.
func _fit_banner(text: String) -> void:
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var font_size := _banner_font_size
	var room := get_viewport_rect().size.x - 2 * BANNER_MARGIN
	var font := banner.get_theme_font("font")
	while font_size > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 1
	banner.add_theme_font_size_override("font_size", font_size)
	banner.text = text


# --- the opponent's turn ----------------------------------------------------------------

## A card leaves the hand, turns face up and joins the row of played cards on the board.
func play_card(data: CardData, from_hand: bool = true) -> void:
	var visual: CardVisual
	if from_hand and not _hand.is_empty():
		visual = _hand.pop_back()
	else:
		visual = _make_card(_center(deck_area))  # played straight from the deck (Vassal)
	visual.card_data = data
	visual.turn_over(data.image, MOVE_TIME)
	_played.append(visual)
	_layout_hand()
	_layout_played()
	var is_treasure := data.type == CardData.CardType.TREASURE
	if is_treasure:
		AudioManager.play_coin()
	else:
		AudioManager.play_action_card(data)
	await _wait(MOVE_TIME + (treasure_pause if is_treasure else play_pause))


## A card that is already on the board does its work once more (Throne Room): it jumps up.
func play_again(data: CardData) -> void:
	AudioManager.play_action_card(data)
	for visual in _played:
		if visual.card_data == data:
			var tween := visual.create_tween().set_trans(Tween.TRANS_QUAD)
			tween.tween_property(visual, "display_height", card_height * 1.2, 0.15)
			tween.tween_property(visual, "display_height", card_height, 0.2)
			break
	await _wait(0.35 + play_pause)


## The bought card appears above the board with a gold glow, then goes to the discard pile.
func buy_card(data: CardData) -> void:
	var visual := _make_card(_center(play_area))
	_appear(visual, data)
	visual.set_glow(true)
	await _wait(MOVE_TIME + buy_time)
	visual.set_glow(false)
	AudioManager.play_card_flick()
	visual.create_tween().tween_property(visual, "display_height", card_height, MOVE_TIME)
	await _fly(visual, _center(discard_area)).finished
	visual.queue_free()


## Everything flies to the discard pile, then the new hand is dealt from the deck.
## Call it after ai.cleanup(), which has already drawn the new hand in the data.
func cleanup_and_draw(ai: AIPlayer) -> void:
	var leaving: Array[CardVisual] = _hand + _played
	_hand.clear()
	_played.clear()
	for i in leaving.size():
		AudioManager.play_card_flick(1.0 - AudioManager.row_progress(i, leaving.size()))
		_fly(leaving[i], _center(discard_area))
		await _wait(deal_stagger)
	await _wait(MOVE_TIME)
	for visual in leaving:
		visual.queue_free()
	await draw_cards(ai)


## New cards in the opponent's hand are dealt one by one from the deck.
func draw_cards(ai: AIPlayer) -> void:
	var count := ai.hand.size() - _hand.size()
	sync(ai)
	if count > 0:
		await _wait(count * deal_stagger + MOVE_TIME)


# --- cards you get to see ---------------------------------------------------------------

## Shows cards that are about to go somewhere, for example because of your Militia. `from` is:
## - &"hand": they slide out of the hand and turn over
## - &"aside" (from the hand) or &"deck": they lie next to each other in front of the deck
## - &"discard": the card slides off the discard pile
## - &"shop": the card appears above the board
## With face_down they don't turn over. Always call send_cards() afterwards.
func show_cards(cards: Array[CardData], from: StringName, face_down: bool = false) -> void:
	for i in cards.size():
		var card := cards[i]
		var visual: CardVisual
		var target: Vector2
		match from:
			&"hand", &"aside":
				visual = _hand.pop_back() if not _hand.is_empty() else _make_card(_center(hand_area))
				target = _reveal_slot(_shown.size()) if from == &"aside" else _shown_slot(i, cards.size())
			&"discard":
				visual = _make_card(_center(discard_area))
				visual.show_face(card)
				target = _center(discard_area) + Vector2(0.0, show_distance)
			&"shop":
				target = _center(play_area)
				visual = _make_card(target)
				_appear(visual, card)
			_:
				visual = _make_card(_center(deck_area))
				target = _reveal_slot(_shown.size())
		visual.card_data = card
		visual.z_index = Z_SHOWN + _shown.size()
		_shown.append(visual)
		AudioManager.play_card_flick(AudioManager.row_progress(i, cards.size()))
		_fly(visual, target)
		if not face_down:
			visual.turn_over(card.image, MOVE_TIME)
		await _wait(deal_stagger)
	_layout_hand()  # the cards that stay close the gap
	await _wait(MOVE_TIME + show_time)


## Sends cards that show_cards() put on the table to where they end up: &"discard", &"deck",
## &"hand" or &"trash". Trashed cards turn red and fade away.
func send_cards(cards: Array[CardData], to: StringName) -> void:
	var leaving: Array[CardVisual] = []
	for card in cards:
		for visual in _shown:
			if visual.card_data == card:
				_shown.erase(visual)
				leaving.append(visual)
				break
	for i in leaving.size():
		var visual := leaving[i]
		AudioManager.play_card_flick(1.0 - AudioManager.row_progress(i, leaving.size()))
		visual.create_tween().tween_property(visual, "display_height", card_height, MOVE_TIME)
		match to:
			&"trash":
				var fade := visual.create_tween()
				fade.tween_property(visual, "modulate", Color(1.0, 0.4, 0.35), 0.2)
				fade.tween_interval(0.4)
				fade.tween_property(visual, "modulate:a", 0.0, MOVE_TIME)
			&"hand":
				visual.turn_over(CardVisual.BACK, MOVE_TIME)
				_hand.append(visual)
				_layout_hand()
			&"deck":
				visual.turn_over(CardVisual.BACK, MOVE_TIME)
				_fly(visual, _center(deck_area))
			_:
				_fly(visual, _center(discard_area))
		await _wait(deal_stagger)
	await _wait(0.9 if to == &"trash" else MOVE_TIME)
	if to != &"hand":
		for visual in leaving:
			visual.queue_free()


# --- helpers ----------------------------------------------------------------------------

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Center of an area, in the coordinates of this node.
func _center(area: Control) -> Vector2:
	return area.get_global_rect().get_center() - global_position


func _card_width() -> float:
	return card_height * CardVisual.BACK.get_width() / CardVisual.BACK.get_height()


## A card from the shop grows into view, a bit larger than the others.
func _appear(visual: CardVisual, data: CardData) -> void:
	visual.show_face(data)
	visual.z_index = Z_BOUGHT
	visual.modulate.a = 0.0
	var tween := visual.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "modulate:a", 1.0, 0.15)
	tween.tween_property(visual, "display_height", card_height * bought_size, MOVE_TIME)


## Where card number `index` of `count` lies when it is shown from the hand.
func _shown_slot(index: int, count: int) -> Vector2:
	var spacing := minf(PLAY_SPACING, (hand_area.size.x - _card_width()) / maxf(count - 1.0, 1.0))
	return _center(hand_area) + Vector2((index - (count - 1) / 2.0) * spacing, show_distance)


func _reveal_slot(index: int) -> Vector2:
	return REVEAL_SPOT + REVEAL_SPACING * index - global_position


## The same curve as your hand, but upside down: the opponent sits on the other side.
## Cards from number first_new on are dealt one by one, each with its own sound.
func _layout_hand(first_new: int = _hand.size()) -> void:
	var new_count := _hand.size() - first_new
	for i in _hand.size():
		var slot := _center(hand_area) + HandFan.get_offset(i, _hand.size()) * Vector2(1, -1)
		var angle := -HandFan.get_angle(i, _hand.size())
		_hand[i].z_index = 0
		_hand[i].move_to_front()  # so every card overlaps the one to its left
		var n := i - first_new
		if n < 0:
			_fly(_hand[i], slot, angle)
		else:
			var progress: float = AudioManager.row_progress(n, new_count)
			_fly(_hand[i], slot, angle, n * deal_stagger, AudioManager.play_card_flick.bind(progress))


## The same row as CardManager makes for you: centered, closer together when it gets full.
func _layout_played() -> void:
	var room := play_area.size.x - 2 * PLAY_MARGIN - _card_width()
	var spacing := minf(PLAY_SPACING, room / maxf(_played.size() - 1.0, 1.0))
	for i in _played.size():
		_played[i].z_index = Z_PLAYED + i
		_fly(_played[i], _center(play_area) + Vector2((i - (_played.size() - 1) / 2.0) * spacing, 0.0))


func _fly(node: Node2D, target: Vector2, angle: float = 0.0, delay: float = 0.0, on_start: Callable = Callable()) -> Tween:
	# Stop any move that is still running on this card, so two tweens never fight.
	if node.has_meta(&"move_tween"):
		var old: Tween = node.get_meta(&"move_tween")
		if old != null and old.is_valid():
			old.kill()
	var tween := node.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	if on_start.is_valid():
		tween.tween_callback(on_start)
	tween.tween_property(node, "position", target, MOVE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(node, "rotation", angle, MOVE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	node.set_meta(&"move_tween", tween)
	return tween


func _make_card(pos: Vector2) -> CardVisual:
	var visual := CardVisual.new()
	visual.display_height = card_height
	visual.position = pos
	add_child(visual)
	visual.show_back()
	return visual
