## Tests for Drone flights through ProbeSystem and the Drone commands (M11-04): the photo always,
## each fitted module's readings, a failed flight keeping part of them, a lost Drone marking the
## record and pointing at a category, the wormhole closing on the Drone, the refusals, the
## rebuild, and determinism across a save and load.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)
extends GdUnitTestSuite

const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const WORLD := ProbeFixture.WORLD_ID
const _F := WorldReport.Fact

var _state: GameState
var _simulation: Simulation
var _events: Array[SimEvent] = []


func before_test() -> void:
	_state = ProbeFixture.state()
	ProbeFixture.set_chances(_state, 0, 0)
	_simulation = _simulation_over(_state)


func _simulation_over(game: GameState) -> Simulation:
	_events.clear()
	var simulation: Simulation = ProbeFixture.simulation(game)
	simulation.event_posted.connect(
		func(event_name: StringName, args: Array) -> void:
			_events.append(SimEvent.new(event_name, args))
	)
	return simulation


## Opens a fresh wormhole to the world, flies the Drone and runs until it is back or lost;
## returns the launch.
func _fly() -> CommandResult:
	if _state.gate.mode == GateState.RingMode.LOCKED:
		_simulation.submit(CloseWormholeCommand.new())
		_simulation.advance_tick()
	ProbeFixture.open(_simulation)
	var result: CommandResult = _simulation.submit(LaunchDroneCommand.new())
	var limit: int = 100
	while _state.probes.is_flight_out() and limit > 0:
		_simulation.advance_tick()
		limit -= 1
	return result


func _confidence(fact: WorldReport.Fact) -> int:
	return _state.worlds.report_of(WORLD).confidence_of(fact)


func _named(event_name: StringName) -> Array[SimEvent]:
	return _events.filter(func(event: SimEvent) -> bool: return event.name == event_name)


## A bare Drone brings the photos and the estimates, comes back to the bay and makes the
## world PROBED; it measures nothing.
func test_camera_only() -> void:
	assert_bool(_fly().is_ok).is_true()
	assert_bool(_state.probes.has_photo(WORLD, "wide")).is_true()
	assert_bool(_state.probes.has_photo(WORLD, "sky")).is_true()
	assert_int(_confidence(_F.CLIMATE)).is_equal(WorldReport.Confidence.POOR)
	assert_int(_confidence(_F.TEMPERATURE)).is_equal(WorldReport.Confidence.NONE)
	assert_int(_confidence(_F.BIOHAZARD)).is_equal(WorldReport.Confidence.NONE)
	assert_int(_state.worlds.status_of(WORLD)).is_equal(WorldsState.WorldStatus.PROBED)
	assert_int(_state.probes.rack).is_equal(1)
	var landed: Array[SimEvent] = _named(&"drone_landed")
	assert_int(landed.size()).is_equal(1)
	assert_array(landed[0].args).is_equal([WORLD, DroneRules.Outcome.OK as int, []])
	assert_int(_named(&"drone_launched").size()).is_equal(1)


## The photo makes every category a cue bears on Estimated: worked stone gives Technological.
func test_photo_estimates_categories() -> void:
	_fly()
	assert_int(_confidence(_F.THREAT_TECHNOLOGICAL)).is_equal(WorldReport.Confidence.POOR)
	assert_int(_confidence(_F.THREAT_ANOMALOUS)).is_equal(WorldReport.Confidence.NONE)


## Each module measures its facts: the sensor the environment, the sampler the biohazard (with a
## specimen home), the spectrometer energy works and anomalies, with hints Estimated.
func test_modules_measure() -> void:
	for module: DroneRules.Module in [
		DroneRules.Module.SENSOR, DroneRules.Module.SAMPLER, DroneRules.Module.SPECTROMETER
	]:
		ProbeFixture.fit(_state, module)
	_fly()
	var fair := WorldReport.Confidence.FAIR
	for fact: WorldReport.Fact in [
		_F.ATMOSPHERE,
		_F.TEMPERATURE,
		_F.RADIATION,
		_F.GRAVITY,
		_F.THREAT_ENVIRONMENTAL,
		_F.BIOHAZARD,
		_F.THREAT_BIOLOGICAL,
		_F.THREAT_TECHNOLOGICAL,
		_F.THREAT_ANOMALOUS,
	]:
		assert_int(_confidence(fact)).override_failure_message(str(fact)).is_equal(fair)
	assert_int(_confidence(_F.MINERALS)).is_equal(WorldReport.Confidence.POOR)
	assert_int(_confidence(_F.ENERGY_POTENTIAL)).is_equal(WorldReport.Confidence.POOR)
	assert_int(_state.artefacts.specimens.size()).is_equal(1)
	assert_str(_state.worlds.report_of(WORLD).entry_of(_F.BIOHAZARD).source).is_equal(
		DroneFlightEffects.SOURCE
	)


## The Long-range flight takes longer, looks closely at every target (photo, object
## recoverable, marks filed) and measures Hostile, with Technological at least Estimated.
func test_long_range_flight() -> void:
	ProbeFixture.fit(_state, DroneRules.Module.LONG_RANGE)
	ProbeFixture.open(_simulation)
	_simulation.submit(LaunchDroneCommand.new())
	assert_int(_state.probes.flight.ticks_left).is_equal(
		DroneRules.FLIGHT_TICKS + DroneRules.LONG_RANGE_TICKS
	)
	ProbeFixture.advance(_simulation, DroneRules.FLIGHT_TICKS + DroneRules.LONG_RANGE_TICKS)
	var looks: Array = _state.probes.photos.filter(
		func(photo: Dictionary) -> bool: return photo["kind"] == "close_look"
	)
	assert_int(looks.size()).is_equal(2)
	assert_int(_state.worlds.targets.state_of(WORLD, ProbeFixture.ANCHOR_ID)).is_equal(
		TargetStates.State.RECOVERABLE
	)
	assert_bool(_state.archive.has_document(ProbeFixture.MARKS_DOCUMENT_ID)).is_true()
	assert_int(_confidence(_F.THREAT_HOSTILE)).is_equal(WorldReport.Confidence.FAIR)
	assert_int(_confidence(_F.LANDMARKS)).is_equal(WorldReport.Confidence.FAIR)
	assert_int(_confidence(_F.THREAT_TECHNOLOGICAL)).is_greater_equal(WorldReport.Confidence.POOR)


## A failed flight keeps the photo and comes back, with part of the readings: over many flights
## some modules are kept and some dropped, never all for every flight.
func test_failed_flight_keeps_part_of_the_readings() -> void:
	ProbeFixture.set_chances(_state, 100, 0)
	ProbeFixture.fit(_state, DroneRules.Module.SENSOR)
	ProbeFixture.fit(_state, DroneRules.Module.SAMPLER)
	var kept: int = 0
	var flights: int = 20
	for flight: int in flights:
		_events.clear()
		_fly()
		var landed: Array[SimEvent] = _named(&"drone_landed")
		assert_int(landed.size()).is_equal(1)
		assert_int(landed[0].args[1]).is_equal(DroneRules.Outcome.FAILED)
		var read: Array = landed[0].args[2]
		kept += read.size()
		assert_int(_state.probes.rack).is_equal(1)
	assert_int(kept).is_greater(0)
	assert_int(kept).is_less(flights * 2)
	assert_bool(_state.probes.has_photo(WORLD, "wide")).is_true()


## A lost Drone keeps the photo (and the documents it brings), reads nothing, empties the bay,
## counts the loss on the world pointing at the likeliest category, and makes it Estimated.
func test_lost_drone_marks_the_record() -> void:
	ProbeFixture.set_chances(_state, 0, 100)
	ProbeFixture.fit(_state, DroneRules.Module.SENSOR)
	_fly()
	var lost: Array[SimEvent] = _named(&"drone_lost")
	assert_int(lost.size()).is_equal(1)
	assert_array(lost[0].args).is_equal([WORLD, &"hazard"])
	assert_int(_named(&"drone_landed").size()).is_equal(0)
	assert_bool(_state.probes.has_photo(WORLD, "wide")).is_true()
	assert_bool(_state.worlds.is_horizon_record_taken(WORLD)).is_true()
	assert_int(_confidence(_F.TEMPERATURE)).is_equal(WorldReport.Confidence.NONE)
	assert_int(_state.probes.rack).is_equal(0)
	assert_int(_state.probes.total_losses(WORLD)).is_equal(1)
	var facts: WorldFacts = WorldFactRules.facts_for_id(_state.galaxy, WORLD)
	var modules: Array[DroneRules.Module] = [DroneRules.Module.SENSOR]
	var category: ThreatRules.Category = DroneRules.likeliest_category(facts, modules)
	assert_int(_state.probes.losses_of(WORLD, category)).is_equal(1)
	assert_int(_confidence(WorldProgress.category_fact(category))).is_greater_equal(
		WorldReport.Confidence.POOR
	)
	assert_str(String(LaunchDroneCommand.new().validate(_state).error_code)).is_equal("bay_empty")


## Closing the wormhole on the Drone loses it with nothing taken and no mark on the record.
func test_wormhole_closed_loses_the_drone() -> void:
	ProbeFixture.open(_simulation)
	_simulation.submit(LaunchDroneCommand.new())
	_simulation.advance_tick()
	_simulation.submit(CloseWormholeCommand.new())
	_simulation.advance_tick()
	assert_bool(_state.probes.is_flight_out()).is_false()
	var lost: Array[SimEvent] = _named(&"drone_lost")
	assert_int(lost.size()).is_equal(1)
	assert_array(lost[0].args).is_equal([WORLD, &"wormhole_closed"])
	assert_bool(_state.probes.has_photo(WORLD, "wide")).is_false()
	assert_int(_state.probes.total_losses(WORLD)).is_equal(0)
	assert_int(_state.probes.rack).is_equal(0)


## The launch's refusals, in order.
func test_launch_refusals() -> void:
	var launch := LaunchDroneCommand.new()
	assert_str(String(launch.validate(_state).error_code)).is_equal("no_wormhole")
	ProbeFixture.open(_simulation)
	assert_bool(_simulation.submit(launch).is_ok).is_true()
	assert_str(String(launch.validate(_state).error_code)).is_equal("drone_busy")
	_state.probes.flight = null
	_state.probes.rack = 0
	assert_str(String(launch.validate(_state).error_code)).is_equal("bay_empty")
	_state.gate.incoming_faction = &"faction_test"
	assert_str(String(launch.validate(_state).error_code)).is_equal("incoming_lock")
	_state.gate.incoming_faction = &""
	for room: RoomState in _state.base.rooms:
		room.installations.clear()
	assert_str(String(launch.validate(_state).error_code)).is_equal("no_bay")


## Rebuilding: refused while the Drone is owned, then $150k and back in a day.
func test_rebuild() -> void:
	var order := OrderDroneCommand.new()
	assert_str(String(order.validate(_state).error_code)).is_equal("bay_full")
	_state.probes.rack = 0
	var funds: int = _state.budget.funds_k
	assert_bool(_simulation.submit(order).is_ok).is_true()
	assert_int(_state.budget.funds_k).is_equal(funds - DroneRules.REBUILD_COST_K)
	assert_str(String(order.validate(_state).error_code)).is_equal("bay_full")
	ProbeFixture.advance(_simulation, DroneRules.REBUILD_TICKS + 1)
	assert_int(_state.probes.rack).is_equal(1)
	assert_int(_named(&"drone_rebuilt").size()).is_equal(1)
	for room: RoomState in _state.base.rooms:
		room.installations.clear()
	assert_str(String(order.validate(_state).error_code)).is_equal("no_bay")


## The same seed gives the same outcomes, and a save and load mid-sequence does not change them.
func test_deterministic_across_save_and_load() -> void:
	ProbeFixture.set_chances(_state, 40, 0)
	ProbeFixture.fit(_state, DroneRules.Module.SENSOR)
	var first: Array[int] = _outcomes(6, false)
	before_test()
	ProbeFixture.set_chances(_state, 40, 0)
	ProbeFixture.fit(_state, DroneRules.Module.SENSOR)
	var second: Array[int] = _outcomes(6, true)
	assert_array(second).is_equal(first)
	assert_bool(first.has(DroneRules.Outcome.FAILED)).is_true()
	assert_bool(first.has(DroneRules.Outcome.OK)).is_true()


func _outcomes(flights: int, reload_halfway: bool) -> Array[int]:
	var outcomes: Array[int] = []
	for flight: int in flights:
		if reload_halfway and flight == flights / 2:
			_reload()
		_events.clear()
		_fly()
		var landed: Array[SimEvent] = _named(&"drone_landed")
		outcomes.append(landed[0].args[1] if not landed.is_empty() else -1)
	return outcomes


func _reload() -> void:
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state.to_dict()))
	assert_array(GameState.validate_dict(data)).is_empty()
	var loaded: GameState = GameState.from_dict(data)
	loaded.balance = _state.balance
	loaded.galaxy = _state.galaxy
	loaded.room_defs = _state.room_defs
	loaded.clock.is_paused = true
	_state = loaded
	_simulation = _simulation_over(loaded)
