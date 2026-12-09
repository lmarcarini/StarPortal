class_name RoomDoorPainter
extends RefCounted
## Draws the doors of rooms on the 2D plan (M16-03), in plan pixels (the caller sets the canvas
## transform). A door is a gap on the edge it stands on, with a frame (two jambs) at the gap's
## ends. A plain door has light jambs; a blast door heavy ones; a sealed blast door is shut with
## a red bar and a cross; a blast door being built has dashed jambs.
## Bible: docs/content/base-3d.md section 5

## Share of the edge the gap takes.
const GAP: float = 0.6
const _PLAIN_WIDTH: float = 1.4
const _BLAST_WIDTH: float = 3.0


## Draws every door of the rooms of [param base] on [param level].
static func draw_level(canvas: CanvasItem, base: BaseState, level: int) -> void:
	for room: RoomState in BaseRules.rooms_on_level(base, level):
		for door: RoomDoorState in room.doors:
			draw_door(canvas, door)


## Draws [param door] on its edge.
static func draw_door(canvas: CanvasItem, door: RoomDoorState) -> void:
	var cell := Rect2(Vector2(door.cell) * BasePlanPainter.CELL, Vector2.ONE * BasePlanPainter.CELL)
	var edge: Array[Vector2] = edge_points(cell, door.side)
	var span: Vector2 = edge[1] - edge[0]
	var from: Vector2 = edge[0] + span * (0.5 - GAP * 0.5)
	var to: Vector2 = edge[0] + span * (0.5 + GAP * 0.5)
	var across: Vector2 = Vector2(-span.y, span.x).normalized() * (BasePlanPainter.CELL * 0.12)
	var blast: bool = door.kind == RoomDoorState.Kind.BLAST
	var width: float = _BLAST_WIDTH if blast else _PLAIN_WIDTH
	var ink: Color = UiPalette.TEXT if door.build_ticks_left == 0 else UiPalette.TEXT_DIM
	if door.blocks():
		canvas.draw_line(from, to, UiPalette.ALARM, width + 1.0)
		canvas.draw_line(from - across, to + across, UiPalette.ALARM, 1.0)
		canvas.draw_line(from + across, to - across, UiPalette.ALARM, 1.0)
	for end: Vector2 in [from, to]:
		if blast and door.build_ticks_left > 0:
			canvas.draw_dashed_line(end - across, end + across, ink, width, 2.0)
		else:
			canvas.draw_line(end - across, end + across, ink, width)


## The two ends of the edge of [param cell] on [param side] (0..3, RoomDoorState.STEPS order).
static func edge_points(cell: Rect2, side: int) -> Array[Vector2]:
	var top_left: Vector2 = cell.position
	var top_right := Vector2(cell.end.x, cell.position.y)
	var bottom_left := Vector2(cell.position.x, cell.end.y)
	match side:
		0:
			return [top_right, cell.end]
		1:
			return [top_left, bottom_left]
		2:
			return [bottom_left, cell.end]
	return [top_left, top_right]
