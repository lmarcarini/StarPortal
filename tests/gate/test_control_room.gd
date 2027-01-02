## Tests for the Control Room's analysts (ControlRoomRules; owner, 2027-01-01): the Ring cannot
## dial without one, their skill keeps a wormhole open longer and softens what passes, and a
## wormhole keeps the steadiness it opened with.
## Bible: docs/content/m26-staff-and-money.md section 3
extends GdUnitTestSuite

const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

var _state: GameState
var _simulation: Simulation


func before_test() -> void:
	_state = ProbeFixture.state()
	_simulation = ProbeFixture.simulation(_state)
	_state.staff.people.clear()
	if ControlRoomRules.room(_state) == null:
		_state.base.add_room(ControlRoomRules.DEF_ID, 1, Vector2i(30, 17))


func _post(skill: int, lean: StringName = &"") -> PersonState:
	var person := PersonState.new()
	person.id = StringName("analyst_%d" % _state.staff.people.size())
	person.name = "Analyst"
	person.role = StartingStaff.ANALYST
	person.skill = skill
	person.lean = lean
	person.room_id = ControlRoomRules.room(_state).id
	_state.staff.people.append(person)
	return person


func test_no_analyst_no_dial() -> void:
	var address: GateAddress = GateAddress.create([3, 17, 0, 22, 9, 14, 30], 5)
	var dial: DialCommand = DialCommand.create(address)
	assert_str(String(dial.validate(_state).error_code)).is_equal("no_analyst")
	assert_str(String(MissionOrderRules.refusal(_state, address, true))).is_equal("no_analyst")
	_state.power.stored_mwh = 1.0
	assert_str(String(MainKeyRules.reason_of(_state, address))).is_equal("GATE_ERR_NO_ANALYST")
	_post(1)
	assert_str(String(dial.validate(_state).error_code)).is_not_equal("no_analyst")
	assert_str(String(MissionOrderRules.refusal(_state, address, true))).is_empty()


func test_the_injured_do_not_run_it_and_the_resting_do() -> void:
	var person: PersonState = _post(2)
	person.purpose = PersonState.Purpose.REST
	assert_bool(ControlRoomRules.can_dial(_state)).is_true()
	person.injury = PersonState.Injury.LIGHT
	assert_bool(ControlRoomRules.can_dial(_state)).is_false()
	assert_int(ControlRoomRules.steadiness(_state)).is_equal(0)


func test_steadiness_follows_skill_up_to_its_most() -> void:
	_post(1, LeanRules.BASE)
	assert_int(ControlRoomRules.steadiness(_state)).is_equal(20)
	_post(2, LeanRules.FIELD)
	assert_int(ControlRoomRules.steadiness(_state)).is_equal(40)
	assert_int(GateQueries.open_ticks_at(_state, 40)).is_equal(84)
	for person: PersonState in _state.staff.people:
		person.skill = 5
		person.lean = LeanRules.BASE
	assert_int(ControlRoomRules.steadiness(_state)).is_equal(ControlRoomRules.MAX_STEADY)


func test_a_wormhole_keeps_the_steadiness_it_opened_with() -> void:
	var person: PersonState = _post(4)
	ProbeFixture.open(_simulation)
	assert_int(_state.gate.steadiness).is_equal(40)
	assert_int(GateQueries.max_open_ticks(_state)).is_equal(84)
	person.room_id = &""
	assert_int(GateQueries.max_open_ticks(_state)).is_equal(84)
	var loaded: GateState = GateState.from_dict(_state.gate.to_dict())
	assert_int(loaded.steadiness).is_equal(40)
	RingControl.close(_state.gate)
	assert_int(_state.gate.steadiness).is_equal(0)


func test_a_save_without_steadiness_loads() -> void:
	var data: Dictionary = GateState.new().to_dict()
	data.erase("steadiness")
	assert_array(GateState.validate_dict(data)).is_empty()
	assert_int(GateState.from_dict(data).steadiness).is_equal(0)
	data["steadiness"] = 101
	assert_array(GateState.validate_dict(data)).is_not_empty()


func test_a_steady_wormhole_is_strained_less() -> void:
	_post(4)
	ProbeFixture.open(_simulation)
	_state.balance = _state.balance.duplicate() as BalanceConfig
	_state.balance.drone_strain = Vector2i(28, 28)
	InstabilityRules.strain_by_drone(_state)
	assert_int(_state.gate.strain).is_equal(20)


func test_the_room_card_says_what_they_give() -> void:
	var room: RoomState = ControlRoomRules.room(_state)
	assert_str(ControlRoomText.lines(_state, room)[0]).is_equal(tr("CONTROL_NO_ANALYST"))
	var person: PersonState = _post(2)
	assert_str(ControlRoomText.share(_state, room, person)).is_equal("+20%")
	var lines: Array[String] = ControlRoomText.lines(_state, room)
	assert_str(lines[0]).contains("20%")
	assert_str(lines[1]).contains("72").contains("60")
	assert_str(ControlRoomText.loss(_state, person)).is_equal(tr("EXPEDITION_LOSS_DIAL"))
	var other: PersonState = _post(1)
	other.room_id = &""
	assert_str(StaffEffect.of_assign(_state, room, other)).contains("20%").contains("30%")
