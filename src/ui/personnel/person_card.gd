class_name PersonCard
extends Control
## A small steel card over a person in the 3D Base or the Gate hall (owner playtest 2026-12-09):
## PersonCardText's lines (name in amber, then role and skill, assignment, and what they are
## doing now). Hovering a figure shows it by the pointer; clicking the figure pins it there
## until a click elsewhere, so the person can be checked while time runs. Reads the state; it
## never changes it and never takes the mouse.
## Bible: docs/content/m26-staff-and-money.md section 6

## Pixels between the pointer and the card.
const GAP: Vector2 = Vector2(18, 18)
## Padding inside the card, and the height of one line.
const PAD: float = 12.0
const LINE_H: float = 24.0

var _person: StringName = &""
var _pinned: StringName = &""
var _lines: Array[String] = []
var _name := RefText.make(RefText.LABEL, 22, RefPaint.AMBER, 1.0)
var _body := RefText.make(RefText.LABEL_MEDIUM, 19, RefPaint.TEXT)


func _init() -> void:
	name = &"PersonCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20
	visible = false


## The person shown now, or &"".
func shown_person() -> StringName:
	return _person if visible else &""


## The pinned person, or &"".
func pinned() -> StringName:
	return _pinned


## A click at a figure of [param person_id] (&"" for a click on nothing): pins it, or unpins.
func click(person_id: StringName) -> void:
	_pinned = person_id


## Shows the card for the pinned person, else for [param hovered] (&"" hides it), from
## [param state], next to [param at] (the pointer or the pinned figure, in the parent's
## pixels), kept inside [param bounds].
func follow(state: GameState, hovered: StringName, at: Vector2, bounds: Rect2) -> void:
	if _pinned != &"" and state != null and state.staff.find_person(_pinned) == null:
		_pinned = &""
	var id: StringName = _pinned if _pinned != &"" else hovered
	_lines.clear()
	if id != &"":
		_lines = PersonCardText.lines(state, id)
	_person = id
	visible = not _lines.is_empty()
	if not visible:
		return
	var width: float = 0.0
	for index: int in _lines.size():
		var style: RefText = _name if index == 0 else _body
		width = maxf(width, style.width(_lines[index]))
	size = Vector2(width + PAD * 2.0, LINE_H * _lines.size() + PAD * 2.0)
	var spot: Vector2 = at + GAP
	if spot.x + size.x > bounds.end.x:
		spot.x = at.x - GAP.x - size.x
	if spot.y + size.y > bounds.end.y:
		spot.y = at.y - GAP.y - size.y
	position = spot.clamp(bounds.position, bounds.end - size)
	queue_redraw()


## The lines shown now.
func get_lines() -> Array[String]:
	return _lines


func _draw() -> void:
	RefPaint.steel_plate(self, Rect2(Vector2.ZERO, size), true, false)
	RefPaint.outline(
		self, Rect2(Vector2.ZERO, size), RefPaint.AMBER if _pinned != &"" else RefPaint.EDGE
	)
	for index: int in _lines.size():
		var style: RefText = _name if index == 0 else _body
		style.draw(self, Vector2(PAD, PAD + LINE_H * index), _lines[index])
