class_name RoomDoorEdges
extends RefCounted
## Finds the room-to-hall edge under a point of the [BasePlan] (M16-03): pure geometry over the
## plan's view and the base, for the DOOR tool.
## Bible: docs/content/base-3d.md section 5


## The edge nearest [param point] (plan control coordinates) between a room cell and a hall
## cell, as [Vector3i(room cell x, y, side), room id], or [] when the nearest edge is not one.
static func at(plan: BasePlan, state: GameState, point: Vector2) -> Array:
	var spot: Vector2 = (point - plan.view.offset) / plan.view.scale() / BasePlanPainter.CELL
	var cell := Vector2i(spot.floor())
	var local: Vector2 = spot - Vector2(cell)
	var gaps: Array[float] = [1.0 - local.x, local.x, 1.0 - local.y, local.y]
	var side: int = gaps.find(gaps.min())
	var beyond: Vector2i = cell + RoomDoorState.STEPS[side]
	for pair: Array in [[cell, side], [beyond, side ^ 1]]:
		var own: Vector2i = pair[0]
		var own_side: int = pair[1]
		var room: RoomState = state.base.find_room(plan.item_at(own))
		var out: Vector2i = own + RoomDoorState.STEPS[own_side]
		if room == null or RoomDoors.is_hall(room.def_id):
			continue
		var other: RoomState = state.base.find_room(plan.item_at(out))
		if other != null and RoomDoors.is_hall(other.def_id):
			return [Vector3i(own.x, own.y, own_side), room.id]
	return []
