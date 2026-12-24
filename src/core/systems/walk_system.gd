class_name WalkSystem
extends SimSystem
## Moves every person on base along BasePaths, one tick at a time (M16-04). A person is
## AT_ROOM, WALKING or AWAY (PersonState.WalkState). Assigned people walk to their room (purpose
## WORK); unassigned people walk to the nearest Quarters (REST); expedition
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
## M16-07: a person with purpose MUSTER walks to the Gate Room and stays there (no shift, rest or
## break moves them) until released; people back from the Ring start in the Gate Room with purpose
## HOME and walk home: the injured to the Infirmary (staying until healed), the rest to their
## rooms or a bed. After everyone has moved, a team marked to leave departs when it has gathered.
## Bible: docs/content/base-3d.md sections 6, 7, 8 and 9

## The random stream of breaks.
const STREAM: StringName = &"walk"

# Memory only: each walker's path (index 0 is where the walk was found), the base key it was
# found at, and the soldiers following their squad.
var _paths: Dictionary[StringName, PackedVector3Array] = {}
var _key: int = -1
var _base_id: int = 0
var _following: Dictionary[StringName, bool] = {}
# Memory only: everyone who stands where they should be until the hour, their room, their purpose
# or the base changes (_stamp() when that was last found), so most ticks skip most people.
var _settled: Dictionary[StringName, PackedInt64Array] = {}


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
			_leave(person, person.id in away_ids)
		elif not squads.has(person.id) and _is_settled(state, person):
			continue
		elif _stand(state, person):
			if _follow(state, person, squads):
				_settled.erase(person.id)
			else:
				_head(state, person)
				_walk(state, person)
				_settle(state, person)
	MusterDeparture.tick_departure(state)


# Finds every path again when the base changed since the last tick.
func _watch_base(state: GameState) -> void:
	var key: int = WalkRules.base_key(state)
	if key == _key and state.base.get_instance_id() == _base_id:
		return
	_key = key
	_base_id = state.base.get_instance_id()
	_paths.clear()
	_settled.clear()
	for person: PersonState in state.staff.people:
		person.stay_ticks = 0


func _leave(person: PersonState, on_team: bool) -> void:
	if on_team:
		person.purpose = PersonState.Purpose.HOME
	person.walk_state = PersonState.WalkState.AWAY
	_paths.erase(person.id)
	_following.erase(person.id)
	person.stay_ticks = 0


# What decides whether a settled person moves: the hour (shifts, and the hourly roll for a break),
# their room, and where and how they stand.
func _stamp(state: GameState, person: PersonState) -> PackedInt64Array:
	return [
		state.clock.tick / ShiftRules.HOUR_TICKS,
		hash(person.room_id),
		person.cell.x,
		person.cell.y,
		person.level,
		person.walk_state,
		person.purpose,
		person.stay_ticks,
	]


func _is_settled(state: GameState, person: PersonState) -> bool:
	return _settled.has(person.id) and _settled[person.id] == _stamp(state, person)


# Remembers [param person] as settled when only a change in _stamp() or the base can move them:
# at work in their own room, or resting in a Quarters. Someone looking for a bed is not: a bed may
# come free. Nor is someone called or back from the Ring; a squad's soldiers are never asked.
func _settle(state: GameState, person: PersonState) -> void:
	_settled.erase(person.id)
	if person.walk_state != PersonState.WalkState.AT_ROOM or person.stay_ticks > 0:
		return
	if not person.purpose in [PersonState.Purpose.WORK, PersonState.Purpose.REST]:
		return
	var here: RoomState = ShiftRules.room_at(state, person)
	if here == null:
		return
	var beds: Array[RoomState] = RoomIndex.of_def(state.base, WalkRules.QUARTERS_DEF)
	var resting: bool = ShiftRules.resting(state, person)
	var in_place: bool = here.def_id == WalkRules.QUARTERS_DEF or beds.is_empty()
	if in_place if resting else here.id == person.room_id:
		_settled[person.id] = _stamp(state, person)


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
	var called: bool = person.purpose == PersonState.Purpose.MUSTER
	if not squads.has(person.id) or called or person.walk_state == PersonState.WalkState.WALKING:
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
	if _keeps(state, person, walking):
		return
	var wanted: Vector3i = _wanted(state, person)
	if wanted.z == PersonState.NO_LEVEL:
		_arrive(person)
		person.stay_ticks = WalkRules.RETRY_TICKS
		return
	if wanted == person.pos():
		_arrive(person)
		person.purpose = _purpose_of(state, person, false)
		return
	if walking and wanted == person.dest_pos():
		return
	person.dest = Vector2i(wanted.x, wanted.y)
	person.dest_level = wanted.z
	person.purpose = _purpose_of(state, person)
	person.walk_state = PersonState.WalkState.WALKING
	person.stay_ticks = 0
	_paths.erase(person.id)


# Keeps a called person heading for, or standing in, the Gate Room, and an injured person back
# from the Ring in the Infirmary until they are healed. True when [param person] is so held.
func _heads_for_post(state: GameState, person: PersonState) -> bool:
	var called: bool = person.purpose == PersonState.Purpose.MUSTER
	if not called and person.purpose != PersonState.Purpose.HOME:
		return false
	var post: Vector3i = MusterRules.post_cell(state, person)
	if post.z == PersonState.NO_LEVEL:
		return false
	if MusterRules.at_post(state, person):
		_arrive(person)
		person.stay_ticks = 0
	elif person.walk_state != PersonState.WalkState.WALKING or person.dest_pos() != post:
		person.dest = Vector2i(post.x, post.y)
		person.dest_level = post.z
		person.walk_state = PersonState.WalkState.WALKING
		person.stay_ticks = 0
		_paths.erase(person.id)
	return true


# True when [param person] is held where they are going or staying: a called or injured person
# at their post, a break in progress, a wait, or a break just started.
func _keeps(state: GameState, person: PersonState, walking: bool) -> bool:
	if _heads_for_post(state, person):
		return true
	if walking and person.purpose == PersonState.Purpose.DRIFT:
		return true
	if not walking and person.stay_ticks > 0:
		person.stay_ticks -= 1
		return true
	return not walking and _start_break(state, person)


func _purpose_of(
	state: GameState, person: PersonState, keep_home: bool = true
) -> PersonState.Purpose:
	var rests: bool = ShiftRules.resting(state, person)
	if rests:
		return PersonState.Purpose.REST
	if keep_home and person.purpose == PersonState.Purpose.HOME:
		return PersonState.Purpose.HOME
	return PersonState.Purpose.WORK


# The cell [param person] should be heading for: their room's first cell when working, else a
# bed (see ShiftRules.bed_cell); their own cell when already there; NO_CELL when the person
# works in a room with no place to stand (never, once placed).
func _wanted(state: GameState, person: PersonState) -> Vector3i:
	var here: RoomState = ShiftRules.room_at(state, person)
	var at_work: bool = here != null and here.id == person.room_id
	var room: RoomState = here if at_work else state.base.find_room(person.room_id)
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
