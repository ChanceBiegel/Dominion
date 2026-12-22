class_name CardVisual extends Sprite2D
## A plain, non-interactive picture of a card, used on the opponent's side of the table.
## (Your real Card scene is built for dragging and is tied to CardManager, so the
## opponent gets this much simpler one.)

const BACK: Texture2D = preload("uid://c17uk8yrl7p5y")  # same card back CardManager uses

var display_height: float = 100.0


func show_face(data: CardData) -> void:
	texture = data.image
	_fit()


func show_back() -> void:
	texture = BACK
	_fit()


func set_display_height(height: float) -> void:
	display_height = height
	_fit()


## Turns the card over: squeeze to nothing, swap the picture, expand again.
func flip_to_face(data: CardData, time: float = 0.1) -> void:
	var squeeze := create_tween()
	squeeze.tween_property(self, "scale:x", 0.0, time)
	await squeeze.finished
	show_face(data)
	var full_width := scale.x
	scale.x = 0.0
	var expand := create_tween()
	expand.tween_property(self, "scale:x", full_width, time)
	await expand.finished


func _fit() -> void:
	if texture == null:
		return
	var factor := display_height / texture.get_height()
	scale = Vector2(factor, factor)
