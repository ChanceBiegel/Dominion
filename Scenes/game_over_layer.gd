extends CanvasLayer

@onready var game_over_label: Label = $ColorRect/GameOverLabel


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameManager.vp_changed.connect(_on_vp_changed)


func _on_vp_changed(amount: int) -> void:
	game_over_label.text = "GAME OVER. Victory Points: " + str(amount)
