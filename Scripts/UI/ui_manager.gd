extends Node

# Set in the Inspector (select UIManager), so renaming or moving these nodes is safe.
@export var money_label: Label
@export var actions_label: Label
@export var vp_label: Label
@export var buys_label: Label
@export var rules_layer: CanvasLayer
@export var shop_layer: ShopLayer
@export var shop_money_label: Label
@export var shop_buys_label: Label
@export var game_over_layer: CanvasLayer
@export var btn_buy_card: Button
@export var btn_next_phase: Button
@export var btn_play_all_money: Button
@export var next_phase_glow: Panel
@export var card_manager: CardManager
@export var deck_label: Label
@export var discard_label: Label


func _ready() -> void:
	shop_layer.visible = false
	rules_layer.visible = false
	btn_buy_card.visible = false
	game_over_layer.visible = false
	btn_next_phase.pressed.connect(GameManager.next_phase)
	GameManager.game_over.connect(_on_game_over)
	GameManager.human.money_changed.connect(_on_money_changed)
	GameManager.human.actions_changed.connect(_on_actions_changed)
	GameManager.human.vp_changed.connect(_on_vp_changed)
	GameManager.human.purchases_changed.connect(_on_purchases_changed)
	GameManager.phase_entered.connect(_on_phase_entered)
	# The signals only fire on changes, so show the starting numbers here.
	_on_money_changed(GameManager.human.money)
	_on_actions_changed(GameManager.human.actions)
	_on_purchases_changed(GameManager.human.purchases)
	btn_play_all_money.visible = false
	next_phase_glow.visible = false
	card_manager.playable_cards_updated.connect(_update_next_phase_glow)
	card_manager.piles_changed.connect(_on_piles_changed)
	GameManager.phase_entered.connect(_update_next_phase_glow.unbind(1))
	GameManager.human.money_changed.connect(_update_next_phase_glow.unbind(1))
	GameManager.human.purchases_changed.connect(_update_next_phase_glow.unbind(1))

## Green glow on the next phase button when there is nothing left to do in this phase.
func _update_next_phase_glow() -> void:
	next_phase_glow.visible = _nothing_left_to_do()

func _nothing_left_to_do() -> bool:
	if GameManager.busy:
		return false  # the card you played isn't finished yet
	match GameManager.current_phase:
		GameManager.Phase.ACTION:
			return not card_manager.has_playable_card()
		GameManager.Phase.BUY:
			if GameManager.human.purchases < 1:
				return true  # more money is no use anymore
			return not card_manager.has_playable_card() and not ShopManager.can_spend_money()
	return false  # cleanup or the opponent's turn: the button can't be clicked

func _on_vp_changed(amount: int) -> void:
	vp_label.text = str(amount)

func _on_money_changed(amount: int) -> void:
	money_label.text = str(amount)
	shop_money_label.text = money_label.text

func _on_actions_changed(amount: int) -> void:
	actions_label.text = str(amount)

func _on_purchases_changed(amount: int) -> void:
	buys_label.text = str(amount)
	shop_buys_label.text = buys_label.text

func _on_piles_changed(deck_size: int, discard_size: int) -> void:
	deck_label.text = str(deck_size)
	discard_label.text = str(discard_size)

func _on_btn_open_rules_pressed() -> void:
	rules_layer.visible = true
	
func _on_phase_entered(phase) -> void:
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
