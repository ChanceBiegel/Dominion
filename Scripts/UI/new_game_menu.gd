class_name NewGameMenu extends Control
## The screen after Play: choose which cards are in the shop, then start the game.
## The title, areas and buttons can be moved in new_game_menu.tscn; the cards are added here.

signal closed  # the Back button: the main menu shows its own buttons again

const GAME_SCENE := "res://Scenes/Game.tscn"
const GLOW_STYLE: StyleBox = preload("res://Assets/UI/card_glow.tres")  # same glow as the cards in your hand
const GLOW_BORDER: float = 4.0
const CARDS_NEEDED: int = 10  # as many as the shop has room for

## The recommended sets from the rulebook (page 15). Every line here gets its own button.
const CARD_SETS: Dictionary[String, Array] = {
	"First Game": [&"cellar", &"market", &"merchant", &"militia", &"mine", &"moat", &"remodel", &"smithy", &"village", &"workshop"],
	"Size Distortion": [&"artisan", &"bandit", &"bureaucrat", &"chapel", &"festival", &"gardens", &"sentry", &"throne_room", &"witch", &"workshop"],
	"Deck Top": [&"artisan", &"bureaucrat", &"council_room", &"festival", &"harbinger", &"laboratory", &"moneylender", &"sentry", &"vassal", &"village"],
	"Sleight of Hand": [&"cellar", &"council_room", &"festival", &"gardens", &"library", &"harbinger", &"militia", &"poacher", &"smithy", &"throne_room"],
	"Improvements": [&"artisan", &"cellar", &"market", &"merchant", &"mine", &"moat", &"moneylender", &"poacher", &"remodel", &"witch"],
	"Silver & Gold": [&"bandit", &"bureaucrat", &"chapel", &"harbinger", &"laboratory", &"merchant", &"mine", &"moneylender", &"throne_room", &"vassal"],
}

enum SortBy {COST, NAME, TYPE}
## The order of the types when you sort by type. Within a type the cheapest card comes first.
const TYPE_ORDER: Array[String] = ["Action", "Action - Attack", "Action - Reaction", "Victory"]

@export var card_size: Vector2 = Vector2(100, 160)
@export var title: Label
@export var set_area: HBoxContainer  # one button for each of the CARD_SETS
@export var set_font_size: int = 15
@export var sort_buttons: Array[Button]  # in the order of SortBy: cost, name, type
@export var card_area: HFlowContainer
@export var preview: TextureRect  # shows the card under the mouse, big enough to read
@export var btn_back: Button
@export var btn_random: Button
@export var btn_start: Button

var _glows: Dictionary[StringName, Panel] = {}  # every card you can choose, cheapest first
var _picked: Array[StringName] = []


func _ready() -> void:
	btn_back.pressed.connect(_on_back_pressed)
	btn_random.pressed.connect(_on_random_pressed)
	btn_start.pressed.connect(_on_start_pressed)
	for i in sort_buttons.size():
		sort_buttons[i].pressed.connect(_sort_cards.bind(i))
	var cards := CardDB.get_all().filter(func(card: CardData): return not ShopManager.basic_cards.has(card.id))
	cards.sort_custom(_comes_first.bind(SortBy.COST))
	for card: CardData in cards:
		_add_card(card)
	preview.texture = cards[0].image
	for set_name in CARD_SETS:
		_add_set_button(set_name)
	_picked.assign(ShopManager.DEFAULT_CARDS)
	_sort_cards(SortBy.COST)
	_refresh()


func _add_card(card: CardData) -> void:
	var button := TextureButton.new()
	button.name = card.id
	button.texture_normal = card.image
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = card_size
	button.pressed.connect(_on_card_pressed.bind(card.id))
	button.mouse_entered.connect(func(): preview.texture = card.image)
	var glow := Panel.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.show_behind_parent = true
	glow.add_theme_stylebox_override("panel", GLOW_STYLE)
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.offset_left = -GLOW_BORDER
	glow.offset_top = -GLOW_BORDER
	glow.offset_right = GLOW_BORDER
	glow.offset_bottom = GLOW_BORDER
	button.add_child(glow)
	_glows[card.id] = glow
	card_area.add_child(button)


## Puts the cards on the screen in a different order. What you picked stays picked.
func _sort_cards(sort_by: SortBy) -> void:
	var buttons := card_area.get_children()
	buttons.sort_custom(func(a: Node, b: Node):
		return _comes_first(CardDB.get_card(a.name), CardDB.get_card(b.name), sort_by))
	for i in buttons.size():
		card_area.move_child(buttons[i], i)
	for i in sort_buttons.size():  # the order that is used now turns gold
		sort_buttons[i].theme_type_variation = &"GoldButton" if i == sort_by else &""


## True if card a goes before card b. Equal cards go by cost, and then by name.
func _comes_first(a: CardData, b: CardData, sort_by: SortBy) -> bool:
	if sort_by == SortBy.TYPE and a.get_type_text() != b.get_type_text():
		return TYPE_ORDER.find(a.get_type_text()) < TYPE_ORDER.find(b.get_type_text())
	if sort_by != SortBy.NAME and a.cost != b.cost:
		return a.cost < b.cost
	return a.get_title() < b.get_title()


func _add_set_button(set_name: String) -> void:
	var button := Button.new()
	button.text = set_name
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # all equally wide
	button.add_theme_font_size_override("font_size", set_font_size)
	button.pressed.connect(_pick.bind(CARD_SETS[set_name]))
	set_area.add_child(button)


## Picks exactly these cards instead of the ones that were picked before.
func _pick(ids: Array) -> void:
	_picked.assign(ids)
	_refresh()


func _is_picked_set(ids: Array) -> bool:
	return ids.size() == _picked.size() and ids.all(func(id: StringName): return id in _picked)


func _on_card_pressed(id: StringName) -> void:
	if id in _picked:
		_picked.erase(id)
	elif _picked.size() < CARDS_NEEDED:
		_picked.append(id)
	_refresh()


## Glow around the picked cards, the others a bit darker.
func _refresh() -> void:
	for id in _glows:
		var is_picked := id in _picked
		_glows[id].visible = is_picked
		(_glows[id].get_parent() as TextureButton).self_modulate = Color.WHITE if is_picked else Color(0.55, 0.55, 0.55)
	for button: Button in set_area.get_children():  # the set that is picked now turns gold
		button.theme_type_variation = &"GoldButton" if _is_picked_set(CARD_SETS[button.text]) else &""
	title.text = "Choose %d cards for the shop   (%d/%d)" % [CARDS_NEEDED, _picked.size(), CARDS_NEEDED]
	btn_start.disabled = _picked.size() != CARDS_NEEDED


func _on_random_pressed() -> void:
	var ids := _glows.keys()
	ids.shuffle()
	_pick(ids.slice(0, CARDS_NEEDED))


func _on_back_pressed() -> void:
	visible = false
	closed.emit()


func _on_start_pressed() -> void:
	var chosen: Array[StringName] = []
	for id in _glows:  # in this order, so the shop is sorted from cheap to expensive
		if id in _picked:
			chosen.append(id)
	GameManager.reset()
	ShopManager.new_game(chosen)
	get_tree().change_scene_to_file(GAME_SCENE)
