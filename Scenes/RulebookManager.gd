extends CanvasLayer

@onready var btn_previous_page: Button = $Background/BtnPreviousPage
@onready var btn_next_page: Button = $Background/BtnNextPage
var current_page: int = 0
var pages: Array[Texture2D] = []
@onready var page: Sprite2D = $Background/Page


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for i in range(1,17):
		pages.append(load("res://Assets/Rulebook/p%02d.png" % i))
	page.texture = pages[current_page]
	btn_previous_page.visible = false


func _on_btn_next_page_pressed() -> void:
	current_page += 1
	page.texture = pages[current_page]
	check_button_visibility()


func _on_btn_previous_page_pressed() -> void:
	current_page -= 1
	page.texture = pages[current_page]
	check_button_visibility()

func check_button_visibility() -> void:
	if current_page == 0:
		btn_previous_page.visible = false
	elif current_page == 15:
		btn_next_page.visible = false
	else:
		btn_next_page.visible = true
		btn_previous_page.visible = true


func _on_btn_close_rules_pressed() -> void:
	visible = false
