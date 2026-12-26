class_name RingLayout
extends RefCounted
## Where the overlay's parts sit, at 1920 x 1080: the Ring at the
## bottom centre, readings top left, speed and settings top right, alerts down the left edge.
## A wider window keeps the left group left, the Ring centred and the right group right.
## Bible: docs/content/interface-reference.md section 4 (the Ring overlay)

## Design width, in pixels.
const WIDTH: float = 1920.0
const REGIONS: Dictionary[StringName, Rect2] = {
	&"readings": Rect2(16, 4, 720, 68),
	&"power_alarm": Rect2(744, 8, 196, 60),
	&"speed": Rect2(1610, 14, 294, 52),
	&"call": Rect2(1600, 84, 304, 84),
	&"alerts": Rect2(24, 96, 420, 480),
	&"ring": Rect2(811, 920, 298, 160),
}
## How large the Ring's picture is drawn (it is 496 px wide at 1).
const SCALE: float = 0.6
## The four stations' discs from the Ring's centre, in station order, and their radius.
const LENSES: Array[Vector2] = [
	Vector2(-123, -51), Vector2(-51, -123), Vector2(51, -123), Vector2(123, -51)
]
const LENS_R: float = 25.0
## The Ring's centre inside its region.
const CENTRE: Vector2 = Vector2(149, 149)


## Region [param id] in a window [param width] wide.
static func region(id: StringName, width: float) -> Rect2:
	var rect: Rect2 = REGIONS[id]
	var extra: float = width - WIDTH
	if id == &"ring":
		rect.position.x += extra * 0.5
	elif id == &"speed" or id == &"call":
		rect.position.x += extra
	return rect


## Puts [param control] on region [param id] in a window [param width] wide.
static func place(control: Control, id: StringName, width: float) -> void:
	var rect: Rect2 = region(id, width)
	control.position = rect.position
	control.size = rect.size


## The Ring's centre in a window [param width] wide.
static func centre(width: float) -> Vector2:
	return region(&"ring", width).position + CENTRE


## The clickable box of station [param place], from the Ring's centre.
static func clamp_box(place: int) -> Rect2:
	return Rect2(LENSES[place], Vector2.ZERO).grow(LENS_R + 2.0)
