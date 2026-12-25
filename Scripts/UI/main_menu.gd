extends Control

@export var menu_buttons: Control
@export var logo: Control
@export var new_game_menu: NewGameMenu

func _ready() -> void:
	AudioManager.play_music_main_menu()
	new_game_menu.closed.connect(_show_new_game_menu.bind(false))
	_show_new_game_menu(false)
	for button: Button in find_children("*", "Button", true, false):
		button.pressed.connect(AudioManager.play_button)


func _on_btn_play_pressed() -> void:
	_show_new_game_menu(true)

func _show_new_game_menu(is_open: bool) -> void:
	new_game_menu.visible = is_open
	menu_buttons.visible = not is_open
	logo.visible = not is_open



func _on_btn_quit_pressed() -> void:
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()
