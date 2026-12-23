class_name OpponentView extends Control
## Draws the opponent's board in the free strip at the top of the screen.
## Pure visuals: it never decides anything, it only animates what the controller tells it.
##
## The layout lives in Main.tscn, under UI/OpponentArea: move or resize the areas there.
## - DeckArea / DiscardArea: the two piles. Cards fly to and from their centers.
## - HandArea / PlayArea: rows of cards, filled from the left and squeezed to fit the width.
##   The height of HandArea is the height of every small card.
## - BoughtCardArea: where a bought card pops up. Its height is the height of that card.
## Only the moving cards themselves are created in code.

const MOVE_TIME := 0.35
const STEP_PAUSE := 0.45
const STAGGER := 0.09  # seconds between cards being drawn or discarded
const BANNER_MARGIN := 30.0  # messages stay at least this far from the sides of the screen

## Distance between neighbouring cards, as long as they fit in the area.
@export var hand_spacing: float = 34.0
@export var play_spacing: float = 44.0

var _hand: Array[CardVisual] = []
var _played: Array[CardVisual] = []

@onready var _deck_area: TextureRect = $DeckArea
@onready var _discard_area: TextureRect = $DiscardArea
@onready var _hand_area: Control = $HandArea
@onready var _play_area: Control = $PlayArea
@onready var _bought_card_area: Control = $BoughtCardArea
@onready var _deck_label: Label = $DeckArea/Label
@onready var _discard_label: Label = $DiscardArea/Label
@onready var _status_label: Label = $HandArea/StatusLabel
@onready var _bought_label: Label = $BoughtCardArea/Label
@onready var _banner: Label = $Banner
@onready var _banner_font_size: int = _banner.get_theme_font_size("font_size")


func _ready() -> void:
	# Visible in the editor so they are easy to place, hidden until needed in the game.
	_banner.visible = false
	_bought_label.visible = false


## Call once after the AIPlayer has its starting hand.
func setup(ai: AIPlayer) -> void:
	sync(ai, true)  # silent, so only your own first hand is heard


## Makes the picture match the AIPlayer's state: right number of card backs in hand,
## and up-to-date counters. Call it after anything that changes the hand (for example
## a Smithy drawing cards), instead of tracking every single card by hand.
func sync(ai: AIPlayer, silent: bool = false) -> void:
	var first_new := _hand.size()  # cards from here on are being drawn now
	while _hand.size() < ai.hand.size():
		_hand.append(_make_card(_center(_deck_area)))  # appears at the deck, then flies into place
	while _hand.size() > ai.hand.size():
		var extra: CardVisual = _hand.pop_back()
		extra.queue_free()
	if silent:
		_layout_hand()
	else:
		_layout_hand(first_new)
	_deck_label.text = "Deck %d" % ai.deck.size()
	_discard_label.text = "Discard %d" % ai.discard.size()
	_status_label.text = "Opponent   Coins %d   Actions %d   Buys %d" % [ai.money, ai.actions, ai.purchases]
	# self_modulate, so an empty pile fades but its label stays readable.
	_deck_area.self_modulate.a = 1.0 if not ai.deck.is_empty() else 0.25
	_discard_area.self_modulate.a = 1.0 if not ai.discard.is_empty() else 0.25


func show_banner(text: String) -> void:
	_fit_banner(text)
	_banner.modulate.a = 0.0
	_banner.visible = true
	var tween := create_tween()
	tween.tween_property(_banner, "modulate:a", 1.0, 0.25)
	tween.tween_interval(0.7)
	tween.tween_property(_banner, "modulate:a", 0.0, 0.25)
	await tween.finished
	_banner.visible = false


## Long messages grow to both sides of the Banner box, and get smaller letters if they
## would not fit on the screen.
func _fit_banner(text: String) -> void:
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var font_size := _banner_font_size
	var room := get_viewport_rect().size.x - 2 * BANNER_MARGIN
	var font := _banner.get_theme_font("font")
	while font_size > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 1
	_banner.add_theme_font_size_override("font_size", font_size)
	_banner.text = text


## A card leaves the hand, turns face up and joins the row of played cards.
func play_card(data: CardData, pause: float = STEP_PAUSE, from_hand: bool = true) -> void:
	var visual: CardVisual
	if _hand.is_empty() or not from_hand:
		visual = _make_card(_center(_deck_area))  # played straight from the deck (Vassal)
	else:
		visual = _hand.pop_back()
	_played.append(visual)
	_layout_hand()
	_layout_played()
	if data.type == CardData.CardType.TREASURE:
		AudioManager.play_coin()
	else:
		AudioManager.play_action_card(data)
	await visual.flip_to_face(data)
	await get_tree().create_timer(pause).timeout


## Shows what was bought as a large card with a caption, then sends it to the discard pile.
func buy_card(data: CardData) -> void:
	var target := _center(_bought_card_area)
	var toast := _make_card(target + Vector2(0.0, 30.0))
	toast.show_face(data)
	toast.set_display_height(_bought_card_area.size.y)
	toast.modulate.a = 0.0
	_bought_label.text = "Opponent bought %s" % str(data.id).capitalize()
	_bought_label.visible = true
	var appear := toast.create_tween().set_parallel(true)
	appear.tween_property(toast, "modulate:a", 1.0, 0.25)
	appear.tween_property(toast, "position", target, 0.25)
	await appear.finished
	await get_tree().create_timer(0.9).timeout
	_bought_label.visible = false
	AudioManager.play_card_flick()
	var small := _card_height() / float(toast.texture.get_height())
	var leave := toast.create_tween().set_parallel(true)
	leave.tween_property(toast, "position", _center(_discard_area), MOVE_TIME)
	leave.tween_property(toast, "scale", Vector2(small, small), MOVE_TIME)
	await leave.finished
	toast.queue_free()


## Everything flies to the discard pile, then the new hand is dealt from the deck.
## Call it after ai.cleanup(), which has already drawn the new hand in the data.
func cleanup_and_draw(ai: AIPlayer) -> void:
	var leaving: Array[CardVisual] = []
	leaving.append_array(_played)
	leaving.append_array(_hand)
	_played.clear()
	_hand.clear()
	for i in leaving.size():
		AudioManager.play_card_flick(1.0 - AudioManager.row_progress(i, leaving.size()))
		_fly(leaving[i], _center(_discard_area))
		await get_tree().create_timer(STAGGER).timeout
	await get_tree().create_timer(MOVE_TIME).timeout
	for visual in leaving:
		visual.queue_free()
	sync(ai)  # creates the new backs at the deck and flies them into the hand
	await get_tree().create_timer(_hand.size() * STAGGER + MOVE_TIME + 0.2).timeout


# --- helpers -------------------------------------------------------------------------

func _center(area: Control) -> Vector2:
	return area.position + area.size / 2.0


func _card_height() -> float:
	return _hand_area.size.y


## Center of card number `index` in a row of `count` cards inside `area`.
func _row_slot(area: Control, max_spacing: float, index: int, count: int) -> Vector2:
	var back := CardVisual.BACK
	var card_width := _card_height() * back.get_width() / back.get_height()
	var room := maxf(area.size.x - card_width, 0.0)
	var spacing := minf(max_spacing, room / maxf(count - 1.0, 1.0))
	return area.position + Vector2(card_width / 2.0 + index * spacing, area.size.y / 2.0)


## Cards from number irst_new on are dealt one by one, each with its own sound.
func _layout_hand(first_new: int = _hand.size()) -> void:
	var new_count := _hand.size() - first_new
	for i in _hand.size():
		var slot := _row_slot(_hand_area, hand_spacing, i, _hand.size())
		var n := i - first_new
		if n < 0:
			_fly(_hand[i], slot)
		else:
			var progress: float = AudioManager.row_progress(n, new_count)
			_fly(_hand[i], slot, MOVE_TIME, n * STAGGER, AudioManager.play_card_flick.bind(progress))


func _layout_played() -> void:
	for i in _played.size():
		_fly(_played[i], _row_slot(_play_area, play_spacing, i, _played.size()), 0.25)


func _fly(node: Node2D, target: Vector2, time: float = MOVE_TIME, delay: float = 0.0, on_start: Callable = Callable()) -> Tween:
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
	tween.tween_property(node, "position", target, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	node.set_meta(&"move_tween", tween)
	return tween


func _make_card(pos: Vector2) -> CardVisual:
	var visual := CardVisual.new()
	visual.display_height = _card_height()
	visual.position = pos
	add_child(visual)
	visual.show_back()
	return visual
