class_name WalkSystem
extends SimSystem
## Moves every person on base along BasePaths, one tick at a time (M16-04). A person is
## AT_ROOM, WALKING or AWAY (PersonState.WalkState). Assigned people walk to their room (purpose
## WORK); unassigned people walk to the nearest Quarters (REST); lent people and expedition
## members are AWAY. People with no saved position are placed by WalkRules.default_cell(); hires
## are put at the entrance by HireCommand. Speeds: WalkRules.cells_per_tick() and PathStepper.
## Paths are not saved: they are found again, from where each person stands, on load and when
## WalkRules.base_key() changes (the simulation's own change detection, so no EventBus). A person
## with no path waits and retries each hour. Soldiers who have arrived at their Security Post
## follow their squad's position (they are never shifted).
## M16-06: ShiftRules decide the shifts. At night off-shift people, and unassigned people, REST in
## the nearest Quarters with a free bed (in place when there is none); by day each worker AT_ROOM
## rolls once an hour on the `walk` stream (balance break_chance_per_hour) for a DRIFT break to
## another room or corridor cell, stays break_min_ticks to break_max_ticks and walks back.
## Bible: docs/content/base-3d.md sections 6, 7 and 9

## The random stream of breaks.
const STREAM: StringName = &"walk"

# Memory only: each walker's path (index 0 is where the walk was found), the base key it was
# found at, and the soldiers following their squad.
var _paths: Dictionary[StringName, PackedVector3Array] = {}
var _key: int = -1
var _base_id: int = 0
var _following: Dictionary[StringName, bool] = {}


## Returns the system id, &"walk".
func get_id() -> StringName:
	return &"walk"


## Moves every person one tick.
func tick(state: GameState) -> void:
	if state.staff.people.is_empty():
		return
	_watch_base(state)
	var away_ids: Array[StringName] = state.expeditions.away_ids()
	var squads: Dictionary[StringName, Vector3i] = _squad_cells(state)
	for person: PersonState in state.staff.people:
		if WalkRules.is_away(state, person, away_ids):
			_leave(person)
		elif _stand(state, person):
			if not _follow(state, person, squads):
				_head(state, person)
				_walk(state, person)


# Finds every path again when the base changed since the last tick.
func _watch_base(state: GameState) -> void:
	var key: int = WalkRules.base_key(state)
	if key == _key and state.base.get_instance_id() == _base_id:
		return
	_key = key
	_base_id = state.base.get_instance_id()
	_paths.clear()
	for person: PersonState in state.staff.people:
		person.stay_ticks = 0


func _leave(person: PersonState) -> void:
	person.walk_state = PersonState.WalkState.AWAY
	_paths.erase(person.id)
	_following.erase(person.id)
	person.stay_ticks = 0


# Makes sure [param person] stands on a built room cell; false when the base has no place.
func _stand(state: GameState, person: PersonState) -> bool:
	var back: bool = person.walk_state == PersonState.WalkState.AWAY
	var placed: bool = person.has_position() and not back
	if placed and BasePaths.occupancy(state.base, state.room_defs).has(person.pos()):
		return true
	var at: Vector3i = (
		WalkRules.return_cell(state) if back else WalkRules.default_cell(state, person)
	)
	if at.z == PersonState.NO_LEVEL:
		return false
	person.place(at)
	_arrive(person)
	return true


# Soldiers at their post follow its squad. True when [param person] did.
func _follow(
	state: GameState, person: PersonState, squads: Dictionary[StringName, Vector3i]
) -> bool:
	if not squads.has(person.id) or person.walk_state == PersonState.WalkState.WALKING:
		_following.erase(person.id)
		return false
	var cells: Dictionary[Vector3i, RoomState] = BasePaths.occupancy(state.base, state.room_defs)
	var room: RoomState = cells.get(person.pos())
	var at_post: bool = room != null and room.id == person.room_id
	if not (_following.has(person.id) or at_post):
		return false
	_following[person.id] = true
	person.place(squads[person.id])
	return true


# The cell of the squad each member of a squad belongs to.
func _squad_cells(state: GameState) -> Dictionary[StringName, Vector3i]:
	var found: Dictionary[StringName, Vector3i] = {}
	for squad: SquadState in state.security.squads:
		for person_id: StringName in SquadRules.members(state, squad.post_room):
			found[person_id] = squad.pos
	return found


# Decides where [param person] should be, and starts, keeps or ends the walk.
func _head(state: GameState, person: PersonState) -> void:
	var walking: bool = person.walk_state == PersonState.WalkState.WALKING
	if walking and person.purpose == PersonState.Purpose.DRIFT:
		return
	if not walking and person.stay_ticks > 0:
		person.stay_ticks -= 1
		return
	if not walking and _start_break(state, person):
		return
	var wanted: Vector3i = _wanted(state, person)
	if wanted.z == PersonState.NO_LEVEL:
		_arrive(person)
		person.stay_ticks = WalkRules.RETRY_TICKS
		return
	if wanted == person.pos():
		_arrive(person)
		person.purpose = _purpose_of(state, person)
		return
	if walking and wanted == person.dest_pos():
		return
	person.dest = Vector2i(wanted.x, wanted.y)
	person.dest_level = wanted.z
	person.purpose = _purpose_of(state, person)
	person.walk_state = PersonState.WalkState.WALKING
	person.stay_ticks = 0
	_paths.erase(person.id)


func _purpose_of(state: GameState, person: PersonState) -> PersonState.Purpose:
	var rests: bool = ShiftRules.resting(state, person)
	return PersonState.Purpose.REST if rests else PersonState.Purpose.WORK


# The cell [param person] should be heading for: their room's first cell when working, else a
# bed (see ShiftRules.bed_cell); their own cell when already there; NO_CELL when the person
# works in a room with no place to stand (never, once placed).
func _wanted(state: GameState, person: PersonState) -> Vector3i:
	var here: RoomState = ShiftRules.room_at(state, person)
	var room: RoomState = state.base.find_room(person.room_id)
	var working: bool = not ShiftRules.resting(state, person)
	if working and room != null and room.is_built():
		return person.pos() if here == room else WalkRules.first_cell(state, room)
	if here != null and here.def_id == WalkRules.QUARTERS_DEF:
		return person.pos()
	return ShiftRules.bed_cell(state, person)


# Once an hour, rolls the break chance for a worker who may take one (ShiftRules.may_break) and
# sends them on a DRIFT walk. True when the person set off.
func _start_break(state: GameState, person: PersonState) -> bool:
	if not ShiftRules.is_roll_tick(state) or not ShiftRules.may_break(state, person):
		return false
	var rng: RandomNumberGenerator = state.random.stream(STREAM)
	if rng.randf() >= state.balance.break_chance_per_hour:
		return false
	var targets: Array[Vector3i] = ShiftRules.break_targets(state, person)
	if targets.is_empty():
		return false
	var goal: Vector3i = targets[rng.randi_range(0, targets.size() - 1)]
	person.dest = Vector2i(goal.x, goal.y)
	person.dest_level = goal.z
	person.purpose = PersonState.Purpose.DRIFT
	person.walk_state = PersonState.WalkState.WALKING
	person.stay_ticks = 0
	_paths.erase(person.id)
	return true


# A break ends on arrival with a stay of break_min_ticks to break_max_ticks.
func _arrive_break(state: GameState, person: PersonState) -> void:
	var rng: RandomNumberGenerator = state.random.stream(STREAM)
	person.stay_ticks = rng.randi_range(
		state.balance.break_min_ticks, state.balance.break_max_ticks
	)


func _walk(state: GameState, person: PersonState) -> void:
	if person.walk_state != PersonState.WalkState.WALKING:
		return
	if person.stay_ticks > 0:
		person.stay_ticks -= 1
		return
	var path: PackedVector3Array = _path_of(state, person)
	if path.size() < 2:
		_paths.erase(person.id)
		if person.purpose == PersonState.Purpose.DRIFT:
			_arrive(person)
			return
		person.stay_ticks = WalkRules.RETRY_TICKS
		return
	var budget: int = WalkRules.cells_per_tick(state, person)
	var reached: int = PathStepper.advance(
		path, person.path_index, budget, WalkRules.level_cost(state, person)
	)
	person.path_index = reached
	person.place(PathStepper.cell_at(path, reached))
	if person.pos() == person.dest_pos():
		_arrive(person)
		if person.purpose == PersonState.Purpose.DRIFT:
			_arrive_break(state, person)


# The cached path, or one found from where the person stands (path_index back to 0).
func _path_of(state: GameState, person: PersonState) -> PackedVector3Array:
	if _paths.has(person.id):
		return _paths[person.id]
	var path: PackedVector3Array = BasePaths.find(
		state.base, person.pos(), person.dest_pos(), state.room_defs
	)
	person.path_index = 0
	if path.size() >= 2:
		_paths[person.id] = path
	return path


func _arrive(person: PersonState) -> void:
	person.walk_state = PersonState.WalkState.AT_ROOM
	person.path_index = 0
	_paths.erase(person.id)
