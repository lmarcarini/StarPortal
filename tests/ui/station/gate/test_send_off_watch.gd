## Tests for the send-off of a team not sent from the portal view (owner 2026-12-21): a mission
## order's team going through asks for the Gate, opens the portal view with time held and the
## keys waiting, and once they are through the view closes and the order shuts the wormhole; with
## the view already up nothing changes.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null
var _watch: SendOffWatch = null


func before_test() -> void:
	_simulation = Fixture.simulation(Fixture.state())
	SimClock.start(_simulation)
	_holder = Control.new()
	_holder.size = Vector2(1920, 1080)
	_holder.theme = UiThemeBuilder.build(1.0)
	add_child(_holder)
	_view = VIEW.instantiate() as GateStationView
	_holder.add_child(_view)
	_view.setup(_simulation)
	_watch = _view.find_child("SendOffWatch", true, false) as SendOffWatch


func after_test() -> void:
	SimClock.stop()
	_holder.free()


func _state() -> GameState:
	return _simulation.state


## Orders a mission and runs the clock until its team goes through (or gives up).
func _order_and_run() -> void:
	var address: GateAddress = DialFixture.address_of(_state().galaxy, Fixture.WORLD_ID)
	var order: OrderMissionCommand = OrderMissionCommand.create(
		address, Fixture.WORLD_ID, Fixture.team(_state())
	)
	assert_bool(_simulation.submit(order).is_ok).is_true()
	SimClock.set_speed_index(3)
	SimClock.resume()
	SimClock.advance_by_seconds(5.0)


func test_an_orders_send_off_is_seen_in_the_portal_view_with_time_held() -> void:
	_order_and_run()
	assert_int(_state().expeditions.order.phase).is_equal(MissionOrder.Phase.CLOSING)
	assert_bool(_view.portal.visible).is_true()
	assert_bool(_watch.is_watching()).is_true()
	assert_bool(_view.portal.is_busy()).is_true()
	var tick: int = _state().clock.tick
	SimClock.advance_by_seconds(5.0)
	assert_int(_state().clock.tick).is_equal(tick)
	assert_int(_state().gate.mode).is_equal(GateState.RingMode.LOCKED)


func test_the_view_closes_after_the_team_and_the_order_shuts_the_wormhole() -> void:
	_order_and_run()
	_watch.advance(1.0)
	assert_bool(_view.portal.visible).is_true()
	_view.get_floor().snap_all()
	_watch.advance(SendOffWatch.LINGER * 0.5)
	assert_bool(_view.portal.visible).is_true()
	_watch.advance(SendOffWatch.LINGER)
	assert_bool(_view.portal.visible).is_false()
	assert_bool(_watch.is_busy()).is_false()
	SimClock.advance_by_seconds(2.0)
	assert_int(_state().expeditions.order.phase).is_equal(MissionOrder.Phase.DONE)
	assert_int(_state().gate.mode).is_equal(GateState.RingMode.IDLE)


func test_it_asks_for_the_gate_when_another_view_is_shown() -> void:
	_view.hide()
	var asked: Array[bool] = [false]
	_view.send_off_started.connect(
		func() -> void:
			asked[0] = true
			_view.show()
	)
	_order_and_run()
	assert_bool(asked[0]).is_true()
	assert_bool(_view.portal.visible).is_true()


func test_a_team_sent_from_the_view_does_not_close_it() -> void:
	ProbeFixture.open(_simulation)
	_view.portal.open()
	_simulation.submit(SendTeamCommand.create(Fixture.team(_state())))
	assert_bool(_state().expeditions.is_out_at(Fixture.WORLD_ID)).is_true()
	assert_bool(_watch.is_watching()).is_false()
	assert_bool(_view.portal.visible).is_true()
