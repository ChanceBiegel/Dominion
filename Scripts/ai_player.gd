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
var _revealed: Array[CardData] = []
var _reveal_shown: bool = false  # you can see the revealed cards right now
# Set by OpponentController to show what happens. Without them the opponent plays unseen.
var show_card: Callable  # a card being played
var show_cards: Callable  # cards laid out in the middle of the screen: (cards, from, text, hidden)
var send_cards: Callable  # those cards moving on to where they end up: (cards, to, text)

var money: int = 0
var actions: int = 1
var purchases: int = 1
var silver_bonus: int = 0  # extra coins for the first Silver played this turn (Merchant)
var silver_played: bool = false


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
	silver_bonus = 0
	silver_played = false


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
		var card := _take_top_card()
		if card == null:
			return
		hand.append(card)


## Takes the top card off the deck, reshuffling the discard pile if needed. Null if both are empty.
func _take_top_card() -> CardData:
	if deck.is_empty():
		if discard.is_empty():
			return null
		deck.append_array(discard)
		discard.clear()
		deck.shuffle()
	return deck.pop_back()


func get_hand() -> Array[CardData]:
	return hand.duplicate()


## The player that the opponent's attacks hit: you.
func get_opponent() -> Node:
	return GameManager


## `purpose` tells what will happen to the cards, so the opponent can pick sensibly.
func choose_cards(_prompt: String, cards: Array[CardData], least: int, most: int, purpose: StringName) -> Array[CardData]:
	var pool := cards.duplicate()
	# Least useful first: Curses and Victory cards, then from cheap to expensive.
	pool.sort_custom(func(a: CardData, b: CardData):
		return _is_junk(a) if _is_junk(a) != _is_junk(b) else a.cost < b.cost)
	var chosen: Array[CardData] = []
	match purpose:
		&"discard":
			chosen.assign(pool.filter(_is_junk))
		&"trash":
			var spare_coins := _coins_owned() - 6  # always keep enough money to buy a Gold
			for card in pool:
				if card.id == &"curse":
					chosen.append(card)
				elif card.id == &"estate" and ShopManager.basic_cards.get(&"province", 0) > 3:
					chosen.append(card)
				elif card.id == &"copper" and spare_coins > 0:
					chosen.append(card)
					spare_coins -= 1
		&"gain":
			var highest_cost := 0
			for card in pool:
				highest_cost = maxi(highest_cost, card.cost)
			var favourite := choose_buy(highest_cost)
			for card in pool:
				if card.id == favourite:
					chosen.append(card)
			if chosen.is_empty():
				chosen.append(pool.back())  # the most expensive one
		&"upgrade":  # Mine: the best treasure that can still get better
			for card in pool:
				if card.cost < 6:
					chosen = [card]
		&"remodel":  # turn small junk into something useful, or a Gold into a Province
			for id in [&"curse", &"estate", &"gold"]:
				for card in pool:
					if card.id == id:
						chosen.append(card)
		&"yes":
			chosen = pool.duplicate()
		&"library":  # an action card is only worth keeping if it can still be played
			if actions > 0:
				chosen = pool.duplicate()
		&"best":  # the most useful card, if there is one
			if not _is_junk(pool.back()) and pool.back().id != &"copper":
				chosen = [pool.back()]
		&"throne":  # the most expensive action, but not another Throne Room if possible
			for card in pool:
				if card.id != &"throne_room" or chosen.is_empty():
					chosen = [card]
	chosen = chosen.slice(0, most)
	for card in chosen:
		pool.erase(card)
	while chosen.size() < least and not pool.is_empty():
		chosen.append(pool.pop_front())
	return chosen


func discard_from_hand(cards: Array[CardData]) -> void:
	for card in cards:
		hand.erase(card)
		discard.append(card)
	await _show_move(cards, &"hand", &"discard", "Opponent discards %s" % _describe(cards))


func trash_from_hand(cards: Array[CardData]) -> void:
	for card in cards:
		hand.erase(card)
	GameManager.set_opponent_vp(count_victory_points())
	await _show_move(cards, &"hand", &"trash", "Opponent trashes %s" % _describe(cards))


func put_on_deck(cards: Array[CardData]) -> void:
	for card in cards:
		hand.erase(card)
		deck.append(card)  # the end of the list is the top of the deck
	# What goes back is only shown when your Bureaucrat makes the opponent reveal it.
	var hidden := GameManager.current_phase == GameManager.Phase.OPPONENT
	var what := "a card" if hidden else _describe(cards)
	await _show_move(cards, &"hand", &"deck", "Opponent puts %s onto their deck" % what, hidden)


## Takes a card from the shop for free, if there is one left.
func gain_card(id: StringName, place: EffectResource.Place) -> void:
	if not ShopManager.take_from_supply(id):
		return
	var card := CardDB.get_card(id)
	var to := &"discard"
	match place:
		EffectResource.Place.HAND:
			hand.append(card)
			to = &"hand"
		EffectResource.Place.DECK:
			deck.append(card)
			to = &"deck"
		_:
			discard.append(card)
	GameManager.set_opponent_vp(count_victory_points())
	await _show_move([card] as Array[CardData], &"shop", to, "Opponent gains %s" % card.get_title())


## Turns over the top cards of the deck. Always call finish_reveal() afterwards.
func reveal_top_cards(amount: int) -> Array[CardData]:
	for _i in amount:
		var card := _take_top_card()
		if card:
			_revealed.append(card)
	# In the opponent's own turn (Sentry) you don't get to see them.
	if not _revealed.is_empty() and GameManager.current_phase != GameManager.Phase.OPPONENT:
		_reveal_shown = true
		await _show(_revealed.duplicate(), &"deck", "Opponent reveals %s" % _describe(_revealed))
	return _revealed.duplicate()


## Trashes some of the revealed cards, puts some back on the deck (the last one ends up on
## top) and discards the others.
func finish_reveal(trashed: Array[CardData], put_back: Array[CardData] = []) -> void:
	for card in trashed:
		_revealed.erase(card)
	for card in put_back:
		_revealed.erase(card)
		deck.append(card)
	var discarded: Array[CardData] = _revealed.duplicate()
	discard.append_array(discarded)
	_revealed.clear()
	GameManager.set_opponent_vp(count_victory_points())
	var was_shown := _reveal_shown
	_reveal_shown = false
	var trash_text := "Opponent trashes %s" % _describe(trashed)
	var discard_text := "Opponent discards %s" % _describe(discarded)
	if was_shown:
		await _send(trashed, &"trash", trash_text)
		await _send(put_back, &"deck")
		await _send(discarded, &"discard", discard_text)
	else:  # what goes back onto the deck stays a secret
		await _show_move(trashed, &"deck", &"trash", trash_text)
		await _show_move(discarded, &"deck", &"discard", discard_text)


## Keeps a card from the hand apart until finish_reveal() (Library).
func set_aside(card: CardData) -> void:
	hand.erase(card)
	_revealed.append(card)


func get_discard_pile() -> Array[CardData]:
	return discard.duplicate()


func put_discard_on_deck(card: CardData) -> void:
	discard.erase(card)
	deck.append(card)
	await _show_move([card] as Array[CardData], &"discard", &"deck",
			"Opponent puts %s onto their deck" % card.get_title())


## A card in the hand that stops an attack (Moat) is shown and goes back to the hand.
func block_attack(card: CardData) -> void:
	await _show_move([card] as Array[CardData], &"hand", &"hand",
			"The opponent's %s blocks the attack" % card.get_title())


## Shows the whole hand, to prove there is no Victory card in it (Bureaucrat).
func reveal_hand(text: String) -> void:
	await _show_move(hand.duplicate(), &"hand", &"hand", text)


# --- showing what happens ---

## Shows cards large in the middle of the screen, then lets them go where they end up.
func _show_move(cards: Array[CardData], from: StringName, to: StringName, text: String, hidden: bool = false) -> void:
	await _show(cards, from, text, hidden)
	await _send(cards, to)


func _show(cards: Array[CardData], from: StringName, text: String, hidden: bool = false) -> void:
	if show_cards.is_valid() and not cards.is_empty():
		await show_cards.call(cards, from, text, hidden)


func _send(cards: Array[CardData], to: StringName, text: String = "") -> void:
	if send_cards.is_valid() and not cards.is_empty():
		await send_cards.call(cards, to, text)


## Plays a revealed card or one from the hand without using an action (Vassal, Throne Room).
func play_extra(card: CardData, times: int) -> void:
	var from_hand := card not in _revealed
	if from_hand:
		hand.erase(card)
	else:
		_revealed.erase(card)
	in_play.append(card)
	if show_card.is_valid():
		await show_card.call(card, from_hand)
	for i in times:
		if i > 0:
			AudioManager.play_action_card(card)
			await GameManager.announce("%s again" % card.get_title())
		await card.play(self)


func add_silver_bonus(amount: int) -> void:
	silver_bonus += amount


## Cards that do nothing in the hand.
func _is_junk(card: CardData) -> bool:
	return card.type == CardData.CardType.VICTORY or card.type == CardData.CardType.CURSE


## "Gold", "Gold and Silver", or "4 cards" when there are more than two.
func _describe(cards: Array[CardData]) -> String:
	if cards.size() > 2:
		return "%d cards" % cards.size()
	return " and ".join(cards.map(func(card: CardData): return card.get_title()))


## The coins of all treasures the opponent owns together.
func _coins_owned() -> int:
	var total := 0
	for pile in [deck, hand, discard, in_play]:
		for card: CardData in pile:
			if card.type == CardData.CardType.TREASURE:
				for effect in card.effects:
					if effect is AddMoney:
						total += effect.amount
	return total


# --- turn actions --------------------------------------------------------------------

## Moves a card from hand to play and resolves its effects.
func play(card: CardData) -> void:
	hand.erase(card)
	in_play.append(card)
	if card.type == CardData.CardType.ACTION:
		actions -= 1
	await card.play(self)
	if card.id == &"silver" and not silver_played:
		silver_played = true
		money += silver_bonus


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
		if card.id == &"throne_room":
			# First if there is something to play twice, otherwise last.
			var has_target := hand.any(func(other: CardData):
				return other.type == CardData.CardType.ACTION and other.id != &"throne_room")
			priority = 3 if has_target else 1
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
	var owned: Array[CardData] = deck + hand + discard + in_play + _revealed
	var total := 0
	for card in owned:
		total += card.get_points(owned.size())
	return total
