extends Node
@onready var money_label: Label = $"../UI/DataDisplay/VBoxContainer/MoneyLabel"
@onready var actions_label: Label = $"../UI/DataDisplay/VBoxContainer/ActionsLabel"
@onready var game_manager: Node = $"../GameManager"
@onready var rules_layer: CanvasLayer = $"../UI/RulesLayer"
@onready var shop_layer: CanvasLayer = $"../UI/ShopLayer"
@onready var lbl_current_phase: Label = $"../UI/ColorRect/LblCurrentPhase"
@onready var vp_label: Label = $"../UI/DataDisplay/VBoxContainer/VPLabel"


func _ready() -> void:
	shop_layer.visible = false
	rules_layer.visible = false
	game_manager.money_changed.connect(_on_money_changed)
	game_manager.actions_changed.connect(_on_actions_changed)
	game_manager.vp_changed.connect(_on_vp_changed)
	game_manager.phase_entered.connect(_on_phase_entered)
	_on_money_changed(game_manager.money)
	_on_actions_changed(game_manager.actions)
	lbl_current_phase.text = "Current Phase: " + game_manager.Phase.keys()[game_manager.current_phase].capitalize()

func _on_vp_changed(amount: int) -> void:
	vp_label.text = "Victory Point: " + str(amount)

func _on_money_changed(amount: int) -> void:
	money_label.text = "Money: " + str(amount)

func _on_actions_changed(amount: int) -> void:
	actions_label.text = "Actions: " + str(amount)

func _on_btn_open_rules_pressed() -> void:
	rules_layer.visible = true
	
func _on_phase_entered() -> void:
	lbl_current_phase.text = "Current Phase: " + game_manager.Phase.keys()[game_manager.current_phase].capitalize()

func _on_btn_buy_card_pressed() -> void:
	shop_layer.visible = true

func _on_btn_close_shop_pressed() -> void:
	shop_layer.visible = false
