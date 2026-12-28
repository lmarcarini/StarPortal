## Tests for what the base knows of the people away (TeamHealth, owner 2026-12-28): only what it
## last heard, or everything with the Health tracker, the portal open or not.
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Trouble during the day)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const RescueFixture := preload("res://tests/expedition/rescue_fixture.gd")

var _state: GameState
var _plan: ExpeditionState
var _leader: PersonState


func before_test() -> void:
	TranslationServer.set_locale("en")
	_state = Fixture.state()
	var simulation: Simulation = Fixture.simulation(_state)
	RescueFixture.send(simulation)
	simulation.submit(CloseWormholeCommand.new())
	_plan = _state.expedition
	_leader = _state.staff.find_person(_plan.leader_id)


func after_test() -> void:
	TranslationServer.set_locale("en")


func _kinds() -> Array[StringName]:
	var kinds: Array[StringName] = []
	for entry: AlertEntry in AlertRules.current(_state):
		kinds.append(entry.kind)
	return kinds


func test_an_injury_away_is_unknown_until_heard() -> void:
	InjuryRules.injure(_leader, PersonState.Injury.LIGHT)
	assert_bool(TeamHealth.shows_injury(_state, _leader)).is_false()
	assert_str(PersonnelText.where(_state, _leader)).not_contains("injury")
	assert_str(TeamCardText.health(_state, _plan)).is_empty()
	assert_array(_kinds()).not_contains([&"team_hurt"])
	TeamContactRules.hear(_state)
	assert_bool(TeamHealth.shows_injury(_state, _leader)).is_true()
	_plan.clear()
	assert_bool(TeamHealth.shows_injury(_state, _leader)).is_true()


func test_the_tracker_shows_it_with_the_portal_closed() -> void:
	_state.flags[ResearchPerks.HEALTH_TRACKER] = true
	assert_str(TeamCardText.health(_state, _plan)).contains("everyone is well")
	InjuryRules.injure(_leader, PersonState.Injury.SERIOUS)
	assert_bool(TeamHealth.shows_injury(_state, _leader)).is_true()
	assert_str(TeamCardText.health(_state, _plan)).contains(_leader.name)
	assert_array(_kinds()).contains([&"team_hurt"])


func test_the_tracker_warns_of_a_team_cut_off_before_it_is_missing() -> void:
	_plan.trouble = HeldTrouble.create(&"watchers", FieldEventDef.Setback.MISSED, _leader)
	assert_bool(TeamHealth.in_trouble(_state, _plan)).is_false()
	_state.flags[ResearchPerks.HEALTH_TRACKER] = true
	assert_array(_kinds()).contains([&"team_in_trouble"])
	assert_str(TeamCardText.health(_state, _plan)).contains("cut off")


func test_the_log_keeps_a_team_s_days_until_it_is_home() -> void:
	var args: Dictionary = {"reason": "field_event", "event_id": "fever", "outcome": "light"}
	var entry := LogEntry.create(_state.clock.tick, &"expedition", _plan.world_id, args)
	_state.operations_log.entries.append(entry)
	assert_array(LogBookRules.entries(_state, &"all", "", {})).not_contains([entry])
	_plan.clear()
	assert_array(LogBookRules.entries(_state, &"all", "", {})).contains([entry])
