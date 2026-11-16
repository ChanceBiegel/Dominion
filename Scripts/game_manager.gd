extends Node

enum Phase {ACTION, BUY, CLEANUP}

var money: int = 0
var vp: int = 3
var actions: int = 1
var purchases: int = 1
signal money_changed(amount: int)
signal actions_changed(amount: int)
signal vp_changed(amount: int)
@onready var card_manager: Node = $"../CardManager"
var current_phase: Phase = Phase.ACTION
signal phase_entered()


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
	
func add_vp(amount: int) -> void:
	vp += amount
	vp_changed.emit(vp)
	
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
			phase_entered.emit()
		Phase.BUY:
			current_phase = Phase.CLEANUP
			card_manager.clean_up_cards()
			money = 0
			actions = 1
			money_changed.emit(money)
			actions_changed.emit(actions)
			phase_entered.emit()
			#await get_tree().create_timer(2).timeout
		Phase.CLEANUP:
			current_phase = Phase.ACTION
			phase_entered.emit()


func _on_btn_next_phase_pressed() -> void:
	next_phase()
