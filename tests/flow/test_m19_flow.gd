## M19 The Factions folder and the Log book end to end, with no UI: on the expedition fixture's
## game a location reads as "Unnamed location" and its code until the player names it, and
## authored texts carry its code; a Drone flight logs a GATE line with a PHOTO key and the
## location cut out as a link, which takes the given name once named; FIND finds it by code;
## meeting a faction and moving its standing puts it in the folder with the dealing on top.
## Bible: docs/content/m19-factions-and-log.md
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const W := Fixture.WORLD_ID
const KINDRED: StringName = &"faction_kindred"

var _state: GameState = null
var _simulation: Simulation = null


func before_test() -> void:
	TranslationServer.set_locale("en")
	_state = Fixture.state()
	ProbeFixture.set_loss(_state, 0)
	_simulation = Fixture.simulation(_state)
	_state.power.stored_mwh = 100000.0


func test_a_location_reads_by_code_until_named() -> void:
	var code: String = AddressCode.of_world(W, _state)
	assert_str(LocationName.of(W, _state)).is_equal("Unnamed location " + code)
	assert_str(LocationName.fill("Go to {@%s}." % W, _state)).is_equal("Go to %s." % code)
	assert_bool(_simulation.submit(RenameWorldCommand.create(W, "Verdant")).is_ok).is_true()
	assert_str(LocationName.of(W, _state)).is_equal("Verdant")
	assert_str(LocationName.with_code(W, _state)).is_equal("Verdant (%s)" % code)


func test_a_drone_flight_in_the_log_book() -> void:
	ProbeFixture.open(_simulation)
	_state.probes.rack = maxi(_state.probes.rack, 1)
	assert_bool(_simulation.submit(LaunchDroneCommand.new()).is_ok).is_true()
	var flight: LogEntry = _newest(&"drone")
	assert_object(flight).is_not_null()
	assert_str(String(LogBookRules.group_of(flight.kind))).is_equal("gate")
	var line: LogBookLine = LogBookLine.of(flight, _state)
	assert_str(String(line.open)).is_equal(String(LogBookRules.OPEN_PHOTO))
	assert_str(line.name).is_equal("Unnamed location")
	assert_str(line.code).is_equal(AddressCode.of_world(W, _state))
	_simulation.submit(RenameWorldCommand.create(W, "Verdant"))
	line = LogBookLine.of(flight, _state)
	assert_str(line.name).is_equal("Verdant")
	assert_bool(line.unnamed).is_false()
	var found: Array[LogEntry] = LogBookRules.entries(_state, &"gate", line.code, {})
	assert_bool(found.has(flight)).is_true()


## On a new campaign (the fixture holds no factions).
func test_a_faction_met_and_moved_is_in_the_folder() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var built: Result = GameSetup.build_new(ClassicStart.new_game(19, defs.balance), defs)
	var simulation: Simulation = built.value
	_state = simulation.state
	FactionRules.meet(_state, KINDRED)
	FactionRules.change(_state, KINDRED, 1, &"CAUSE_TEAM_CONTACT")
	var ids: Array[StringName] = FactionFolderRules.factions(_state)
	assert_str(String(ids[0])).is_equal(String(FactionRules.COMMITTEE))
	assert_bool(ids.has(KINDRED)).is_true()
	var dealings: Array[FactionFolderRules.Dealing] = FactionFolderRules.dealings(_state, KINDRED)
	assert_int(dealings[0].delta).is_equal(1)
	assert_int(dealings[0].step).is_equal(FactionRules.attitude(_state, KINDRED))
	assert_array(FactionFolderRules.standing_lines(_state, KINDRED)).is_not_empty()


func _newest(kind: StringName) -> LogEntry:
	var entries: Array[LogEntry] = _state.operations_log.entries
	for index: int in range(entries.size() - 1, -1, -1):
		if entries[index].kind == kind:
			return entries[index]
	return null
