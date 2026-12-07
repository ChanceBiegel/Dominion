extends Node

const CARDS_PATH := "res://Resources/Cards/"

var _cards: Dictionary[StringName, CardData] = {}


func _ready() -> void:
	_scan(CARDS_PATH)

func _scan(dir_path: String) -> void:
	for entry in ResourceLoader.list_directory(dir_path):
		if entry.ends_with("/"):
			_scan(dir_path + entry)  # subfolder: recurse
		elif entry.ends_with(".tres"):
			_register(dir_path + entry)

func _register(path: String) -> void:
	var card := load(path) as CardData
	if card == null:
		push_error("Not a CardData: " + path)
		return
	if card.id == &"":
		push_error("Card has no id: " + path)
		return
	if _cards.has(card.id):
		push_error("Duplicate card id '%s' in %s" % [card.id, path])
		return
	_cards[card.id] = card

func get_card(id: StringName) -> CardData:
	if not _cards.has(id):
		push_error("Unknown card id: " + id)
		return null
	return _cards[id]

func get_all() -> Array[CardData]:
	var result: Array[CardData] = []
	for card in _cards.values():
		result.append(card)
	return result
