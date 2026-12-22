class_name Card extends Area2D

@onready var card_manager: Node = $".."
var move_tween: Tween
var initial_scale: Vector2
var clickable: bool = false
var is_dragging: bool = false
var in_hand_area: bool = false
var can_highlight: bool = true
var in_play_area: bool = false
var mouse_pos: Vector2
var mouse_offset: Vector2
@export var card_data: CardData
const SCALING_FACTOR: float = 1.5
var card_id: StringName
var card_cost: int
var card_type
@onready var card_image: Sprite2D = $CardImage
@onready var hand_area: Area2D = $"../../UI/HandAreaDisplay/HandArea"
@onready var play_area: Area2D = $"../../UI/CardPlayZone/PlayArea"
signal card_released(card: Card)
signal card_left_hand_area(card: Card)
signal card_entered_hand(card: Card)
signal hovered(card: Card)
signal unhovered(card: Card)
signal card_entered_play_area(card: Card)
signal card_exited_play_area(card: Card)


func _ready() -> void:
	play_area.area_entered.connect(_on_play_area_area_entered)
	play_area.area_exited.connect(_on_play_area_area_exited)
	initial_scale = global_scale
	card_manager.register_card(self)
	hand_area.area_entered.connect(_on_hand_area_entered)
	hand_area.area_exited.connect(_on_hand_area_exited)
	card_id = card_data.id
	card_cost = card_data.cost
	card_type = card_data.type
	card_image.texture = card_data.image



func _input(event: InputEvent) -> void:
	if event.is_action_pressed("Click"):
		if clickable and card_manager.get_top_card() == self and card_manager.can_drag(self):
			can_highlight = false
			stop_highlight()
			z_index += 100
			is_dragging = true
			mouse_pos = get_global_mouse_position()
			mouse_offset = mouse_pos - global_position
			global_scale = initial_scale * SCALING_FACTOR
			
	elif event.is_action_released("Click"):
		if is_dragging:
			can_highlight = true
			z_index -= 100
			is_dragging = false
			global_scale = initial_scale
			card_released.emit(self)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if is_dragging:
		global_position = get_global_mouse_position() - mouse_offset
		
func _on_mouse_entered() -> void:
	clickable = true
	hovered.emit(self)

func _on_mouse_exited() -> void:
	clickable = false
	unhovered.emit(self)
	stop_highlight()

func _on_hand_area_exited(area: Area2D) -> void:
	if area != self:
		return
	if not in_hand_area:
		return
	#print("Card left hand area")
	in_hand_area = false
	card_left_hand_area.emit(self)


func _on_hand_area_entered(area: Area2D) -> void:
	if area != self:
		return
	if in_hand_area:
		return
	#print("Card entered hand area")
	in_hand_area = true
	card_entered_hand.emit(self)

func set_highlight() -> void:
	if can_highlight:
		get_child(0).modulate = Color(0.8,1,0.9)

func stop_highlight() -> void:
	get_child(0).modulate = Color(1,1,1)

func _on_play_area_area_entered(area: Area2D) -> void:
	if area == self:
		card_entered_play_area.emit(self)
		#print("Card entered play area")

func _on_play_area_area_exited(area: Area2D) -> void:
	if area == self:
		card_exited_play_area.emit(self)
		#print("Card exited play area")
