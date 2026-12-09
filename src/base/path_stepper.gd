class_name PathStepper
extends RefCounted
## Pure stepping along a BasePaths path, shared by squads and walking people (M4c section 3,
## base-3d.md section 6): a budget of cell steps per tick, where a step that changes level costs
## [param level_cost] (a lift or stairs takes a whole tick per level), and a move that does not
## fit the budget waits for the next tick unless it is the first step.
## Bible: docs/content/m4c-incursions.md section 3, docs/content/base-3d.md section 6


## The index in [param path] reached from [param start] by spending [param budget] (cells a
## tick); [param start] itself when the path has no further step. The first step is always
## taken, so a level change dearer than the whole budget still happens, alone, in one tick.
static func advance(path: PackedVector3Array, start: int, budget: int, level_cost: int) -> int:
	var reached: int = start
	var index: int = start + 1
	while index < path.size():
		var cost: int = level_cost if int(path[index].z) != int(path[index - 1].z) else 1
		if cost > budget and index > start + 1:
			break
		budget -= cost
		reached = index
		index += 1
		if budget <= 0:
			break
	return reached


## The cell (x, y, level) of point [param index] of [param path].
static func cell_at(path: PackedVector3Array, index: int) -> Vector3i:
	return Vector3i(int(path[index].x), int(path[index].y), int(path[index].z))
