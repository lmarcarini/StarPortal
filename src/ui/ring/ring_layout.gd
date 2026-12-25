class_name RingLayout
extends RefCounted
## Where the frame's parts sit while the Ring overlay shows, at 1920 x 1080: the Ring at the
## bottom centre, readings top left, speed and settings top right, alerts down the left edge.
## A wider window keeps the left group left, the Ring centred and the right group right.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

const REGIONS: Dictionary[StringName, Rect2] = {
	&"readings": Rect2(16, 4, 720, 68),
	&"power_alarm": Rect2(744, 8, 196, 60),
	&"speed": Rect2(1610, 14, 294, 52),
	&"call": Rect2(1600, 84, 304, 84),
	&"alerts": Rect2(24, 96, 420, 480),
	&"ring": Rect2(712, 816, 496, 264),
}
## The four clamps' lenses from the Ring's centre, in station order.
const LENSES: Array[Vector2] = [
	Vector2(-205.5, -85.5), Vector2(-85, -205), Vector2(85, -205), Vector2(205.5, -85.5)
]
## Each clamp's label from the Ring's centre, and how it is anchored there.
const LABELS: Array[Vector2] = [
	Vector2(-262, -98), Vector2(-112, -264), Vector2(112, -264), Vector2(262, -98)
]
const LABEL_ANCHORS: Array[String] = ["rm", "mm", "mm", "lm"]
## Each clamp's clickable box from the Ring's centre (its label included).
const CLAMPS: Array[Rect2] = [
	Rect2(-322, -140, 170, 104),
	Rect2(-190, -286, 150, 130),
	Rect2(40, -286, 150, 130),
	Rect2(152, -140, 230, 104),
]
## The Ring's centre inside its region.
const CENTRE: Vector2 = Vector2(248, 248)


## Region [param id] in a window [param width] wide.
static func region(id: StringName, width: float) -> Rect2:
	var rect: Rect2 = REGIONS[id]
	var extra: float = width - FrameLayout.WIDTH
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
