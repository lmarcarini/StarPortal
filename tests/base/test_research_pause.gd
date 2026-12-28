## Why research stands still (ResearchPause): every reason is named, and over whole days on a
## walked base work stops only for a reason, and never by day once the staff are at their posts.
## Bible: docs/content/research-and-progression.md section 3, docs/content/base-3d.md section 7
extends GdUnitTestSuite

const HOUR: int = 60
const PROJECT: StringName = &"gate_calibration"
## The slowest bench (25%) gives a tick of work every fourth tick.
const SLOWEST: int = 4

var _state: GameState
var _lab: RoomState


func before_test() -> void:
	_state = ConstructionFixture.grown()
	ResearchFixture.load_research_defs(_state)
	var lift: Vector2i = ConstructionFixture.GROWN_LIFT
	for y: int in range(ClassicStart.SPINE_ROW + 1, lift.y):
		_state.base.add_room(StartingBase.CORRIDOR_DEF, 1, Vector2i(lift.x, y))
	RoomDoors.assign_placed(_state.base, _state.room_defs, _state.base.rooms)
	_state.staff.people.clear()
	_lab = PowerFixture.lab(_state)
	_state.clock.tick = 12 * HOUR
	StartResearchCommand.begin(_state, PROJECT, _lab.id)


# A scientist of the lab who is off (or on) the night shift, standing in it.
func _scientist(night_shift: bool = false) -> PersonState:
	while true:
		var person: PersonState = StaffFixture.assign(_state, _lab, StartingStaff.SCIENTIST, [3])[0]
		if ShiftRules.on_shift(person.id, 0) == night_shift:
			_put(person, _lab)
			return person
		_state.staff.people.erase(person)
	return null


func _put(person: PersonState, room: RoomState) -> void:
	person.place(WalkRules.first_cell(_state, room))
	person.walk_state = PersonState.WalkState.AT_ROOM


func _quarters() -> RoomState:
	return WalkRules.first_room(_state, WalkRules.QUARTERS_DEF)


func _reason() -> ResearchPause.Reason:
	return ResearchPause.of_bench(_state, _lab.id)


func test_instruments_keep_a_weak_output_while_the_staff_rest() -> void:
	var scientist: PersonState = _scientist()
	_put(scientist, _quarters())
	_state.clock.tick = 23 * HOUR
	assert_int(ResearchSpeed.points_per_hour(_state, _lab)).is_equal(0)
	assert_int(_reason()).is_equal(ResearchPause.Reason.RESTING)
	_state.flags[ResearchPerks.AUTOMATED_INSTRUMENTS] = true
	assert_int(ResearchSpeed.points_per_hour(_state, _lab)).is_equal(10)
	assert_int(_reason()).is_equal(ResearchPause.Reason.NONE)
	assert_int(ResearchSpeed.ticks_left(_state, _lab)).is_greater(0)
	_lab.powered_on = false
	assert_int(ResearchSpeed.points_per_hour(_state, _lab)).is_equal(0)
	_lab.powered_on = true
	_put(scientist, _lab)
	_state.clock.tick = 12 * HOUR
	assert_int(ResearchSpeed.points_per_hour(_state, _lab)).is_equal(30)
	scientist.injury = PersonState.Injury.LIGHT
	assert_int(ResearchSpeed.points_per_hour(_state, _lab)).is_equal(0)


func test_no_reason_while_work_goes_on_or_nothing_runs() -> void:
	_scientist()
	assert_int(_reason()).is_equal(ResearchPause.Reason.NONE)
	_state.staff.people.clear()
	_state.research.bench_of(_lab.id).active = &""
	assert_int(_reason()).is_equal(ResearchPause.Reason.NONE)
	assert_int(ResearchPause.reason(_state, _lab)).is_equal(ResearchPause.Reason.NO_STAFF)


func test_building_and_project_reasons() -> void:
	_scientist()
	_state.incursion.phase = IncursionState.Phase.WARNING
	assert_int(_reason()).is_equal(ResearchPause.Reason.INTRUDERS)
	_state.incursion.phase = IncursionState.Phase.NONE
	_lab.powered_on = false
	assert_int(_reason()).is_equal(ResearchPause.Reason.NO_POWER)
	_lab.damaged = true
	assert_int(_reason()).is_equal(ResearchPause.Reason.DAMAGED)


func test_an_artefact_that_left_is_an_unmet_requirement() -> void:
	_scientist()
	_state.research.bench_of(_lab.id).active = &"study_kindred_loom"
	assert_int(_reason()).is_equal(ResearchPause.Reason.REQUIREMENT)


func test_staff_reasons() -> void:
	assert_int(_reason()).is_equal(ResearchPause.Reason.NO_STAFF)
	var person: PersonState = _scientist()
	_put(person, _quarters())
	assert_int(_reason()).is_equal(ResearchPause.Reason.ON_THE_WAY)
	_state.clock.tick = 23 * HOUR
	assert_int(_reason()).is_equal(ResearchPause.Reason.RESTING)
	person.purpose = PersonState.Purpose.MUSTER
	assert_int(_reason()).is_equal(ResearchPause.Reason.CALLED)
	person.injury = PersonState.Injury.LIGHT
	assert_int(_reason()).is_equal(ResearchPause.Reason.INJURED)
	person.arrives_tick = _state.clock.tick + 1
	assert_int(_reason()).is_equal(ResearchPause.Reason.AWAY)


## Off-shift staff with no free bed rest in the lab itself: no work, and back at it in the morning
## (owner, 2026-12-25).
func test_staff_resting_in_the_lab_do_not_work() -> void:
	var person: PersonState = _scientist()
	_state.base.remove_room(_quarters().id)
	var system := WalkSystem.new()
	_state.clock.tick = 23 * HOUR
	system.tick(_state)
	assert_bool(StaffRules.is_present(_state, person, _lab)).is_true()
	assert_int(_reason()).is_equal(ResearchPause.Reason.RESTING)
	assert_int(ResearchSpeed.speed(_state, _lab)).is_equal(0)
	_state.clock.tick = 30 * HOUR
	system.tick(_state)
	assert_int(_reason()).is_equal(ResearchPause.Reason.NONE)


func test_staff_with_no_path_to_the_lab() -> void:
	var person: PersonState = _scientist()
	_put(person, _quarters())
	for room: RoomState in _state.base.rooms.duplicate():
		if room.def_id == StartingBase.LIFT_DEF:
			_state.base.remove_room(room.id)
	assert_int(_reason()).is_equal(ResearchPause.Reason.NO_WAY_IN)


func test_the_one_back_first_gives_the_reason() -> void:
	var hurt: PersonState = _scientist()
	hurt.injury = PersonState.Injury.SERIOUS
	_put(_scientist(), _quarters())
	_state.clock.tick = 23 * HOUR
	assert_int(_reason()).is_equal(ResearchPause.Reason.RESTING)


## Three days: a stretch with no work always has a reason, and rested staff are back at work
## within the hour after 06:00 and stay until 22:00.
func test_work_stops_only_for_a_reason() -> void:
	_scientist()
	_scientist()
	var systems: Array[SimSystem] = [WalkSystem.new(), ResearchSystem.new()]
	var bench: ResearchBench = _state.research.bench_of(_lab.id)
	var still: int = 0
	var rested: int = 0
	var unexplained: int = 0
	var paused_by_day: int = 0
	for index: int in 3 * 24 * HOUR:
		var before: int = bench.ticks_done
		for system: SimSystem in systems:
			system.tick(_state)
		still = still + 1 if bench.ticks_done == before else 0
		var reason: ResearchPause.Reason = _reason()
		if still >= SLOWEST and reason == ResearchPause.Reason.NONE:
			unexplained += 1
		if reason == ResearchPause.Reason.RESTING:
			rested += 1
		var hour: int = ShiftRules.hour_of(_state)
		var at_work: bool = hour > ShiftRules.MORNING_HOUR and not ShiftRules.is_night(hour)
		if at_work and reason != ResearchPause.Reason.NONE:
			paused_by_day += 1
		bench.ticks_done = mini(bench.ticks_done, 10)
		_state.clock.tick += 1
	assert_int(unexplained).is_equal(0)
	assert_int(paused_by_day).is_equal(0)
	assert_int(rested).is_greater(3 * 7 * HOUR)
