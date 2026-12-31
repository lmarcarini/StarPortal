## Tests for GateAudioDriver (M17-03): a full dial, a failed dial, loading an open Ring, the
## incoming seals, the gate events and the Gate bus low-pass following the view.
## Design: docs/content/m17-sound.md section 4.
extends GdUnitTestSuite

const DialFixture := preload("res://tests/gate/dial_fixture.gd")

var _audio: AudioService = null
var _driver: GateAudioDriver = null
var _state: GameState = null
var _simulation: Simulation = null


func before_test() -> void:
	_audio = AudioService.new()
	_audio.follow_sim_clock = false
	add_child(_audio)
	_driver = _find_driver()
	var balance := BalanceConfig.new()
	balance.capacitor_bank_capacity_mwh = DialFixture.CAPACITY_MWH
	balance.dial_duration_ticks = 7
	_state = DialFixture.state(balance, false)
	_simulation = DialFixture.simulation(_state)


func after_test() -> void:
	_audio.set_menu_muffle(false)
	_audio.free()
	_audio = null
	CommandFactory.reset()


func _find_driver() -> GateAudioDriver:
	for driver: AudioDriver in _audio.drivers:
		if driver is GateAudioDriver:
			return driver
	return null


func _count(id: StringName) -> int:
	return _audio.debug_log.count(id)


## One frame of the driver (0.2 s, longer than the gap between clunks).
func _frame() -> void:
	_driver._process(0.2)


## Advances the simulation one tick and runs a frame.
func _tick() -> void:
	_simulation.advance_tick()
	_frame()


func _dial(world: StringName) -> void:
	var address: GateAddress = DialFixture.address_of(_state.galaxy, world)
	assert_bool(_simulation.submit(DialCommand.create(address)).is_ok).is_true()


func _bind_and_settle() -> void:
	_audio.bind_simulation(_simulation)
	_frame()


func test_full_dial_plays_seals_final_burst_horizon_then_close() -> void:
	_bind_and_settle()
	_dial(DialFixture.OPEN_ID)
	for _i: int in 12:
		_tick()
		if _state.gate.mode == GateState.RingMode.LOCKED:
			break
	_frame()
	assert_int(_count(&"gate_seal")).is_equal(7)
	assert_int(_count(&"gate_seal_final")).is_equal(1)
	assert_int(_count(&"gate_open")).is_equal(1)
	assert_int(_count(&"gate_dial_hum")).is_equal(1)
	assert_int(_count(&"gate_horizon")).is_equal(1)
	assert_int(_count(&"gate_dial_fail")).is_equal(0)
	var log: Array[StringName] = _audio.debug_log
	assert_int(log.rfind(&"gate_seal")).is_less(log.find(&"gate_seal_final"))
	assert_int(log.find(&"gate_seal_final")).is_less(log.find(&"gate_open"))
	assert_bool(_audio.is_loop_running(GateAudioDriver.HORIZON)).is_true()
	_audio.advance(1.0)
	assert_bool(_audio.is_loop_running(GateAudioDriver.HUM)).is_false()
	assert_int(_count(&"gate_close")).is_equal(0)
	_simulation.submit(CloseWormholeCommand.new())
	_tick()
	assert_int(_count(&"gate_close")).is_equal(1)
	assert_int(_count(&"gate_open")).is_equal(1)


## Owner 2026-12-28: the opening is heard once the lock sequence has left the screen.
func test_the_burst_waits_for_the_lock_sequence() -> void:
	_bind_and_settle()
	_dial(DialFixture.OPEN_ID)
	for _i: int in 12:
		_tick()
		if _state.gate.mode == GateState.RingMode.LOCKED:
			break
		if _state.gate.mode == GateState.RingMode.DIALING and _i == 0:
			_state.clock.holds.append(GateDialFlow.HOLD)
	_frame()
	assert_int(_count(&"gate_seal_final")).is_equal(1)
	assert_int(_count(&"gate_open")).is_equal(0)
	assert_bool(_audio.is_loop_running(GateAudioDriver.HORIZON)).is_false()
	_state.clock.holds.erase(GateDialFlow.HOLD)
	_frame()
	_frame()
	assert_int(_count(&"gate_seal_final")).is_equal(1)
	assert_int(_count(&"gate_open")).is_equal(1)
	assert_bool(_audio.is_loop_running(GateAudioDriver.HORIZON)).is_true()


func test_hum_pitch_climbs_with_the_seals() -> void:
	assert_float(GateAudioDriver._hum_pitch(7)).is_greater(GateAudioDriver._hum_pitch(0))
	assert_float(GateAudioDriver._seal_pitch(7)).is_greater(GateAudioDriver._seal_pitch(1))
	_bind_and_settle()
	_dial(DialFixture.OPEN_ID)
	_tick()
	var first: float = _audio.loops().player_of(GateAudioDriver.HUM).pitch_scale
	_tick()
	_tick()
	var later: float = _audio.loops().player_of(GateAudioDriver.HUM).pitch_scale
	assert_float(later).is_greater(first)


func test_failed_dial_plays_fail_and_no_burst() -> void:
	_bind_and_settle()
	_dial(DialFixture.BURIED_ID)
	for _i: int in 12:
		_tick()
		if _state.gate.mode == GateState.RingMode.IDLE:
			break
	_frame()
	assert_int(_count(&"gate_dial_fail")).is_equal(1)
	assert_int(_count(&"gate_seal_final")).is_equal(0)
	assert_int(_count(&"gate_open")).is_equal(0)
	assert_int(_count(&"gate_horizon")).is_equal(0)
	_audio.advance(1.0)
	assert_bool(_audio.is_loop_running(GateAudioDriver.HUM)).is_false()


func test_binding_to_an_open_ring_starts_the_horizon_without_the_burst() -> void:
	_dial(DialFixture.OPEN_ID)
	for _i: int in 12:
		_simulation.advance_tick()
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.LOCKED)
	_bind_and_settle()
	assert_bool(_audio.is_loop_running(GateAudioDriver.HORIZON)).is_true()
	assert_array(_audio.debug_log).contains_exactly([&"gate_horizon"])


func test_incoming_wormhole_plays_eight_cold_seals() -> void:
	_bind_and_settle()
	_state.gate.incoming_faction = &"someone"
	_state.gate.incoming_conversation = &"talk"
	_state.gate.incoming_until_tick = _state.clock.tick + 60
	for _i: int in 12:
		_frame()
	assert_int(_count(&"gate_incoming_seal")).is_equal(8)
	assert_int(_count(&"gate_seal")).is_equal(0)


func test_gate_events_play_their_sounds() -> void:
	_bind_and_settle()
	EventBus.shutter_changed.emit(true)
	EventBus.shutter_changed.emit(false)
	EventBus.team_sent.emit(&"w", 0, [])
	EventBus.team_returned.emit(&"w", 0, true, [])
	EventBus.drone_launched.emit(&"w")
	assert_int(_count(&"gate_shutter_close")).is_equal(1)
	assert_int(_count(&"gate_shutter_open")).is_equal(1)
	assert_int(_count(&"gate_step_through")).is_equal(2)
	assert_int(_count(&"gate_drone_launch")).is_equal(1)


func test_every_gate_sound_has_its_files() -> void:
	for id: StringName in SoundBankGate.entries():
		var entry: SoundEntry = SoundBankGate.entries()[id]
		assert_int(entry.takes.size()).is_greater(0)
		for path: String in entry.takes:
			assert_bool(ResourceLoader.exists(path)).is_true()
		# The Drone in flight is heard while its feed has the Gate bus turned off.
		var bus: String = "Effects" if id == &"gate_drone_flight" else "Gate"
		assert_str(String(entry.bus)).is_equal(bus)


func test_gate_low_pass_follows_the_view() -> void:
	var gate: StringName = AudioBuses.GATE
	_audio.set_view(&"base")
	assert_bool(AudioBuses.is_effect_on(gate, AudioBuses.GATE_OFFSCREEN_EFFECT)).is_true()
	_audio.set_view(AudioService.GATE_VIEW)
	assert_bool(AudioBuses.is_effect_on(gate, AudioBuses.GATE_OFFSCREEN_EFFECT)).is_false()
	_audio.set_view(&"research")
	assert_bool(AudioBuses.is_effect_on(gate, AudioBuses.GATE_OFFSCREEN_EFFECT)).is_true()


## Owner 2026-12-31: each failure has its own sound; while the dialing screen is up it waits for the
## Ring to be seen (DialFailureShow plays it).
func test_each_failure_has_its_sound_once_the_ring_is_seen() -> void:
	_bind_and_settle()
	EventBus.dial_resolved.emit(DialOutcome.Kind.BLOCKED, "")
	EventBus.dial_resolved.emit(DialOutcome.Kind.NO_GATE, "")
	assert_int(_count(&"gate_fail_blocked")).is_equal(1)
	assert_int(_count(&"gate_fail_no_answer")).is_equal(1)
	TimeControl.add_hold(_state.clock, GateDialFlow.HOLD)
	EventBus.dial_resolved.emit(DialOutcome.Kind.BLOCKED, "")
	assert_int(_count(&"gate_fail_blocked")).is_equal(1)
	assert_int(_count(&"gate_dial_fail")).is_equal(0)
