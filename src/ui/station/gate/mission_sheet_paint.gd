class_name MissionSheetPaint
extends RefCounted
## The mission sheet's printed parts (M9-05, docs/content/m9-expeditions-first.md section 5):
## the purpose stamp (a rubber stamp in the purpose colour, tilted, with its icon, its name and
## the days) and the brass LEADER plate with its chevron under the leader's place. Pure drawing.
## Bible: docs/content/m9-expeditions-first.md section 5; interface-reference.md section 3

## Tilt of the stamp, in radians.
const STAMP_TILT: float = -0.035
## Brass of the leader plate: top, bottom, and its dark edge and engraving.
const BRASS_TOP: Color = Color8(214, 176, 92)
const BRASS_BOTTOM: Color = Color8(158, 118, 48)
const BRASS_EDGE: Color = Color8(84, 60, 22)


## Draws the stamp of [param purpose] in [param rect] on [param item], scaled by
## [param scale] about its centre (the re-stamp thump): [param words] are its name and, when
## given and not empty, the days.
static func stamp(
	item: CanvasItem, rect: Rect2, purpose: int, words: PackedStringArray, scale: float = 1.0
) -> void:
	var ink: Color = PurposeLook.colour(purpose)
	var centre: Vector2 = rect.get_center()
	item.draw_set_transform(centre, STAMP_TILT, Vector2(scale, scale))
	var box: Rect2 = Rect2(-rect.size * 0.5, rect.size)
	var faded: Color = Color(ink, 0.85)
	item.draw_rect(box, faded, false, 3.0)
	item.draw_rect(box.grow(-5.0), Color(ink, 0.55), false, 1.0)
	var icon_box: Rect2 = Rect2(box.position + Vector2(10, 7), Vector2(32, 32))
	HardwareIcons.draw(item, PurposeLook.icon(purpose), icon_box, faded)
	var room: float = box.size.x - 52.0 - 12.0
	if words.size() > 1 and not words[1].is_empty():
		var days: RefText = RefText.make(RefText.MONO_BOLD, 18, faded)
		days.draw(item, Vector2(box.end.x - 12, 0.0), words[1], "rm")
		room -= days.width(words[1]) + 12.0
	var name_text: RefText = fitted(RefText.LABEL, 26, faded, 2.0, words[0], room)
	name_text.draw(item, Vector2(box.position.x + 52, 0.0), words[0], "lm")
	item.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A style of [param base] in [param ink] tracked by [param spacing], at [param px] pixels or
## smaller (down to 60%) so that [param text] fits [param room] pixels.
static func fitted(
	base: Font, px: int, ink: Color, spacing: float, text: String, room: float
) -> RefText:
	var style: RefText = RefText.make(base, px, ink, spacing)
	var smallest: int = int(px * 0.6)
	while style.size > smallest and style.width(text) > room:
		style = RefText.make(base, style.size - 1, ink, spacing)
	return style


## Draws the brass LEADER plate in [param rect] on [param item] with [param label].
static func leader_plate(item: CanvasItem, rect: Rect2, label: String) -> void:
	item.draw_rect(rect.grow(1.0), BRASS_EDGE)
	RefPaint.gradient(item, rect, 2.0, [BRASS_TOP, BRASS_BOTTOM])
	for x: float in [rect.position.x + 5.0, rect.end.x - 5.0]:
		item.draw_circle(Vector2(x, rect.get_center().y), 2.0, BRASS_EDGE)
	chevron(item, Vector2(rect.position.x + 18.0, rect.get_center().y), 6.0, BRASS_EDGE)
	var text: RefText = RefText.make(RefText.LABEL, 15, BRASS_EDGE, 2.0)
	text.draw(item, Vector2(rect.position.x + 30.0, rect.get_center().y), label, "lm")


## Draws a small brass tab with the chevron alone in [param rect] on [param item]: the leader's
## mark under a face where there is no room for the word (team card, debrief).
static func leader_tab(item: CanvasItem, rect: Rect2) -> void:
	item.draw_rect(rect.grow(1.0), BRASS_EDGE)
	RefPaint.gradient(item, rect, 1.0, [BRASS_TOP, BRASS_BOTTOM])
	chevron(item, rect.get_center(), minf(rect.size.y * 0.45, 6.0), BRASS_EDGE)


## Draws a double chevron (the leader's mark) centred on [param at], [param half] wide on each
## side, in [param ink] on [param item].
static func chevron(item: CanvasItem, at: Vector2, half: float, ink: Color) -> void:
	for dy: float in [-half * 0.45, half * 0.35]:
		var points: PackedVector2Array = [
			at + Vector2(-half, dy - half * 0.5),
			at + Vector2(0.0, dy + half * 0.3),
			at + Vector2(half, dy - half * 0.5),
		]
		item.draw_polyline(points, ink, 2.0, true)
