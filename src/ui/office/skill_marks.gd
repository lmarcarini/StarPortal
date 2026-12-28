class_name SkillMarks
extends RefCounted
## A person's skill as a row of diamonds, filled up to their level. Pure drawing.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Diamonds in a row.
const MOST: int = PersonState.MAX_SKILL
## From one diamond's middle to the next, in half widths.
const PITCH: float = 2.1


## Draws [param skill] on [param item]: the first diamond's left corner is at [param at], each is
## [param half] wide from its middle.
static func draw(item: CanvasItem, at: Vector2, skill: int, half: float, ink: Color) -> void:
	for i: int in MOST:
		var middle: Vector2 = at + Vector2(half + i * half * PITCH, 0)
		var points: PackedVector2Array = [
			middle + Vector2(0, -half),
			middle + Vector2(half, 0),
			middle + Vector2(0, half),
			middle + Vector2(-half, 0)
		]
		if i < skill:
			item.draw_colored_polygon(points, ink)
		points.append(points[0])
		item.draw_polyline(points, ink, 1.8, true)


## How wide the row is.
static func width(half: float) -> float:
	return half * (2.0 + PITCH * (MOST - 1))
