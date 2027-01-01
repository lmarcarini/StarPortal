class_name BaseLayout
extends RefCounted
## The Base station's regions at 1920 x 1080 with the Ring overlay (docs/reference/layout.json,
## interface-reference.md sections 4 and 8): the base fills the screen; the tray's tabs and the
## tray stand bottom left, beside the Ring; the level keys bottom right. The room card has no
## region: it stands beside its room ([RoomLeader]). A wider window widens the base and moves the
## level keys right.
## Bible: docs/content/interface-reference.md sections 1, 4 and 8

const REGIONS: Dictionary[StringName, Rect2] = {
	&"base_glass": Rect2(0, 0, 1920, 1080),
	&"base_levels": Rect2(1832, 700, 64, 364),
	&"base_console_modes": Rect2(34, 858, 480, 38),
	&"base_console_tray": Rect2(24, 908, 612, 168),
}
## The space the room card may stand in: left, top, and the margins it keeps right and bottom.
const CARD_AREA: Rect2 = Rect2(300, 92, 110, 290)


## Region [param id] for a view [param width] wide.
static func region(id: StringName, width: float) -> Rect2:
	var r: Rect2 = REGIONS[id]
	var extra: float = maxf(0.0, width - RingLayout.WIDTH)
	if id == &"base_levels":
		r.position.x += extra
	elif id == &"base_glass":
		r.size.x += extra
	return r


## Puts [param control] on region [param id] in a view [param width] wide.
static func place(control: Control, id: StringName, width: float) -> void:
	var r: Rect2 = region(id, width)
	control.position = r.position
	control.size = r.size


## Where a card of [param card] pixels stands for a room at [param anchor] in a view of
## [param view] pixels: to the room's right, or to its left when there is no space, always clear
## of the readings, the tray and the Ring, and right of [param left] (the tray open as a grid).
static func card_position(
	anchor: Vector2, card: Vector2, view: Vector2, left: float = 0.0
) -> Vector2:
	var least: float = maxf(CARD_AREA.position.x, left)
	var right: float = view.x - CARD_AREA.size.x - card.x
	var x: float = anchor.x + 250.0
	if x > right:
		x = anchor.x - 250.0 - card.x
	var bottom: float = maxf(CARD_AREA.position.y, view.y - CARD_AREA.size.y - card.y)
	return Vector2(
		clampf(x, least, maxf(right, least)),
		clampf(anchor.y - card.y * 0.6, CARD_AREA.position.y, bottom)
	)
