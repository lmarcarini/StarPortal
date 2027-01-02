## Tests for gate instability (InstabilityRules): an open wormhole ages toward its limit, a Drone
## flight and a team strain it, and strain that reaches the limit collapses it: by
## CollapseWormholeCommand while the clock is held, or on the next tick. A Drone is always back
## first, a team always through, and an untouched wormhole closes on its open time as before.
## Bible: docs/bible/game-design.md#time-real-time-with-pause
extends GdUnitTestSuite

const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

var _state: GameState
var _simulation: Simulation
var _reasons: Array[StringName] = []


func before_test() -> void:
	_state = ProbeFixture.state()
	ProbeFixture.set_loss(_state, 0)
	_simulation = ProbeFixture.simulation(_state)
	_reasons.clear()
	_simulation.event_posted.connect(
		func(event_name: StringName, args: Array) -> void:
			if event_name == &"wormhole_closed":
				_reasons.append(args[0])
	)
	ProbeFixture.open(_simulation)
	# The plain numbers, without what the analyst adds (test_control_room.gd).
	_state.gate.steadiness = 0


func _launch() -> CommandResult:
	return _simulation.submit(LaunchDroneCommand.new())


func _is_open() -> bool:
	return _state.gate.mode == GateState.RingMode.LOCKED


func test_a_wormhole_ages_to_its_limit_with_its_open_time() -> void:
	var opened: int = _state.gate.lock_started_tick
	assert_int(InstabilityRules.level_at(_state, opened)).is_equal(0)
	assert_int(InstabilityRules.level_at(_state, opened + 30)).is_equal(50)
	assert_int(InstabilityRules.level_at(_state, opened + 60)).is_equal(100)
	assert_bool(InstabilityRules.is_collapsing_at(_state, opened + 60)).is_false()
	RingControl.close(_state.gate)
	assert_int(InstabilityRules.level(_state)).is_equal(0)


func test_the_bands() -> void:
	var expected: Dictionary[int, InstabilityRules.Band] = {
		0: InstabilityRules.Band.CALM,
		34: InstabilityRules.Band.CALM,
		35: InstabilityRules.Band.RESTLESS,
		65: InstabilityRules.Band.VIOLENT,
		85: InstabilityRules.Band.CRITICAL,
		100: InstabilityRules.Band.CRITICAL,
	}
	for value: int in expected:
		assert_int(InstabilityRules.band_of(value)).is_equal(expected[value])


func test_a_drone_flight_strains_the_wormhole() -> void:
	assert_bool(_launch().is_ok).is_true()
	var span: Vector2i = _state.balance.drone_strain
	assert_int(_state.gate.strain).is_between(span.x, span.y)
	assert_bool(_is_open()).is_true()


## The flight that brings the wormhole down is over first: the Drone is in the bay.
func test_the_drone_is_back_before_the_collapse() -> void:
	_state.gate.strain = 99
	assert_bool(_launch().is_ok).is_true()
	assert_int(_state.probes.rack).is_equal(1)
	assert_bool(_is_open()).is_true()
	assert_bool(InstabilityRules.is_collapsing(_state)).is_true()
	assert_str(String(_launch().error_code)).is_equal("collapsing")


## The portal view holds the clock: the command closes the wormhole with no tick passing.
func test_it_collapses_while_the_clock_stands_still() -> void:
	var tick: int = _state.clock.tick
	assert_str(String(_simulation.submit(CollapseWormholeCommand.new()).error_code)).is_equal(
		"stable"
	)
	_state.gate.strain = 99
	_launch()
	assert_bool(_simulation.submit(CollapseWormholeCommand.new()).is_ok).is_true()
	assert_bool(_is_open()).is_false()
	assert_int(_state.clock.tick).is_equal(tick)
	assert_array(_reasons).is_equal([&"unstable"])
	assert_int(_state.gate.strain).is_equal(0)
	assert_array(GameState.validate_dict(_state.to_dict())).is_empty()


func test_strain_and_time_together_close_it_while_the_clock_runs() -> void:
	_state.gate.strain = 50
	var opened: int = _state.gate.lock_started_tick
	_state.clock.is_paused = false
	while _is_open():
		_simulation.advance_tick()
	assert_int(_state.clock.tick - opened).is_equal(30)
	assert_array(_reasons).is_equal([&"unstable"])


## Each member strains it; a Drone and then a team of four sent at once always get through.
func test_a_team_strains_it_by_member() -> void:
	var span: Vector2i = _state.balance.member_strain
	InstabilityRules.strain_by_team(_state, 3)
	assert_int(_state.gate.strain).is_between(span.x * 3, span.y * 3)
	assert_int(_state.balance.drone_strain.y + span.y * 4).is_less(InstabilityRules.LIMIT)


func test_an_incoming_wormhole_takes_no_strain() -> void:
	_state.gate.incoming_faction = &"team"
	InstabilityRules.strain_by_team(_state, 4)
	assert_int(_state.gate.strain).is_equal(0)


func test_strain_survives_a_save() -> void:
	_launch()
	var restored: GateState = GateState.from_dict(_state.gate.to_dict())
	assert_int(restored.strain).is_equal(_state.gate.strain)
	var data: Dictionary = _state.gate.to_dict()
	data["strain"] = 101
	assert_array(GateState.validate_dict(data)).is_not_empty()
	data = GateState.new().to_dict()
	data["strain"] = 5
	assert_array(GateState.validate_dict(data)).is_not_empty()


func test_the_log_says_it_was_too_unstable() -> void:
	TranslationServer.set_locale("en")
	var entry: LogEntry = LogEntry.create(5, &"close", &"", {"reason": "unstable"})
	assert_str(LogLineText.line_for(entry, _state)).contains("too unstable")


## Time left is only the longest it can last once something has gone through.
func test_the_time_left_reads_less_than_once_strained() -> void:
	assert_str(GateText.time_left(_state)).not_contains("<")
	_state.gate.strain = 20
	assert_str(GateText.time_left(_state)).starts_with("<")
