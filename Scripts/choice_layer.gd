class_name ChoiceLayer extends CanvasLayer
## The screen where you pick cards, for example which cards to trash with a Chapel.
## The title, card area and button can be moved in choice_layer.tscn; the cards are added here.

const GLOW_STYLE: StyleBox = preload("res://Assets/UI/card_glow.tres")  # same glow as the cards in your hand
const GLOW_BORDER: float = 4.0
const CARD_HEIGHTS: Array[float] = [224.0, 176.0, 140.0, 110.0]  # the largest size that fits is used
const GAP: float = 16.0

@export var title: Label
@export var card_area: HFlowContainer
@export var btn_done: Button

var _least: int
var _most: int
var _picked: Array[int] = []  # positions in the list of cards, in the order you picked them
var _glows: Array[Panel] = []
var _area_top: float  # where CardArea sits in the scene
var _rows_height: float  # how tall all rows of cards are together


func _ready() -> void:
	visible = false
	_area_top = card_area.position.y


## Shows the cards and waits until you have picked at least `least` and at most `most` of them.
func choose(prompt: String, cards: Array[CardData], least: int, most: int) -> Array[CardData]:
	title.text = prompt
	_least = least
	_most = most
	_picked.clear()
	_glows.clear()
	for old in card_area.get_children():
		card_area.remove_child(old)
		old.queue_free()
	var card_size := _card_size(cards.size())
	# Center the rows inside the CardArea box from the scene.
	card_area.position.y = _area_top + maxf(card_area.size.y - _rows_height, 0.0) / 2
	for i in cards.size():
		_add_card(i, cards[i], card_size)
	_refresh()
	visible = true
	await btn_done.pressed
	visible = false
	var result: Array[CardData] = []
	for i in _picked:
		result.append(cards[i])
	return result


func _add_card(index: int, card: CardData, card_size: Vector2) -> void:
	var button := TextureButton.new()
	button.texture_normal = card.image
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = card_size
	button.pressed.connect(_on_card_pressed.bind(index))
	button.mouse_entered.connect(func(): button.self_modulate = Color(0.8, 1, 0.9))
	button.mouse_exited.connect(func(): button.self_modulate = Color.WHITE)
	var glow := Panel.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.show_behind_parent = true
	glow.add_theme_stylebox_override("panel", GLOW_STYLE)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	glow.offset_left = -GLOW_BORDER
	glow.offset_top = -GLOW_BORDER
	glow.offset_right = GLOW_BORDER
	glow.offset_bottom = GLOW_BORDER
	button.add_child(glow)
	_glows.append(glow)
	card_area.add_child(button)


func _on_card_pressed(index: int) -> void:
	if index in _picked:
		_picked.erase(index)
	elif _picked.size() < _most:
		_picked.append(index)
	elif _most == 1:
		_picked = [index]  # picking another card replaces the first one
	_refresh()


func _refresh() -> void:
	for i in _glows.size():
		_glows[i].visible = i in _picked
	btn_done.disabled = _picked.size() < _least
	btn_done.text = "Skip" if _picked.is_empty() and _least == 0 else "Done"


func _card_size(count: int) -> Vector2:
	var card_size := Vector2.ZERO
	for height in CARD_HEIGHTS:
		card_size = Vector2(height * 0.625, height)  # the card pictures are 200 x 320
		var per_row := floori((card_area.size.x + GAP) / (card_size.x + GAP))
		_rows_height = ceilf(float(count) / per_row) * (height + GAP) - GAP
		if _rows_height <= card_area.size.y:
			break
	return card_size
