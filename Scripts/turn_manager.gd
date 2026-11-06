extends Node

var money: int = 0
var VP: int = 0
var actions: int = 0
var purchases: int = 1

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_play_area_area_entered(area: Area2D) -> void:
	if area is Card:
		area.visible = false
		area.card_data.play(self)
		print("Total money: " + str(money))
