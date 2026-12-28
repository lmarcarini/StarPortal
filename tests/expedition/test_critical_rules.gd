## Tests for critical injuries (CriticalRules, owner 2026-12-28): when a serious injury is critical,
## the day it leaves to live, coming home in time, dying away, what the base knows of it, and saves.
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Critical injuries)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const RescueFixture := preload("res://tests/expedition/rescue_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const DAY: int = TimeMath.TICKS_PER_DAY
const CRITICAL: PersonState.Injury = PersonState.Injury.CRITICAL

var _state: GameState
var _simulation: Simulation
var _plan: ExpeditionState
var _leader: PersonState
var _posted: Array[StringName] = []


func before_test() -> void:
	TranslationServer.set_locale("en")
	_state = Fixture.state()
	_simulation = Fixture.simulation(_state)
	_posted.clear()
	_simulation.event_posted.connect(
		func(event_name: StringName, _args: Array) -> void: _posted.append(event_name)
	)


func after_test() -> void:
	TranslationServer.set_locale("en")


func _send(size: int = 4) -> void:
	RescueFixture.send(_simulation, size)
	_simulation.submit(CloseWormholeCommand.new())
	_plan = _state.expedition
	_leader = _state.staff.find_person(_plan.leader_id)


func _world(high: bool) -> WorldFacts:
	var facts := WorldFacts.new()
	facts.radiation = WorldDef.Radiation.HIGH if high else WorldDef.Radiation.NORMAL
	return facts


func _seriously_wound() -> void:
	var serious: FieldEventDef.Setback = FieldEventDef.Setback.SERIOUS
	_state.expeditions.acting = _plan
	ExpeditionFieldDay.land(_state, HeldTrouble.create(&"buried_chamber", serious, _leader))
	_state.expeditions.acting = null


func test_serious_is_critical_on_a_high_threat_world_or_a_second_time() -> void:
	var person := PersonState.new()
	assert_bool(CriticalRules.turns_critical(person, _world(true))).is_true()
	assert_bool(CriticalRules.turns_critical(person, _world(false))).is_false()
	InjuryRules.injure(person, PersonState.Injury.LIGHT)
	assert_bool(CriticalRules.turns_critical(person, _world(false))).is_false()
	InjuryRules.injure(person, PersonState.Injury.SERIOUS)
	assert_bool(CriticalRules.turns_critical(person, _world(false))).is_true()


func test_a_second_serious_injury_in_the_field_is_critical() -> void:
	_send()
	_seriously_wound()
	assert_int(_leader.injury).is_equal(PersonState.Injury.SERIOUS)
	_seriously_wound()
	assert_int(_leader.injury).is_equal(CRITICAL)
	assert_int(_leader.recovery_left).is_equal(DAY)
	assert_int(InjuryRules.check_skill(_leader)).is_equal(1)
	assert_str(TripPages.open_page(_state, _plan.number).days[-1]["outcome"]).is_equal("critical")
	_leader.recovery_left = 100
	_seriously_wound()
	assert_int(_leader.recovery_left).is_equal(100)


func test_a_medic_prevents_it() -> void:
	_send()
	InjuryRules.injure(_leader, PersonState.Injury.SERIOUS)
	_state.staff.find_person(_plan.members[0]).role = StartingStaff.MEDIC
	_seriously_wound()
	assert_int(_leader.injury).is_equal(PersonState.Injury.SERIOUS)


func test_home_in_time_they_heal_as_from_a_serious_injury() -> void:
	_send()
	Fixture.advance(_simulation, DAY + DAY / 2)
	InjuryRules.injure(_leader, CRITICAL)
	Fixture.advance(_simulation, DAY)
	assert_bool(_plan.is_out()).is_false()
	assert_object(_state.staff.find_person(_leader.id)).is_not_null()
	assert_int(_leader.injury).is_equal(PersonState.Injury.SERIOUS)
	assert_int(_leader.recovery_left).is_greater(7 * DAY)
	assert_str(_state.expeditions.trips[-1].injuries[String(_leader.id)]).is_equal("critical")


func test_out_of_time_they_die_and_leave_the_roster_when_the_trip_ends() -> void:
	_send()
	var next: PersonState = _state.staff.find_person(_plan.members[0])
	InjuryRules.injure(_leader, CRITICAL)
	Fixture.advance(_simulation, DAY - 1)
	assert_int(_leader.injury).is_equal(CRITICAL)
	Fixture.advance(_simulation, 1)
	assert_int(_leader.injury).is_equal(PersonState.Injury.DEAD)
	assert_object(_state.staff.find_person(_leader.id)).is_not_null()
	assert_object(TeamContactRules.leader(_state)).is_same(next)
	assert_array(_posted).not_contains([&"member_deceased"])
	Fixture.advance(_simulation, DAY + 1)
	assert_bool(_plan.is_out()).is_false()
	assert_object(_state.staff.find_person(_leader.id)).is_null()
	assert_array(_posted).contains([&"member_deceased", &"team_returned"])
	var page: TripPage = _state.expeditions.trips[-1]
	assert_str(page.injuries[String(_leader.id)]).is_equal("deceased")
	assert_array(TripPage.validate_dict(page.to_dict())).is_empty()


func test_a_team_with_nobody_alive_is_lost() -> void:
	_send(1)
	InjuryRules.injure(_leader, CRITICAL)
	Fixture.advance(_simulation, DAY)
	assert_bool(_plan.is_out()).is_false()
	assert_object(_state.staff.find_person(_leader.id)).is_null()
	assert_array(_posted).contains([&"team_lost"])
	assert_str(_state.expeditions.trips[-1].injuries[String(_leader.id)]).is_equal("deceased")


func test_a_death_before_a_rescue_is_not_undone_by_it() -> void:
	_state.flags.erase(ResearchPerks.RING_RADIO)
	_simulation = RescueFixture.simulation(_state, 0)
	RescueFixture.send_and_miss(_simulation)
	_plan = _state.expedition
	_leader = _state.staff.find_person(_plan.leader_id)
	_leader.injury = PersonState.Injury.DEAD
	_state.random.stream(ExpeditionSystem.ID).seed = _seed_that_spares()
	ProbeFixture.open(_simulation)
	Fixture.advance(_simulation, ExpeditionRescue.SIGNAL_TICKS + 2)
	assert_bool(_plan.is_out()).is_false()
	assert_object(_state.staff.find_person(_leader.id)).is_null()


# A seed under which the living of the team survive the rescue.
func _seed_that_spares() -> int:
	var living: Array[PersonState] = TeamHealth.living(_state, _plan)
	var facts: WorldFacts = WorldFactRules.facts_for_id(_state.galaxy, _plan.world_id)
	var rng := RandomNumberGenerator.new()
	for candidate: int in 10_000:
		rng.seed = candidate
		if SurvivalRules.roll(living, facts, 0, rng).is_empty():
			return candidate
	return -1


func test_without_a_radio_an_open_portal_brings_the_team_home() -> void:
	_state.flags.erase(ResearchPerks.RING_RADIO)
	_send()
	Fixture.advance(_simulation, 8 * 60)
	InjuryRules.injure(_leader, CRITICAL)
	Fixture.advance(_simulation, 10)
	assert_bool(_plan.is_out()).is_true()
	ProbeFixture.open(_simulation)
	Fixture.advance(_simulation, 1)
	assert_bool(_plan.is_out()).is_false()
	assert_str(_state.expeditions.trips[-1].outcome).is_equal("early")
	assert_object(_state.staff.find_person(_leader.id)).is_not_null()


func test_with_a_radio_the_team_waits_for_the_order() -> void:
	_state.flags[ResearchPerks.RING_RADIO] = true
	_send()
	Fixture.advance(_simulation, 8 * 60)
	InjuryRules.injure(_leader, CRITICAL)
	ProbeFixture.open(_simulation)
	Fixture.advance(_simulation, 1)
	assert_bool(_plan.is_out()).is_true()
	assert_str(TeamVoice.situation(_state, _plan)).is_equal("critical")
	(
		assert_bool(
			_simulation.submit(OrderTeamCommand.create(TeamContactRules.Order.COME_HOME)).is_ok
		)
		. is_true()
	)
	Fixture.advance(_simulation, 1)
	assert_bool(_plan.is_out()).is_false()


func test_the_tracker_shows_the_time_left_and_the_death() -> void:
	_send()
	InjuryRules.injure(_leader, CRITICAL)
	assert_str(PersonnelText.where(_state, _leader)).not_contains("ritical")
	_state.flags[ResearchPerks.HEALTH_TRACKER] = true
	assert_str(TeamCardText.health(_state, _plan)).contains("critical").contains("to live")
	assert_str(PersonnelText.where(_state, _leader)).contains("Critical injury")
	var alerts: Array[AlertEntry] = AlertRules.current(_state).filter(
		func(entry: AlertEntry) -> bool: return entry.kind == &"team_critical"
	)
	assert_int(alerts.size()).is_equal(1)
	assert_str(AlertText.line(alerts[0])).contains("1 d").not_contains("{")
	Fixture.advance(_simulation, DAY)
	assert_str(TeamCardText.health(_state, _plan)).contains("has died")
	assert_str(PersonnelText.where(_state, _leader)).contains("Died on the mission")


func test_without_the_tracker_the_roster_never_tells_of_a_death() -> void:
	_send()
	InjuryRules.injure(_leader, CRITICAL)
	TeamContactRules.hear(_state)
	Fixture.advance(_simulation, DAY)
	assert_int(_leader.injury).is_equal(PersonState.Injury.DEAD)
	assert_str(PersonnelText.where(_state, _leader)).contains("when last heard")


func test_a_critical_injury_survives_a_save() -> void:
	_send()
	InjuryRules.injure(_leader, CRITICAL)
	_leader.recovery_left = 321
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state.staff.to_dict()))
	assert_array(StaffState.validate_dict(data)).is_empty()
	var loaded: PersonState = StaffState.from_dict(data).find_person(_leader.id)
	assert_int(loaded.injury).is_equal(CRITICAL)
	assert_int(loaded.recovery_left).is_equal(321)
