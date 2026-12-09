class_name PlanTiles
extends RefCounted
## Screen geometry of the Base plan's cells (the tiles themselves are drawn by the 3D view).
## Bible: docs/content/interface-reference.md section 8


## The screen rect of [param cells] in [param plan], inset by [param inset].
static func rect_of(plan: BasePlan, cells: Rect2i, inset: float) -> Rect2:
	var cell: float = BasePlanPainter.CELL * plan.view.scale()
	var at: Vector2 = plan.view.offset + Vector2(cells.position) * cell
	return Rect2(at, Vector2(cells.size) * cell).grow(-inset)
