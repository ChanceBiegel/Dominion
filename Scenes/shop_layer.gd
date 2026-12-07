extends CanvasLayer  # attach to your ShopLayer

@export var shop_manager: Node
@export var slot_buttons: Array[TextureButton]  # drag the 10 buttons in, in order

var _slot_ids: Array[StringName] = []


func _ready() -> void:
	# Connect once; the handler looks up the id at press time.
	for i in slot_buttons.size():
		slot_buttons[i].pressed.connect(_on_slot_pressed.bind(i))
	refresh()


func refresh() -> void:
	_slot_ids.clear()
	var ids: Array = shop_manager.cards_in_shop.keys()
	for i in slot_buttons.size():
		var button := slot_buttons[i]
		var card: CardData = null
		if i < ids.size():
			card = CardDb.get_card(ids[i])
		if card == null:
			_slot_ids.append(&"")
			button.visible = false
			continue
		_slot_ids.append(ids[i])
		button.texture_normal = card.image
		button.visible = true


func _on_slot_pressed(index: int) -> void:
	var id := _slot_ids[index]
	if id != &"":
		shop_manager.try_buy(id)
