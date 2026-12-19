## Tests for the documents a Drone flight delivers (M11-04; the pole camera did it before) and the
## AT_START delivery of GameSetup.build_new(): start documents in id order and only for a new
## game; ON_FIRST_LOCK documents delivered only with the world's first Drone photo (its horizon
## record; never on the lock alone), once per world (relock, save and reload), nothing when the
## wormhole closes before the Drone is back, one pause request per delivery tick.
## Bible: technical-architecture.md#narrative-and-event-scripting,
## gate-and-address-spec.md#where-addresses-come-from, location-record.md section 4 (Step 2)
extends GdUnitTestSuite

const DialFixture := preload("res://tests/gate/dial_fixture.gd")

var _state: GameState
var _simulation: Simulation
var _documents: Array[DocumentDef] = []
var _events: Array[StringName] = []
var _pauses: Array[StringName] = []
var _notices: Array[StringName] = []


func before_test() -> void:
	_documents = [
		_document(&"doc_b_open", DocumentDef.Arrival.ON_FIRST_LOCK, DialFixture.OPEN_ID),
		_document(&"doc_a_open", DocumentDef.Arrival.ON_FIRST_LOCK, DialFixture.OPEN_ID),
		_document(&"doc_guarded", DocumentDef.Arrival.ON_FIRST_LOCK, DialFixture.GUARDED_ID),
		_document(&"doc_never", DocumentDef.Arrival.NEVER, &""),
	]
	_state = DialFixture.state(null, true)
	_state.balance.drone_loss_percent = [0, 0, 0, 0]
	_simulation = _simulation_over(_state)


func _document(id: StringName, arrival: DocumentDef.Arrival, world: StringName) -> DocumentDef:
	var def := DocumentDef.new()
	def.id = id
	def.arrival = arrival
	def.arrival_world_id = world
	return def


## A Simulation over [param game] with the real systems and the test documents, recording
## events, notices and pause requests.
func _simulation_over(game: GameState) -> Simulation:
	_events.clear()
	_pauses.clear()
	_notices.clear()
	game.document_defs.assign(_documents)
	var systems: Array[SimSystem] = [
		PowerSystem.new(game.balance), GateSystem.new(), ProbeSystem.new()
	]
	var simulation := Simulation.new(game, systems)
	simulation.event_posted.connect(
		func(event_name: StringName, _args: Array) -> void: _events.append(event_name)
	)
	simulation.pause_requested.connect(func(reason: StringName) -> void: _pauses.append(reason))
	simulation.event_posted.connect(_on_notice)
	return simulation


func _on_notice(event_name: StringName, args: Array) -> void:
	if event_name == &"notice_posted":
		_notices.append(args[0])


## Dials world [param id] and runs until the dial resolves, leaving any wormhole open, with
## the clock paused.
func _dial(id: StringName) -> void:
	_state.clock.is_paused = true
	if _state.gate.mode == GateState.RingMode.LOCKED:
		_simulation.submit(CloseWormholeCommand.new())
	var address: GateAddress = DialFixture.address_of(_state.galaxy, id)
	assert_bool(_simulation.submit(DialCommand.create(address)).is_ok).is_true()
	_run(2)


## Runs [param ticks] ticks; the clock stays paused between them, so commands apply at once.
func _run(ticks: int) -> void:
	for _tick: int in ticks:
		_simulation.advance_tick()


## Sends the Drone; returns the result.
func _fly() -> CommandResult:
	return _simulation.submit(LaunchDroneCommand.new())


## Saves [member _state] to JSON, loads it, and rebuilds the simulation around the copy.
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


## A lock alone delivers nothing, however long the wormhole stays open.
func test_lock_alone_delivers_nothing() -> void:
	_dial(DialFixture.OPEN_ID)
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.LOCKED)
	_run(20)
	assert_array(_state.archive.received).is_empty()
	assert_array(_notices).is_empty()


## A flight delivers both of the world's documents in id order the moment it is launched (a
## flight takes no game time), after horizon_record_taken, each posted once, with one notice and
## no pause; the record is marked taken.
func test_first_flight_delivers_the_worlds_documents_once() -> void:
	_dial(DialFixture.OPEN_ID)
	_events.clear()
	var record_tick: int = _state.clock.tick
	assert_bool(_fly().is_ok).is_true()
	assert_array(_state.archive.received).is_equal([&"doc_a_open", &"doc_b_open"])
	assert_int(_events.count(&"horizon_record_taken")).is_equal(1)
	assert_int(_events.count(&"document_received")).is_equal(2)
	var record_at: int = _events.find(&"horizon_record_taken")
	assert_int(_events.find(&"document_received")).is_greater(record_at)
	assert_array(_notices).is_equal([&"document_received"])
	assert_array(_pauses).is_empty()
	assert_int(_state.archive.received_tick[&"doc_a_open"]).is_equal(record_tick)
	assert_bool(_state.worlds.is_horizon_record_taken(DialFixture.OPEN_ID)).is_true()
	assert_bool(_state.probes.is_flight_out()).is_false()
	assert_array(GameState.validate_dict(_state.to_dict())).is_empty()


## A flight makes exactly the three Drone facts known (Biome, Atmosphere, Temperature), from the
## Drone, and nothing else (M18).
func test_photo_raises_the_report() -> void:
	_dial(DialFixture.OPEN_ID)
	_fly()
	var report: WorldReport = _state.worlds.report_of(DialFixture.OPEN_ID)
	assert_array(DroneFlightEffects.DRONE_FACTS).is_equal(
		[WorldReport.Fact.CLIMATE, WorldReport.Fact.ATMOSPHERE, WorldReport.Fact.TEMPERATURE]
	)
	for fact: WorldReport.Fact in DroneFlightEffects.DRONE_FACTS:
		assert_int(report.confidence_of(fact)).is_greater(WorldReport.Confidence.NONE)
		assert_str(report.entry_of(fact).source).is_equal(DroneFlightEffects.SOURCE)
	for fact: WorldReport.Fact in report.entries:
		assert_bool(DroneFlightEffects.DRONE_FACTS.has(fact)).is_true()


## A document of another world, or with NEVER, does not arrive.
func test_other_worlds_and_never_do_not_arrive() -> void:
	_dial(DialFixture.OPEN_ID)
	_fly()
	assert_bool(_state.archive.has_document(&"doc_guarded")).is_false()
	assert_bool(_state.archive.has_document(&"doc_never")).is_false()


## A hostile lock is a lock.
func test_hostile_lock_delivers() -> void:
	_dial(DialFixture.GUARDED_ID)
	_fly()
	assert_array(_state.archive.received).is_equal([&"doc_guarded"])


## A world with no documents still gives its record, with no pause.
func test_world_without_documents_gives_a_record_and_no_pause() -> void:
	_documents = []
	_simulation = _simulation_over(_state)
	_dial(DialFixture.OPEN_ID)
	_fly()
	assert_bool(_state.worlds.is_horizon_record_taken(DialFixture.OPEN_ID)).is_true()
	assert_int(_events.count(&"horizon_record_taken")).is_equal(1)
	assert_array(_notices).is_empty()


## A second flight over the world delivers nothing new and posts no notice.
func test_second_flight_delivers_nothing_new() -> void:
	_dial(DialFixture.OPEN_ID)
	_fly()
	_events.clear()
	_notices.clear()
	_dial(DialFixture.OPEN_ID)
	assert_bool(_fly().is_ok).is_true()
	assert_array(_state.archive.received).is_equal([&"doc_a_open", &"doc_b_open"])
	assert_int(_events.count(&"document_received")).is_equal(0)
	assert_int(_events.count(&"horizon_record_taken")).is_equal(0)
	assert_array(_notices).is_empty()


## A save and reload after a flight keeps the record and its documents.
func test_reload_after_a_flight_keeps_the_record() -> void:
	_dial(DialFixture.OPEN_ID)
	_fly()
	_reload()
	assert_bool(_state.worlds.is_horizon_record_taken(DialFixture.OPEN_ID)).is_true()
	assert_array(_state.archive.received).is_equal([&"doc_a_open", &"doc_b_open"])


## With the clock running the launch applies on the next tick: the delivery posts its notice
## then and never pauses the clock.
func test_delivery_notices_without_pausing() -> void:
	_dial(DialFixture.OPEN_ID)
	_state.clock.is_paused = false
	_fly()
	assert_array(_notices).is_empty()
	var ticks: int = 0
	while _notices.is_empty() and ticks < 10:
		_simulation.advance_tick()
		ticks += 1
	assert_array(_notices).is_equal([&"document_received"])
	assert_array(_pauses).is_empty()
	assert_bool(_state.clock.is_paused).is_false()
	assert_int(ticks).is_equal(1)


# --- GameSetup -------------------------------------------------------------


func _setup_defs() -> GameDefs:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	defs.documents = [
		_document(&"doc_start_b", DocumentDef.Arrival.AT_START, &""),
		_document(&"doc_start_a", DocumentDef.Arrival.AT_START, &""),
		_document(&"doc_other", DocumentDef.Arrival.ON_FIRST_LOCK, &"world_cairn"),
	]
	return defs


## A new game holds its AT_START documents at tick 0 in id order, each posted once.
func test_build_new_delivers_start_documents() -> void:
	var defs: GameDefs = _setup_defs()
	var state: GameState = ClassicStart.new_game(11, defs.balance)
	var built: Result = GameSetup.build_new(state, defs)
	assert_bool(built.is_ok).is_true()
	assert_array(state.archive.received).is_equal([&"doc_start_a", &"doc_start_b"])
	assert_int(state.archive.received_tick[&"doc_start_a"]).is_equal(0)
	var names: Array[StringName] = []
	for event: SimEvent in state.events.drain():
		names.append(event.name)
	# The liaison's first call rings at the start too (playtest 2026-12-09).
	assert_array(names).is_equal([&"document_received", &"document_received", &"contact_pending"])


## build() on a new or loaded state never delivers start documents, and a loaded game that
## was built with build_new() keeps its Archive unchanged.
func test_build_and_load_never_deliver_start_documents() -> void:
	var defs: GameDefs = _setup_defs()
	var fresh: GameState = ClassicStart.new_game(11, defs.balance)
	assert_bool(GameSetup.build(fresh, defs).is_ok).is_true()
	assert_array(fresh.archive.received).is_empty()
	var original: GameState = ClassicStart.new_game(11, defs.balance)
	GameSetup.build_new(original, defs)
	var data: Dictionary = JSON.parse_string(JSON.stringify(original.to_dict()))
	var loaded: GameState = GameState.from_dict(data)
	assert_bool(GameSetup.build(loaded, defs).is_ok).is_true()
	assert_array(loaded.archive.received).is_equal([&"doc_start_a", &"doc_start_b"])
	assert_int(loaded.events.size()).is_equal(0)


## A failed build_new() delivers nothing.
func test_failed_build_new_delivers_nothing() -> void:
	var defs: GameDefs = _setup_defs()
	defs.anchors = null
	var state: GameState = ClassicStart.new_game(11, defs.balance)
	assert_bool(GameSetup.build_new(state, defs).is_ok).is_false()
	assert_array(state.archive.received).is_empty()


## The built simulation runs the probes right after the requests (no documents system since
## M11-04: the Drone's photo delivers).
func test_probes_run_after_gate() -> void:
	var defs: GameDefs = _setup_defs()
	var state: GameState = ClassicStart.new_game(11, defs.balance)
	var simulation: Simulation = GameSetup.build(state, defs).value
	var ids: Array[StringName] = []
	for system: SimSystem in simulation._systems:
		ids.append(system.get_id())
	assert_array(ids).is_equal(
		[
			&"power",
			&"gate",
			&"mission_order",
			&"conversations",
			&"requests",
			&"probes",
			&"expedition",
			&"economy",
			&"construction",
			&"research",
			&"recruitment",
			&"staff_care",
			&"factions",
			&"artefacts",
			&"security",
			&"walk",
			&"incursion",
			&"outcome"
		]
	)
