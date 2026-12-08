extends CanvasLayer

@onready var game_over_label: Label = $ColorRect/GameOverLabel


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameManager.game_over.connect(_on_game_over)


func _on_game_over() -> void:
	game_over_label.text = "GAME OVER. Victory Points: " + str(GameManager.vp)
