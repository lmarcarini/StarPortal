class_name DressingRules
extends RefCounted
## Turns a room's Dressing into world positions (pure, no Nodes): each prop's Transform3D, grouped
## by piece, and each work spot, both turned with the room (a rotated room is a quarter turn
## clockwise seen from above, so its width and height swap as in BaseRules.footprint).
## Design: docs/content/base-3d.md section 3
##
## World frame as BaseKit: cell (x, y) is centred at (x * 3, 0, y * 3). Only rooms that are built
## are dressed.


## The footprint's top-left corner in world metres (the corner of its first cell).
static func corner(room: RoomState) -> Vector3:
	var half: float = BaseKit.CELL_M * 0.5
	return Vector3(
		room.origin.x * BaseKit.CELL_M - half, 0.0, room.origin.y * BaseKit.CELL_M - half
	)


## The world transform of every prop of [param dressing] on [param room], piece name ->
## Array[Transform3D]. Empty when the room is not built. A prop with an artefact slot is placed
## only when [param held] (artefacts the room holds) is above it; -1 places every prop.
static func place(
	room: RoomState, def: RoomDef, dressing: Dressing, held: int = -1
) -> Dictionary[StringName, Array]:
	var out: Dictionary[StringName, Array] = {}
	if room == null or def == null or dressing == null or not room.is_built():
		return out
	for prop: Dressing.Prop in dressing.props:
		if held >= 0 and prop.slot >= held:
			continue
		var at: Vector3 = to_world(room, def, prop.cell, prop.at)
		at.y = prop.y
		var basis: Basis = Basis(Vector3.UP, world_yaw(room, prop.yaw))
		var xf := Transform3D(basis * Basis.from_scale(prop.scale), at)
		if not out.has(prop.piece):
			var list: Array[Transform3D] = []
			out[prop.piece] = list
		out[prop.piece].append(xf)
	return out


## The work spots of [param room], in the dressing's order: {"position": Vector3 on the floor,
## "yaw": radians (as the dressing: 0 faces south), "cell": the world cell it is in, "seated":
## true on a chair}. Empty when the room is not built.
static func spots(room: RoomState, def: RoomDef, dressing: Dressing) -> Array[Dictionary]:
	if dressing == null:
		return [] as Array[Dictionary]
	return _in_world(room, def, dressing.spots)


## The rest spots of [param room] (bunk edges, benches), as spots(); empty when not built.
static func rest_spots(room: RoomState, def: RoomDef, dressing: Dressing) -> Array[Dictionary]:
	if dressing == null:
		return [] as Array[Dictionary]
	return _in_world(room, def, dressing.rest_spots)


static func _in_world(
	room: RoomState, def: RoomDef, list: Array[Dressing.Spot]
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if room == null or def == null or not room.is_built():
		return out
	for spot: Dressing.Spot in list:
		var at: Vector3 = to_world(room, def, spot.cell, spot.at)
		(
			out
			. append(
				{
					"position": at,
					"yaw": world_yaw(room, spot.yaw),
					"cell": world_cell(room, at),
					"seated": spot.seated,
				}
			)
		)
	return out


## The world point of an unrotated-footprint [param cell] plus [param offset] (metres from its
## centre), for [param room] turned or not.
static func to_world(room: RoomState, def: RoomDef, cell: Vector2i, offset: Vector2) -> Vector3:
	var u: float = (cell.x + 0.5) * BaseKit.CELL_M + offset.x
	var v: float = (cell.y + 0.5) * BaseKit.CELL_M + offset.y
	if room.rotated:
		var h: float = def.size_cells.y * BaseKit.CELL_M
		var turned: float = u
		u = h - v
		v = turned
	return corner(room) + Vector3(u, 0.0, v)


## A yaw of the dressing turned with the room: a quarter turn clockwise seen from above is -90
## degrees about Y.
static func world_yaw(room: RoomState, yaw: float) -> float:
	return yaw - PI * 0.5 if room.rotated else yaw


## The world cell a floor point is in.
static func world_cell(_room: RoomState, point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x / BaseKit.CELL_M), roundi(point.z / BaseKit.CELL_M))


## Artefacts housed in [param room] (its uid is the number of its id), at most the def's slots.
static func held(artefacts: ArtefactsState, room: RoomState, def: RoomDef) -> int:
	if artefacts == null or def == null:
		return 0
	var uid: int = ArtefactRules.room_uid_of(room.id)
	var count: int = 0
	for record: ArtefactRecord in artefacts.items:
		if record.room_uid == uid and uid >= 0:
			count += 1
	return mini(count, def.artefact_slots)


## The footprint of a transformed box on the floor plane (x, z in metres), for overlap checks.
static func floor_rect(xf: Transform3D, bounds: AABB) -> Rect2:
	var box: AABB = xf * bounds
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
