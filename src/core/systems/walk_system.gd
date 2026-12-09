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
## follow their squad's position. Uses no randomness yet (the `walk` stream is for DRIFT).
## Bible: docs/content/base-3d.md sections 6 and 9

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
	if not walking and person.stay_ticks > 0:
		person.stay_ticks -= 1
		return
	var wanted: Vector3i = _wanted(state, person)
	if wanted.z == PersonState.NO_LEVEL:
		_arrive(person)
		person.stay_ticks = WalkRules.RETRY_TICKS
		return
	if wanted == person.pos():
		_arrive(person)
		return
	if walking and wanted == person.dest_pos():
		return
	person.dest = Vector2i(wanted.x, wanted.y)
	person.dest_level = wanted.z
	person.purpose = _purpose_of(person)
	person.walk_state = PersonState.WalkState.WALKING
	person.stay_ticks = 0
	_paths.erase(person.id)


func _purpose_of(person: PersonState) -> PersonState.Purpose:
	return PersonState.Purpose.WORK if person.is_assigned() else PersonState.Purpose.REST


# The cell [param person] should be heading for: their room's first cell, or a Quarters; their
# own cell when already inside the right room; NO_CELL when there is nowhere to go.
func _wanted(state: GameState, person: PersonState) -> Vector3i:
	var cells: Dictionary[Vector3i, RoomState] = BasePaths.occupancy(state.base, state.room_defs)
	var here: RoomState = cells.get(person.pos())
	var room: RoomState = state.base.find_room(person.room_id)
	if room != null and room.is_built():
		if here == room:
			return person.pos()
		return WalkRules.first_cell(state, room)
	if here != null and here.def_id == WalkRules.QUARTERS_DEF:
		return person.pos()
	var walking: bool = person.walk_state == PersonState.WalkState.WALKING
	var kept: RoomState = cells.get(person.dest_pos())
	if walking and person.purpose == PersonState.Purpose.REST and kept != null:
		if kept.def_id == WalkRules.QUARTERS_DEF:
			return person.dest_pos()
	return WalkRules.nearest_quarters(state, person.pos())


func _walk(state: GameState, person: PersonState) -> void:
	if person.walk_state != PersonState.WalkState.WALKING:
		return
	if person.stay_ticks > 0:
		person.stay_ticks -= 1
		return
	var path: PackedVector3Array = _path_of(state, person)
	if path.size() < 2:
		_paths.erase(person.id)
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
