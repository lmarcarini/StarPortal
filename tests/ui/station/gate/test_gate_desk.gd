## Tests for the gate desk (diegetic portal controls, step 1): in the 3D hall the portal view's
## keys give way to the desk's instruments (the rail stays as hidden logic), the cradle launches
## the Drone and empties, the clipboard opens the mission sheet, the radio hails, the breaker
## shuts the wormhole (its cover first while the Drone is out), the lamps follow the state, and
## gameplay/gate_action_rail brings the keys back.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The gate desk)
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null
var _rail_was: bool = false


func before_test() -> void:
	_rail_was = Settings.get_bool(&"gameplay", &"gate_action_rail")
	Settings.set_value(&"gameplay", &"gate_action_rail", false)
	Station3D.force_enabled = true
	Station3D.skip_lightmaps = true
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
	Station3D.force_enabled = false
	Station3D.skip_lightmaps = false
	Settings.set_value(&"gameplay", &"gate_action_rail", _rail_was)


func _state() -> GameState:
	return _simulation.state


func _layer() -> GateDeskLayer:
	return _view.portal.get_desk_layer()


func _spot(part: StringName) -> DeskSpot:
	return _layer().get_spot(part)


## Opens a wormhole and the portal view, the desk shown for it.
func _open() -> void:
	var panel: AlienPanel = _view.get_alien_panel()
	_view.open_alien_panel()
	for glyph: int in Fixture.address_for(_state(), DialOutcome.Kind.LOCK).coordinates:
		panel.press_glyph(glyph)
	(panel.find_child("DialKey", true, false) as DialSphere).pressed.emit()
	panel.finish_lock()
	_view.portal._refresh()
	_layer().refresh()


func test_the_hall_has_the_desk_with_a_marker_per_part() -> void:
	var desk: GateDesk3D = _layer().get_desk()
	assert_object(desk).is_not_null()
	for part: StringName in GateDesk3D.PARTS:
		var marker: Node3D = desk.find_child(String(part), true, false) as Node3D
		assert_object(marker).is_not_null()
		var radius: float = marker.get_meta(&"radius", 0.0)
		assert_float(radius).is_greater(0.0)


func test_the_desk_stands_in_for_the_keys() -> void:
	_open()
	assert_bool(_view.portal.uses_desk()).is_true()
	assert_bool(_layer().is_visible_in_tree()).is_true()
	assert_bool(_view.portal.get_close_key().visible).is_false()
	assert_bool(_view.portal.get_rail().visible).is_false()
	assert_bool(_view.portal.get_leave_key().visible).is_true()


func test_the_rail_setting_brings_the_keys_back() -> void:
	_open()
	Settings.set_value(&"gameplay", &"gate_action_rail", true)
	_view.portal._refresh()
	_view.portal.get_rail().refresh()
	assert_bool(_view.portal.uses_desk()).is_false()
	assert_bool(_layer().visible).is_false()
	assert_bool(_view.portal.get_close_key().visible).is_true()
	assert_bool(_view.portal.get_rail().visible).is_true()


func test_the_cradle_launches_the_drone_and_empties() -> void:
	_open()
	assert_bool(_layer().get_desk().is_docked()).is_true()
	assert_object(_layer().get_desk().get_lamp(&"desk_cradle")).is_equal(GateDeskLayer.GREEN)
	_spot(&"desk_cradle").press()
	assert_bool(_state().probes.is_flight_out()).is_true()
	assert_bool(_layer().get_desk().is_docked()).is_false()


func test_the_clipboard_opens_the_mission_sheet() -> void:
	ExpeditionUnlock.unlock(_state())
	_open()
	_spot(&"desk_clipboard").press()
	assert_bool(_view.get_mission_sheet().visible).is_true()


func test_the_breaker_shuts_the_wormhole() -> void:
	_open()
	_spot(&"desk_breaker").press()
	assert_int(_state().gate.mode).is_not_equal(GateState.RingMode.LOCKED)
	assert_bool(_view.portal.visible).is_false()


func test_with_the_drone_out_the_breaker_lifts_its_cover_first() -> void:
	_open()
	_spot(&"desk_cradle").press()
	_view.get_floor().snap_all()
	assert_bool(_view.portal.is_busy()).is_false()
	_spot(&"desk_breaker").press()
	assert_bool(_layer().is_armed()).is_true()
	assert_bool(_layer().get_desk().is_cover_open()).is_true()
	assert_int(_state().gate.mode).is_equal(GateState.RingMode.LOCKED)
	_spot(&"desk_breaker").press()

	assert_int(_state().gate.mode).is_not_equal(GateState.RingMode.LOCKED)


func test_the_team_channel_hides_until_a_team_is_through() -> void:
	ExpeditionUnlock.unlock(_state())
	_open()
	assert_bool(_spot(&"desk_radio_team").visible).is_false()
	assert_bool(_spot(&"desk_clipboard").can_act()).is_true()


func test_a_spot_that_cannot_act_does_nothing() -> void:
	var spot := DeskSpot.new()
	add_child(spot)
	var fired: Array[bool] = [false]
	spot.pressed.connect(func() -> void: fired[0] = true)
	spot.state = IconKey.KeyState.UNAVAILABLE
	spot.press()
	assert_bool(fired[0]).is_false()
	spot.state = IconKey.KeyState.READY
	spot.press()
	assert_bool(fired[0]).is_true()
	spot.free()
