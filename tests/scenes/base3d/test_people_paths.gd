## The figures of the 3D base keep to the base's floor: someone sent to another room is drawn
## through the doors and corridors at every clock speed, never across walls or outside the base.
## Design: docs/content/base-3d.md section 4
extends GdUnitTestSuite

const NOON: int = 12 * 60
const FRAME: float = 1.0 / 60.0
## Frames after which every walk of these tests is over, at the slowest speed.
const MAX_FRAMES: int = 6000

var _state: GameState
var _system: WalkSystem
var _people: BasePeople3D


func before_test() -> void:
	_state = ConstructionFixture.grown()
	_state.clock.tick = NOON
	_state.balance = _state.balance.duplicate()
	_state.balance.break_chance_per_hour = 0.0
	_system = WalkSystem.new()
	var dressing: BaseDressing3D = auto_free(BaseDressing3D.new())
	add_child(dressing)
	dressing.setup(_state.base, _state.room_defs, 1)
	_people = auto_free(BasePeople3D.new())
	add_child(_people)
	_people.bind(dressing, null)
	_people.show_level(1)


func _worker(def_id: StringName) -> PersonState:
	var person := PersonState.new()
	person.name = "Walker"
	person.role = &"role_scientist"
	person.skill = 3
	person.appearance = AppearanceRules.roll_seeded("walker", "science")
	person.room_id = WalkRules.first_room(_state, def_id).id
	return _state.staff.add_person(person)


func _tick() -> void:
	_system.tick(_state)
	_state.clock.tick += 1


func _cell_of(figure: PersonFigure) -> Vector3i:
	var spot: Vector2 = PlanPicker.to_spot(figure.shown)
	return Vector3i(floori(spot.x), floori(spot.y), 1)


# Sends a worker from [param from] to [param to] at [param speed] ticks a second and returns the
# frames on which the figure was off the floor or went through a wall; -1 when it never got there.
func _strays(from: StringName, to: StringName, speed: float) -> int:
	var person: PersonState = _worker(from)
	_tick()
	_people.step(_state, 0.0, 1.0)
	var goal: RoomState = WalkRules.first_room(_state, to)
	person.room_id = goal.id
	var figure: PersonFigure = _people.figure_of(person.id)
	var cells: Dictionary[Vector3i, RoomState] = BasePaths.occupancy(_state.base, _state.room_defs)
	var last: Vector3i = _cell_of(figure)
	var strays: int = 0
	var due: float = 1.0
	for frame: int in MAX_FRAMES:
		while due >= 1.0:
			_tick()
			due -= 1.0
		_people.step(_state, FRAME, due)
		due += FRAME * speed
		var here: Vector3i = _cell_of(figure)
		var steps: int = BasePaths.walking_distance(_state.base, last, here, _state.room_defs)
		# A fast figure may turn a corner within one frame: two steps, still along the path.
		if not cells.has(here) or steps < 0 or steps > 2:
			strays += 1
		last = here
		var arrived: bool = person.walk_state == PersonState.WalkState.AT_ROOM
		if arrived and not figure.gliding and cells.get(here) == goal:
			return strays
	return -1


func test_a_reassigned_person_follows_the_corridors_at_every_speed() -> void:
	for speed: float in SimClock.SPEEDS:
		assert_int(_strays(&"room_control", &"room_gate", speed)).is_equal(0)


func test_the_way_back_out_of_a_large_room_follows_the_corridors() -> void:
	for speed: float in SimClock.SPEEDS:
		assert_int(_strays(&"room_gate", &"room_power_plant", speed)).is_equal(0)
