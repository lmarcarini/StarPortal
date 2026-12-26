## Tests for the portal console (diegetic portal controls): in the 3D hall the portal view's keys
## give way to the console's bays (the rail stays as hidden logic): the drone controls launch the
## Drone from its station in the hall, the mission bay opens the mission sheet, comms follows the
## hail key and is an empty slot until the Ring radio is made, the cut-off shuts the wormhole (its
## guard first while the Drone is out), the 3D panel rises, lights and moves with the state, the
## sheet stops above the console, LEAVE OPEN is a bare back arrow in the corner, and
## gameplay/gate_action_rail brings the keys back.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)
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


func _console() -> PortalConsole:
	return _layer().get_console()


## Opens a wormhole and the portal view, the console shown for it.
func _open() -> void:
	var panel: AlienPanel = _view.get_alien_panel()
	_view.open_alien_panel()
	for glyph: int in Fixture.address_for(_state(), DialOutcome.Kind.LOCK).coordinates:
		panel.press_glyph(glyph)
	(panel.find_child("DialKey", true, false) as DialSphere).pressed.emit()
	panel.finish_lock()
	_view.portal._refresh()
	_view.portal._layout()
	_layer().refresh()


func test_the_console_stands_in_for_the_keys() -> void:
	_open()
	assert_bool(_view.portal.uses_desk()).is_true()
	assert_bool(_layer().is_visible_in_tree()).is_true()
	assert_bool(_view.portal.get_close_key().visible).is_false()
	assert_bool(_view.portal.get_rail().visible).is_false()
	assert_bool(_view.portal.get_leave_key().visible).is_true()


func test_leave_open_is_a_bare_back_arrow_in_the_corner() -> void:
	_open()
	var leave: IconKey = _view.portal.get_leave_key()
	assert_str(leave.label).is_empty()
	assert_vector(leave.position).is_equal(Vector2(PortalView.CORNER, PortalView.CORNER))
	assert_vector(leave.size).is_equal(PortalView.BACK_SIZE)


func test_the_rail_setting_brings_the_keys_back() -> void:
	_open()
	Settings.set_value(&"gameplay", &"gate_action_rail", true)
	_view.portal._refresh()
	_view.portal._layout()
	_view.portal.get_rail().refresh()
	assert_bool(_view.portal.uses_desk()).is_false()
	assert_bool(_layer().visible).is_false()
	assert_bool(_view.portal.get_close_key().visible).is_true()
	assert_bool(_view.portal.get_rail().visible).is_true()
	assert_str(_view.portal.get_leave_key().label).is_equal("PORTAL_LEAVE_OPEN")


func test_the_drone_bay_launches_the_drone() -> void:
	_open()
	assert_bool(_console().drone.docked).is_true()
	_console().drone.press()
	var world: StringName = _state().gate.connected_world_id
	assert_bool(_state().worlds.is_horizon_record_taken(world)).is_true()
	_layer().refresh()
	assert_bool(_console().drone.docked).is_false()
	assert_bool(_console().drone.out).is_true()
	_view.get_drone_screen().cut_short()
	_view.get_drone_screen().close()
	_layer().refresh()
	assert_bool(_console().drone.docked).is_true()


## Empty until the research, then what must be built before the Drone can fly.
func test_the_drone_controls_follow_the_research_the_bay_and_the_drone() -> void:
	var drone: DroneControlBay = _console().drone
	_open()
	assert_str(drone.status_key()).is_equal("PORTAL_DRONE_READY")
	assert_bool(drone.is_warning()).is_false()
	_state().probes.rack = 0
	_layer().refresh()
	assert_str(drone.status_key()).is_equal("PORTAL_DRONE_NONE")
	assert_bool(drone.is_warning()).is_true()
	assert_str(drone.hint).is_equal("GATE_ERR_BAY_EMPTY")
	_state().probes.reorders.append(_state().clock.tick + 10)
	_layer().refresh()
	assert_str(drone.status_key()).is_equal("PORTAL_DRONE_REBUILDING")
	assert_bool(drone.is_warning()).is_false()
	for room: RoomState in _state().base.rooms:
		room.installations.clear()
	_layer().refresh()
	assert_bool(drone.fitted).is_false()
	_state().research.done.append(DroneRules.SURVEY_RESEARCH)
	_layer().refresh()
	assert_bool(drone.fitted).is_true()
	assert_str(drone.status_key()).is_equal("PORTAL_DRONE_NO_BAY")
	assert_str(drone.hint).is_equal("GATE_ERR_NO_BAY")
	assert_bool(drone.can_act()).is_false()


func test_the_mission_bay_opens_the_mission_sheet() -> void:
	ExpeditionUnlock.unlock(_state())
	_open()
	assert_bool(_console().mission.status_ok).is_true()
	_console().mission.press()
	assert_bool(_view.get_mission_sheet().visible).is_true()


func test_the_mission_sheet_stops_above_the_console() -> void:
	ExpeditionUnlock.unlock(_state())
	_open()
	var rect: Rect2 = _view.portal.sheet_place(MissionSheet.SIZE)
	assert_float(rect.end.y).is_less(_console().top_y())
	assert_float(rect.end.x).is_less_equal(_view.portal.size.x)


func test_the_sheet_keeps_its_old_place_without_a_console() -> void:
	var rect: Rect2 = PortalView.sheet_rect(Vector2(1920, 1080), MissionSheet.SIZE)
	assert_float(rect.position.y).is_equal(PortalView.SHEET_TOP)
	assert_float(rect.size.x / MissionSheet.SIZE.x).is_greater_equal(1.0)


func test_comms_follows_the_hail_key() -> void:
	_open()
	var hail: SendRailRules.KeyLook = null
	for look: SendRailRules.KeyLook in SendRailRules.looks(_state()):
		if look.id == &"hail":
			hail = look
	assert_bool(_console().comms.team_channel).is_false()
	assert_int(_console().comms.state).is_equal(hail.state)


func test_comms_is_an_empty_slot_until_the_ring_radio() -> void:
	_state().flags.erase(ResearchPerks.RING_RADIO)
	_open()
	var comms: CommsBay = _console().comms
	assert_bool(comms.fitted).is_false()
	assert_int(comms.focus_mode).is_equal(Control.FOCUS_NONE)
	_state().flags[ResearchPerks.RING_RADIO] = true
	_layer().refresh()
	assert_bool(comms.fitted).is_true()
	assert_int(comms.focus_mode).is_equal(Control.FOCUS_ALL)


func test_the_cut_off_shuts_the_wormhole() -> void:
	_open()
	_console().cutoff.press()
	assert_int(_state().gate.mode).is_not_equal(GateState.RingMode.LOCKED)
	assert_bool(_view.portal.visible).is_false()


func test_the_portal_light_falls_on_the_panel_while_open() -> void:
	_console().refresh_model()
	assert_bool(_console().get_model().wormhole).is_false()
	_open()
	_console().refresh_model()
	assert_bool(_console().get_model().wormhole).is_true()
	assert_bool(_console().get_model().hostile).is_false()
	_state().gate.is_hostile = true
	_layer().refresh()
	_console().refresh_model()
	assert_bool(_console().get_model().hostile).is_true()


## The 3D panel rises with the view and sinks when the player leaves it.
func test_the_panel_rises_with_the_view_and_sinks_after() -> void:
	var model: PortalConsole3D = _console().get_model()
	assert_bool(model.visible).is_false()
	_open()
	assert_bool(model.raised).is_true()
	model._process(PortalConsole3D.RISE_SECONDS)
	assert_bool(model.visible).is_true()
	assert_float(model.position.y).is_equal_approx(0.0, 0.001)
	_view.portal.leave()
	assert_bool(model.raised).is_false()
	model._process(PortalConsole3D.RISE_SECONDS)
	assert_bool(model.visible).is_false()


## Every control has its own place inside the view, at the panel, at both screen shapes.
func test_the_places_to_click_lie_on_the_panel_and_apart() -> void:
	_open()
	for width: float in [1920.0, 2560.0]:
		_holder.size = Vector2(width, 1080)
		_console()._layout()
		var view: Rect2 = Rect2(Vector2.ZERO, _console().size)
		var taken: Array[Rect2] = []
		for bay: ConsoleBay in _console().get_bays():
			var rect: Rect2 = bay.get_rect()
			assert_float(rect.get_area()).is_greater(20000.0)
			assert_bool(view.encloses(rect)).is_true()
			assert_float(rect.position.y).is_greater(_console().top_y())
			for other: Rect2 in taken:
				assert_bool(other.grow(-8.0).intersects(rect)).is_false()
			taken.append(rect)
		assert_bool(_console().drone.get_rect().encloses(_console().charge.get_rect())).is_true()


## The guard lifts for the player's hand, but waits for a first click while the Drone is out.
func test_the_guard_lifts_unless_the_drone_is_out() -> void:
	_open()
	var cutoff: CutoffBay = _console().cutoff
	assert_bool(cutoff.is_guard_up()).is_false()
	cutoff._set_hot(true)
	assert_bool(cutoff.is_guard_up()).is_true()
	_console().refresh_model()
	assert_float(_console().get_model().goal_of(&"CutGuard")).is_equal(1.0)
	cutoff.guarded = true
	assert_bool(cutoff.is_guard_up()).is_false()
	cutoff.armed = true
	assert_bool(cutoff.is_guard_up()).is_true()


func test_the_parts_follow_the_state() -> void:
	_open()
	var model: PortalConsole3D = _console().get_model()
	_console().refresh_model()
	assert_float(model.goal_of(&"LaunchLever")).is_equal(0.0)
	assert_float(model.goal_of(&"DialNeedle")).is_equal_approx(_console().charge.share(), 0.001)
	_console().drone.out = true
	_console().comms.team_channel = true
	_console().comms.fitted = false
	_console().refresh_model()
	assert_float(model.goal_of(&"LaunchLever")).is_equal(1.0)
	assert_float(model.goal_of(&"ToggleTeam")).is_equal(1.0)
	assert_bool(model.part("CommsKit").visible).is_false()
	assert_bool(model.part("CommsCover").visible).is_true()


## The panel carries no words; each label floats inside the view and names its control.
func test_the_labels_float_inside_the_view() -> void:
	_open()
	for bay: ConsoleBay in [_console().comms, _console().charge]:
		var box: Rect2 = ConsoleCallout.place(bay, 500.0)
		var left: float = bay.position.x + box.position.x
		assert_float(left).is_greater_equal(0.0)
		assert_float(left + box.size.x).is_less_equal(_console().size.x)
		assert_float(box.end.y).is_less(0.0)
		assert_str(tr(bay.bay_name())).is_not_equal(bay.bay_name())


func test_a_bay_that_cannot_act_does_nothing() -> void:
	var bay := MissionBay.new()
	add_child(bay)
	var fired: Array[bool] = [false]
	bay.pressed.connect(func() -> void: fired[0] = true)
	bay.state = IconKey.KeyState.UNAVAILABLE
	bay.press()
	assert_bool(fired[0]).is_false()
	bay.state = IconKey.KeyState.READY
	bay.press()
	assert_bool(fired[0]).is_true()
	bay.free()
