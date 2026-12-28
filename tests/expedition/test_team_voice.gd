## Tests for what a team leader says on the radio (owner, 2026-12-24): a hidden temper that stays
## with the person, the situation the team is in, a text in both languages for each of them, the
## voice kept with the conversation and its transcript, and older saves without one.
## Bible: docs/content/interface-rethink.md section 4 (How teams talk)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const RescueFixture := preload("res://tests/expedition/rescue_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

var _state: GameState
var _locale: String = ""


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_state = Fixture.state()


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func test_temper_stays_with_the_person_and_people_differ() -> void:
	var seen: Dictionary[int, bool] = {}
	for index: int in 60:
		var person := PersonState.new()
		person.id = StringName("person_%d" % index)
		person.name = "Dr Test %d" % index
		seen[PersonTemper.of(person)] = true
		var saved: PersonState = PersonState.from_dict(person.to_dict())
		assert_int(PersonTemper.of(saved)).is_equal(PersonTemper.of(person))
	assert_int(seen.size()).is_equal(PersonTemper.NAMES.size())


func test_every_voice_has_a_text_in_both_languages() -> void:
	var lines: Array[StringName] = [TeamVoice.HAIL_KEY]
	lines.append_array(TeamVoice.TEMPER_KEYS)
	for language: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(language)
		for temper: String in PersonTemper.NAMES:
			for situation: String in TeamVoice.SITUATIONS:
				for greeting: int in range(1, TeamVoice.GREETINGS + 1):
					_check_texts(lines, "%s/%s/%d" % [temper, situation, greeting])


## A call about trouble opens in the leader's temper and says what is happening, for every event
## that can hurt a team or cut it off.
func test_every_trouble_has_a_radio_line_in_both_languages() -> void:
	for language: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(language)
		for def: FieldEventDef in FieldEvents.all():
			if def.setback == FieldEventDef.Setback.WASTED:
				continue
			for temper: String in PersonTemper.NAMES:
				var voice: String = TeamVoice.about("%s/quiet/1" % temper, def.id)
				assert_int(TeamVoice.keys(TeamVoice.TROUBLE_KEY, voice).size()).is_equal(2)
				_check_texts([TeamVoice.TROUBLE_KEY], voice)
	assert_bool(TeamVoice.is_voice("dry/quiet/1/nothing")).is_false()


func _check_texts(lines: Array[StringName], voice: String) -> void:
	assert_bool(TeamVoice.is_voice(voice)).is_true()
	for line: StringName in lines:
		for key: StringName in TeamVoice.keys(line, voice):
			assert_str(String(TranslationServer.translate(key))).is_not_equal(String(key))


func test_the_situation_follows_the_world_and_the_team() -> void:
	RescueFixture.send(RescueFixture.simulation(_state))
	var plan: ExpeditionState = _state.expedition
	var facts: WorldFacts = WorldFactRules.facts_for_id(_state.galaxy, plan.world_id)
	facts.life = WorldDef.Life.PEOPLE
	assert_str(TeamVoice.situation(_state, plan)).is_equal("people")
	InjuryRules.injure(_state.staff.find_person(plan.leader_id), PersonState.Injury.LIGHT)
	assert_str(TeamVoice.situation(_state, plan)).is_equal("hurt")


func test_the_leader_answers_a_hail_in_their_own_voice() -> void:
	var talk: ConversationDef = load("res://data/conversations/conv_team_hail.tres")
	_state.conversation_defs[talk.id] = talk
	var simulation: Simulation = RescueFixture.simulation(_state)
	RescueFixture.send(simulation)
	assert_bool(simulation.submit(HailTeamCommand.new()).is_ok).is_true()
	var active: ActiveConversation = _state.conversations.active
	assert_str(active.voice).is_equal(TeamVoice.of(_state, _state.expedition))
	var def: ConversationDef = ConversationRules.active_def(_state)
	var said: String = ConversationText.text(_state, def.node(def.start))
	var words: PackedStringArray = []
	for key: StringName in TeamVoice.keys(TeamVoice.HAIL_KEY, active.voice):
		words.append(String(TranslationServer.translate(key)))
	assert_int(words.size()).is_equal(2)
	assert_str(said).is_equal(" ".join(words))
	var data: Dictionary = JSON.parse_string(JSON.stringify(active.to_dict()))
	assert_array(ActiveConversation.validate_dict(data)).is_empty()
	assert_str(ActiveConversation.from_dict(data).voice).is_equal(active.voice)
	ConversationRules.finish(_state, true)
	var record: TranscriptRecord = _state.conversations.transcripts.back()
	InjuryRules.injure(
		_state.staff.find_person(_state.expedition.leader_id), PersonState.Injury.LIGHT
	)
	assert_str(ConversationText.saved_line(_state, def.node(def.start), record)).ends_with(said)
	assert_array(TranscriptRecord.validate_dict(record.to_dict())).is_empty()


func test_a_talk_without_a_voice_keeps_the_plain_line() -> void:
	for voice: String in ["", "x", "dry/quiet/9", "dry/nowhere/1", "bold/quiet/1"]:
		assert_array(TeamVoice.keys(TeamVoice.HAIL_KEY, voice)).is_equal([TeamVoice.HAIL_KEY])
	assert_array(TeamVoice.keys(&"CONV_LINE", "dry/quiet/1")).is_equal([&"CONV_LINE"])
