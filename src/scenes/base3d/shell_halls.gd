class_name ShellHalls
extends RefCounted
## The hall furniture of the 3D shell (pure): cable trays on the low walls of corridors, a shaft
## (platform and four posts) for every lift, and a ramp plus an upper landing for every stairs.
## Design: docs/content/base-3d.md section 3

## Tray height (top of a short wall) and how far it sits off the wall, metres.
const TRAY_Y: float = 0.75
const TRAY_OFF: float = 0.22
## Landing height of a stairs (top of the ramp), metres.
const LANDING_Y: float = 1.43
## Posts stand this far in from the corner of a lift's footprint.
const POST_INSET: float = 0.2


## A cable tray on the short wall between [param cell] (side [param side]) and [param beyond]
## when one of them is a corridor cell.
static func tray(
	plan: ShellPlan, cells: ShellCells, cell: Vector2i, side: int, beyond: Vector2i
) -> void:
	var mine: bool = cells.corridor.get(cell, false)
	var theirs: bool = cells.corridor.get(beyond, false)
	if not (mine or theirs) or cells.hall.get(beyond, false) and cells.hall.get(cell, false):
		return
	var wall: Transform3D = BaseKit.wall_transform(cell, side)
	var off: float = TRAY_OFF if mine else -TRAY_OFF
	plan.add(ShellPlan.CABLE_TRAY, Transform3D(wall.basis, wall * Vector3(off, TRAY_Y, 0.0)))


## Lift shafts and stairs of [param level].
static func links(plan: ShellPlan, base: BaseState, level: int, defs: Dictionary) -> void:
	for room: RoomState in base.rooms:
		var def: RoomDef = defs.get(room.def_id)
		if room.level != level or def == null or not room.is_built():
			continue
		if room.def_id == StartingBase.LIFT_DEF:
			_lift(plan, BaseRules.footprint(room, def))
		elif room.def_id == BaseRules.STAIRS_DEF:
			_stairs(plan, BaseRules.footprint(room, def))


static func _centre(area: Rect2i) -> Vector3:
	var mid: Vector2 = Vector2(area.position) + Vector2(area.size - Vector2i.ONE) * 0.5
	return Vector3(mid.x, 0.0, mid.y) * BaseKit.CELL_M


static func _lift(plan: ShellPlan, area: Rect2i) -> void:
	var at: Vector3 = _centre(area)
	var span: Vector3 = Vector3(area.size.x, 0.0, area.size.y) * BaseKit.CELL_M
	var plate := Vector3(span.x - 0.3, 1.0, span.z - 0.3)
	plan.add(ShellPlan.LIFT_PLATFORM, Transform3D(Basis.from_scale(plate), at))
	var reach: Vector3 = span * 0.5 - Vector3(POST_INSET, 0.0, POST_INSET) - Vector3(0.11, 0, 0.11)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var post: Vector3 = at + Vector3(reach.x * sx, 0.0, reach.z * sz)
			plan.add(ShellPlan.LIFT_POST, Transform3D(Basis.IDENTITY, post))


## A ramp (two kit stair pieces side by side) on the first cell of the footprint, climbing
## along its long axis towards +x or +y, and a landing on the other cells.
static func _stairs(plan: ShellPlan, area: Rect2i) -> void:
	var along_x: bool = area.size.x >= area.size.y
	var basis := Basis(Vector3.UP, PI * 0.5 if along_x else 0.0)
	var first: Vector3 = BaseKit.cell_center(area.position)
	for across: float in [-0.75, 0.75]:
		var start: Vector3 = first + basis * Vector3(across, 0.0, -BaseKit.CELL_M * 0.5)
		plan.add(BaseKit.STAIRS, Transform3D(basis, start))
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var cell := Vector2i(x, y)
			if cell == area.position:
				continue
			var top: Vector3 = BaseKit.cell_center(cell) + Vector3.UP * LANDING_Y
			var size := Vector3(BaseKit.CELL_M - 0.2, 1.0, BaseKit.CELL_M - 0.2)
			plan.add(ShellPlan.STAIR_LANDING, Transform3D(Basis.from_scale(size), top))
