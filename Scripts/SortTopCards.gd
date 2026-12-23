class_name SortTopCards extends EffectResource
## Sentry: look at the top cards of your deck. Trash or discard any of them, and put the
## rest back in any order.

@export var amount: int = 2

func on_card_played(manager: Node):
	var rest: Array[CardData] = await manager.reveal_top_cards(amount)
	if rest.is_empty():
		return
	var trashed: Array[CardData] = await manager.choose_cards(
			"Sentry: choose cards to trash", rest, 0, rest.size(), &"trash")
	_remove(rest, trashed)
	var put_back: Array[CardData] = []
	if not rest.is_empty():
		var discarded: Array[CardData] = await manager.choose_cards(
				"Sentry: choose cards to discard, the rest goes back", rest, 0, rest.size(), &"discard")
		_remove(rest, discarded)
	# The last card put back is on top, so ask for the top card first.
	while not rest.is_empty():
		var top: Array[CardData] = await manager.choose_cards(
				"Sentry: which card goes on top?", rest, 1, 1, &"best")
		_remove(rest, top)
		put_back.push_front(top[0])
	await manager.finish_reveal(trashed, put_back)

func _remove(from: Array[CardData], cards: Array[CardData]) -> void:
	for card in cards:
		from.erase(card)
