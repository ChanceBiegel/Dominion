class_name ShopLayer extends CanvasLayer
## The shop screen: shows the piles and lets you buy cards.

@export var slot_buttons: Array[TextureButton]  # drag the 10 buttons in, in order
@export var basic_card_buttons: Array[TextureButton]
@export var hover_lift: float = 28.0  # how far a hovered card rises; the shop is half size, so 28 is 14 pixels on screen
@export var hover_time: float = 0.15  # how long the rise takes, in seconds

const GLOW_STYLE: StyleBox = preload("res://Assets/UI/card_glow.tres")  # same glow as the cards in your hand
const GLOW_BORDER: float = 8.0  # shop cards are shown at half size, so this is 4 pixels on screen

var _slot_ids: Array[StringName] = []
var _basic_ids: Array[StringName] = []
var _glows: Dictionary[TextureButton, Panel] = {}
var _pictures: Dictionary[TextureButton, TextureRect] = {}
var _lift_tweens: Dictionary[TextureButton, Tween] = {}


func _ready() -> void:
	# Connect once; the handler looks up the id at press time.
	ShopManager.supply_changed.connect(_on_card_bought)
	for i in slot_buttons.size():
		slot_buttons[i].pressed.connect(_on_slot_pressed.bind(i))
	for i in basic_card_buttons.size():
		basic_card_buttons[i].pressed.connect(_on_basic_card_pressed.bind(i))
	for button in slot_buttons + basic_card_buttons:
		_glows[button] = _make_glow(button)
		_pictures[button] = _make_picture(button)
		button.mouse_entered.connect(_set_hovered.bind(button, true))
		button.mouse_exited.connect(_set_hovered.bind(button, false))
	GameManager.phase_entered.connect(update_glows.unbind(1))
	GameManager.human.money_changed.connect(update_glows.unbind(1))
	GameManager.human.purchases_changed.connect(update_glows.unbind(1))
	ShopManager.supply_changed.connect(update_glows.unbind(1))
	refresh()

## Puts the glow on every card you could buy right now, and takes it off the rest.
func update_glows() -> void:
	for i in slot_buttons.size():
		_glows[slot_buttons[i]].visible = _slot_ids[i] != &"" and ShopManager.can_buy(_slot_ids[i])
	for i in basic_card_buttons.size():
		_glows[basic_card_buttons[i]].visible = _basic_ids[i] != &"" and ShopManager.can_buy(_basic_ids[i])

func _make_glow(button: TextureButton) -> Panel:
	var glow := Panel.new()
	glow.name = "BuyableGlow"
	glow.visible = false
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.z_index = -1  # below all the shop cards, so it never covers the neighbours
	glow.add_theme_stylebox_override("panel", GLOW_STYLE)
	# The shop is drawn at half size. Half as big at double scale keeps the glow as thick as in your hand.
	glow.scale = Vector2(2, 2)
	glow.anchor_right = 0.5
	glow.anchor_bottom = 0.5
	glow.offset_left = -GLOW_BORDER
	glow.offset_top = -GLOW_BORDER
	button.add_child(glow)
	return glow

## The card picture you see. It is separate from the button so it can move on its own:
## the button (the part you hover and click) stays put, so a lifted card can't flicker.
func _make_picture(button: TextureButton) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.self_modulate.a = 0.0  # hide the button's own picture, but not its children
	button.add_child(picture)
	return picture

## Same highlight as the cards in your hand: a light tint and a smooth lift.
func _set_hovered(button: TextureButton, hovered: bool) -> void:
	if button.disabled:
		hovered = false  # empty slot or sold out
	var picture := _pictures[button]
	picture.modulate = Color(0.8, 1, 0.9) if hovered else Color.WHITE
	var lift := hover_lift if hovered else 0.0
	if _lift_tweens.has(button):
		_lift_tweens[button].kill()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(picture, "position:y", -lift, hover_time)
	tween.tween_property(_glows[button], "position:y", -GLOW_BORDER - lift, hover_time)
	_lift_tweens[button] = tween

func refresh() -> void:
	_slot_ids.clear()
	_basic_ids.clear()
	var basics: Array = ShopManager.basic_cards.keys()
	var ids: Array = ShopManager.cards_in_shop.keys()
	for i in slot_buttons.size():
		var button := slot_buttons[i]
		var card: CardData = null
		if i < ids.size():
			card = CardDB.get_card(ids[i])
		if card == null:
			_slot_ids.append(&"")
			button.modulate.a = 0.0
			button.disabled = true
			continue
		_slot_ids.append(ids[i])
		_update_slot(i)
		button.texture_normal = card.image
		_pictures[button].texture = card.image
		button.disabled = false
		
	for i in basic_card_buttons.size():
		var button := basic_card_buttons[i]
		var card: CardData = null
		if i < basics.size():
			card = CardDB.get_card(basics[i])
		if card == null:
			_basic_ids.append(&"")
			button.modulate.a = 0.0
			button.disabled = true
			continue
		_basic_ids.append(basics[i])
		_update_basic(i)
		button.texture_normal = card.image
		_pictures[button].texture = card.image
		button.disabled = false
	update_glows()

func _on_slot_pressed(index: int) -> void:
	var id := _slot_ids[index]
	if id != &"":
		ShopManager.try_buy(id)
	
func _on_basic_card_pressed(index: int) -> void:
	var id := _basic_ids[index]
	if id != &"":
		ShopManager.try_buy(id)

func _on_card_bought(card: StringName):
	var i = _slot_ids.find(card)
	if i >= 0:
		_update_slot(i)
		return
	i = _basic_ids.find(card)
	if i >= 0:
		_update_basic(i)
	
func _update_slot(i: int) -> void:
	
	var button := slot_buttons[i]
	var id := _slot_ids[i]
	if id == &"":
		button.modulate.a = 0.0
		button.disabled = true
		return
	var stock: int = ShopManager.cards_in_shop[id]
	var max_stock: int = ShopManager.starting_stock_slots[id]
	button.get_node("LblCardQty").text = "%d/%d" % [stock, max_stock]
	button.disabled = stock <= 0
	if button.disabled:
		_set_hovered(button, false)
	
func _update_basic(i: int) -> void:
	var button := basic_card_buttons[i]
	var id := _basic_ids[i]
	if id == &"":
		button.modulate.a = 0.0
		button.disabled = true
		return
	var stock: int = ShopManager.basic_cards[id]
	var max_stock: int = ShopManager.starting_stock_basic[id]
	button.get_node("LblCardQty").text = "%d/%d" % [stock, max_stock]
	button.disabled = stock <= 0
	if button.disabled:
		_set_hovered(button, false)
