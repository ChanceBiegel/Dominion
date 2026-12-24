extends CanvasLayer

@onready var game_over_label: Label = $ColorRect/GameOverLabel


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameManager.game_over.connect(_on_game_over)


func _on_game_over() -> void:
	var you: int = GameManager.human.vp
	var them: int = GameManager.opponent.vp
	var result := "It's a tie!"
	if you > them:
		result = "You win!"
	elif them > you:
		result = "The opponent wins!"
	game_over_label.text = "GAME OVER\n%s\nYou: %d VP   Opponent: %d VP" % [result, you, them]
