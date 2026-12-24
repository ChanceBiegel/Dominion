class_name HandFan
## The curve in which cards are held, for your hand and the opponent's.
##
## The cards lie on a piece of a very large circle: the middle of the hand is the highest, and
## the cards at both ends tilt outwards. The opponent's hand is the same, upside down.

const WIDTH := 400.0  # a full hand is spread over this width
const MAX_SPACING := 90.0  # a few cards stay this close together, instead of filling the width
const RADIUS := 900.0  # of the circle; a smaller number gives a stronger curve


## The distance between two cards next to each other.
static func get_spacing(count: int) -> float:
	return minf(MAX_SPACING, WIDTH / maxf(count, 1.0))


## Where card number `index` of `count` lies, seen from the center of the hand.
static func get_offset(index: int, count: int) -> Vector2:
	var x := _get_x(index, count)
	return Vector2(x, _get_drop(x) - _get_drop(_get_x(0, count)))


## How far that card is tilted, in radians.
static func get_angle(index: int, count: int) -> float:
	return asin(_get_x(index, count) / RADIUS)


static func _get_x(index: int, count: int) -> float:
	return (index - (count - 1) / 2.0) * get_spacing(count)


## How much lower the circle is at x than at its top.
static func _get_drop(x: float) -> float:
	return RADIUS - sqrt(RADIUS * RADIUS - x * x)
