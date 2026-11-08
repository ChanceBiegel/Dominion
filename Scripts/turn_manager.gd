extends Node

var money: int = 0
var VP: int = 0
var actions: int = 1
var purchases: int = 1
var card_outside_hand: bool = false
signal money_changed(amount: int)
signal actions_changed(amount: int)
signal card_played

func _on_play_area_area_entered(area: Area2D) -> void:
	if area is Card:
		area.card_data.play(self)
		card_played.emit()
		area.queue_free()
	
func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)
	

func decrease_money(amount: int) -> void:
	money -= amount
	money_changed.emit(money)
	
func add_actions(amount: int) -> void:
	actions += amount
	actions_changed.emit(actions)
	print("actions increased with " + str(amount) + ", total actions: " + str(actions))

func decrease_actions(amount: int) -> void:
	actions -= amount
	actions_changed.emit(actions)
	print("actions decreased with " + str(amount) + ", total actions: " + str(actions))
	
func draw_cards(amount: int) -> void:
	print("Drawing cards: " + str(amount))
