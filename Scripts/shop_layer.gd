extends CanvasLayer  # attach to your ShopLayer

@export var slot_buttons: Array[TextureButton]  # drag the 10 buttons in, in order
@export var basic_card_buttons: Array[TextureButton]

var _slot_ids: Array[StringName] = []
var _basic_ids: Array[StringName] = []


func _ready() -> void:
	# Connect once; the handler looks up the id at press time.
	ShopManager.supply_changed.connect(_on_card_bought)
	for i in slot_buttons.size():
		slot_buttons[i].pressed.connect(_on_slot_pressed.bind(i))
	for i in basic_card_buttons.size():
		basic_card_buttons[i].pressed.connect(_on_basic_card_pressed.bind(i))
	refresh()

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
		button.disabled = false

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
