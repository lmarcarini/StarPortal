class_name ShellDoors
extends RefCounted
## The doors of one level for the 3D shell (pure): a room door becomes a door frame in the wall
## edge it stands on (the wall is not drawn there), a corridor bulkhead a frame across its cell.
## A blast door or bulkhead has the heavy frame; a sealed one (blocking) also gets a closed slab
## lit red. A plain door, and a blast door still being built, is an open plain frame. Doors of
## rooms still under construction are not drawn (a site has no walls to cut).
## Design: docs/content/base-3d.md sections 3 and 5

## Kit side (0 N, 1 E, 2 S, 3 W) of each RoomDoorState side (RIGHT, LEFT, DOWN, UP).
const KIT_SIDE: Array[int] = [1, 3, 2, 0]


## The BaseKit side (0 N, 1 E, 2 S, 3 W) of a RoomDoorState side (0 RIGHT, 1 LEFT, 2 DOWN, 3 UP).
static func kit_side(room_side: int) -> int:
	return KIT_SIDE[clampi(room_side, 0, 3)]


## One record per door of [param level]: {"bulkhead", "cell", "side", "blast", "sealed",
## "key": the wall edge key (room doors; Vector3i.MAX for a bulkhead), "along_x": bulkhead axis}.
static func collect(base: BaseState, level: int, cells: ShellCells) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary[Vector3i, bool] = {}
	for room: RoomState in base.rooms:
		if room.level != level or not room.is_built():
			continue
		for door: RoomDoorState in room.doors:
			var side: int = kit_side(door.side)
			var key: Vector3i = ShellRules.edge_key(door.cell, side)
			if seen.has(key):
				continue
			seen[key] = true
			var blast: bool = door.kind == RoomDoorState.Kind.BLAST and door.build_ticks_left == 0
			out.append(_record(false, door.cell, side, blast, door.blocks(), key))
	for bulkhead: DoorState in base.doors:
		if bulkhead.level != level:
			continue
		var rec: Dictionary = _record(
			true, bulkhead.cell, 0, true, bulkhead.mode == DoorState.Mode.SEALED, Vector3i.MAX
		)
		rec["along_x"] = _along_x(cells, bulkhead.cell)
		out.append(rec)
	return out


## Adds the frames and slabs of [param records] to [param plan] (and the records to its doors).
static func place(plan: ShellPlan, records: Array[Dictionary]) -> void:
	for rec: Dictionary in records:
		var xf: Transform3D = transform_of(rec)
		var piece: StringName = BaseKit.DOOR_FRAME_BLAST if rec["blast"] else BaseKit.DOOR_FRAME
		plan.add(piece, xf)
		if rec["sealed"]:
			plan.add(ShellPlan.DOOR_SLAB, xf)
		var info: Dictionary = rec.duplicate()
		info["piece"] = piece
		plan.doors.append(info)


## Where the frame of a door record stands.
static func transform_of(rec: Dictionary) -> Transform3D:
	var cell: Vector2i = rec["cell"]
	if not rec["bulkhead"]:
		var side: int = rec["side"]
		return BaseKit.door_transform(cell, side)
	# Across the corridor: the frame an east-west corridor needs is the one of a west edge.
	var xf: Transform3D = BaseKit.door_transform(cell, 3 if rec["along_x"] else 0)
	return Transform3D(xf.basis, BaseKit.cell_center(cell))


static func _record(
	bulkhead: bool, cell: Vector2i, side: int, blast: bool, sealed: bool, key: Vector3i
) -> Dictionary:
	return {
		"bulkhead": bulkhead,
		"cell": cell,
		"side": side,
		"blast": blast,
		"sealed": sealed,
		"key": key,
		"along_x": false,
	}


## True when the corridor runs east-west through [param cell] (hall to the east or west).
static func _along_x(cells: ShellCells, cell: Vector2i) -> bool:
	return (
		cells.hall.get(cell + Vector2i.LEFT, false) or cells.hall.get(cell + Vector2i.RIGHT, false)
	)
