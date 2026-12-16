## Tests for Drone flights through LaunchDroneCommand and the Drone commands (M11-04; a scout since
## 2026-12-13): a flight is instant and gives the photo and its estimates; a lost Drone marks the
## record and points at a category; the refusals, the rebuild, a flight an older save held out,
## and determinism across a save and load.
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
	ProbeFixture.set_loss(_state, 0)
	_simulation = _simulation_over(_state)


func _simulation_over(game: GameState) -> Simulation:
	_events.clear()
	var simulation: Simulation = ProbeFixture.simulation(game)
	simulation.event_posted.connect(
		func(event_name: StringName, args: Array) -> void:
			_events.append(SimEvent.new(event_name, args))
	)
	return simulation


## Opens the wormhole to the world if it is shut, puts a Drone in the bay if there is none, and
## flies it; returns the launch.
func _fly() -> CommandResult:
	if _state.gate.mode != GateState.RingMode.LOCKED:
		ProbeFixture.open(_simulation)
	_state.probes.rack = maxi(_state.probes.rack, 1)
	_state.probes.reorders.clear()
	return _simulation.submit(LaunchDroneCommand.new())


func _confidence(fact: WorldReport.Fact) -> int:
	return _state.worlds.report_of(WORLD).confidence_of(fact)


func _named(event_name: StringName) -> Array[SimEvent]:
	return _events.filter(func(event: SimEvent) -> bool: return event.name == event_name)


## A flight is over the moment it is launched, with the clock still: the photo and the
## estimates, back in the bay, the world PROBED; it measures nothing, and no tick passed.
func test_flight_is_instant() -> void:
	ProbeFixture.open(_simulation)
	var tick: int = _state.clock.tick
	assert_bool(_fly().is_ok).is_true()
	assert_int(_state.clock.tick).is_equal(tick)
	assert_bool(_state.probes.is_flight_out()).is_false()
	assert_bool(_state.probes.has_photo(WORLD, "wide")).is_true()
	assert_int(_confidence(_F.CLIMATE)).is_equal(WorldReport.Confidence.POOR)
	assert_int(_confidence(_F.TEMPERATURE)).is_equal(WorldReport.Confidence.NONE)
	assert_int(_confidence(_F.BIOHAZARD)).is_equal(WorldReport.Confidence.NONE)
	assert_int(_state.worlds.status_of(WORLD)).is_equal(WorldsState.WorldStatus.PROBED)
	assert_int(_state.probes.rack).is_equal(1)
	var landed: Array[SimEvent] = _named(&"drone_landed")
	assert_int(landed.size()).is_equal(1)
	assert_array(landed[0].args).is_equal([WORLD])
	assert_int(_named(&"drone_launched").size()).is_equal(1)


## A flight costs nothing.
func test_flight_is_free() -> void:
	ProbeFixture.open(_simulation)
	var funds: int = _state.budget.funds_k
	var stored: float = _state.power.stored_mwh
	_fly()
	assert_int(_state.budget.funds_k).is_equal(funds)
	assert_float(_state.power.stored_mwh).is_equal(stored)


## The photo makes every category a cue bears on Estimated: worked stone gives Technological.
func test_photo_estimates_categories() -> void:
	_fly()
	assert_int(_confidence(_F.THREAT_TECHNOLOGICAL)).is_equal(WorldReport.Confidence.POOR)
	assert_int(_confidence(_F.THREAT_ANOMALOUS)).is_equal(WorldReport.Confidence.NONE)


## No close looks: the Drone flies only the sweep; targets wait for a team.
func test_no_close_looks() -> void:
	_fly()
	var looks: Array = _state.probes.photos.filter(
		func(photo: Dictionary) -> bool: return photo["kind"] == "close_look"
	)
	assert_int(looks.size()).is_equal(0)
	assert_bool(_state.archive.has_document(ProbeFixture.MARKS_DOCUMENT_ID)).is_false()


## A lost Drone keeps the photo (and the documents it brings), empties the bay, counts the loss
## on the world pointing at the likeliest category, and makes it Estimated.
func test_lost_drone_marks_the_record() -> void:
	ProbeFixture.set_loss(_state, 100)
	_fly()
	var lost: Array[SimEvent] = _named(&"drone_lost")
	assert_int(lost.size()).is_equal(1)
	assert_array(lost[0].args).is_equal([WORLD, &"hazard"])
	assert_int(_named(&"drone_landed").size()).is_equal(0)
	assert_bool(_state.probes.has_photo(WORLD, "wide")).is_true()
	assert_bool(_state.worlds.is_horizon_record_taken(WORLD)).is_true()
	assert_int(_state.probes.rack).is_equal(0)
	assert_int(_state.probes.total_losses(WORLD)).is_equal(1)
	var facts: WorldFacts = WorldFactRules.facts_for_id(_state.galaxy, WORLD)
	var category: ThreatRules.Category = DroneRules.likeliest_category(facts)
	assert_int(_state.probes.losses_of(WORLD, category)).is_equal(1)
	assert_int(_confidence(WorldProgress.category_fact(category))).is_greater_equal(
		WorldReport.Confidence.POOR
	)
	assert_str(String(LaunchDroneCommand.new().validate(_state).error_code)).is_equal("bay_empty")


## The launch's refusals, in order.
func test_launch_refusals() -> void:
	var launch := LaunchDroneCommand.new()
	assert_str(String(launch.validate(_state).error_code)).is_equal("no_wormhole")
	ProbeFixture.open(_simulation)
	assert_bool(_simulation.submit(launch).is_ok).is_true()
	assert_bool(launch.validate(_state).is_ok).is_true()
	_state.probes.rack = 0
	assert_str(String(launch.validate(_state).error_code)).is_equal("bay_empty")
	_state.gate.incoming_faction = &"faction_test"
	assert_str(String(launch.validate(_state).error_code)).is_equal("incoming_lock")
	_state.gate.incoming_faction = &""
	for room: RoomState in _state.base.rooms:
		room.installations.clear()
	assert_str(String(launch.validate(_state).error_code)).is_equal("no_bay")


## A flight an older save held out goes back in the bay on the next tick, with no event.
func test_saved_flight_goes_back_in_the_bay() -> void:
	_state.probes.rack = 0
	_state.probes.flight = DroneFlight.create(WORLD, 3)
	_simulation.advance_tick()
	assert_bool(_state.probes.is_flight_out()).is_false()
	assert_int(_state.probes.rack).is_equal(1)
	assert_int(_named(&"drone_landed").size()).is_equal(0)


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
	ProbeFixture.set_loss(_state, 40)
	var first: Array[int] = _outcomes(8, false)
	before_test()
	ProbeFixture.set_loss(_state, 40)
	var second: Array[int] = _outcomes(8, true)
	assert_array(second).is_equal(first)
	assert_bool(first.has(DroneRules.Outcome.LOST)).is_true()
	assert_bool(first.has(DroneRules.Outcome.OK)).is_true()


func _outcomes(flights: int, reload_halfway: bool) -> Array[int]:
	var outcomes: Array[int] = []
	for flight: int in flights:
		if reload_halfway and flight == flights / 2:
			_reload()
		_events.clear()
		_fly()
		var lost: bool = not _named(&"drone_lost").is_empty()
		outcomes.append(DroneRules.Outcome.LOST if lost else DroneRules.Outcome.OK)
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


## With the thermal camera (E16) a flight reads what shows warm: animals and life Fair, Hostile
## from guards and Inhabitants from people Estimated. Without it those stay as the photo gives.
func test_thermal_camera_reads_warm_bodies() -> void:
	var facts: WorldFacts = WorldFactRules.facts_for_id(_state.galaxy, WORLD)
	facts.life = WorldDef.Life.PEOPLE
	facts.is_guarded = true
	var hostile: WorldReport.Fact = WorldProgress.category_fact(ThreatRules.Category.HOSTILE)
	var people: WorldReport.Fact = WorldProgress.category_fact(ThreatRules.Category.INHABITANTS)
	_fly()
	assert_int(_confidence(_F.LIFE)).is_equal(WorldReport.Confidence.POOR)
	assert_int(_confidence(people)).is_equal(WorldReport.Confidence.NONE)
	_state.research.done.append(DroneRules.THERMAL_RESEARCH)
	_fly()
	assert_int(_confidence(_F.LIFE)).is_equal(WorldReport.Confidence.FAIR)
	assert_int(_confidence(_F.ANIMALS)).is_equal(WorldReport.Confidence.FAIR)
	assert_int(_confidence(hostile)).is_greater_equal(WorldReport.Confidence.POOR)
	assert_int(_confidence(people)).is_equal(WorldReport.Confidence.POOR)
