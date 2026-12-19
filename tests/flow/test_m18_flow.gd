## M18 The simple location record end to end, with no UI: on the expedition fixture's game the
## Drone flies and fills only biome, atmosphere and temperature (nothing to report); a Survey (a
## soldier leads) learns the one threat level, which every field check then uses; the report
## pays the threat level once; the mission sheet's picker places and swaps people; and the
## Locations drawer's filters follow the record.
## Bible: docs/content/m18-simple-record.md
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const W := Fixture.WORLD_ID
const F := WorldReport.Fact
const C := WorldReport.Confidence
const FILTER := LocationIndexRules.Filter

var _state: GameState = null
var _simulation: Simulation = null


func before_test() -> void:
	TranslationServer.set_locale("en")
	_state = Fixture.state()
	ProbeFixture.set_loss(_state, 0)
	_simulation = Fixture.simulation(_state)
	_state.power.stored_mwh = 100000.0


func _confidence(fact: WorldReport.Fact) -> int:
	return _state.worlds.report_of(W).confidence_of(fact)


func test_drone_then_survey_then_report() -> void:
	_drone_fills_three_facts()
	_survey_learns_the_threat_level()
	_checks_use_the_one_level()
	_the_report_pays_once()


func test_the_picker_places_and_swaps() -> void:
	var draft := ExpeditionPlanDraft.for_world(W)
	var pick: TeamPick = Fixture.team(_state, StartingStaff.SOLDIER)
	var ids: Array[StringName] = [pick.leader_id]
	ids.append_array(pick.member_ids)
	for index: int in 3:
		draft.place(index, ids[index], 4)
	assert_array(draft.people).is_equal(ids.slice(0, 3))
	# Anyone may be swapped, not only the leader (owner, 2026-12-18).
	draft.swap(1, 2)
	assert_array(draft.people).is_equal([ids[0], ids[2], ids[1]])
	draft.place(0, ids[1], 4)
	assert_str(String(draft.leader_id())).is_equal(String(ids[1]))
	draft.place(2, ids[3], 4)
	assert_bool(draft.people.has(ids[0])).is_false()
	assert_int(draft.people.size()).is_equal(3)


func test_the_drawer_filters_follow_the_record() -> void:
	var entry := AddressEntry.create(
		_state.galaxy.address_of(W, _state.galaxy.home().origin_glyph).key(),
		AddressEntry.Source.DIALED,
		&""
	)
	entry.world_id = W
	_state.address_book.entries.append(entry)
	assert_bool(LocationIndexRules.known(_state).has(W)).is_true()
	assert_bool(LocationIndexRules.passes(_state, W, FILTER.NOT_SURVEYED)).is_true()
	assert_bool(LocationIndexRules.passes(_state, W, FILTER.PINNED)).is_false()
	_simulation.submit(PinAddressCommand.create(entry.address_key, true))
	assert_bool(LocationIndexRules.passes(_state, W, FILTER.PINNED)).is_true()
	Fixture.set_trip(_state, ExpeditionState.Purpose.SURVEY, W)
	ExpeditionReturns.apply(_state, RandomNumberGenerator.new(), [], {})
	assert_bool(LocationIndexRules.passes(_state, W, FILTER.NOT_SURVEYED)).is_false()
	assert_bool(LocationIndexRules.passes(_state, W, FILTER.REPORT_DUE)).is_true()


func _drone_fills_three_facts() -> void:
	ProbeFixture.open(_simulation)
	_state.probes.rack = maxi(_state.probes.rack, 1)
	assert_bool(_simulation.submit(LaunchDroneCommand.new()).is_ok).is_true()
	for fact: WorldReport.Fact in DroneFlightEffects.DRONE_FACTS:
		assert_int(_confidence(fact)).is_greater_equal(C.FAIR)
	for fact: WorldReport.Fact in [F.THREAT, F.TERRAIN, F.LIFE, F.THREAT_HOSTILE]:
		assert_int(_confidence(fact)).is_equal(C.NONE)
	assert_array(ReportRules.due(_state, W)).is_empty()


func _survey_learns_the_threat_level() -> void:
	Fixture.set_trip(_state, ExpeditionState.Purpose.SURVEY, W)
	assert_str(String(_state.staff.find_person(_state.expedition.leader_id).role)).is_equal(
		String(StartingStaff.SOLDIER)
	)
	assert_bool(ExpeditionReturns.apply(_state, RandomNumberGenerator.new(), [], {})).is_true()
	assert_int(_confidence(F.THREAT)).is_equal(C.GOOD)
	assert_bool(WorldReportRules.is_on_file(_state.worlds.report_of(W), F.THREAT)).is_true()


func _checks_use_the_one_level() -> void:
	var facts: WorldFacts = WorldFactRules.facts_for_id(_state.galaxy, W)
	var level: int = ThreatRules.highest_level(facts)
	for event_id: StringName in [&"loose_scree", &"stalkers"]:
		var event: FieldEventDef = FieldEvents.find(event_id)
		assert_int(FieldCheck.difficulty(event, facts)).is_equal(event.difficulty + level)


func _the_report_pays_once() -> void:
	var ids: Array[String] = []
	for line: ReportRules.Line in ReportRules.due(_state, W):
		ids.append(line.finding.id)
	assert_array(ids).contains([ReportRules.THREAT_LEVEL])
	var funds: int = _state.budget.funds_k
	var total: int = ReportRules.total_k(ReportRules.due(_state, W))
	assert_bool(_simulation.submit(ReportWorldCommand.create(W)).is_ok).is_true()
	assert_int(_state.budget.funds_k).is_equal(funds + total)
	assert_array(ReportRules.due(_state, W)).is_empty()
	assert_bool(ReportWorldCommand.create(W).validate(_state).is_ok).is_false()
