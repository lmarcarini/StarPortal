class_name GateLayout
extends RefCounted
## The Gate station's regions at 1920 x 1080 (docs/reference/layout.json, interface-reference.md
## sections 5 and 11): the hall fills the screen, the main key stands on the Ring with the
## Shutter and Ignore discs beside it, the team is bottom left, the destinations bottom right
## and the mission sheet over them. A wider window keeps the key centred, the team left and the
## rest right.
## Bible: docs/content/interface-reference.md sections 5 and 11

## Design width, in pixels.
const WIDTH: float = 1920.0
## The Gate station's regions as x, y, w, h.
const REGIONS: Dictionary[StringName, Rect2] = {
	&"ring_gate_dial": Rect2(835, 798, 250, 76),
	&"ring_gate_shutter": Rect2(767, 808, 56, 56),
	&"ring_gate_ignore": Rect2(1097, 808, 56, 56),
	&"ring_gate_team": Rect2(24, 926, 392, 138),
	&"ring_gate_where": Rect2(1236, 826, 668, 238),
	&"ring_gate_sheet": Rect2(1568, 190, 336, 620),
}
const _CENTRED: Array[StringName] = [&"ring_gate_dial", &"ring_gate_shutter", &"ring_gate_ignore"]


## Region [param id] in a window [param width] wide.
static func region(id: StringName, width: float) -> Rect2:
	var rect: Rect2 = REGIONS[id]
	var extra: float = maxf(0.0, width - WIDTH)
	if id in _CENTRED:
		rect.position.x += extra * 0.5
	elif id != &"ring_gate_team":
		rect.position.x += extra
	return rect


## Puts [param control] on region [param id] in a window [param width] wide.
static func put(control: Control, id: StringName, width: float) -> void:
	var rect: Rect2 = region(id, width)
	control.custom_minimum_size = Vector2.ZERO
	control.position = rect.position
	control.size = rect.size
