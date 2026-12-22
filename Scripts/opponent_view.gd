class_name OpponentView extends Node2D
## Draws the opponent's board in the free strip at the top of the screen.
## Pure visuals: it never decides anything, it only animates what the controller tells it.
## Everything is built in code, so the scene needs no extra nodes.
##
## All positions below are in screen coordinates (this node sits at 0,0).
## If you move or resize things in Main.tscn, tweak the constants here.

const CARD_HEIGHT := 100.0
const TOAST_HEIGHT := 200.0

const DECK_POS := Vector2(450, 58)
const DISCARD_POS := Vector2(528, 58)
const HAND_START := Vector2(610, 58)
const HAND_SPACING := 34.0
const HAND_MAX_WIDTH := 190.0
const PLAY_START := Vector2(850, 58)
const PLAY_SPACING := 44.0
const PLAY_MAX_WIDTH := 170.0
const TOAST_POS := Vector2(640, 215)

const MOVE_TIME := 0.35
const STEP_PAUSE := 0.45
const STAGGER := 0.06

var _hand: Array[CardVisual] = []
var _played: Array[CardVisual] = []
var _deck_visual: CardVisual
var _discard_visual: CardVisual
var _deck_label: Label
var _discard_label: Label
var _status_label: Label
var _banner: Label
var _toast_label: Label


func _ready() -> void:
	z_index = 100  # draw above the rest of the UI
	_deck_visual = _make_card(DECK_POS)
	_discard_visual = _make_card(DISCARD_POS)
	_deck_label = _make_label("Deck 0", Vector2(DECK_POS.x - 32.0, 110.0), 13)
	_discard_label = _make_label("Discard 0", Vector2(DISCARD_POS.x - 32.0, 110.0), 13)
	_status_label = _make_label("", Vector2(HAND_START.x - 32.0, 110.0), 13)
	_banner = _make_label("", Vector2(440.0, 215.0), 40)
	_banner.custom_minimum_size = Vector2(400.0, 0.0)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.visible = false
	_toast_label = _make_label("", Vector2(TOAST_POS.x - 200.0, TOAST_POS.y + TOAST_HEIGHT / 2.0 + 6.0), 20)
	_toast_label.custom_minimum_size = Vector2(400.0, 0.0)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.visible = false


## Call once after the AIPlayer has its starting hand.
func setup(ai: AIPlayer) -> void:
	sync(ai)


## Makes the picture match the AIPlayer's state: right number of card backs in hand,
## and up-to-date counters. Call it after anything that changes the hand (for example
## a Smithy drawing cards), instead of tracking every single card by hand.
func sync(ai: AIPlayer) -> void:
	while _hand.size() < ai.hand.size():
		_hand.append(_make_card(DECK_POS))  # appears at the deck, then flies into place
	while _hand.size() > ai.hand.size():
		var extra: CardVisual = _hand.pop_back()
		extra.queue_free()
	_layout_hand()
	_deck_label.text = "Deck %d" % ai.deck.size()
	_discard_label.text = "Discard %d" % ai.discard.size()
	_status_label.text = "Opponent   Coins %d   Actions %d   Buys %d" % [ai.money, ai.actions, ai.purchases]
	_deck_visual.modulate.a = 1.0 if not ai.deck.is_empty() else 0.25
	_discard_visual.modulate.a = 1.0 if not ai.discard.is_empty() else 0.25


func show_banner(text: String) -> void:
	_banner.text = text
	_banner.modulate.a = 0.0
	_banner.visible = true
	var tween := create_tween()
	tween.tween_property(_banner, "modulate:a", 1.0, 0.25)
	tween.tween_interval(0.7)
	tween.tween_property(_banner, "modulate:a", 0.0, 0.25)
	await tween.finished
	_banner.visible = false


## A card leaves the hand, turns face up and joins the row of played cards.
func play_card(data: CardData, pause: float = STEP_PAUSE) -> void:
	var visual: CardVisual
	if _hand.is_empty():
		visual = _make_card(DECK_POS)  # should not happen, but never crash on a desync
	else:
		visual = _hand.pop_back()
	_played.append(visual)
	_layout_hand()
	_layout_played()
	await visual.flip_to_face(data)
	await get_tree().create_timer(pause).timeout


## Shows what was bought as a large card with a caption, then sends it to the discard pile.
func buy_card(data: CardData) -> void:
	var toast := _make_card(TOAST_POS + Vector2(0.0, 30.0))
	toast.show_face(data)
	toast.set_display_height(TOAST_HEIGHT)
	toast.modulate.a = 0.0
	_toast_label.text = "Opponent bought %s" % str(data.id).capitalize()
	_toast_label.visible = true
	var appear := toast.create_tween().set_parallel(true)
	appear.tween_property(toast, "modulate:a", 1.0, 0.25)
	appear.tween_property(toast, "position", TOAST_POS, 0.25)
	await appear.finished
	await get_tree().create_timer(0.9).timeout
	_toast_label.visible = false
	var small := CARD_HEIGHT / float(toast.texture.get_height())
	var leave := toast.create_tween().set_parallel(true)
	leave.tween_property(toast, "position", DISCARD_POS, MOVE_TIME)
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
	for visual in leaving:
		_fly(visual, DISCARD_POS)
		await get_tree().create_timer(STAGGER).timeout
	await get_tree().create_timer(MOVE_TIME).timeout
	for visual in leaving:
		visual.queue_free()
	sync(ai)  # creates the new backs at the deck and flies them into the hand
	await get_tree().create_timer(MOVE_TIME + 0.2).timeout


# --- helpers -------------------------------------------------------------------------

func _hand_slot(index: int, count: int) -> Vector2:
	var spacing := minf(HAND_SPACING, HAND_MAX_WIDTH / maxf(count - 1.0, 1.0))
	return HAND_START + Vector2(index * spacing, 0.0)


func _play_slot(index: int, count: int) -> Vector2:
	var spacing := minf(PLAY_SPACING, PLAY_MAX_WIDTH / maxf(count - 1.0, 1.0))
	return PLAY_START + Vector2(index * spacing, 0.0)


func _layout_hand() -> void:
	for i in _hand.size():
		_fly(_hand[i], _hand_slot(i, _hand.size()))


func _layout_played() -> void:
	for i in _played.size():
		_fly(_played[i], _play_slot(i, _played.size()), 0.25)


func _fly(node: Node2D, target: Vector2, time: float = MOVE_TIME) -> Tween:
	# Stop any move that is still running on this card, so two tweens never fight.
	if node.has_meta(&"move_tween"):
		var old: Tween = node.get_meta(&"move_tween")
		if old != null and old.is_valid():
			old.kill()
	var tween := node.create_tween()
	tween.tween_property(node, "position", target, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	node.set_meta(&"move_tween", tween)
	return tween


func _make_card(pos: Vector2) -> CardVisual:
	var visual := CardVisual.new()
	visual.display_height = CARD_HEIGHT
	visual.position = pos
	add_child(visual)
	visual.show_back()
	return visual


func _make_label(text: String, pos: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)
	return label
