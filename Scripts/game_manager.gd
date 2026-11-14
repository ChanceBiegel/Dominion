extends Node

enum Phase {ACTION, BUY, CLEANUP}

var money: int = 0
var VP: int = 0
var actions: int = 1
var purchases: int = 1
signal money_changed(amount: int)
signal actions_changed(amount: int)
@onready var card_manager: Node = $"../CardManager"
var current_phase: Phase = Phase.ACTION

func _ready() -> void:
	card_manager.card_played.connect(_on_card_played)
	
func _on_card_played(card: Card):
	card.card_data.play(self)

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
	card_manager.draw_cards(amount)

func next_phase() -> void:
	match current_phase:
		Phase.ACTION:
			current_phase = Phase.BUY
		Phase.BUY:
			current_phase = Phase.CLEANUP
		Phase.CLEANUP:
			#end_turn()
			current_phase = Phase.ACTION
