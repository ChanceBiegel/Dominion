extends Node
@onready var money_label: Label = $"../UI/DataDisplay/VBoxContainer/MoneyLabel"
@onready var actions_label: Label = $"../UI/DataDisplay/VBoxContainer/ActionsLabel"
@onready var game_manager: Node = $"../GameManager"


func _ready() -> void:
	game_manager.money_changed.connect(_on_money_changed)
	game_manager.actions_changed.connect(_on_actions_changed)
	_on_money_changed(game_manager.money)
	_on_actions_changed(game_manager.actions)

func _on_money_changed(amount: int) -> void:
	money_label.text = "Money: " + str(amount)

func _on_actions_changed(amount: int) -> void:
	actions_label.text = "Actions: " + str(amount)
