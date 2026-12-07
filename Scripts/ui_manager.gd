extends Node

var stock_labels: Dictionary[String,Label]
@onready var money_label: Label = $"../UI/DataDisplay/VBoxContainer/MoneyLabel"
@onready var actions_label: Label = $"../UI/DataDisplay/VBoxContainer/ActionsLabel"
@onready var shop_manager: Node = $"../ShopManager"
@onready var rules_layer: CanvasLayer = $"../UI/RulesLayer"
@onready var shop_layer: CanvasLayer = $"../UI/ShopLayer"
@onready var lbl_current_phase: Label = $"../UI/ColorRect/LblCurrentPhase"
@onready var vp_label: Label = $"../UI/DataDisplay/VBoxContainer/VPLabel"
@onready var btn_buy_card: Button = $"../UI/BtnBuyCard"
@onready var btn_next_phase: Button = $"../UI/ColorRect/BtnNextPhase"


func _ready() -> void:
	shop_layer.visible = false
	rules_layer.visible = false
	btn_buy_card.visible = false
	btn_next_phase.pressed.connect(GameManager.next_phase)
	GameManager.money_changed.connect(_on_money_changed)
	GameManager.actions_changed.connect(_on_actions_changed)
	GameManager.vp_changed.connect(_on_vp_changed)
	GameManager.phase_entered.connect(_on_phase_entered)
	#_on_money_changed(GameManager.money)
	#_on_actions_changed(GameManager.actions)
	lbl_current_phase.text = "Current Phase: " + GameManager.Phase.keys()[GameManager.current_phase].capitalize()

	#setting up card labels:
	#if not shop_manager.is_node_ready():
		#await shop_manager.ready
	#for b in shop_manager.buttons:
		#var card_name = b.texture_normal.resource_path.get_file().get_basename()
		#stock_labels[card_name] = b.get_node("LblCardQty")
		#stock_labels[card_name].text = str(shop_manager.cards_in_shop[card_name]) + "/10"
	#shop_manager.card_bought_with_amount.connect(_on_card_bought)
	
func _on_vp_changed(amount: int) -> void:
	vp_label.text = "Victory Point: " + str(amount)

func _on_money_changed(amount: int) -> void:
	money_label.text = "Money: " + str(amount)

func _on_actions_changed(amount: int) -> void:
	actions_label.text = "Actions: " + str(amount)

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
	shop_layer.visible = true

func _on_btn_close_shop_pressed() -> void:
	shop_layer.visible = false

func _on_card_bought(card_name: String, amount: int) -> void:
	stock_labels[card_name].text = str(amount) + "/10"
