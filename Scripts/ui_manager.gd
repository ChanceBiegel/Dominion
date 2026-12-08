extends Node

var stock_labels: Dictionary[String,Label]
@onready var money_label: Label = $"../UI/DataDisplay/VBoxContainer/MoneyLabel"
@onready var actions_label: Label = $"../UI/DataDisplay/VBoxContainer/ActionsLabel"
@onready var vp_label: Label = $"../UI/DataDisplay/VBoxContainer/VPLabel"
@onready var purchases_label: Label = $"../UI/DataDisplay/VBoxContainer/PurchasesLabel"
@onready var rules_layer: CanvasLayer = $"../UI/RulesLayer"
@onready var shop_layer: CanvasLayer = $"../UI/ShopLayer"
@onready var game_over_layer: CanvasLayer = $"../UI/GameOverLayer"
@onready var lbl_current_phase: Label = $"../UI/ColorRect/LblCurrentPhase"
@onready var btn_buy_card: Button = $"../UI/BtnBuyCard"
@onready var btn_next_phase: Button = $"../UI/ColorRect/BtnNextPhase"


func _ready() -> void:
	shop_layer.visible = false
	rules_layer.visible = false
	btn_buy_card.visible = false
	game_over_layer.visible = false
	btn_next_phase.pressed.connect(GameManager.next_phase)
	GameManager.game_over.connect(_on_game_over)
	GameManager.money_changed.connect(_on_money_changed)
	GameManager.actions_changed.connect(_on_actions_changed)
	GameManager.vp_changed.connect(_on_vp_changed)
	GameManager.purchases_changed.connect(_on_purchases_changed)
	GameManager.phase_entered.connect(_on_phase_entered)
	lbl_current_phase.text = "Current Phase: " + GameManager.Phase.keys()[GameManager.current_phase].capitalize()
	
func _on_vp_changed(amount: int) -> void:
	vp_label.text = "Victory Point: " + str(amount)

func _on_money_changed(amount: int) -> void:
	money_label.text = "Money: " + str(amount)

func _on_actions_changed(amount: int) -> void:
	actions_label.text = "Actions: " + str(amount)

func _on_purchases_changed(amount: int) -> void:
	purchases_label.text = "Purchases: " + str(amount)

func _on_btn_open_rules_pressed() -> void:
	rules_layer.visible = true
	
func _on_phase_entered(phase) -> void:
	lbl_current_phase.text = "Current Phase: " + GameManager.Phase.keys()[phase].capitalize()
	if phase == GameManager.Phase.BUY:
		btn_buy_card.visible = true
	else:
		btn_buy_card.visible = false
		btn_next_phase.disabled = false
	
	if phase == GameManager.Phase.CLEANUP:
		btn_next_phase.disabled = true
	else:
		btn_next_phase.disabled = false

func _on_btn_buy_card_pressed() -> void:
	shop_layer.refresh()
	shop_layer.visible = true

func _on_btn_close_shop_pressed() -> void:
	shop_layer.visible = false

func _on_card_bought(card_name: String, amount: int) -> void:
	stock_labels[card_name].text = str(amount) + "/10"

func _on_game_over() -> void:
	game_over_layer.visible = true
