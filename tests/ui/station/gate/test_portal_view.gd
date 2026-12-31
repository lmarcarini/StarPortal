## Tests for the dial seen on the alien device and the portal view: a dial from the sphere plays
## the lock sequence even with the clock running (the command waits for the next tick), each glyph
## of the address flares on the face as its lens locks, the clock stands still during the sequence
## and in the view, a lock leads into the view, a dial that falls through is shown on
## the Ring, then gives the face back, a
## destination card's DIAL plays the sequence too, LEAVE OPEN returns time to the player's speed,
## CLOSE shuts the wormhole, the open Ring opens the view again, and the view closes with the
## wormhole.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing; The portal view)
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


func _panel() -> AlienPanel:
	return _view.get_alien_panel()


func _state() -> GameState:
	return _simulation.state


## Composes [param address] on the panel and presses the sphere.
func _dial_on_panel(address: GateAddress) -> void:
	_view.open_alien_panel()
	for glyph: int in address.coordinates:
		_panel().press_glyph(glyph)
	(_panel().find_child("DialKey", true, false) as DialSphere).pressed.emit()


func _failures() -> DialFailureShow:
	return _view.find_child("DialFailureShow", true, false) as DialFailureShow


func _open_through_panel() -> void:
	_dial_on_panel(Fixture.address_for(_state(), DialOutcome.Kind.LOCK))
	_panel().finish_lock()


## The owner's bug: with the clock running the dial waits for the next tick, and the panel read
## the still idle Ring as a refusal, so the lock sequence never played.
func test_a_dial_with_the_clock_running_plays_the_lock_sequence() -> void:
	SimClock.set_speed_index(ClockState.NORMAL_SPEED_INDEX)
	SimClock.resume()
	assert_bool(SimClock.is_running()).is_true()
	_dial_on_panel(Fixture.address_for(_state(), DialOutcome.Kind.LOCK))
	assert_bool(_panel().is_locking()).is_true()
	assert_bool(_state().clock.holds.has(GateDialFlow.HOLD)).is_true()


func test_each_glyph_flares_on_the_face_as_its_lens_locks() -> void:
	var address: GateAddress = Fixture.address_for(_state(), DialOutcome.Kind.LOCK)
	_dial_on_panel(address)
	var lamps: SealSlots = _panel().find_child("SealSlots", true, false) as SealSlots
	assert_int(lamps.get_locked()).is_equal(0)
	assert_int(lamps.shown_glyph(0)).is_equal(-1)
	for glyph: int in GateAddress.GLYPH_COUNT:
		assert_bool(_panel().get_key(glyph).is_engaged()).is_false()
	_panel().get_lock().lock_seal(0)
	_panel().get_lock().lock_seal(1)
	assert_bool(_panel().get_key(address.coordinates[0]).is_engaged()).is_true()
	assert_bool(_panel().get_key(address.coordinates[1]).is_engaged()).is_true()
	assert_bool(_panel().get_key(address.coordinates[2]).is_engaged()).is_false()
	assert_int(lamps.get_locked()).is_equal(2)
	assert_int(lamps.shown_glyph(1)).is_equal(address.coordinates[1])
	assert_int(lamps.shown_glyph(2)).is_equal(-1)


func test_the_sequence_takes_a_few_seconds() -> void:
	var seconds: float = DialLock.STEP_SECONDS * (GateAddress.COORDINATE_COUNT + 0.6)
	seconds += DialLock.MARK_SECONDS + DialLock.FLOOD_SECONDS
	assert_float(seconds).is_between(3.0, 6.0)


func test_a_lock_leads_into_the_portal_view_with_time_still() -> void:
	SimClock.set_speed_index(3)
	SimClock.resume()
	_open_through_panel()
	assert_int(_state().gate.mode).is_equal(GateState.RingMode.LOCKED)
	assert_bool(_panel().visible).is_false()
	assert_bool(_view.portal.visible).is_true()
	assert_bool(_state().clock.holds.has(PortalView.HOLD)).is_true()
	assert_bool(_state().clock.holds.has(GateDialFlow.HOLD)).is_false()
	assert_bool(SimClock.is_running()).is_false()
	var tick: int = _state().clock.tick
	SimClock.advance_by_seconds(5.0)
	assert_int(_state().clock.tick).is_equal(tick)


func test_leave_open_returns_time_at_the_players_speed() -> void:
	SimClock.set_speed_index(3)
	SimClock.resume()
	_open_through_panel()
	_view.portal.get_leave_key().pressed.emit()
	assert_bool(_view.portal.visible).is_false()
	assert_int(_state().gate.mode).is_equal(GateState.RingMode.LOCKED)
	assert_array(_state().clock.holds).is_empty()
	assert_bool(SimClock.is_running()).is_true()
	assert_int(_state().clock.speed_index).is_equal(3)


func test_leave_open_keeps_a_paused_clock_paused() -> void:
	_open_through_panel()
	_view.portal.leave()
	assert_bool(SimClock.is_running()).is_false()
	assert_array(_state().clock.holds).is_empty()


func test_close_shuts_the_wormhole_and_the_view() -> void:
	_open_through_panel()
	_view.portal.get_close_key().activated.emit()
	assert_bool(_view.portal.visible).is_false()
	assert_array(_state().clock.holds).is_empty()
	assert_int(_state().gate.mode).is_not_equal(GateState.RingMode.LOCKED)


func test_the_open_ring_opens_the_view_again() -> void:
	var hotspot: PortalHotspot = _view.find_child("PortalHotspot", true, false) as PortalHotspot
	assert_object(hotspot).is_not_null()
	assert_bool(hotspot.is_live()).is_false()
	_open_through_panel()
	assert_bool(hotspot.is_live()).is_false()
	_view.portal.leave()
	assert_bool(hotspot.is_live()).is_true()
	hotspot.portal_pressed.emit()
	assert_bool(_view.portal.visible).is_true()
	assert_bool(_state().clock.holds.has(PortalView.HOLD)).is_true()


## Owner 2026-12-20: the whole Ring takes the click, its stone as well as the horizon.
func test_the_ring_stone_opens_the_view_too() -> void:
	var hotspot: PortalHotspot = _view.find_child("PortalHotspot", true, false) as PortalHotspot
	var station: StationScene = _view.get_station()
	var centre: Vector2 = station.anchor(&"ring_inner")
	var stone: float = (station.radius(&"ring_inner") + station.radius(&"ring_outer")) * 0.5
	assert_bool(hotspot._has_point(centre + Vector2(stone, 0))).is_false()
	_open_through_panel()
	_view.portal.leave()
	assert_bool(hotspot._has_point(centre)).is_true()
	assert_bool(hotspot._has_point(centre + Vector2(stone, 0))).is_true()
	(
		assert_bool(hotspot._has_point(centre + Vector2(station.radius(&"ring_outer") + 8.0, 0)))
		. is_false()
	)


func test_the_view_closes_with_the_wormhole() -> void:
	_open_through_panel()
	_simulation.submit(CloseWormholeCommand.new())
	_view.portal._process(0.016)
	assert_bool(_view.portal.visible).is_false()
	assert_array(_state().clock.holds).is_empty()


func test_the_view_only_opens_on_an_open_wormhole() -> void:
	_view.portal.open()
	assert_bool(_view.portal.visible).is_false()
	assert_array(_state().clock.holds).is_empty()


## Owner 2026-12-31: the panel gives way to the Ring, which shows why; then the face is back.
func test_a_dial_that_falls_through_is_shown_then_gives_the_face_back() -> void:
	var failed: Array[bool] = [false]
	_panel().dial_failed.connect(func() -> void: failed[0] = true)
	_dial_on_panel(Fixture.address_for(_state(), DialOutcome.Kind.NO_GATE))
	assert_bool(_panel().is_locking()).is_true()
	_panel().finish_lock()
	assert_bool(failed[0]).is_true()
	assert_bool(_panel().visible).is_false()
	assert_bool(_view.portal.visible).is_true()
	assert_int(_view.get_ring_layer().failure.kind).is_equal(HorizonFailure.Kind.NO_ANSWER)
	_failures().skip()
	assert_bool(_panel().is_locking()).is_false()
	assert_bool(_panel().visible).is_true()
	assert_bool(_view.portal.visible).is_false()
	assert_array(_state().clock.holds).is_empty()
	assert_bool(_panel().get_key(0).is_engaged()).is_false()


func test_a_destination_cards_dial_plays_the_sequence_on_the_panel() -> void:
	var address: GateAddress = Fixture.address_for(_state(), DialOutcome.Kind.LOCK)
	_view.get_console().select_destination(GateDestination.of(address, ""))
	_view.get_console().press_main_key()
	assert_bool(_panel().visible).is_true()
	assert_bool(_panel().is_locking()).is_true()
	assert_bool(_panel().get_draft().has(address.coordinates[0])).is_false()
	_panel().finish_lock()
	assert_bool(_view.portal.visible).is_true()


## In the portal view the mission sheet is larger and against the right edge; back on the
## station it returns to its usual place and size.
func test_the_mission_sheet_is_larger_on_the_right_in_the_view() -> void:
	_open_through_panel()
	_view.portal.team_requested.emit()
	var sheet: MissionSheet = _view.get_mission_sheet()
	assert_bool(sheet.visible).is_true()
	assert_float(sheet.scale.x).is_equal_approx(PortalView.SHEET_SCALE, 0.001)
	var right: float = sheet.position.x + MissionSheet.SIZE.x * sheet.scale.x
	assert_float(right).is_equal_approx(_view.size.x - PortalView.SHEET_MARGIN, 0.5)
	_view.portal.leave()
	assert_float(sheet.scale.x).is_equal_approx(1.0, 0.001)


## Owner 2026-12-21: the send sheet lives in the portal view only; it goes when the view does.
func test_the_send_sheet_does_not_stay_on_the_station() -> void:
	_open_through_panel()
	_view.portal.team_requested.emit()
	assert_bool(_view.get_mission_sheet().visible).is_true()
	_view.portal.leave()
	assert_bool(_view.get_mission_sheet().visible).is_false()


## Asked for from the station (a location's PLAN, a card's TEAM key) while the wormhole is open
## to that world, the sheet opens in the portal view.
func test_the_send_sheet_brings_the_portal_view_up() -> void:
	_open_through_panel()
	_view.portal.leave()
	_view.plan_world(_state().gate.connected_world_id)
	assert_bool(_view.portal.visible).is_true()
	assert_bool(_view.get_mission_sheet().visible).is_true()
	assert_bool(_view.get_mission_sheet().is_order()).is_false()


## Owner 2026-12-21: the picker opened past the right edge of the screen, out of reach.
func test_the_person_picker_stays_on_screen_in_the_view() -> void:
	_open_through_panel()
	_view.portal.team_requested.emit()
	var sheet: MissionSheet = _view.get_mission_sheet()
	sheet.open_picker(0)
	var shown: Rect2 = sheet.get_picker().get_global_rect()
	assert_bool(_view.get_global_rect().encloses(shown)).is_true()
	assert_float(shown.end.x).is_less_equal(sheet.position.x)


## A long location name shrinks to stay on the plate.
func test_a_long_name_fits_the_plate() -> void:
	assert_int(PortalViewText.line_size("OPEN", 468.0)).is_equal(PortalViewText.LINE_SIZE)
	var long: String = "OPEN · THE VERY LONG NAME OF A PLACE FAR AWAY"
	var fitted: int = PortalViewText.line_size(long, 468.0)
	var text: RefText = RefText.make(RefText.LABEL, fitted, RefPaint.BLUE, 3.0)
	assert_float(text.width(long)).is_less_equal(468.0)
	assert_int(fitted).is_less(PortalViewText.LINE_SIZE)
