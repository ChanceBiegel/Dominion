class_name AIPlayer extends Node
## The opponent's cards and decisions. There are no visuals in this file.
##
## It extends Node (not RefCounted) because CardData.play(manager: Node) expects a Node.
## Card effects call add_money(), add_actions(), draw_cards() ... on whatever object they
## are given, so passing this object to card.play(self) makes every existing card work
## for the opponent without changing any effect script.

const HAND_SIZE := 5

var deck: Array[CardData] = []
var hand: Array[CardData] = []
var discard: Array[CardData] = []
var in_play: Array[CardData] = []

var money: int = 0
var actions: int = 1
var purchases: int = 1


# --- setup -------------------------------------------------------------------------

func setup_starting_deck() -> void:
	deck.clear()
	hand.clear()
	discard.clear()
	in_play.clear()
	for _i in 7:
		deck.append(CardDB.get_card(&"copper"))
	for _i in 3:
		deck.append(CardDB.get_card(&"estate"))
	deck.shuffle()
	_reset_turn_resources()
	draw_cards(HAND_SIZE)


func _reset_turn_resources() -> void:
	money = 0
	actions = 1
	purchases = 1


# --- the interface card effects talk to ---------------------------------------------
# (same names as the ones GameManager offers to the human player)

func add_money(amount: int) -> void:
	money += amount


func add_actions(amount: int) -> void:
	actions += amount


func decrease_actions(amount: int) -> void:
	actions -= amount


func increase_purchases(amount: int) -> void:
	purchases += amount


func draw_cards(amount: int) -> void:
	for _i in amount:
		if deck.is_empty():
			if discard.is_empty():
				return
			deck.append_array(discard)
			discard.clear()
			deck.shuffle()
		hand.append(deck.pop_back())


# --- turn actions --------------------------------------------------------------------

## Moves a card from hand to play and resolves its effects.
func play(card: CardData) -> void:
	hand.erase(card)
	in_play.append(card)
	if card.type == CardData.CardType.ACTION:
		actions -= 1
	card.play(self)


## Adds a bought card to the discard pile and pays for it.
## (Taking it out of the shop's supply is the caller's job: ShopManager.take_from_supply.)
func record_purchase(id: StringName) -> CardData:
	var data: CardData = CardDB.get_card(id)
	if data == null:
		return null
	discard.append(data)
	money -= data.cost
	purchases -= 1
	return data


## Discards everything, draws a new hand and resets the turn resources.
func cleanup() -> void:
	discard.append_array(hand)
	discard.append_array(in_play)
	hand.clear()
	in_play.clear()
	_reset_turn_resources()
	draw_cards(HAND_SIZE)


# --- decisions -----------------------------------------------------------------------

## The action card to play next, or null. Cards that give +actions go first,
## so the opponent never wastes its only action on a terminal card too early.
func pick_action() -> CardData:
	if actions <= 0:
		return null
	var best: CardData = null
	var best_priority := 0
	for card in hand:
		if card.type != CardData.CardType.ACTION or card.effects.is_empty():
			continue
		var priority := 2 if _gives_actions(card) else 1
		if priority > best_priority:
			best = card
			best_priority = priority
	return best


func treasures_in_hand() -> Array[CardData]:
	var result: Array[CardData] = []
	for card in hand:
		if card.type == CardData.CardType.TREASURE:
			result.append(card)
	return result


## A "Big Money" style buying rule: mostly treasure, a few simple draw cards,
## and victory cards once the Province pile starts running low.
## The numbers below are starting values to tune, not gospel.
func choose_buy(coins: int) -> StringName:
	var provinces_left: int = ShopManager.basic_cards.get(&"province", 0)
	var wishlist: Array = []
	if coins >= 8:
		wishlist = [&"province", &"gold"]
	elif coins >= 6:
		if provinces_left <= 4:
			wishlist.append(&"duchy")
		wishlist.append_array([&"gold", &"silver"])
	elif coins == 5:
		if provinces_left <= 5:
			wishlist.append(&"duchy")
		wishlist.append_array([&"laboratory", &"market", &"silver"])
	elif coins == 4:
		if provinces_left <= 2:
			wishlist.append(&"estate")
		if _wants_another_smithy():
			wishlist.append(&"smithy")
		wishlist.append(&"silver")
	elif coins == 3:
		if provinces_left <= 2:
			wishlist.append(&"estate")
		wishlist.append(&"silver")
	elif coins == 2:
		if provinces_left <= 3:
			wishlist.append(&"estate")
	for id in wishlist:
		if ShopManager.has_stock(id):
			return id
	return &""


func _wants_another_smithy() -> bool:
	var owned := count_owned(&"smithy")
	return owned == 0 or (owned == 1 and total_cards() >= 16)


func _gives_actions(card: CardData) -> bool:
	for effect in card.effects:
		if effect is AddActions and (effect as AddActions).amount > 0:
			return true
	return false


# --- counting ------------------------------------------------------------------------

func count_owned(id: StringName) -> int:
	var total := 0
	for pile in [deck, hand, discard, in_play]:
		for card in pile:
			if card.id == id:
				total += 1
	return total


func total_cards() -> int:
	return deck.size() + hand.size() + discard.size() + in_play.size()


func count_victory_points() -> int:
	var total := 0
	for pile in [deck, hand, discard, in_play]:
		for card in pile:
			total += card.victory_points
	return total
