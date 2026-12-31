## Tests for a failed dial shown in the portal view (DialFailureShow): each failure dials on the
## panel first and then plays its own reason on the Ring with time held; a dial the Ring lacks the
## power for submits nothing and costs nothing; the view closes by itself; a card's dial does not
## leave the panel open.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing)
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null


func before_test() -> void:
	_simulation = Fixture.simulation()
	SimClock.start(_simulation)
	_holder = Control.new()
	_holder.size = Vector2(1920, 1080)
	_holder.theme = UiThemeBuilder.build(1.0)
	add_child(_holder)
	_view = VIEW.instantiate() as GateStationView
	_holder.add_child(_view)
	_view.setup(_simulation)


func after_test() -> void:
	SimClock.stop()
	_holder.free()


func _show() -> DialFailureShow:
	return _view.find_child("DialFailureShow", true, false) as DialFailureShow


func _dial(outcome: DialOutcome.Kind) -> void:
	_view.open_alien_panel()
	for glyph: int in Fixture.address_for(_simulation.state, outcome).coordinates:
		_view.get_alien_panel().press_glyph(glyph)
	(_view.get_alien_panel().find_child("DialKey", true, false) as DialSphere).pressed.emit()
	assert_bool(_view.get_alien_panel().is_locking()).is_true()


func _reason() -> HorizonFailure.Kind:
	return _view.get_ring_layer().failure.kind


func test_a_blocked_dial_says_so() -> void:
	_dial(DialOutcome.Kind.BLOCKED)
	_view.get_alien_panel().finish_lock()
	assert_int(_reason()).is_equal(HorizonFailure.Kind.BLOCKED)
	assert_bool(_view.portal.visible).is_true()
	assert_bool(_view.portal.is_busy()).is_true()
	assert_str(_view.portal.call_line).is_equal("PORTAL_FAIL_BLOCKED")
	assert_bool(_simulation.state.clock.holds.has(PortalView.HOLD)).is_true()


func test_too_little_charge_dials_for_show_only() -> void:
	for stored: float in [0.001, 0.0]:
		_simulation.state.power.stored_mwh = stored
		var tick: int = _simulation.state.clock.tick
		_view.get_alien_panel().clear_all()
		_dial(DialOutcome.Kind.LOCK)
		_view.get_alien_panel().finish_lock()
		assert_int(_reason()).is_equal(HorizonFailure.Kind.NO_CHARGE)
		assert_int(_simulation.state.clock.tick).is_equal(tick)
		assert_float(_simulation.state.power.stored_mwh).is_equal(stored)
		assert_array(_simulation.state.gate.dial_log).is_empty()
		_show().skip()
		assert_array(_simulation.state.clock.holds).is_empty()


func test_the_view_closes_by_itself_and_the_face_is_back() -> void:
	_dial(DialOutcome.Kind.BLOCKED)
	_view.get_alien_panel().finish_lock()
	var ring: RingLayer = _view.get_ring_layer()
	ring.advance(HorizonFailure.SECONDS[HorizonFailure.Kind.BLOCKED] + 0.1)
	_show()._process(0.0)
	assert_bool(_view.portal.visible).is_true()
	ring.advance(RingLayer.FAIL_SECONDS)
	_show()._process(0.0)
	assert_bool(_view.portal.visible).is_false()
	assert_bool(_view.get_alien_panel().visible).is_true()
	assert_array(_simulation.state.clock.holds).is_empty()


func test_a_cards_failed_dial_leaves_the_panel_closed() -> void:
	var address: GateAddress = Fixture.address_for(_simulation.state, DialOutcome.Kind.BLOCKED)
	_view.get_console().select_destination(GateDestination.of(address, ""))
	_view.get_console().press_main_key()
	_view.get_alien_panel().finish_lock()
	assert_bool(_show().is_playing()).is_true()
	_show().skip()
	assert_bool(_view.get_alien_panel().visible).is_false()
	assert_bool(_view.portal.visible).is_false()


func test_a_lock_plays_no_failure() -> void:
	_dial(DialOutcome.Kind.LOCK)
	_view.get_alien_panel().finish_lock()
	assert_bool(_show().is_playing()).is_false()
	assert_bool(_view.portal.visible).is_true()
