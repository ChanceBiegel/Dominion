class_name HumanPlayer extends Player
## You. Your coins, actions, buys and points are in Player (player.gd), just like the opponent's.
##
## GameManager makes one HumanPlayer, so every script can reach you with GameManager.human.
## Your cards themselves are in CardManager: most functions here pass the question on to it.

var card_manager: CardManager  # puts itself here when the game starts


## Takes an action for the card if it needs one, and does what the card says.
## CardManager calls this when you play a card; the card is on the table already.
func play(card: CardData) -> void:
	if card.type != CardData.CardType.ACTION:
		card.play(self)
		check_silver_bonus(card)
		return
	decrease_actions(1)
	GameManager.set_busy(true)
	await card.play(self)
	GameManager.set_busy(false)


# --- what card effects can do with your cards -----------------------------------------
# Your versions of the functions in player.gd.

func draw_cards(amount: int) -> void:
	await card_manager.draw_cards(amount)


func get_hand() -> Array[CardData]:
	return card_manager.get_hand()


func get_discard_pile() -> Array[CardData]:
	return card_manager.get_discard_pile()


## You choose for yourself, so `_purpose` is only used by the opponent.
func choose_cards(prompt: String, cards: Array[CardData], least: int, most: int, _purpose: StringName) -> Array[CardData]:
	return await card_manager.choose_cards(prompt, cards, least, most)


func discard_from_hand(cards: Array[CardData]) -> void:
	await card_manager.discard_from_hand(cards)


func trash_from_hand(cards: Array[CardData]) -> void:
	await card_manager.trash_from_hand(cards)


func put_on_deck(cards: Array[CardData]) -> void:
	await card_manager.put_on_deck(cards)


func gain_card(id: StringName, place: EffectResource.Place) -> void:
	await card_manager.gain_card(id, place)


func reveal_top_cards(amount: int) -> Array[CardData]:
	return await card_manager.reveal_top_cards(amount)


func finish_reveal(trashed: Array[CardData], put_back: Array[CardData] = []) -> void:
	await card_manager.finish_reveal(trashed, put_back)


func set_aside(card: CardData) -> void:
	await card_manager.set_aside(card)


func put_discard_on_deck(card: CardData) -> void:
	await card_manager.put_discard_on_deck(card)


func play_extra(card: CardData, times: int) -> void:
	await card_manager.play_extra(card, times)


## A card in your hand stopped an attack (Moat).
func block_attack(card: CardData) -> void:
	await GameManager.announce("Your %s blocks the attack" % card.get_title())


## You have to show your hand (Bureaucrat). The opponent only needs to know why.
func reveal_hand(text: String) -> void:
	await GameManager.announce(text)


## The player that your attacks hit, or null when you play alone.
func get_opponent() -> Player:
	return GameManager.opponent if is_instance_valid(GameManager.opponent) else null
