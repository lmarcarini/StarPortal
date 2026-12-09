class_name TokenWalker
extends RefCounted
## Moves staff tokens along their walking paths, frame by frame. Presentation only: the
## simulation has already assigned the person. Walk speed is in cells a second: a base value
## times a factor that rises with the clock speed, capped. Paused, tokens stop. A token with
## no path fades out and in at its new place. Leaving tokens vanish at the end of their walk.
## M16-07: tokens of people the simulation has placed are drawn where it puts them, moved between
## ticks: [method observe] keeps each person's previous and current cell (once a tick), and
## [method follow] puts the token between them by the clock's tick fraction, along the path
## between the two cells (never straight across a wall) and on its level. Tokens sharing a cell
## are spread over it. Only dismissed people still walk out by [method leave].
## Bible: docs/content/interface-pass.md section 5 (Staff walk); docs/content/base-3d.md section 4

## Base walk speed, in cells a second at 1x.
const CELLS_PER_SECOND: float = 3.0
## Speed factor per clock speed (SimClock.SPEEDS order), capped.
const SPEED_FACTORS: Array[float] = [0.75, 1.0, 1.6, 2.5]
## Seconds a fade out (and the fade in after it) lasts.
const FADE_SECONDS: float = 0.35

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

## Remaining path per person id: Vector3 points in plan pixels x, y and the level in z.
var _paths: Dictionary[StringName, PackedVector3Array] = {}
var _fading: Dictionary[StringName, float] = {}
var _leaving: Dictionary[StringName, StaffToken] = {}
var _route: Dictionary[StringName, PackedVector3Array] = {}
var _current: Dictionary[StringName, Vector3i] = {}
var _spread: Dictionary[StringName, Vector2] = {}
var _spread_before: Dictionary[StringName, Vector2] = {}
var _seen: Dictionary[StringName, int] = {}


## Starts [param token] along [param path] (cell centres with levels, from BasePaths). An
## empty path fades the token to its home instead.
func walk(token: StaffToken, path: PackedVector3Array) -> void:
	_fading.erase(token.person_id)
	if path.is_empty():
		_paths.erase(token.person_id)
		_fading[token.person_id] = 0.0
		return
	var pixels := PackedVector3Array()
	for point: Vector3 in path:
		pixels.append(
			Vector3(point.x * BasePlanPainter.CELL, point.y * BasePlanPainter.CELL, point.z)
		)
	pixels.append(Vector3(token.home.x, token.home.y, path[path.size() - 1].z))
	_paths[token.person_id] = pixels


## Walks [param token] out along [param path], then drops it.
func leave(token: StaffToken, path: PackedVector3Array) -> void:
	_leaving[token.person_id] = token
	if path.is_empty():
		_paths.erase(token.person_id)
		_fading[token.person_id] = 0.0
		return
	token.home = Vector2(path[path.size() - 1].x, path[path.size() - 1].y) * BasePlanPainter.CELL
	walk(token, path)


## True while [param person_id] walks or fades.
func is_moving(person_id: StringName) -> bool:
	return _paths.has(person_id) or _fading.has(person_id)


## The tokens walking out, still drawn.
func leaving() -> Array[StaffToken]:
	return _leaving.values()


## The opacity of [param person_id]'s token: 1 except while fading.
func alpha_of(person_id: StringName) -> float:
	if not _fading.has(person_id):
		return 1.0
	var t: float = _fading[person_id] / FADE_SECONDS
	return absf(1.0 - t)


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
			_forget(id)
			continue
		var at: Vector3i = person.pos()
		var index: int = here.get(at, 0)
		here[at] = index + 1
		fresh[id] = SHARE_SPOTS[mini(index, SHARE_SPOTS.size() - 1)] * BasePlanPainter.CELL
		if _seen.get(id, -1) == state.clock.tick and _current.get(id) == at:
			continue
		var before: Vector3i = _current.get(id, at)
		_seen[id] = state.clock.tick
		_current[id] = at
		_spread_before[id] = _spread.get(id, fresh[id])
		_route[id] = _route_between(state, before, at)
	_spread = fresh


## Puts every token of a placed person between their previous and current cell, [param fraction]
## (0 to 1) of the way along; returns true when any token is between two cells.
func follow(tokens: Dictionary[StringName, StaffToken], fraction: float) -> bool:
	var moving: bool = false
	for id: StringName in _route.keys():
		var token: StaffToken = tokens.get(id)
		var route: PackedVector3Array = _route[id]
		if token == null or route.is_empty() or _fading.has(id):
			continue
		var steps: int = route.size() - 1
		var along: float = clampf(fraction, 0.0, 1.0) * steps
		var index: int = mini(floori(along), maxi(steps - 1, 0))
		var from: Vector3 = route[index]
		var to: Vector3 = route[mini(index + 1, steps)]
		var local: float = along - index
		var cell: Vector2 = Vector2(from.x, from.y).lerp(Vector2(to.x, to.y), local)
		var from_offset: Vector2 = _spread_before.get(id, Vector2.ZERO)
		var to_offset: Vector2 = _spread.get(id, Vector2.ZERO)
		var offset: Vector2 = from_offset.lerp(to_offset, clampf(fraction, 0.0, 1.0))
		token.position = (cell + Vector2(0.5, 0.5)) * BasePlanPainter.CELL + offset
		token.level = int(from.z if local < 0.5 else to.z)
		moving = moving or (steps > 0 and fraction < 1.0)
	return moving


## True when the simulation places [param person_id]'s token.
func is_placed(person_id: StringName) -> bool:
	return _current.has(person_id)


## True when [param person_id] is between two cells (or walking out or fading).
func is_stepping(person_id: StringName) -> bool:
	var route: PackedVector3Array = _route.get(person_id, PackedVector3Array())
	return is_moving(person_id) or route.size() > 1


## Forgets every observed cell (a load, a tab or level change); the next observe starts there.
func reset() -> void:
	_route.clear()
	_current.clear()
	_spread.clear()
	_spread_before.clear()
	_seen.clear()


func _forget(id: StringName) -> void:
	_route.erase(id)
	_current.erase(id)
	_spread.erase(id)
	_spread_before.erase(id)
	_seen.erase(id)


# The cells from [param from] to [param to] along the base's paths: just [to] when they are the
# same, or when there is no short path.
func _route_between(state: GameState, from: Vector3i, to: Vector3i) -> PackedVector3Array:
	if from == to:
		return PackedVector3Array([Vector3(to)])
	var path: PackedVector3Array = BasePaths.find(state.base, from, to, state.room_defs)
	if path.size() < 2 or path.size() > MAX_ROUTE:
		return PackedVector3Array([Vector3(to)])
	return path


## Puts every token at its home and drops every walk, fade and leaver.
func snap_all(tokens: Array[StaffToken]) -> void:
	reset()
	for token: StaffToken in tokens:
		token.position = token.home
	_paths.clear()
	_fading.clear()
	_leaving.clear()


## Moves every walking token by [param delta] seconds at clock speed [param speed_index];
## nothing moves while [param paused]. Returns true when anything moved.
func step(
	tokens: Dictionary[StringName, StaffToken], delta: float, speed_index: int, paused: bool
) -> bool:
	if paused or (_paths.is_empty() and _fading.is_empty()):
		return false
	var factor: float = SPEED_FACTORS[clampi(speed_index, 0, SPEED_FACTORS.size() - 1)]
	var budget: float = CELLS_PER_SECOND * factor * BasePlanPainter.CELL * delta
	for id: StringName in _paths.keys():
		var token: StaffToken = tokens.get(id, _leaving.get(id))
		if token == null:
			_paths.erase(id)
			continue
		_advance(token, budget)
	_step_fades(tokens, delta)
	return true


func _advance(token: StaffToken, budget: float) -> void:
	var path: PackedVector3Array = _paths[token.person_id]
	var left: float = budget
	while left > 0.0 and not path.is_empty():
		var target := Vector2(path[0].x, path[0].y)
		token.level = int(path[0].z)
		var gap: float = token.position.distance_to(target)
		if gap <= left:
			token.position = target
			left -= gap
			path.remove_at(0)
		else:
			token.position = token.position.move_toward(target, left)
			left = 0.0
	if path.is_empty():
		_paths.erase(token.person_id)
		_leaving.erase(token.person_id)
	else:
		_paths[token.person_id] = path


func _step_fades(tokens: Dictionary[StringName, StaffToken], delta: float) -> void:
	for id: StringName in _fading.keys():
		var t: float = _fading[id] + delta
		var token: StaffToken = tokens.get(id, _leaving.get(id))
		if token != null and t >= FADE_SECONDS and _fading[id] < FADE_SECONDS:
			token.position = token.home
			if _leaving.has(id):
				_leaving.erase(id)
				_fading.erase(id)
				continue
		if t >= FADE_SECONDS * 2.0:
			_fading.erase(id)
		else:
			_fading[id] = t
