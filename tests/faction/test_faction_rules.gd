## Tests for FactionRules (M4-04, M12-05): saved alignment steps, the Committee as a faction,
## one step at a time within Hostile..Allied, the cause cap, unknown factions and meeting.
## Bible: docs/content/location-record.md section 7; docs/content/m4-core-systems.md section 2
extends GdUnitTestSuite

const KINDRED: StringName = &"faction_kindred"
const A := FactionRules.Attitude

var _state: GameState


func before_test() -> void:
	_state = ClassicStart.new_game(1)
	_state.factions.alignment[KINDRED] = A.NEUTRAL


func test_attitude_is_the_saved_step() -> void:
	for step: int in [A.HOSTILE, A.UNFRIENDLY, A.NEUTRAL, A.FRIENDLY, A.ALLIED]:
		_state.factions.alignment[KINDRED] = step
		assert_int(FactionRules.attitude(_state, KINDRED)).is_equal(step)


func test_committee_starts_neutral_and_is_always_known() -> void:
	var committee: StringName = FactionRules.COMMITTEE
	assert_bool(FactionRules.is_known(_state, committee)).is_true()
	assert_int(FactionRules.attitude(_state, committee)).is_equal(A.NEUTRAL)


func test_change_moves_one_step_at_a_time_and_clamps() -> void:
	_state.factions.alignment[KINDRED] = A.FRIENDLY
	assert_int(FactionRules.change(_state, KINDRED, 3, &"CAUSE_GIFT")).is_equal(1)
	assert_int(FactionRules.attitude(_state, KINDRED)).is_equal(A.ALLIED)
	assert_int(FactionRules.change(_state, KINDRED, 1, &"CAUSE_GIFT")).is_equal(0)
	assert_int(FactionRules.change(_state, KINDRED, -9, &"CAUSE_GIFT")).is_equal(-4)
	assert_int(FactionRules.attitude(_state, KINDRED)).is_equal(A.HOSTILE)
	var events: Array[SimEvent] = _state.events.drain()
	assert_int(events.size()).is_equal(5)
	assert_str(String(events[0].name)).is_equal("alignment_changed")
	assert_array(events[0].args).is_equal([KINDRED, A.ALLIED, 1])
	assert_array(events[1].args).is_equal([KINDRED, A.FRIENDLY, -1])
	assert_array(events[4].args).is_equal([KINDRED, A.HOSTILE, -1])


func test_causes_are_capped_at_ten() -> void:
	for index: int in 12:
		_state.clock.tick = index
		FactionRules.change(
			_state, KINDRED, 1 if index % 2 == 0 else -1, StringName("C_%d" % index)
		)
	var causes: Array = _state.factions.causes[KINDRED]
	assert_int(causes.size()).is_equal(10)
	var first: Dictionary = causes[0]
	assert_str(str(first["key"])).is_equal("C_2")
	assert_int(first["delta"]).is_equal(1)


func test_committee_moves_by_steps_like_any_faction() -> void:
	var committee: StringName = FactionRules.COMMITTEE
	assert_int(FactionRules.change(_state, committee, -2, &"CAUSE_IGNORED")).is_equal(-2)
	assert_int(FactionRules.attitude(_state, committee)).is_equal(A.HOSTILE)
	var causes: Array = _state.factions.causes[committee]
	var last: Dictionary = causes[-1]
	assert_str(str(last["key"])).is_equal("CAUSE_IGNORED")
	var names: Array[String] = []
	for event: SimEvent in _state.events.drain():
		names.append(String(event.name))
	assert_array(names).is_equal(["alignment_changed", "alignment_changed"])


func test_unknown_faction_changes_nothing() -> void:
	var before: Dictionary = _state.to_dict()
	assert_int(FactionRules.change(_state, &"faction_nobody", 1, &"X")).is_equal(0)
	assert_dict(_state.to_dict()).is_equal(before)
	assert_int(FactionRules.attitude(_state, &"faction_nobody")).is_equal(A.NEUTRAL)


func test_meet_once_and_log_line() -> void:
	assert_bool(FactionRules.meet(_state, KINDRED)).is_true()
	assert_bool(FactionRules.meet(_state, KINDRED)).is_false()
	assert_array(_state.factions.met).contains([KINDRED])
	var events: Array[SimEvent] = _state.events.drain()
	assert_int(events.size()).is_equal(1)
	var entries: Array[LogEntry] = LogRules.entries_for(events[0].name, events[0].args, _state, 10)
	assert_str(String(entries[0].kind)).is_equal("faction")
	assert_str(str(entries[0].args["faction_id"])).is_equal("faction_kindred")


func test_attitude_keys_are_translated() -> void:
	for key: StringName in FactionRules.ATTITUDE_KEYS:
		TranslationServer.set_locale("en")
		assert_str(TranslationServer.translate(key)).is_not_equal(String(key))
		TranslationServer.set_locale("pt_BR")
		assert_str(TranslationServer.translate(key)).is_not_equal(String(key))
	TranslationServer.set_locale("en")
	assert_str(FactionRules.attitude_key(A.ALLIED)).is_equal("ATTITUDE_ALLIED")
