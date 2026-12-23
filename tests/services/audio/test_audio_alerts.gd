## Tests for the alerts driver (M17-06): klaxon and siren loops, pause reason tones, burst
## coalescing, the time bar clicks. Each test builds its own AudioService (not the autoload).
## Design: docs/content/m17-sound.md section 4.
extends GdUnitTestSuite

var _audio: AudioService = null
var _driver: AlertsAudioDriver = null
var _simulation: Simulation = null


func before_test() -> void:
	_audio = AudioService.new()
	_audio.follow_sim_clock = false
	add_child(_audio)
	for driver: AudioDriver in _audio.drivers:
		if driver is AlertsAudioDriver:
			_driver = driver as AlertsAudioDriver
	_simulation = Simulation.new(GameState.new())
	_simulation.state.clock.mode = ClockState.Mode.RUNNING


func after_test() -> void:
	_audio.bind_simulation(null)
	_audio.free()
	_audio = null
	_driver = null


## Binds and runs the first (silent) frame.
func _bind() -> void:
	_audio.bind_simulation(_simulation)
	_frame()
	_audio.debug_log.clear()


func _frame() -> void:
	_driver._process(0.016)


func test_every_pause_reason_has_a_tone_with_a_file() -> void:
	var reasons: Array[StringName] = [
		DocumentDelivery.NOTICE_REASON,
		ResearchSystem.NOTICE_REASON,
		PowerSystem.NOTICE_REASON,
		GateSystem.INCOMING_NOTICE,
	]
	assert_array(reasons).contains_exactly_in_any_order(SoundBankAlerts.PAUSE_REASONS)
	var seen: Dictionary = {}
	for reason: StringName in reasons:
		var entry: SoundEntry = _audio.bank.get_entry(AlertsAudioDriver.pause_tone(reason))
		assert_object(entry).is_not_null()
		assert_bool(FileAccess.file_exists(entry.takes[0])).is_true()
		assert_bool(seen.has(entry.takes[0])).is_false()
		seen[entry.takes[0]] = true
	assert_bool(_audio.bank.has(SoundBankAlerts.PAUSE_FALLBACK)).is_true()


func test_every_alerts_entry_has_its_files() -> void:
	for id: StringName in SoundBankAlerts.entries():
		var entry: SoundEntry = _audio.bank.get_entry(id)
		for path: String in entry.takes:
			assert_bool(FileAccess.file_exists(path)).override_failure_message(path).is_true()


func test_pause_reason_plays_its_tone_and_no_time_click() -> void:
	_bind()
	EventBus.time_mode_changed.emit(ClockState.Mode.PAUSED)
	EventBus.pause_requested.emit(&"research_done")
	_frame()
	assert_array(_audio.debug_log).contains_exactly([&"alert_pause_research_done"])


func test_notice_plays_its_tone_and_no_time_click() -> void:
	_bind()
	EventBus.notice_posted.emit(&"document_received")
	_frame()
	assert_array(_audio.debug_log).contains_exactly([&"alert_pause_document_received"])


func test_a_notice_whose_event_sounds_adds_no_tone() -> void:
	_bind()
	EventBus.research_done.emit(&"p", &"r")
	for reason: StringName in AlertsAudioDriver.HEARD_ALREADY:
		EventBus.notice_posted.emit(reason)
	_frame()
	assert_array(_audio.debug_log).contains_exactly([&"alert_good"])


func test_unknown_pause_reason_uses_the_generic_tone() -> void:
	_bind()
	EventBus.pause_requested.emit(&"something_new")
	_frame()
	assert_array(_audio.debug_log).contains_exactly([&"alert_pause_generic"])


func test_player_pause_resume_and_speed_click() -> void:
	_bind()
	EventBus.time_mode_changed.emit(ClockState.Mode.PAUSED)
	_frame()
	assert_array(_audio.debug_log).contains_exactly([&"time_pause"])
	_audio.debug_log.clear()
	EventBus.time_mode_changed.emit(ClockState.Mode.RUNNING)
	EventBus.speed_changed.emit(2)
	_frame()
	assert_array(_audio.debug_log).contains_exactly([&"time_resume", &"time_speed"])


func test_a_system_hold_makes_no_time_click() -> void:
	_bind()
	EventBus.time_mode_changed.emit(ClockState.Mode.HELD)
	_frame()
	EventBus.time_mode_changed.emit(ClockState.Mode.RUNNING)
	_frame()
	assert_array(_audio.debug_log).is_empty()


func test_ten_notices_in_one_tick_log_one() -> void:
	_bind()
	for uid: int in range(10):
		EventBus.request_offered.emit(uid)
	_frame()
	assert_array(_audio.debug_log).contains_exactly([&"alert_notice"])


func test_alert_events_map_to_their_sounds() -> void:
	_bind()
	EventBus.team_distress.emit(&"w")
	EventBus.research_done.emit(&"p", &"r")
	EventBus.committee_warning.emit(&"x")
	EventBus.staff_arrived.emit(&"s")
	EventBus.incursion_warning.emit(&"d")
	EventBus.game_failed.emit(&"c")
	_frame()
	(
		assert_array(_audio.debug_log)
		. contains_exactly_in_any_order(
			[
				&"alert_distress",
				&"alert_good",
				&"alert_bad",
				&"alert_notice",
				&"alert_incursion_warning",
				&"alert_failed",
			]
		)
	)


func test_klaxon_loops_until_answered() -> void:
	_bind()
	EventBus.incoming_wormhole.emit(&"f")
	assert_bool(_audio.is_loop_running(AlertsAudioDriver.KLAXON_KEY)).is_true()
	EventBus.incoming_answered.emit(&"f")
	_audio.advance(1.0)
	assert_bool(_audio.is_loop_running(AlertsAudioDriver.KLAXON_KEY)).is_false()


func test_klaxon_stops_when_ignored_or_closed() -> void:
	_bind()
	EventBus.incoming_wormhole.emit(&"f")
	EventBus.incoming_ignored.emit(&"f")
	_audio.advance(1.0)
	assert_bool(_audio.is_loop_running(AlertsAudioDriver.KLAXON_KEY)).is_false()
	EventBus.incoming_wormhole.emit(&"f")
	EventBus.wormhole_closed.emit(&"gone")
	_audio.advance(1.0)
	assert_bool(_audio.is_loop_running(AlertsAudioDriver.KLAXON_KEY)).is_false()


func test_incursion_alarm_loops_until_ended() -> void:
	_bind()
	EventBus.incursion_breached.emit()
	assert_bool(_audio.is_loop_running(AlertsAudioDriver.INCURSION_KEY)).is_true()
	EventBus.incursion_ended.emit({})
	_audio.advance(2.0)
	assert_bool(_audio.is_loop_running(AlertsAudioDriver.INCURSION_KEY)).is_false()


func test_bind_to_a_game_with_an_incoming_wormhole_starts_the_klaxon() -> void:
	_simulation.state.gate.incoming_faction = &"f"
	_audio.bind_simulation(_simulation)
	assert_bool(_audio.is_loop_running(AlertsAudioDriver.KLAXON_KEY)).is_true()
	assert_bool(_audio.is_loop_running(AlertsAudioDriver.INCURSION_KEY)).is_false()


func test_bind_to_a_game_in_a_breach_starts_the_alarm() -> void:
	_simulation.state.incursion.phase = IncursionState.Phase.BREACH
	_audio.bind_simulation(_simulation)
	assert_bool(_audio.is_loop_running(AlertsAudioDriver.INCURSION_KEY)).is_true()
