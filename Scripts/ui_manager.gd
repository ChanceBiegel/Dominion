extends Node

@onready var money_label: Label = $"../UI/DataDisplay/VBoxContainer/MoneySymbol/MoneyLabel"
@onready var actions_label: Label = $"../UI/DataDisplay/VBoxContainer/ActionsLabel"
@onready var vp_label: Label = $"../UI/DataDisplay/VBoxContainer/VPSymbol/VPLabel"
@onready var purchases_label: Label = $"../UI/DataDisplay/VBoxContainer/PurchasesLabel"
@onready var rules_layer: CanvasLayer = $"../UI/RulesLayer"
@onready var shop_layer: CanvasLayer = $"../UI/ShopLayer"
@onready var shop_money_label: Label = $"../UI/ShopLayer/Background/ShopDataDisplay/VBoxContainer/MoneyLabel"
@onready var shop_purchases_label: Label = $"../UI/ShopLayer/Background/ShopDataDisplay/VBoxContainer/PurchasesLabel"
@onready var shop_vp_label: Label = $"../UI/ShopLayer/Background/ShopDataDisplay/VBoxContainer/VPLabel"
@onready var game_over_layer: CanvasLayer = $"../UI/GameOverLayer"
@onready var lbl_current_phase: Label = $"../UI/ColorRect/LblCurrentPhase"
@onready var btn_buy_card: Button = $"../UI/BtnBuyCard"
@onready var btn_next_phase: Button = $"../UI/ColorRect/BtnNextPhase"
@onready var btn_play_all_money: Button = $"../UI/BtnPlayAllMoney"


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
	btn_play_all_money.visible = false
	
func _on_vp_changed(amount: int) -> void:
	vp_label.text = str(amount)
	shop_vp_label.text = "Victory Points: " + str(amount)

func _on_money_changed(amount: int) -> void:
	money_label.text = str(amount)  # just the number: it sits on the coin icon
	shop_money_label.text = "Money: " + str(amount)

func _on_actions_changed(amount: int) -> void:
	actions_label.text = "Actions: " + str(amount)

func _on_purchases_changed(amount: int) -> void:
	purchases_label.text = "Purchases: " + str(amount)
	shop_purchases_label.text = purchases_label.text

func _on_btn_open_rules_pressed() -> void:
	rules_layer.visible = true
	
func _on_phase_entered(phase) -> void:
	lbl_current_phase.text = "Current Phase: " + GameManager.Phase.keys()[phase].capitalize()
	btn_buy_card.visible = phase == GameManager.Phase.BUY
	btn_play_all_money.visible = phase == GameManager.Phase.BUY
	if phase == GameManager.Phase.BUY:
		btn_next_phase.text = "End Turn"
	elif phase == GameManager.Phase.ACTION:
		btn_next_phase.text = "Go to Buy"
	elif phase == GameManager.Phase.OPPONENT:
		btn_next_phase.text = "Opponent's Turn"
	# No clicking through cleanup or while the opponent plays.
	btn_next_phase.disabled = phase == GameManager.Phase.CLEANUP or phase == GameManager.Phase.OPPONENT
	if phase == GameManager.Phase.OPPONENT:
		shop_layer.visible = false

func _on_btn_buy_card_pressed() -> void:
	shop_layer.refresh()
	shop_layer.visible = true

func _on_btn_close_shop_pressed() -> void:
	shop_layer.visible = false

func _on_game_over() -> void:
	game_over_layer.visible = true
