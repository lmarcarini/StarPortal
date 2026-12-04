## Tests for what every member of a returning team fills (M12-02, ProfessionReturns): each
## profession's fields to at least Measured whatever the purpose, what any team confirms by
## living there, the Analyst's retrievables, the Inhabitants threat left alone until people are
## found, what each member added, the members' fields on a trip whose purpose failed, and the
## world Visited.
## Bible: docs/content/location-record.md section 4 (Step 4)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

var _state: GameState


func before_test() -> void:
	_state = Fixture.state()


func _report() -> WorldReport:
	return _state.worlds.report_of(Fixture.WORLD_ID)


## A person of [param role], hired when the start crew has none.
func _person(role: StringName) -> PersonState:
	var person: PersonState = Fixture.person_of(_state, role)
	if person != null:
		return person
	person = PersonState.new()
	person.name = "Test " + String(role)
	person.role = role
	person.skill = 3
	_state.staff.add_person(person)
	return person


func test_each_profession_fills_its_fields_at_least_to_measured() -> void:
	for role: StringName in ProfessionReturns.FIELDS:
		before_test()
		var person: PersonState = _person(role)
		var found: Array[StringName] = []
		var added: Dictionary = ProfessionReturns.fill(_state, Fixture.WORLD_ID, [person], found)
		for fact: WorldReport.Fact in ProfessionReturns.FIELDS[role]:
			(
				assert_int(_report().confidence_of(fact))
				. override_failure_message("%s %s" % [role, WorldReport.FACT_NAMES[fact]])
				. is_greater_equal(WorldReport.Confidence.FAIR)
			)
		assert_bool(added.has(person.id)).is_true()


func test_any_team_confirms_the_environment_and_operational() -> void:
	ProfessionReturns.fill(_state, Fixture.WORLD_ID, [_person(StartingStaff.ANALYST)], [])
	for fact: WorldReport.Fact in ProfessionReturns.ANY_TEAM:
		assert_int(_report().confidence_of(fact)).is_equal(WorldReport.Confidence.GOOD)
	var operational: WorldReport.Entry = _report().entry_of(WorldReport.Fact.THREAT_OPERATIONAL)
	var assessment: ThreatRules.Assessment = ThreatRules.assess(
		ProbeFixture.facts(), ThreatRules.Category.OPERATIONAL
	)
	assert_array(operational.reasons).contains_exactly_in_any_order(assessment.reasons)


func test_the_analyst_marks_the_retrievables() -> void:
	var found: Array[StringName] = []
	ProfessionReturns.fill(_state, Fixture.WORLD_ID, [_person(StartingStaff.ANALYST)], found)
	assert_bool(_state.worlds.targets.is_recoverable(Fixture.WORLD_ID, Fixture.ANCHOR_ID)).is_true()
	assert_bool(_state.archive.has_document(ProbeFixture.MARKS_DOCUMENT_ID)).is_true()
	assert_array(found).contains([PurposeReturns.FOUND_TARGETS])


func test_no_analyst_marks_nothing() -> void:
	ProfessionReturns.fill(_state, Fixture.WORLD_ID, [_person(StartingStaff.SOLDIER)], [])
	(
		assert_bool(_state.worlds.targets.is_recoverable(Fixture.WORLD_ID, Fixture.ANCHOR_ID))
		. is_false()
	)


func test_inhabitants_threat_waits_for_people() -> void:
	var fact: WorldReport.Fact = WorldReport.Fact.THREAT_INHABITANTS
	var facts: WorldFacts = ProbeFixture.facts()
	var good: WorldReport.Confidence = WorldReport.Confidence.GOOD
	assert_bool(ProfessionReturns.raise_one(_state, Fixture.WORLD_ID, fact, good, facts)).is_false()
	_state.worlds.statuses[&"world_elsewhere"] = WorldsState.WorldStatus.CONTACTED
	assert_bool(ProfessionReturns.raise_one(_state, Fixture.WORLD_ID, fact, good, facts)).is_true()


func test_returns_name_what_each_member_added() -> void:
	var soldier: PersonState = _person(StartingStaff.SOLDIER)
	var medic: PersonState = _person(StartingStaff.MEDIC)
	var added: Dictionary = ProfessionReturns.fill(_state, Fixture.WORLD_ID, [soldier, medic], [])
	assert_array(added[soldier.id]).contains(["threat_hostile", "landmarks", "climate"])
	assert_array(added[medic.id]).contains(["threat_biological", "water"])
	assert_array(added[medic.id]).not_contains(["climate"])
	var again: Dictionary = ProfessionReturns.fill(_state, Fixture.WORLD_ID, [soldier, medic], [])
	assert_dict(again).is_empty()


func test_a_failed_purpose_still_fills_the_members_fields_and_visits() -> void:
	Fixture.set_trip(_state, ExpeditionState.Purpose.ARCHAEOLOGICAL, Fixture.WORLD_ID)
	_state.expedition.day_results.append(ExpeditionState.DAY_WASTED)
	var added: Dictionary = {}
	assert_bool(ExpeditionReturns.apply(_state, RandomNumberGenerator.new(), [], added)).is_false()
	assert_int(_report().confidence_of(WorldReport.Fact.TERRAIN)).is_equal(
		WorldReport.Confidence.GOOD
	)
	assert_int(_report().confidence_of(WorldReport.Fact.INSCRIPTIONS)).is_equal(
		WorldReport.Confidence.FAIR
	)
	assert_bool(added.is_empty()).is_false()
	assert_int(_state.worlds.status_of(Fixture.WORLD_ID)).is_equal(WorldsState.WorldStatus.VISITED)


func test_the_purpose_confirms_its_leaders_field() -> void:
	Fixture.set_trip(_state, ExpeditionState.Purpose.SALVAGE, Fixture.WORLD_ID)
	var added: Dictionary = {}
	assert_bool(ExpeditionReturns.apply(_state, RandomNumberGenerator.new(), [], added)).is_true()
	var engineer_fields: Array = ProfessionReturns.FIELDS[StartingStaff.ENGINEER]
	for fact: WorldReport.Fact in engineer_fields:
		assert_int(_report().confidence_of(fact)).is_equal(WorldReport.Confidence.GOOD)
	assert_array(added[_state.expedition.leader_id]).contains(["workable"])
