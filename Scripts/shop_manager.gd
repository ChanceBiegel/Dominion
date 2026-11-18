extends Node

var cards_in_shop: Dictionary[String, int] = {}
var buttons: Array[Node]
var button_names: Array[String]
@onready var hbox_shop_row_1: HBoxContainer = $"../UI/ShopLayer/Background/VBoxContainer/MarginContainer2/HboxShopRow1"
@onready var hbox_shop_row_2: HBoxContainer = $"../UI/ShopLayer/Background/VBoxContainer/MarginContainer3/HBoxShopRow2"
signal card_bought_with_amount(card_name: String,amount: int)
signal card_bought(card_name: String)

func _ready() -> void:
	cards_in_shop = {"Artisan":10,"Bandit":10,"Bureaucrat":10,"Cellar":10,"Chapel":10, 
	"CouncilRoom":10, "Festival":10,"Gardens":10,"Harbinger":10,"Laboratory":10}
	
	buttons = hbox_shop_row_1.get_children() + hbox_shop_row_2.get_children()
	for b in buttons:
		var card_name = b.texture_normal.resource_path.get_file().get_basename()
		button_names.append(card_name)
		b.pressed.connect(buy_card.bind(card_name))
	
func buy_card(card_name: String) -> void:
	cards_in_shop[card_name] -= 1
	card_bought_with_amount.emit(card_name,cards_in_shop[card_name])
	card_bought.emit(card_name)
