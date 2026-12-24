class_name Card extends Area2D

@onready var card_manager: CardManager = $".."
@export var hover_lift: float = 20.0  # how far the card rises when hovered, in pixels
@export var hover_time: float = 0.15  # how long the rise takes, in seconds
@export var drag_shadow_offset := Vector2(8, 14)  # how far the shadow moves away while you drag the card
var lift_tween: Tween
var shadow_tween: Tween
var shadow_rest: Vector2
var lift_target: float = 0.0
var glow_rest_y: float
var move_tween: Tween
var initial_scale: Vector2
var clickable: bool = false
var is_dragging: bool = false
var in_hand_area: bool = false
var hand_slot: int = 0  # slot this card was picked up from, so it can go back there
var can_highlight: bool = true
var mouse_pos: Vector2
var mouse_offset: Vector2
var card_data: CardData
const SCALING_FACTOR: float = 1.3
var card_id: StringName
var card_cost: int
var card_type
@onready var card_image: Sprite2D = $CardImage
@onready var playable_glow: Panel = $PlayableGlow
@onready var shadow: Panel = $Shadow
var hand_area: Area2D  # set by CardManager.spawn_card()
signal card_released(card: Card)
signal card_left_hand_area(card: Card)
signal card_entered_hand(card: Card)
signal hovered(card: Card)
signal unhovered(card: Card)


func _ready() -> void:
	initial_scale = global_scale
	glow_rest_y = playable_glow.position.y
	shadow_rest = shadow.position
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
			hand_slot = card_manager.cards_in_hand.find(self)
			mouse_pos = get_global_mouse_position()
			mouse_offset = mouse_pos - global_position
			global_scale = initial_scale * SCALING_FACTOR
			_straighten()
			_move_shadow(drag_shadow_offset)
			
	elif event.is_action_released("Click"):
		if is_dragging:
			can_highlight = true
			z_index -= 100
			is_dragging = false
			global_scale = initial_scale
			_move_shadow(Vector2.ZERO)
			card_released.emit(self)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if is_dragging:
		global_position = get_global_mouse_position() - mouse_offset
		card_manager.make_room_for(self)
		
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
		_lift_to(hover_lift)

func stop_highlight() -> void:
	get_child(0).modulate = Color(1,1,1)
	_lift_to(0.0)

## A card in your hand is tilted; once you pick it up it turns upright.
func _straighten() -> void:
	if move_tween:
		move_tween.kill()
	card_image.texture = card_data.image  # in case it was still on its way from the deck
	move_tween = create_tween()
	move_tween.tween_property(self, "rotation", 0.0, hover_time)

## The further the shadow lies from the card, the higher the card seems to be.
func _move_shadow(distance: Vector2) -> void:
	if shadow_tween:
		shadow_tween.kill()
	shadow_tween = create_tween()
	shadow_tween.tween_property(shadow, "position", shadow_rest + distance, hover_time)

## Smoothly raises (or lowers) the picture and glow; the shadow stays on the table. The card itself, and the area that
## detects the mouse, stay put, so the card can't slip out from under the pointer.
func _lift_to(height: float) -> void:
	if height == lift_target:
		return
	lift_target = height
	if lift_tween:
		lift_tween.kill()
	lift_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	lift_tween.tween_property(card_image, "position:y", -height, hover_time)
	lift_tween.tween_property(playable_glow, "position:y", glow_rest_y - height, hover_time)

## Yellow border that shows this card can be played right now.
func set_playable(playable: bool) -> void:
	playable_glow.visible = playable
