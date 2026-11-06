class_name Card extends Area2D

var clickable: bool = false
var is_dragging: bool = false
var mouse_pos: Vector2
var mouse_offset: Vector2
@export var card_data: CardData
var card_name: String
var card_cost: int
var card_type
@onready var card_image: Sprite2D = $CardImage
@onready var hand_area: Area2D = $"../../UI/HandAreaDisplay/HandArea"


func _ready() -> void:
	card_name = card_data.name
	card_cost = card_data.cost
	card_type = card_data.type
	card_image.texture = card_data.image

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("Click"):
		if clickable:
			is_dragging = true
			mouse_pos= get_global_mouse_position()
			mouse_offset = mouse_pos - global_position
			
	elif event.is_action_released("Click"):
		is_dragging = false
			

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if is_dragging:
		global_position = get_global_mouse_position() - mouse_offset
		
func _on_mouse_entered() -> void:
	clickable = true

func _on_mouse_exited() -> void:
	clickable = false
