## Tests for the Drone's flight screen over the Gate station (M11-05): the rail's DRONE key opens
## it with the time to landing; when the Drone lands it shows the photo with its view keys, the
## outcome said plainly and the readings grouped by module (a failed module says No reading);
## Close or B dismisses it; a Drone lost to the world shows SIGNAL LOST over the photo with the
## Camera's readings, one lost to the closing wormhole only noise and the reason; the frame is
## generated from the world scene as it stands now; it refreshes while paused.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3); m3-beyond-the-ring.md
## section 7 (the scan screen)
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null
var _real_locale: String = ""


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var game: GameState = ProbeFixture.state()
	game.galaxy.get_world(ProbeFixture.WORLD_ID).designation = "P3X-111"
	ProbeFixture.set_chances(game, 0, 0)
	var systems: Array[SimSystem] = [
		PowerSystem.new(game.balance), GateSystem.new(), ProbeSystem.new()
	]
	_simulation = Simulation.new(game, systems)
	SimClock.start(_simulation)
	_holder = Fixture.mount_view()
	add_child(_holder)
	_view = Fixture.view_of(_holder)
	_view.setup(_simulation)
	ProbeFixture.open(_simulation)
	SimClock.pause()
	await get_tree().process_frame


func after_test() -> void:
	SimClock.stop()
	if is_instance_valid(_holder):
		_holder.free()
	TranslationServer.set_locale(_real_locale)


func _screen() -> DroneScreen:
	return _view.get_drone_screen()


func _launch() -> void:
	_view.get_rail().press(&"drone")
	await get_tree().process_frame
	await get_tree().process_frame


## Launches and runs the clock until the Drone is back or lost.
func _land() -> void:
	await _launch()
	SimClock.step_ticks(DroneRules.flight_ticks(DroneRules.fitted(_simulation.state)))
	await get_tree().process_frame


## Input events are not transported in headless mode, so B is played as the engine does: it
## reaches the screen's unhandled input.
func _push(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_screen()._unhandled_input(event)
	await get_tree().process_frame


## DRONE opens the screen live, with the minutes to landing.
func test_the_drone_key_opens_the_screen_live() -> void:
	assert_bool(_screen().is_open()).is_false()
	await _launch()
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.LIVE)
	assert_str(_screen().get_landing_text()).is_equal("Landing in %d min" % DroneRules.FLIGHT_TICKS)
	assert_str(_screen().get_frame().get_caption()).is_equal("DRONE IN FLIGHT")
	assert_bool(_screen().get_close_button().visible).is_false()
	assert_array(_screen().get_view_keys()).is_empty()
	SimClock.step_ticks(1)
	await get_tree().process_frame
	assert_str(_screen().get_landing_text()).is_equal(
		"Landing in %d min" % (DroneRules.FLIGHT_TICKS - 1)
	)


## On landing the report waits: the photo with Wide and Sky, the outcome, the Camera's
## readings and each fitted module's; Close (or B) dismisses it.
func test_the_report_shows_the_readings_by_module() -> void:
	ProbeFixture.fit(_simulation.state, DroneRules.Module.SENSOR)
	await _land()
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.LANDED)
	assert_int(_simulation.state.probes.rack).is_equal(1)
	assert_str(_screen().get_headline()).starts_with("Flight complete")
	var readings: PackedStringArray = _screen().get_readings_text()
	assert_str(readings[0]).is_equal("Camera")
	assert_str(readings[1]).contains("Environmental")
	assert_bool(readings.has("Atmospheric sensor")).is_true()
	var sensor: PackedStringArray = readings.slice(readings.find("Atmospheric sensor") + 1)
	assert_str(sensor[1]).starts_with("Temperature: ")
	assert_str(sensor[3]).ends_with(", measured")
	var keys: Array[Button] = _screen().get_view_keys()
	assert_array(keys.map(func(key: Button) -> String: return key.text)).is_equal(["Wide", "Sky"])
	assert_bool(_screen().get_close_button().visible).is_true()
	await _push(&"ui_cancel")
	assert_bool(_screen().is_open()).is_false()


## A failed flight says so, and a module whose readings were lost says No reading.
func test_a_failed_flight_says_no_reading() -> void:
	ProbeFixture.set_chances(_simulation.state, 100, 0)
	for module: DroneRules.Module in [DroneRules.Module.SENSOR, DroneRules.Module.SAMPLER]:
		ProbeFixture.fit(_simulation.state, module)
	var no_reading: int = 0
	for flight: int in 6:
		await _land()
		assert_str(_screen().get_headline()).starts_with("Flight failed")
		for text: String in _screen().get_readings_text():
			if text.begins_with("No reading"):
				no_reading += 1
		_screen().close()
		_simulation.submit(CloseWormholeCommand.new())
		SimClock.step_ticks(1)
		ProbeFixture.open(_simulation)
		SimClock.pause()
	assert_int(no_reading).is_greater(0)


## The Long-range flight's close looks become view keys; one shows its target filling the frame.
func test_close_looks_are_views() -> void:
	ProbeFixture.fit(_simulation.state, DroneRules.Module.LONG_RANGE)
	await _land()
	var keys: Array[Button] = _screen().get_view_keys()
	assert_int(keys.size()).is_equal(4)
	var close: Button = keys[2]
	assert_str(close.text).starts_with("Close: ")
	close.pressed.emit()
	await get_tree().process_frame
	var params: HorizonPhotoRules.Params = _screen().get_frame().get_params()
	assert_int(params.silhouette_targets.size()).is_less_equal(1)
	_screen().get_view_keys()[1].pressed.emit()
	await get_tree().process_frame
	assert_float(_screen().get_frame().get_params().horizon).is_greater(0.9)


## A Drone lost to the world shows SIGNAL LOST over the photo, the outcome and the Camera's
## readings only; B closes it.
func test_a_lost_drone_shows_signal_lost_over_the_photo() -> void:
	ProbeFixture.set_chances(_simulation.state, 0, 100)
	ProbeFixture.fit(_simulation.state, DroneRules.Module.SENSOR)
	await _land()
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.LOST)
	assert_str(_screen().get_frame().get_caption()).is_equal("SIGNAL LOST")
	assert_object(_screen().get_frame().get_params()).is_not_null()
	assert_str(_screen().get_headline()).contains("Cause unknown")
	var readings: PackedStringArray = _screen().get_readings_text()
	assert_str(readings[0]).is_equal("Camera")
	assert_bool(readings.has("Atmospheric sensor")).is_false()
	await get_tree().process_frame
	_screen().get_default_focus().grab_focus()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(_screen().get_close_button())
	await _push(&"ui_cancel")
	assert_bool(_screen().is_open()).is_false()


## Closing the wormhole on the Drone loses it: noise and the reason, no photo; Close closes it.
func test_close_button_closes_signal_lost() -> void:
	await _launch()
	_simulation.submit(CloseWormholeCommand.new())
	SimClock.step_ticks(1)
	await get_tree().process_frame
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.LOST)
	assert_object(_screen().get_frame().get_params()).is_null()
	assert_str(_screen().get_frame().get_reason()).contains("wormhole closed")
	assert_array(_screen().get_view_keys()).is_empty()
	_screen().get_close_button().pressed.emit()
	assert_bool(_screen().is_open()).is_false()


## The frame is the world scene as it stands now: a recovered target leaves it.
func test_the_frame_shows_the_world_as_it_is_now() -> void:
	await _launch()
	var params: HorizonPhotoRules.Params = _screen().get_frame().get_params()
	assert_int(ScenePhotoRules.silhouette_of(params, ProbeFixture.ANCHOR_ID)).is_greater_equal(0)
	_simulation.state.worlds.targets.raise(
		ProbeFixture.WORLD_ID, ProbeFixture.ANCHOR_ID, TargetStates.State.RECOVERED
	)
	_screen().refresh()
	params = _screen().get_frame().get_params()
	assert_int(ScenePhotoRules.silhouette_of(params, ProbeFixture.ANCHOR_ID)).is_equal(-1)
