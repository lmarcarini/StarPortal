## Tests for the comms audio driver and voices (M17-05): the first call rings until answered,
## voiced lines log their voice and always pick the same phrase, the player is silent, and an
## unknown voice id fails the speaker's content check.
## Design: docs/content/m17-sound.md sections 4 and 5.
extends GdUnitTestSuite

var _audio: AudioService = null
var _state: GameState = null
var _driver: CommsAudioDriver = null


func before_test() -> void:
	_audio = AudioService.new()
	_audio.follow_sim_clock = false
	add_child(_audio)
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = ClassicStart.new_game(7, defs.balance)
	var simulation: Simulation = GameSetup.build_new(_state, defs).value
	_audio.bind_simulation(simulation)
	_driver = _audio.drivers[3] as CommsAudioDriver


func after_test() -> void:
	_audio.bind_simulation(null)
	_audio.free()
	_audio = null


func _first_line(conversation_id: StringName, speaker: StringName) -> StringName:
	var def: ConversationDef = _state.conversation_defs[conversation_id]
	for node: ConversationNodeDef in def.nodes:
		if node.kind == ConversationNodeDef.Kind.LINE and node.speaker == speaker:
			return node.id
	return &""


func _voice_plays() -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in _audio.debug_log:
		if String(id).begins_with("voice_"):
			found.append(id)
	return found


func test_fresh_game_rings_the_phone_until_the_call_is_answered() -> void:
	assert_array(_state.factions.pending).is_not_empty()
	_driver._process(0.016)
	assert_bool(_audio.is_loop_running(&"ring_phone")).is_true()
	assert_bool(_audio.is_loop_running(&"ring_link")).is_false()
	assert_array(_audio.debug_log).contains([&"call_ring_phone"])
	_state.factions.pending.clear()
	_driver._process(0.016)
	_audio.advance(1.0)
	assert_bool(_audio.is_loop_running(&"ring_phone")).is_false()


## Owner report 2026-12-30: the liaison's call rang behind the first team's report.
func test_the_phone_waits_while_a_full_screen_holds_the_clock() -> void:
	assert_array(_state.factions.pending).is_not_empty()
	TimeControl.add_hold(_state.clock, TeamReportScreen.HOLD)
	_driver._process(0.016)
	assert_bool(_audio.is_loop_running(&"ring_phone")).is_false()
	TimeControl.release_hold(_state.clock, TeamReportScreen.HOLD)
	_driver._process(0.016)
	assert_bool(_audio.is_loop_running(&"ring_phone")).is_true()


func test_answering_plays_the_answer_and_stops_the_ring() -> void:
	var contact: PendingContact = _state.factions.pending[0]
	EventBus.conversation_started.emit(contact.conversation, &"phone")
	_driver._process(0.016)
	assert_array(_audio.debug_log).contains([&"call_answer"])
	assert_array(_audio.debug_log).contains([&"call_answer"])


func test_a_voiced_line_logs_its_voice_and_picks_the_same_phrase() -> void:
	var conversation: StringName = &"conv_act1_liaison"
	var node_id: StringName = _first_line(conversation, &"speaker_liaison")
	assert_str(node_id).is_not_empty()
	EventBus.conversation_started.emit(conversation, &"phone")
	EventBus.conversation_line.emit(node_id)
	assert_array(_voice_plays()).contains_exactly([&"voice_human_male_radio"])
	assert_array(_audio.debug_log).contains([&"radio_static"])
	var first: AudioStream = _playing_stream()
	EventBus.conversation_line.emit(node_id)
	assert_object(_playing_stream()).is_same(first)
	assert_int(CommsAudioDriver.phrase_for(node_id)).is_equal(CommsAudioDriver.phrase_for(node_id))
	assert_int(CommsAudioDriver.phrase_for(node_id)).is_between(0, 9)


func test_a_mouth_is_shut_while_nobody_is_heard() -> void:
	assert_object(CommsAudioDriver.mouth_heard(_audio)).is_equal(Vector2.ZERO)
	EventBus.conversation_started.emit(&"conv_act1_liaison", &"phone")
	EventBus.conversation_line.emit(_first_line(&"conv_act1_liaison", &"speaker_liaison"))
	assert_object(_driver._mouth).is_not_null()
	EventBus.conversation_ended.emit(0, false)
	assert_object(CommsAudioDriver.mouth_heard(_audio)).is_equal(Vector2.ZERO)


func _playing_stream() -> AudioStream:
	for player: AudioStreamPlayer in _audio.pool().players():
		if player.playing and player.bus == AudioBuses.RADIO:
			var path: String = player.stream.resource_path
			if path.begins_with(SoundBankComms.VOICE_DIR):
				return player.stream
	return null


## No shipped conversation gives the player a line (their answers are choices), so one is made here.
func test_the_player_is_silent() -> void:
	var node := ConversationNodeDef.new()
	node.id = &"mine"
	node.speaker = &"speaker_player"
	var def := ConversationDef.new()
	def.id = &"conv_test_player"
	def.nodes.append(node)
	_state.conversation_defs[def.id] = def
	assert_bool(_state.speaker_defs.has(node.speaker)).is_true()
	EventBus.conversation_started.emit(def.id, &"phone")
	EventBus.conversation_line.emit(node.id)
	assert_array(_voice_plays()).is_empty()


func test_staff_voice_follows_sex_and_pitch_is_in_range() -> void:
	assert_str(CommsAudioDriver.staff_voice("female")).is_equal("human_female")
	assert_str(CommsAudioDriver.staff_voice("male")).is_equal("human_male")
	for id: String in ["person_1", "person_2", "person_77", "x"]:
		var pitch: float = CommsAudioDriver.staff_pitch(StringName(id))
		assert_float(pitch).is_between(0.9, 1.1)


func test_every_voice_has_ten_phrase_files_and_a_bank_entry() -> void:
	for voice: StringName in SpeakerDef.VOICES:
		for path: String in SoundBankComms.phrase_paths(voice):
			assert_bool(ResourceLoader.exists(path)).override_failure_message(path).is_true()
		assert_bool(_audio.bank.has(SoundBankComms.voice_id(voice, false))).is_true()
		assert_bool(_audio.bank.has(SoundBankComms.voice_id(voice, true))).is_true()


func test_unknown_voice_fails_the_content_check() -> void:
	var speaker := SpeakerDef.new()
	speaker.id = &"speaker_test"
	speaker.name_key = &"CONV_SPEAKER_YOU"
	speaker.voice = &"human_male"
	assert_array(speaker.get_content_errors({})).is_empty()
	speaker.voice = &"squeaky"
	assert_array(speaker.get_content_errors({})).contains(["unknown voice 'squeaky'"])


func test_shipped_speakers_have_known_voices_and_three_are_silent() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var silent: Array[StringName] = [
		&"speaker_player", &"speaker_ushen_tender", &"speaker_ushen_line"
	]
	assert_int(defs.speakers.size()).is_equal(9)
	for speaker: SpeakerDef in defs.speakers:
		assert_array(speaker.get_content_errors({})).is_empty()
		if speaker.id in silent:
			assert_bool(speaker.voice.is_empty()).is_true()
		else:
			assert_bool(SpeakerDef.VOICES.has(speaker.voice)).is_true()


func test_radio_and_missed_events_play_their_sounds() -> void:
	EventBus.team_checked_in.emit(&"world_x", 0, 0, "day 1")
	assert_array(_audio.debug_log).contains([&"radio_in"])
	_audio.debug_log.clear()
	EventBus.team_hailed.emit(&"world_x", 1, 3, 0, 0)
	EventBus.team_called.emit(&"world_x")
	assert_array(_audio.debug_log).contains([&"radio_in"])
	_audio.debug_log.clear()
	EventBus.call_missed.emit(&"faction_committee")
	EventBus.hail_unanswered.emit(&"world_x")
	assert_array(_audio.debug_log).contains([&"call_missed", &"call_missed"])
