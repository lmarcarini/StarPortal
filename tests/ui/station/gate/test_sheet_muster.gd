## The mission sheet calls people to the Gate Room (M16-07): adding a member submits MUSTER,
## taking one off or closing the sheet without GO submits RELEASE, and the GO key's caption says
## how many are still on the way; the Gate hall's ramp team is the planned team's members who are
## in the Gate Room.
## Bible: docs/content/base-3d.md section 8
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null
var _sheet: MissionSheet = null


func before_test() -> void:
	_simulation = Fixture.simulation(Fixture.state())
	SimClock.start(_simulation)
	_holder = Control.new()
	_holder.size = Vector2(1920, 1080)
	_holder.theme = UiThemeBuilder.build(1.0)
	add_child(_holder)
	_view = VIEW.instantiate() as GateStationView
	_holder.add_child(_view)
	_view.setup(_simulation)
	ProbeFixture.open(_simulation)
	_view.get_rail().refresh()
	_view.get_rail().press(&"team")
	_sheet = _view.get_mission_sheet()


func after_test() -> void:
	SimClock.stop()
	_holder.free()


func _person(role: StringName) -> PersonState:
	return Fixture.person_of(_simulation.state, role)


func test_adding_a_member_musters_them_and_taking_them_off_releases_them() -> void:
	var scientist: PersonState = _person(StartingStaff.SCIENTIST)
	_sheet.pick(scientist.id)
	assert_int(scientist.purpose).is_equal(PersonState.Purpose.MUSTER)
	_sheet.pick(scientist.id)
	assert_int(scientist.purpose).is_not_equal(PersonState.Purpose.MUSTER)


func test_closing_the_sheet_without_go_releases_the_team() -> void:
	var scientist: PersonState = _person(StartingStaff.SCIENTIST)
	var engineer: PersonState = _person(StartingStaff.ENGINEER)
	_sheet.pick(scientist.id)
	_sheet.pick(engineer.id)
	_sheet.close()
	assert_int(scientist.purpose).is_not_equal(PersonState.Purpose.MUSTER)
	assert_int(engineer.purpose).is_not_equal(PersonState.Purpose.MUSTER)


func _elsewhere() -> Vector3i:
	for room: RoomState in _simulation.state.base.rooms:
		if room.def_id != WalkRules.GATE_DEF and room.is_built():
			return WalkRules.first_cell(_simulation.state, room)
	return WalkRules.NO_CELL


func test_the_caption_counts_who_is_on_the_way() -> void:
	var state: GameState = _simulation.state
	RoomDoors.assign_placed(state.base, state.room_defs, state.base.rooms)
	var scientist: PersonState = _person(StartingStaff.SCIENTIST)
	assert_str(SheetMuster.caption(state, [scientist.id])).is_empty()
	scientist.place(_elsewhere())
	var caption: String = SheetMuster.caption(state, [scientist.id])
	assert_str(caption).contains("1")
	var way: Vector2i = MusterRules.on_the_way(state, [scientist.id])
	assert_int(way.x).is_equal(1)
	assert_int(way.y).is_greater(0)


func test_only_people_in_the_gate_room_are_on_the_ramp() -> void:
	var state: GameState = _simulation.state
	var scientist: PersonState = _person(StartingStaff.SCIENTIST)
	var engineer: PersonState = _person(StartingStaff.ENGINEER)
	var ids: Array[StringName] = [scientist.id, engineer.id]
	assert_array(RampMuster.present(state, ids)).is_equal(ids)
	scientist.place(_elsewhere())
	engineer.place(WalkRules.first_cell(state, MusterRules.gate_room(state)))
	assert_array(RampMuster.present(state, ids)).is_equal([engineer.id])
	engineer.walk_state = PersonState.WalkState.WALKING
	assert_array(RampMuster.present(state, ids)).is_empty()


func test_the_marked_team_stays_planned_with_the_sheet_closed() -> void:
	var state: GameState = _simulation.state
	var scientist: PersonState = _person(StartingStaff.SCIENTIST)
	var pick: TeamPick = TeamPick.create(scientist.id)
	assert_array(RampMuster.planned(state, [], false)).is_empty()
	state.expeditions.mustering.start(pick, Fixture.WORLD_ID, 0)
	assert_array(RampMuster.planned(state, [], false)).is_equal([scientist.id])
	assert_array(RampMuster.planned(state, [&"x"], true)).is_equal([&"x"])


## GO stayed grey on a sheet opened before the Ring was charged (playtest 2026-12-31).
func test_go_lights_when_the_charge_arrives_with_the_sheet_open() -> void:
	var state: GameState = _simulation.state
	var go: BigKey = _sheet.find_child("Go", true, false) as BigKey
	_simulation.submit(CloseWormholeCommand.new())
	state.gate.mode = GateState.RingMode.IDLE
	state.power.stored_mwh = 0.0
	var address: GateAddress = DialFixture.address_of(state.galaxy, Fixture.WORLD_ID)
	_sheet.open_for(Fixture.WORLD_ID, address)
	_sheet.pick(_person(StartingStaff.SCIENTIST).id)
	assert_str(String(_sheet.reason())).is_equal("insufficient_charge")
	assert_bool(go.disabled).is_true()
	state.power.stored_mwh = MissionOrderRules.charge_needed(state, address) + 1.0
	state.clock.tick += 1
	_sheet._process(0.0)
	assert_str(String(_sheet.reason())).is_empty()
	assert_bool(go.disabled).is_false()
	assert_array(_sheet.get_draft().people).has_size(1)
