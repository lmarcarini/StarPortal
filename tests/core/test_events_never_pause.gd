## Events never pause the game (game-design.md#time-real-time-with-pause): a system posting a
## notice (research done, capacitors installed, document received) leaves a running SimClock
## running at its speed, and the notice reaches EventBus.notice_posted and a toast. Uses its
## own clock instance; restores the EventBus binding.
## Bible: game-design.md#time-real-time-with-pause
extends GdUnitTestSuite

const SimClockScript = preload("res://src/core/sim_clock.gd")

var _clock: SimClockScript
var _simulation: Simulation
var _previous_bus_simulation: Simulation
var _notices: Array[StringName] = []
var _toasts: Array[String] = []


## Posts each of the notices the systems post, on one tick.
class NoticeSystem:
	extends SimSystem

	var _at_tick: int

	func _init(at_tick: int) -> void:
		_at_tick = at_tick

	func get_id() -> StringName:
		return &"notices"

	func tick(state: GameState) -> void:
		if state.clock.tick != _at_tick:
			return
		for reason: StringName in [
			ResearchSystem.NOTICE_REASON, PowerSystem.NOTICE_REASON, DocumentDelivery.NOTICE_REASON
		]:
			state.events.post(&"notice_posted", [reason])


func before_test() -> void:
	_notices.clear()
	_toasts.clear()
	_previous_bus_simulation = EventBus._simulation
	_clock = SimClockScript.new()
	_clock.set_process(false)
	add_child(_clock)
	var systems: Array[SimSystem] = [NoticeSystem.new(2)]
	_simulation = Simulation.new(ClassicStart.new_game(1), systems)
	EventBus.notice_posted.connect(_on_notice)


func after_test() -> void:
	EventBus.notice_posted.disconnect(_on_notice)
	_clock.stop()
	_clock.free()
	EventBus.bind_simulation(_previous_bus_simulation)


func _on_notice(reason: StringName) -> void:
	_notices.append(reason)


func _on_toast(line: String, _seconds: float) -> void:
	_toasts.append(line)


func test_notices_never_pause_a_running_clock() -> void:
	_simulation.state.clock.speed_index = 3
	_simulation.state.clock.is_paused = false
	_clock.start(_simulation)
	assert_int(_clock.advance_by_seconds(1.0)).is_equal(10)
	assert_int(_clock.get_mode()).is_equal(ClockState.Mode.RUNNING)
	assert_int(_simulation.state.clock.speed_index).is_equal(3)
	assert_array(_notices).is_equal(
		[&"research_done", &"capacitors_installed", &"document_received"]
	)


func test_each_notice_shows_a_translated_toast() -> void:
	var toasts := EventToasts.new(_on_toast)
	add_child(toasts)
	_simulation.state.clock.is_paused = false
	_clock.start(_simulation)
	_clock.advance_by_seconds(3.0)
	toasts.free()
	assert_int(_toasts.size()).is_equal(3)
	for reason: StringName in _notices:
		var key: StringName = EventToasts.key_of(reason)
		assert_str(tr(key)).is_not_equal(String(key))
		assert_bool(_toasts.has(tr(key))).is_true()
