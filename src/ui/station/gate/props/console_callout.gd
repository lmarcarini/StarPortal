class_name ConsoleCallout
extends RefCounted
## The label that floats over a control of the portal console while the pointer is on it or it has
## focus: its name, and what a click does or why it does nothing. The panel itself carries no words
## (owner, 2026-12-26).
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

const _BACK: Color = Color(0.05, 0.06, 0.07, 0.92)
const _PAD: float = 16.0
const _HEIGHT: float = 64.0
## The gap between the label and the control, and the least from the view's sides.
const _GAP: float = 18.0
const _EDGE: float = 12.0


## Draws the label over [param item] (its own rect; its parent is the whole view) with [param title]
## and [param line], in [param ink] at [param show] (0 to 1).
static func draw(item: Control, title: String, line: String, ink: Color, show: float) -> void:
	if show <= 0.0:
		return
	var heading: String = title.to_upper()
	var big: RefText = RefText.make(RefText.LABEL, 24, Color(RefPaint.TEXT, show))
	var small: RefText = RefText.make(RefText.LABEL_MEDIUM, 19, Color(ink, show))
	var box: Rect2 = place(item, maxf(big.width(heading), small.width(line)) + _PAD * 2.0)
	var stem: float = clampf(item.size.x * 0.5, box.position.x + 8.0, box.end.x - 8.0)
	item.draw_line(Vector2(stem, box.end.y), Vector2(stem, 0), Color(ink, 0.7 * show), 2.0)
	item.draw_colored_polygon(RefPaint.rounded(box, 6.0), Color(_BACK, _BACK.a * show))
	big.draw(item, box.position + Vector2(_PAD, 21), heading, "lm")
	small.draw(item, box.position + Vector2(_PAD, 45), line, "lm")


## Where a label [param width] wide goes over [param item], in its own coordinates: centred, but
## never past the sides of the view.
static func place(item: Control, width: float) -> Rect2:
	var view: Control = item.get_parent() as Control
	var room: float = item.size.x if view == null else view.size.x
	var left: float = item.position.x + (item.size.x - width) * 0.5
	left = clampf(left, _EDGE, maxf(room - _EDGE - width, _EDGE)) - item.position.x
	return Rect2(left, -_GAP - _HEIGHT, width, _HEIGHT)
