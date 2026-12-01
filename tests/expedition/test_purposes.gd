## Tests for what each purpose brings back (M9-03, ExpeditionReturns and PurposeReturns), on a
## world where it finds something and on one where it finds nothing; the blind rule by purpose;
## the field event pools by purpose; wasted days by purpose.
## Bible: docs/content/m9-expeditions-first.md section 4
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const DAY: int = TimeMath.TICKS_PER_DAY
const FACTION: StringName = &"faction_test_people"

var _state: GameState
var _simulation: Simulation
var _debriefs: Array[Dictionary] = []


func before_test() -> void:
	_state = Fixture.state()
	_simulation = Fixture.simulation(_state)
	_debriefs.clear()
	_simulation.event_posted.connect(
		func(event_name: StringName, args: Array) -> void:
			if event_name == &"team_debrief":
				_debriefs.append(args[1])
	)


func _facts() -> WorldFacts:
	return _state.galaxy.get_world(Fixture.WORLD_ID).authored_facts


## Sends a team led by [param role] (with [param target]) and runs the trip home.
func _trip(role: StringName, target: StringName = &"") -> void:
	if _state.gate.is_incoming_lock():
		_simulation.submit(CloseWormholeCommand.new())
	ProbeFixture.open(_simulation)
	var sent: CommandResult = _simulation.submit(
		SendTeamCommand.create(Fixture.team(_state, role, target))
	)
	assert_bool(sent.is_ok).override_failure_message(str(sent.error_code)).is_true()
	Fixture.advance(_simulation, _state.expedition.days() * DAY + 1)
	assert_int(_state.expedition.mode).is_equal(ExpeditionState.Mode.IDLE)


func _found() -> Array:
	if _debriefs.is_empty():
		return []
	var last: Dictionary = _debriefs.back()
	return last.get("found", [])


## Address Book entries a team found on the open world (source DOCUMENT from it).
func _team_addresses() -> int:
	var count: int = 0
	for entry: AddressEntry in _state.address_book.entries:
		if entry.source == AddressEntry.Source.DOCUMENT and entry.source_id == Fixture.WORLD_ID:
			count += 1
	return count


func _threat_confidence() -> int:
	return _state.worlds.report_of(Fixture.WORLD_ID).confidence_of(WorldReport.Fact.THREAT)


func test_military_raises_threat_marks_targets_and_probes() -> void:
	_state.worlds.statuses[Fixture.WORLD_ID] = WorldsState.WorldStatus.LOCKED
	_trip(StartingStaff.SOLDIER)
	assert_int(_threat_confidence()).is_equal(WorldReport.Confidence.GOOD)
	assert_bool(_state.worlds.targets.is_recoverable(Fixture.WORLD_ID, Fixture.ANCHOR_ID)).is_true()
	assert_bool(_state.archive.has_document(ProbeFixture.MARKS_DOCUMENT_ID)).is_true()
	(
		assert_bool(_state.worlds.has_reached(Fixture.WORLD_ID, WorldsState.WorldStatus.PROBED))
		. is_true()
	)
	(
		assert_bool(_state.worlds.has_reached(Fixture.WORLD_ID, WorldsState.WorldStatus.SURVEYED))
		. is_false()
	)
	assert_array(_found()).contains([PurposeReturns.FOUND_THREAT, PurposeReturns.FOUND_TARGETS])


func test_military_with_nothing_left_to_find() -> void:
	_trip(StartingStaff.SOLDIER)
	_debriefs.clear()
	_trip(StartingStaff.SOLDIER)
	assert_array(_found()).is_empty()


func test_scientific_surveys_and_finds_no_addresses() -> void:
	_facts().structures = WorldDef.Structures.RUINS
	_trip(StartingStaff.SCIENTIST)
	(
		assert_bool(_state.worlds.has_reached(Fixture.WORLD_ID, WorldsState.WorldStatus.SURVEYED))
		. is_true()
	)
	assert_str(_state.expeditions.documents.back()["kind"]).is_equal("survey_report")
	assert_int(_team_addresses()).is_equal(0)


func test_salvage_recovers_its_target() -> void:
	WorldProgress.raise_target(
		_state, Fixture.WORLD_ID, Fixture.ANCHOR_ID, TargetStates.State.RECOVERABLE
	)
	_trip(StartingStaff.ENGINEER, Fixture.ANCHOR_ID)
	assert_int(_state.worlds.targets.state_of(Fixture.WORLD_ID, Fixture.ANCHOR_ID)).is_equal(
		TargetStates.State.RECOVERED
	)
	assert_str(_state.expeditions.documents.back()["kind"]).is_equal("object")


func test_salvage_with_no_target_searches_and_brings_nothing() -> void:
	_trip(StartingStaff.ENGINEER)
	assert_bool(_state.worlds.targets.is_recoverable(Fixture.WORLD_ID, Fixture.ANCHOR_ID)).is_true()
	assert_array(_state.expeditions.documents).is_empty()
	assert_array(_found()).contains([PurposeReturns.FOUND_TARGETS])


func test_archaeological_on_ruins_can_find_an_address() -> void:
	_facts().structures = WorldDef.Structures.RUINS
	var found_any: bool = false
	for seed_value: int in 20:
		before_test()
		_facts().structures = WorldDef.Structures.RUINS
		_state.random.stream(ExpeditionSystem.ID).seed = seed_value
		_trip(StartingStaff.ANALYST)
		assert_bool(_state.archive.has_document(ProbeFixture.MARKS_DOCUMENT_ID)).is_true()
		if _team_addresses() > 0:
			found_any = true
			assert_array(_found()).contains([PurposeReturns.FOUND_ADDRESS])
	assert_bool(found_any).is_true()


func test_archaeological_copies_the_far_log_once() -> void:
	var listed: Array[String] = ConsoleLog.listed_keys(_state, Fixture.WORLD_ID)
	assert_array(listed).is_not_empty()
	_trip(StartingStaff.ANALYST)
	assert_int(_team_addresses()).is_equal(0)
	assert_bool(_state.worlds.is_log_copied(Fixture.WORLD_ID)).is_true()
	for key: String in listed:
		var entry: AddressEntry = _state.address_book.find(key)
		assert_object(entry).is_not_null()
		assert_int(entry.source).is_equal(AddressEntry.Source.CONSOLE)
	assert_array(_found()).contains([PurposeReturns.FOUND_ADDRESS])
	var book: int = _state.address_book.entries.size()
	_trip(StartingStaff.ANALYST)
	assert_array(_found()).not_contains([PurposeReturns.FOUND_ADDRESS])
	assert_int(PurposeReturns.copy_far_log(_state, Fixture.WORLD_ID)).is_equal(0)
	assert_int(_state.address_book.entries.size()).is_less_equal(book + 1)


func test_wasted_archaeological_trip_copies_nothing() -> void:
	Fixture.set_trip(_state, ExpeditionState.Purpose.ARCHAEOLOGICAL, Fixture.WORLD_ID)
	_state.expedition.day_results.append(ExpeditionState.DAY_WASTED)
	assert_bool(ExpeditionReturns.apply(_state, RandomNumberGenerator.new())).is_false()
	assert_bool(_state.worlds.is_log_copied(Fixture.WORLD_ID)).is_false()


func test_contact_meets_the_controller() -> void:
	_state.galaxy.get_world(Fixture.WORLD_ID).controller = FACTION
	_state.factions.alignment[FACTION] = FactionRules.Attitude.NEUTRAL
	_trip(StartingStaff.ANALYST)
	assert_bool(_state.factions.met.has(FACTION)).is_false()
	_state.expeditions.documents.clear()
	_trip(_medic_role())
	assert_bool(_state.factions.met.has(FACTION)).is_true()
	assert_int(FactionRules.attitude(_state, FACTION)).is_equal(FactionRules.Attitude.NEUTRAL)
	assert_array(_found()).contains([PurposeReturns.FOUND_CONTACT])


func test_contact_with_people_and_with_nobody() -> void:
	_trip(_medic_role())
	assert_array(_found()).is_empty()
	_facts().life = WorldDef.Life.PEOPLE
	_trip(_medic_role())
	var report: WorldReport = _state.worlds.report_of(Fixture.WORLD_ID)
	assert_int(report.confidence_of(WorldReport.Fact.LIFE)).is_equal(WorldReport.Confidence.GOOD)
	assert_array(_found()).contains([PurposeReturns.FOUND_CONTACT])


## The start crew has no medic: hire one for the Contact trips.
func _medic_role() -> StringName:
	if Fixture.person_of(_state, StartingStaff.MEDIC) == null:
		var medic := PersonState.new()
		medic.name = "Dr Test Medic"
		medic.role = StartingStaff.MEDIC
		medic.skill = 3
		_state.staff.add_person(medic)
	return StartingStaff.MEDIC


func test_blind_rule_by_purpose() -> void:
	_state.worlds.statuses[Fixture.WORLD_ID] = WorldsState.WorldStatus.LOCKED
	var plan := ExpeditionState.new()
	plan.world_id = Fixture.WORLD_ID
	for purpose: int in ExpeditionState.Purpose.values().slice(1):
		plan.purpose = purpose as ExpeditionState.Purpose
		var military: bool = purpose == ExpeditionState.Purpose.MILITARY
		assert_bool(ExpeditionRules.is_blind(_state, plan)).is_equal(not military)
	_trip(StartingStaff.SOLDIER)
	plan.purpose = ExpeditionState.Purpose.SCIENTIFIC
	assert_bool(ExpeditionRules.is_blind(_state, plan)).is_false()


func test_event_pools_by_purpose() -> void:
	var p := ExpeditionState.Purpose
	var expected: Dictionary[StringName, Array] = {
		&"false_bearings": [p.SCIENTIFIC, p.ARCHAEOLOGICAL],
		&"buried_chamber": [p.SALVAGE, p.ARCHAEOLOGICAL],
	}
	var facts: WorldFacts = ProbeFixture.facts()
	for id: StringName in expected:
		var def: FieldEventDef = FieldEvents.find(id)
		for purpose: int in p.values().slice(1):
			(
				assert_bool(def.fits(purpose, facts))
				. override_failure_message("%s on %d" % [id, purpose])
				. is_equal(purpose in expected[id])
			)
	for purpose: int in p.values().slice(1):
		assert_bool(FieldEvents.pool(purpose, facts).is_empty()).is_false()


func test_wasted_day_fails_salvage_and_archaeological_only() -> void:
	var expectations: Dictionary[int, bool] = {
		ExpeditionState.Purpose.MILITARY: true,
		ExpeditionState.Purpose.SCIENTIFIC: true,
		ExpeditionState.Purpose.ARCHAEOLOGICAL: false,
		ExpeditionState.Purpose.CONTACT: true,
	}
	for purpose: int in expectations:
		before_test()
		_medic_role()
		Fixture.set_trip(_state, purpose as ExpeditionState.Purpose, Fixture.WORLD_ID)
		_state.expedition.day_results.append(ExpeditionState.DAY_WASTED)
		var rng := RandomNumberGenerator.new()
		(
			assert_bool(ExpeditionReturns.apply(_state, rng))
			. override_failure_message(str(purpose))
			. is_equal(expectations[purpose])
		)
	before_test()
	WorldProgress.raise_target(
		_state, Fixture.WORLD_ID, Fixture.ANCHOR_ID, TargetStates.State.RECOVERABLE
	)
	Fixture.set_trip(_state, ExpeditionState.Purpose.SALVAGE, Fixture.WORLD_ID, Fixture.ANCHOR_ID)
	_state.expedition.day_results.append(ExpeditionState.DAY_WASTED)
	assert_bool(ExpeditionReturns.apply(_state, RandomNumberGenerator.new())).is_false()
	Fixture.set_trip(_state, ExpeditionState.Purpose.SALVAGE, Fixture.WORLD_ID)
	_state.expedition.day_results.append(ExpeditionState.DAY_WASTED)
	assert_bool(ExpeditionReturns.apply(_state, RandomNumberGenerator.new())).is_true()
