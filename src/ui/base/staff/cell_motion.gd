class_name CellMotion
extends RefCounted
## Where the simulation has put each placed person, moved smoothly between ticks (M16-07),
## shared by the 2D plan's tokens (TokenWalker) and the 3D view's figures (BasePeople3D).
## [method observe] keeps each person's previous and current cell (once a tick) and the path
## between them (along corridors, never straight across a wall); [method sample] gives the
## place between them by the clock's tick fraction. People sharing a cell are spread over it.
## Pure: reads a GameState, never a Node.
## Bible: docs/content/base-3d.md section 4

## Longest walk between two ticks drawn along a path; a longer jump (a person put somewhere new)
## snaps.
const MAX_ROUTE: int = 8
## Offsets in a cell for people sharing it, in cell widths from its centre.
const SHARE_SPOTS: Array[Vector2] = [
	Vector2(0, 0),
	Vector2(-0.25, -0.25),
	Vector2(0.25, 0.25),
	Vector2(0.25, -0.25),
	Vector2(-0.25, 0.25),
	Vector2(0, -0.32),
	Vector2(0, 0.32),
	Vector2(-0.32, 0),
	Vector2(0.32, 0)
]

var _route: Dictionary[StringName, PackedVector3Array] = {}
var _current: Dictionary[StringName, Vector3i] = {}
var _spread: Dictionary[StringName, Vector2] = {}
var _spread_before: Dictionary[StringName, Vector2] = {}
var _seen: Dictionary[StringName, int] = {}


## Records where the simulation has put everyone placed on the base at the clock's tick: the cell
## each was in before it and the one now, and the path between them. Once a tick per person, so
## it may be called as often as needed. People off the base or not placed are forgotten.
func observe(state: GameState) -> void:
	var here: Dictionary[Vector3i, int] = {}
	var fresh: Dictionary[StringName, Vector2] = {}
	for person: PersonState in state.staff.people:
		var id: StringName = person.id
		var placed: bool = person.has_position() and person.walk_state != PersonState.WalkState.AWAY
		if not placed:
			forget(id)
			continue
		var at: Vector3i = person.pos()
		var index: int = here.get(at, 0)
		here[at] = index + 1
		fresh[id] = SHARE_SPOTS[mini(index, SHARE_SPOTS.size() - 1)]
		if _seen.get(id, -1) == state.clock.tick and _current.get(id) == at:
			continue
		var before: Vector3i = _current.get(id, at)
		_seen[id] = state.clock.tick
		_current[id] = at
		_spread_before[id] = _spread.get(id, fresh[id])
		_route[id] = _route_between(state, before, at)
	_spread = fresh


## The ids of the people placed now, in no set order.
func ids() -> Array:
	return _route.keys()


## True when the simulation places [param person_id].
func is_placed(person_id: StringName) -> bool:
	return _current.has(person_id)


## Cells the path of [param person_id] from the previous to the current cell steps through
## (0 when it stays in one cell or is not placed).
func steps_of(person_id: StringName) -> int:
	var route: PackedVector3Array = _route.get(person_id, PackedVector3Array())
	return maxi(route.size() - 1, 0)


## The position of [param person_id], [param fraction] (0 to 1) of the way from the previous to
## the current cell: x and y in cell units (cell (x, y) is [x, x + 1) by [y, y + 1), so its
## centre is at +0.5, plus the spread over a shared cell) and the level in z. Vector3.ZERO for
## a person not placed (see [method is_placed]).
func sample(person_id: StringName, fraction: float) -> Vector3:
	var route: PackedVector3Array = _route.get(person_id, PackedVector3Array())
	if route.is_empty():
		return Vector3.ZERO
	var t: float = clampf(fraction, 0.0, 1.0)
	var steps: int = route.size() - 1
	var along: float = t * steps
	var index: int = mini(floori(along), maxi(steps - 1, 0))
	var from: Vector3 = route[index]
	var to: Vector3 = route[mini(index + 1, steps)]
	var local: float = along - index
	var cell: Vector2 = Vector2(from.x, from.y).lerp(Vector2(to.x, to.y), local)
	var before: Vector2 = _spread_before.get(person_id, Vector2.ZERO)
	var after: Vector2 = _spread.get(person_id, Vector2.ZERO)
	var offset: Vector2 = before.lerp(after, t)
	cell += Vector2(0.5, 0.5) + offset
	return Vector3(cell.x, cell.y, from.z if local < 0.5 else to.z)


## Forgets every observed cell (a load, a tab or level change); the next observe starts there.
func reset() -> void:
	_route.clear()
	_current.clear()
	_spread.clear()
	_spread_before.clear()
	_seen.clear()


## Forgets [param person_id].
func forget(person_id: StringName) -> void:
	_route.erase(person_id)
	_current.erase(person_id)
	_spread.erase(person_id)
	_spread_before.erase(person_id)
	_seen.erase(person_id)


# The cells (indices, BasePaths gives their centres) from [param from] to [param to] along the
# base's paths: just [to] when they are the same, or when there is no short path.
func _route_between(state: GameState, from: Vector3i, to: Vector3i) -> PackedVector3Array:
	if from == to:
		return PackedVector3Array([Vector3(to)])
	var path: PackedVector3Array = BasePaths.find(state.base, from, to, state.room_defs)
	if path.size() < 2 or path.size() > MAX_ROUTE:
		return PackedVector3Array([Vector3(to)])
	for index: int in path.size():
		path[index] -= Vector3(0.5, 0.5, 0.0)
	return path
