## Tests for gate instability in the portal view: the plasma device stands on the desk only once
## researched and shows the wormhole's band; a passage that brings the wormhole down is seen to its
## end first (the Drone's screen closed), then the wormhole closes and the view with it, though
## the view holds the clock.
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
	_state().balance.drone_loss_percent = [0, 0, 0, 0]
	SimClock.start(_simulation)
	_holder = Control.new()
	_holder.size = Vector2(1920, 1080)
	_holder.theme = UiThemeBuilder.build(1.0)
	add_child(_holder)
	_view = VIEW.instantiate() as GateStationView
	_holder.add_child(_view)
	_view.setup(_simulation)
	_open()


func after_test() -> void:
	SimClock.stop()
	_holder.free()
	Station3D.force_enabled = false
	Station3D.skip_lightmaps = false
	Settings.set_value(&"gameplay", &"gate_action_rail", _rail_was)


func _state() -> GameState:
	return _simulation.state


func _gauge() -> PlasmaGauge:
	return _view.portal.get_desk_layer().get_console().gauge


func _open() -> void:
	var panel: AlienPanel = _view.get_alien_panel()
	_view.open_alien_panel()
	for glyph: int in Fixture.address_for(_state(), DialOutcome.Kind.LOCK).coordinates:
		panel.press_glyph(glyph)
	(panel.find_child("DialKey", true, false) as DialSphere).pressed.emit()
	panel.finish_lock()
	_refresh()


func _refresh() -> void:
	_view.portal._refresh()
	_view.portal._layout()
	_view.portal.get_desk_layer().refresh()


func test_the_device_stands_on_the_desk_once_researched() -> void:
	assert_bool(_gauge().visible).is_false()
	_state().flags[ResearchPerks.INSTABILITY_GAUGE] = true
	_refresh()
	assert_bool(_gauge().is_visible_in_tree()).is_true()
	var console: PortalConsole = _view.portal.get_desk_layer().get_console()
	var foot: float = _gauge().position.y + _gauge().size.y
	assert_float(foot).is_between(console.top_y() - 20.0, console.top_y() + 60.0)
	console.refresh_model()
	assert_bool(console.get_model().part("GaugeKit").visible).is_true()


func test_the_plasma_follows_the_band() -> void:
	_state().flags[ResearchPerks.INSTABILITY_GAUGE] = true
	_state().gate.strain = 70
	_refresh()
	assert_int(_gauge().band).is_equal(InstabilityRules.Band.VIOLENT)
	var was: float = _gauge().get_wildness()
	_gauge()._process(0.1)
	assert_float(_gauge().get_wildness()).is_greater(was)
	for band: int in InstabilityRules.Band.values():
		var key: String = PlasmaGauge.band_key(band as InstabilityRules.Band)
		assert_str(tr(key)).is_not_equal(key)


func test_the_precise_scale_reads_the_instability_as_a_number() -> void:
	_state().flags[ResearchPerks.INSTABILITY_GAUGE] = true
	_state().gate.strain = 40
	_refresh()
	assert_int(_gauge().reading).is_equal(-1)
	_state().flags[ResearchPerks.GAUGE_SCALE] = true
	_refresh()
	assert_int(_gauge().reading).is_equal(InstabilityRules.level(_state()))
	assert_int(_gauge().reading).is_greater_equal(40)
	assert_str(_gauge().reading_text()).ends_with("%")


func test_the_drones_last_flight_is_seen_before_the_wormhole_closes() -> void:
	var portal: PortalView = _view.portal
	_state().gate.strain = 99
	portal.get_rail().press(&"drone")
	var screen: DroneScreen = _view.get_drone_screen()
	assert_bool(screen.is_open()).is_true()
	portal.advance_collapse(60.0)
	assert_int(_state().gate.mode).is_equal(GateState.RingMode.LOCKED)
	screen.cut_short()
	portal.advance_collapse(60.0)
	assert_int(_state().gate.mode).is_equal(GateState.RingMode.LOCKED)
	screen.close()
	assert_bool(portal.is_busy()).is_true()
	assert_str(PortalViewText.plate_line(_state())).is_equal(tr("PORTAL_COLLAPSING"))
	_view.portal._refresh()
	assert_int(_gauge().band).is_equal(InstabilityRules.Band.CRITICAL)
	assert_bool(_gauge().can_process()).is_true()
	var tick: int = _state().clock.tick
	portal.advance_collapse(PortalView.COLLAPSE_SECONDS * 0.5)
	assert_int(_state().gate.mode).is_equal(GateState.RingMode.LOCKED)
	portal.advance_collapse(PortalView.COLLAPSE_SECONDS)
	assert_int(_state().gate.mode).is_equal(GateState.RingMode.IDLE)
	assert_int(_state().clock.tick).is_equal(tick)
	portal._process(0.0)
	assert_bool(portal.visible).is_false()
	assert_int(_state().probes.rack).is_equal(1)
	assert_bool(_state().clock.holds.has(PortalView.HOLD)).is_false()


func test_a_wormhole_that_holds_stays_open() -> void:
	_state().gate.strain = 50
	_view.portal.advance_collapse(60.0)
	assert_int(_state().gate.mode).is_equal(GateState.RingMode.LOCKED)
	assert_bool(_view.portal.is_busy()).is_false()
