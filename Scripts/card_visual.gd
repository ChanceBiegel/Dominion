class_name CardVisual extends Sprite2D
## A plain, non-interactive picture of a card, used on the opponent's side of the table.
## (Your real Card scene is built for dragging and is tied to CardManager, so the
## opponent gets this much simpler one.)

const BACK: Texture2D = preload("uid://c17uk8yrl7p5y")  # same card back CardManager uses

const GLOW: StyleBox = preload("res://Assets/UI/card_glow.tres")  # the same gold glow as your playable cards

var _glow: Panel
var display_height: float = 100.0:
	set(value):
		display_height = value
		_fit()
var turn: float = 1.0:  # 1 is flat on the table, 0 is seen from the side (halfway a flip)
	set(value):
		turn = value
		_fit()
var card_data: CardData  # which card this is, if the view needs to find it again


func show_face(data: CardData) -> void:
	texture = data.image
	_fit()


func show_back() -> void:
	texture = BACK
	_fit()


func set_display_height(height: float) -> void:
	display_height = height


## Gold glow around the card.
func set_glow(on: bool) -> void:
	if _glow == null:
		_glow = Panel.new()
		_glow.add_theme_stylebox_override("panel", GLOW)
		_glow.show_behind_parent = true
		_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_glow)
	_glow.size = texture.get_size() * 1.04
	_glow.position = -_glow.size / 2.0
	_glow.visible = on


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


## Flips the card while it may be moving or growing at the same time.
func turn_over(new_texture: Texture2D, time: float) -> void:
	if texture == new_texture:
		return
	var tween := create_tween()
	tween.tween_property(self, "turn", 0.0, time / 2.0)
	tween.tween_callback(set_texture.bind(new_texture))
	tween.tween_property(self, "turn", 1.0, time / 2.0)


func _fit() -> void:
	if texture == null:
		return
	var factor := display_height / texture.get_height()
	scale = Vector2(factor * turn, factor)
