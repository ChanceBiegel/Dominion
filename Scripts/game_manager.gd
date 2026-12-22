extends Node

enum Phase {ACTION, BUY, CLEANUP, OPPONENT}

var money: int = 0
var vp: int = 3
var opponent_vp: int = 3
var has_opponent: bool = false  # set by OpponentController; without one, turns skip the opponent
var actions: int = 1
var purchases: int = 1
var game_end_triggered: bool = false
signal money_changed(amount: int)
signal actions_changed(amount: int)
signal vp_changed(amount: int)
signal purchases_changed(amount: int)
var current_phase: Phase = Phase.ACTION
signal phase_entered(phase: Phase)
signal draw_requested(amount: int)
signal cleanup_started
signal game_over
signal opponent_turn_started
signal opponent_turn_finished


func _ready() -> void:
	reset()

func reset() -> void:
	money = 0
	vp = 3
	opponent_vp = 3
	actions = 1
	purchases = 1
	game_end_triggered = false

func _on_card_played(card: Card):
	if card.card_data.type == CardData.CardType.ACTION:
		decrease_actions(1)
	card.card_data.play(self)

func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)
	
func decrease_money(amount: int) -> void:
	money -= amount
	money_changed.emit(money)
	
func set_vp(amount: int) -> void:
	vp = amount
	vp_changed.emit(vp)

func set_opponent_vp(amount: int) -> void:
	opponent_vp = amount
	
func add_actions(amount: int) -> void:
	actions += amount
	actions_changed.emit(actions)
	print("actions increased with " + str(amount) + ", total actions: " + str(actions))

func decrease_actions(amount: int) -> void:
	actions -= amount
	actions_changed.emit(actions)
	print("actions decreased with " + str(amount) + ", total actions: " + str(actions))

func increase_purchases(amount: int) -> void:
	purchases += amount
	purchases_changed.emit(purchases)
	print("Purchases increased with " + str(amount) + ", total purchases: " + str(purchases))

func decrease_purchases(amount: int) -> void:
	purchases -= amount
	purchases_changed.emit(purchases)
	print("Purchases increased with " + str(amount) + ", total purchases: " + str(purchases))

func draw_cards(amount: int) -> void:
	draw_requested.emit(amount)

func next_phase() -> void:
	match current_phase:
		Phase.ACTION:
			current_phase = Phase.BUY
		Phase.BUY:
			current_phase = Phase.CLEANUP
			reset_turn_resources()
			cleanup_started.emit()
		Phase.CLEANUP:
			if game_end_triggered:
				game_over.emit()
				return
			if has_opponent:
				current_phase = Phase.OPPONENT
				phase_entered.emit(current_phase)
				opponent_turn_started.emit()
				await opponent_turn_finished
				if game_end_triggered:  # the opponent's last buy may have ended the game
					game_over.emit()
					return
			current_phase = Phase.ACTION
		Phase.OPPONENT:
			return  # the button is disabled anyway; nothing to advance while the opponent plays
	phase_entered.emit(current_phase)

func trigger_game_end() -> void:
	game_end_triggered = true

func reset_turn_resources() -> void:
	money = 0
	actions = 1
	purchases = 1
	money_changed.emit(money)
	actions_changed.emit(actions)
	purchases_changed.emit(purchases)
