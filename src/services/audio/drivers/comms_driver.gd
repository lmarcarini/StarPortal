class_name CommsAudioDriver
extends AudioDriver
## Driver of the comms sounds (docs/content/m17-sound.md sections 4 and 5): rings while a
## contact is pending, answer and end clicks, missed calls, radio squelch, and the voice phrase
## of each conversation line. Reads the simulation and the EventBus only.

## Loop keys of the two rings.
const LOOP_PHONE: StringName = &"ring_phone"
const LOOP_LINK: StringName = &"ring_link"
## Pitch range of a staff voice (from the person's id).
const STAFF_PITCH_MIN: float = 0.9
const STAFF_PITCH_MAX: float = 1.1
## Seconds a mouth is ahead of its sound: lips shape a syllable before it is heard.
const MOUTH_LEADS: float = 0.04

var _conversation: StringName = &""
var _channel: StringName = &""
var _voice_player: AudioStreamPlayer = null
var _voice_stream: AudioStream = null
## What a mouth does with the phrase playing, and how late it is heard, in seconds.
var _mouth: VoiceMouth = null
var _latency: float = 0.0
var _static_player: AudioStreamPlayer = null
var _static_stream: AudioStream = null


## The phrase (0..9) of line [param node_id]: the same line always gives the same one.
static func phrase_for(node_id: StringName) -> int:
	return absi(String(node_id).hash()) % SoundBankComms.PHRASES


## The pitch (0.9 to 1.1) of the staff voice of [param person_id], fixed by the id.
static func staff_pitch(person_id: StringName) -> float:
	var fraction: float = float(absi(String(person_id).hash()) % 1000) / 999.0
	return lerpf(STAFF_PITCH_MIN, STAFF_PITCH_MAX, fraction)


## The voice id for a person of [param sex] ("female" or anything else is male).
static func staff_voice(sex: String) -> StringName:
	return &"human_female" if sex == "female" else &"human_male"


func _on_bind() -> void:
	listen(EventBus.conversation_started, _on_started)
	listen(EventBus.conversation_line, _on_line)
	listen(EventBus.conversation_ended, _on_ended)
	listen(EventBus.call_missed, _on_missed_faction)
	listen(EventBus.team_call_missed, _on_missed_world)
	listen(EventBus.hail_unanswered, _on_missed_world)
	listen(EventBus.team_called, _on_radio_world)
	listen(EventBus.team_checked_in, _on_radio_world.unbind(3))
	listen(EventBus.team_hailed, _on_radio_world.unbind(4))


func _on_unbind() -> void:
	service.stop_loop(LOOP_PHONE, 0.2)
	service.stop_loop(LOOP_LINK, 0.2)
	_stop_voice()
	_conversation = &""


func _update(_delta: float) -> void:
	var held: bool = state().clock.mode == ClockState.Mode.HELD
	_ring(LOOP_PHONE, &"call_ring_phone", &"phone", held)
	_ring(LOOP_LINK, &"call_ring_link", &"incoming", held)


## Rings loop [param id] under [param key] while a contact on [param channel] is pending. Quiet
## while the clock is [param held]: a conversation or another full screen (the team report, the
## portal view) hides the ANSWER key, so the ring waits until the player can answer.
func _ring(key: StringName, id: StringName, channel: StringName, held: bool) -> void:
	var wanted: bool = false
	if not held:
		for contact: PendingContact in state().factions.pending:
			wanted = wanted or contact.channel == channel
	if wanted:
		service.start_loop(id, key)
	elif service.is_loop_running(key):
		service.stop_loop(key, 0.15)


func _on_started(conversation_id: StringName, channel: StringName) -> void:
	_conversation = conversation_id
	_channel = channel
	if channel == &"phone" or channel == &"incoming":
		service.play(&"call_answer")


func _on_ended(_uid: int, _cut_off: bool) -> void:
	_stop_voice()
	service.play(&"call_end")


func _on_missed_faction(_faction: StringName) -> void:
	service.play(&"call_missed")


func _on_missed_world(_world: StringName) -> void:
	service.play(&"call_missed")


func _on_radio_world(_world: StringName) -> void:
	service.play(&"radio_in")


## Plays the phrase of the line [param node_id] for its speaker, if the speaker has a voice.
func _on_line(node_id: StringName) -> void:
	_stop_voice()
	var def: ConversationDef = state().conversation_defs.get(_conversation)
	var node: ConversationNodeDef = null if def == null else def.node(node_id)
	if node == null or node.speaker.is_empty():
		return
	var speaker: SpeakerDef = state().speaker_defs.get(node.speaker)
	if speaker == null:
		return
	var voice: StringName = speaker.voice
	var pitch: float = speaker.voice_pitch
	var radio: bool = _channel == &"phone"
	if node.speaker == TeamContactRules.LEADER_SPEAKER:
		radio = true
		var leader: PersonState = TeamContactRules.leader(state())
		if leader != null:
			voice = staff_voice(str(leader.appearance.get("sex", "")))
			pitch = staff_pitch(leader.id)
	if voice.is_empty():
		return
	_play_phrase(voice, pitch, radio, phrase_for(node_id))


func _play_phrase(voice: StringName, pitch: float, radio: bool, phrase: int) -> void:
	var id: StringName = SoundBankComms.voice_id(voice, radio)
	_voice_player = service.play(id, pitch, phrase)
	_voice_stream = null if _voice_player == null else _voice_player.stream
	_mouth = null if _voice_stream == null else VoiceMouth.of(_voice_stream)
	_latency = AudioServer.get_output_latency()
	if radio:
		_static_player = service.play(&"radio_static")
		_static_stream = null if _static_player == null else _static_player.stream


## How the mouth of whoever speaks in a conversation stands now, as [param of] plays it: how open
## (0 to 1) and how wide (1) or round (-1); zero while nobody is heard.
static func mouth_heard(of: AudioService) -> Vector2:
	for driver: AudioDriver in of.drivers:
		if driver is CommsAudioDriver:
			return (driver as CommsAudioDriver).mouth_now()
	return Vector2.ZERO


## The mouth of whoever is heard now ([method mouth_heard]).
func mouth_now() -> Vector2:
	if _mouth == null or not is_instance_valid(_voice_player):
		return Vector2.ZERO
	if _voice_player.stream != _voice_stream or not _voice_player.playing:
		return Vector2.ZERO
	if _voice_player.stream_paused:
		return Vector2.ZERO
	var since: float = AudioServer.get_time_since_last_mix() - _latency + MOUTH_LEADS
	return _mouth.at(_voice_player.get_playback_position() + since * _voice_player.pitch_scale)


func _stop_voice() -> void:
	if _voice_player != null and is_instance_valid(_voice_player):
		if _voice_player.stream == _voice_stream:
			_voice_player.stop()
	if _static_player != null and is_instance_valid(_static_player):
		if _static_player.stream == _static_stream:
			_static_player.stop()
	_voice_player = null
	_mouth = null
	_static_player = null
