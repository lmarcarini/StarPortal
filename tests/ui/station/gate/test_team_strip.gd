## Tests for seeing many teams (M10-04): the team card shows the team on the Ring's world, else
## the one picked on its strip; the strip has a tab per team only with two or more out; texts
## name each team by number; the rescue alert is about the missing team; overdue alerts come
## one per team; the Log keeps the team number.
## Bible: docs/content/m10-many-teams.md section 3
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const OTHER: StringName = &"world_extra_0"

var _state: GameState = null
var _first: ExpeditionState = null
var _second: ExpeditionState = null


func before_test() -> void:
	_state = Fixture.state()
	Fixture.set_trip(_state, ExpeditionState.Purpose.MILITARY, Fixture.WORLD_ID)
	_first = _state.expeditions.at_world(Fixture.WORLD_ID)
	var leader: PersonState = Fixture.person_of(
		_state, StartingStaff.SCIENTIST, _state.expeditions.away_ids()
	)
	_second = _state.expeditions.free_slot()
	var purpose: ExpeditionState.Purpose = ExpeditionState.Purpose.SCIENTIFIC
	_second.depart(TeamPick.create(leader.id), OTHER, purpose, _state.clock.tick + 60)
	_second.number = _state.expeditions.take_number()


func _card() -> TeamCard:
	var card := TeamCard.new()
	var simulation: Simulation = Fixture.simulation(_state)
	add_child(card)
	card.setup(simulation)
	auto_free(card)
	return card


func test_card_shows_the_picked_team_and_the_ring_world_team_first() -> void:
	var card: TeamCard = _card()
	assert_object(card.shown_team()).is_same(_first)
	card._process(0.0)
	assert_array(card.get_strip().get_numbers()).is_equal([1, 2])
	assert_bool(card.get_strip().visible).is_true()
	card.get_strip().press(2)
	assert_object(card.shown_team()).is_same(_second)
	_state.gate.mode = GateState.RingMode.LOCKED
	_state.gate.connected_world_id = Fixture.WORLD_ID
	assert_object(card.shown_team()).is_same(_first)


func test_strip_hidden_with_one_team() -> void:
	_second.clear()
	var card: TeamCard = _card()
	card._process(0.0)
	assert_bool(card.get_strip().visible).is_false()


func test_card_texts_name_the_team_by_number() -> void:
	assert_str(TeamCardText.title(_state, _second)).starts_with("T-2 · ")
	assert_str(TeamCardText.call_sign(0)).is_equal("T-1")
	assert_str(TeamCardText.call_sign(7)).is_equal("T-7")


func test_rescue_alert_is_about_the_missing_team() -> void:
	_second.mode = ExpeditionState.Mode.MISSING
	_second.missed_tick = _state.clock.tick
	assert_object(RescueForecast.team(_state)).is_same(_second)
	assert_str(RescueAlertText.title(_state)).starts_with("T-2 ")
	assert_str(RescueAlertText.stack_entry(_state)).starts_with("T-2 ")
	assert_int(RescueForecast.window_ticks_left(_state)).is_greater(0)


func test_one_overdue_alert_per_team() -> void:
	_first.overdue = true
	_second.overdue = true
	var overdue: Array = AlertRules.current(_state).filter(
		func(entry: AlertEntry) -> bool: return entry.kind == &"team_overdue"
	)
	assert_int(overdue.size()).is_equal(2)
	var first_alert: AlertEntry = overdue[0]
	assert_str(AlertText.line(first_alert, _state)).contains("T-")


func test_log_entries_keep_the_team_number() -> void:
	var sent: Array[LogEntry] = LogRules.entries_for(
		&"team_sent", [OTHER, _second.purpose, ["Ann"], false], _state, 0
	)
	var sent_number: int = sent[0].args["number"]
	assert_int(sent_number).is_equal(2)
	_state.operations_log.entries.append(sent[0])
	assert_str(ExpeditionLogText.call_sign(sent[0].args)).starts_with("T-2")
	_second.clear()
	var back: Array[LogEntry] = LogRules.entries_for(
		&"team_returned", [OTHER, 2, true, ["Ann"]], _state, 10
	)
	var back_number: int = back[0].args["number"]
	assert_int(back_number).is_equal(2)
