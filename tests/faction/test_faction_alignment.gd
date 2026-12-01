## Tests for M12-05 faction alignment: the traits (Antagonist caps at Unfriendly, Steadfast
## ignores requests, Receptive gains one step from a Contact trip once, Territorial loses one to
## an uninvited Survey or Salvage), requests moving several factions either way, and the Log
## line and wire card of each move in English and Brazilian Portuguese.
## Bible: docs/content/location-record.md section 7
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const A := FactionRules.Attitude
const T := FactionDef.Trait
const PURPOSE := ExpeditionState.Purpose
const KINDRED: StringName = &"faction_kindred"
const OSSAR: StringName = &"faction_ossar"
const HEARTH: StringName = &"world_hearth"

var _state: GameState


func before_test() -> void:
	TranslationServer.set_locale("en")
	_state = StoryFixture.state()
	_faction(KINDRED, A.NEUTRAL, [])
	_faction(OSSAR, A.UNFRIENDLY, [])


func after_test() -> void:
	TranslationServer.set_locale("en")


func _faction(id: StringName, step: int, traits: Array[T]) -> FactionDef:
	var def := FactionDef.new()
	def.id = id
	def.name_key = StringName("FACTION_" + String(id).trim_prefix("faction_").to_upper())
	def.start_alignment = step
	def.traits = traits
	_state.faction_defs[id] = def
	_state.factions.alignment[id] = step
	return def


func _step(id: StringName) -> int:
	return FactionRules.attitude(_state, id)


## The Log takes every event posted, as the simulation does.
func _log_events() -> void:
	for event: SimEvent in _state.events.drain():
		for entry: LogEntry in LogRules.entries_for(event.name, event.args, _state, 0):
			_state.operations_log.add(entry)


func test_antagonist_never_rises_above_unfriendly() -> void:
	_faction(OSSAR, A.HOSTILE, [T.ANTAGONIST])
	assert_int(FactionRules.change(_state, OSSAR, 3, &"X")).is_equal(1)
	assert_int(_step(OSSAR)).is_equal(A.UNFRIENDLY)
	assert_int(FactionRules.change(_state, OSSAR, 1, &"X")).is_equal(0)
	assert_int(FactionRules.change(_state, OSSAR, -1, &"X")).is_equal(-1)
	# Already above the cap (an old save, or a trait added later): a rise never lowers it.
	_state.factions.alignment[OSSAR] = A.FRIENDLY
	assert_int(FactionRules.change(_state, OSSAR, 1, &"X")).is_equal(0)
	assert_int(_step(OSSAR)).is_equal(A.FRIENDLY)
	assert_int(FactionRules.change(_state, OSSAR, -1, &"X")).is_equal(-1)
	assert_int(_step(OSSAR)).is_equal(A.NEUTRAL)
	var def := FactionDef.new()
	def.name_key = &"X"
	def.traits = [T.ANTAGONIST, T.ANTAGONIST]
	def.start_alignment = A.NEUTRAL
	var errors: Array[String] = def.get_content_errors({})
	assert_str("\n".join(errors)).contains("cannot start above Unfriendly")
	assert_str("\n".join(errors)).contains("twice")
	var committee := FactionDef.new()
	committee.name_key = &"X"
	committee.uses_confidence = true
	assert_array(committee.get_content_errors({})).is_empty()
	committee.traits = [T.TERRITORIAL]
	assert_str("\n".join(committee.get_content_errors({}))).contains("Committee takes no traits")


func test_steadfast_ignores_requests_but_not_story_choices() -> void:
	_faction(KINDRED, A.NEUTRAL, [T.STEADFAST])
	var moves: Dictionary[StringName, int] = {KINDRED: 1, OSSAR: 1}
	assert_int(AlignmentRules.apply_request_moves(_state, moves)).is_equal(1)
	assert_int(_step(KINDRED)).is_equal(A.NEUTRAL)
	assert_int(_step(OSSAR)).is_equal(A.NEUTRAL)
	var choice := ChangeStandingEffect.new()
	choice.faction = KINDRED
	choice.delta = 1
	assert_bool(StoryRules.apply(_state, choice, &"conv_x")).is_true()
	assert_int(_step(KINDRED)).is_equal(A.FRIENDLY)


func test_receptive_gains_once_from_contact_and_saves_it() -> void:
	_faction(KINDRED, A.NEUTRAL, [T.RECEPTIVE])
	assert_bool(AlignmentRules.contact_trip(_state, OSSAR)).is_false()
	assert_bool(AlignmentRules.contact_trip(_state, KINDRED)).is_true()
	assert_int(_step(KINDRED)).is_equal(A.FRIENDLY)
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state.to_dict()))
	assert_array(GameState.validate_dict(data)).is_empty()
	var loaded: GameState = GameState.from_dict(data)
	loaded.faction_defs = _state.faction_defs
	assert_array(loaded.factions.contact_gained).is_equal([KINDRED])
	assert_bool(AlignmentRules.contact_trip(loaded, KINDRED)).is_false()
	assert_int(FactionRules.attitude(loaded, KINDRED)).is_equal(A.FRIENDLY)


func test_contact_trip_to_a_receptive_world() -> void:
	_faction(KINDRED, A.NEUTRAL, [T.RECEPTIVE])
	var found: Array[StringName] = []
	PurposeReturns.contact(_state, HEARTH, found)
	PurposeReturns.contact(_state, HEARTH, found)
	assert_int(_step(KINDRED)).is_equal(A.FRIENDLY)
	assert_array(_state.factions.met).contains([KINDRED])


func test_territorial_loses_a_step_to_uninvited_survey_or_salvage() -> void:
	_faction(KINDRED, A.NEUTRAL, [T.TERRITORIAL])
	assert_bool(AlignmentRules.intrudes(PURPOSE.MILITARY)).is_true()
	assert_bool(AlignmentRules.intrudes(PURPOSE.SALVAGE)).is_true()
	for purpose: int in [PURPOSE.SCIENTIFIC, PURPOSE.ARCHAEOLOGICAL, PURPOSE.CONTACT, PURPOSE.NONE]:
		assert_bool(AlignmentRules.intrudes(purpose)).is_false()
		assert_bool(AlignmentRules.team_trip(_state, HEARTH, purpose)).is_false()
	assert_bool(AlignmentRules.team_trip(_state, HEARTH, PURPOSE.MILITARY)).is_true()
	assert_int(_step(KINDRED)).is_equal(A.UNFRIENDLY)
	assert_bool(AlignmentRules.team_trip(_state, HEARTH, PURPOSE.SALVAGE)).is_true()
	assert_int(_step(KINDRED)).is_equal(A.HOSTILE)
	var cause: Dictionary = _state.factions.causes[KINDRED][-1]
	assert_str(str(cause["key"])).is_equal("CAUSE_TEAM_TRESPASS")
	_state.factions.alignment[KINDRED] = A.FRIENDLY
	assert_bool(AlignmentRules.team_trip(_state, HEARTH, PURPOSE.MILITARY)).is_false()
	_faction(KINDRED, A.NEUTRAL, [])
	assert_bool(AlignmentRules.team_trip(_state, HEARTH, PURPOSE.MILITARY)).is_false()


func test_a_returning_survey_answers_to_a_territorial_faction() -> void:
	var game: GameState = Fixture.state()
	var def := FactionDef.new()
	def.id = &"faction_test_people"
	def.traits = [T.TERRITORIAL]
	game.faction_defs[def.id] = def
	game.factions.alignment[def.id] = A.NEUTRAL
	game.galaxy.get_world(Fixture.WORLD_ID).controller = def.id
	Fixture.set_trip(game, ExpeditionState.Purpose.MILITARY, Fixture.WORLD_ID)
	ExpeditionReturns.apply(game, RandomNumberGenerator.new())
	assert_int(FactionRules.attitude(game, def.id)).is_equal(A.UNFRIENDLY)


func test_request_moves_several_factions_either_way() -> void:
	var def: RequestDef = _state.request_defs[&"request_test"]
	def.faction = OSSAR
	def.reward_moves = {OSSAR: 1, KINDRED: -1}
	def.penalty_moves = {OSSAR: -1}
	def.decline_moves = {KINDRED: 1}
	var uid: int = StoryRulesItems.offer_request(_state, def.id)
	RequestRules.accept(_state, uid)
	RequestRules._close(
		_state, RequestRules.find(_state, uid), RequestRecord.RequestState.FULFILLED
	)
	assert_int(_step(OSSAR)).is_equal(A.NEUTRAL)
	assert_int(_step(KINDRED)).is_equal(A.UNFRIENDLY)
	var cause: Dictionary = _state.factions.causes[OSSAR][-1]
	assert_str(str(cause["key"])).is_equal("CAUSE_REQUEST")
	var failed: int = StoryRulesItems.offer_request(_state, def.id)
	RequestRules.accept(_state, failed)
	RequestRules._close(
		_state, RequestRules.find(_state, failed), RequestRecord.RequestState.FAILED
	)
	assert_int(_step(OSSAR)).is_equal(A.UNFRIENDLY)
	var declined: int = StoryRulesItems.offer_request(_state, def.id)
	RequestRules.decline(_state, declined)
	assert_int(_step(KINDRED)).is_equal(A.NEUTRAL)
	assert_array(RequestText.preview_lines(def)).contains(
		["Reward: The Kindred one step colder, The Ossar one step warmer"]
	)


func test_request_moves_are_validated() -> void:
	var def := RequestDef.new()
	def.faction = OSSAR
	def.title_key = &"T"
	def.text_key = &"T"
	def.objective = [FlagIsCondition.new()]
	def.reward_moves = {OSSAR: 2, FactionRules.COMMITTEE: 1}
	var committee := FactionDef.new()
	committee.uses_confidence = true
	var defs: Dictionary[StringName, DefBase] = {
		OSSAR: _state.faction_defs[OSSAR], FactionRules.COMMITTEE: committee
	}
	var text: String = "\n".join(def.get_content_errors(defs))
	assert_str(text).contains("move of 'faction_ossar' is 2, not one step")
	assert_str(text).contains("move of 'faction_committee' is not a faction with an alignment")
	assert_array(def.get_references()).is_equal([OSSAR, FactionRules.COMMITTEE])


func test_each_move_is_a_log_line_and_a_wire_card() -> void:
	_state.events.drain()
	FactionRules.change(_state, KINDRED, 2, &"X")
	_log_events()
	var cards: Array[WireCardData] = WireRules.alignment_moves(_state)
	assert_int(cards.size()).is_equal(2)
	assert_str(String(cards[0].kind)).is_equal("alignment_changed")
	assert_str(cards[0].detail).is_equal("The Kindred are now Allied.")
	assert_str(cards[1].detail).is_equal("The Kindred are now Friendly.")
	assert_bool(cards[0].dismissible).is_true()
	assert_str(cards[0].key()).is_not_equal(cards[1].key())
	assert_str(tr(cards[0].title_key)).is_equal("ALIGNMENT")
	var cards_all: Array[WireCardData] = WireRules.extra_cards(_state)
	(
		assert_int(
			cards_all.filter(func(c: WireCardData) -> bool: return c.kind == cards[0].kind).size()
		)
		. is_equal(2)
	)
	var entry: LogEntry = _state.operations_log.entries[-1]
	assert_str(ArchiveLogRow.line_for(entry, _state)).is_equal("The Kindred are now Allied.")
	TranslationServer.set_locale("pt_BR")
	assert_str(ArchiveLogRow.alignment_line(entry.args)).contains("Novo alinhamento de")
	assert_str(ArchiveLogRow.alignment_line(entry.args)).contains(tr(&"ATTITUDE_ALLIED"))
	assert_str(tr(cards[0].title_key)).is_equal("ALINHAMENTO")


func test_new_strings_translate() -> void:
	var keys: Array[StringName] = [
		&"LOG_LINE_ALIGNMENT",
		&"WIRE_ALIGNMENT_CHANGED",
		&"CAUSE_REQUEST",
		&"CAUSE_TEAM_TRESPASS",
		&"STORY_FX_ALIGNMENT_UP",
		&"STORY_FX_ALIGNMENT_DOWN",
		&"STORY_FX_ALIGNMENT_UP_MANY",
		&"STORY_FX_ALIGNMENT_DOWN_MANY",
		&"COND_ALIGNMENT_AT_LEAST",
		&"COND_ALIGNMENT_BELOW",
		&"FACTION_ALIGNMENT_LINE",
		&"FACTION_CONFIDENCE_LINE",
		&"DIALOG_ALIGNMENT",
	]
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for key: StringName in keys:
			assert_str(tr(key)).override_failure_message(key).is_not_equal(String(key))
