## Tests for the Drone's flight screen over the Gate station (M11-04, on the MOTH screen's
## frame): the rail's DRONE key opens it with the time to landing; it hides when the Drone lands;
## a lost Drone shows SIGNAL LOST with its reason, closed with Close or B; the frame is generated
## from the world scene as it stands now; it refreshes while paused.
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


func _moth() -> MothScreen:
	return _view.get_moth_screen()


func _launch() -> void:
	_view.get_rail().press(&"drone")
	await get_tree().process_frame
	await get_tree().process_frame


## Input events are not transported in headless mode, so B is played as the engine does: it
## reaches the screen's unhandled input.
func _push(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_moth()._unhandled_input(event)
	await get_tree().process_frame


## DRONE opens the screen live, with the minutes to landing; it hides once the Drone lands.
func test_the_drone_key_opens_the_screen_until_it_lands() -> void:
	assert_bool(_moth().is_open()).is_false()
	await _launch()
	assert_int(_moth().get_phase()).is_equal(MothScreen.Phase.LIVE)
	assert_str(_moth().get_landing_text()).is_equal("Landing in %d min" % DroneRules.FLIGHT_TICKS)
	assert_str(_moth().get_frame().get_caption()).is_equal("DRONE IN FLIGHT")
	assert_bool(_moth().get_close_button().visible).is_false()
	SimClock.step_ticks(1)
	await get_tree().process_frame
	assert_str(_moth().get_landing_text()).is_equal(
		"Landing in %d min" % (DroneRules.FLIGHT_TICKS - 1)
	)
	SimClock.step_ticks(DroneRules.FLIGHT_TICKS - 1)
	await get_tree().process_frame
	assert_bool(_moth().is_open()).is_false()
	assert_int(_simulation.state.probes.rack).is_equal(1)


## A Drone lost to the world shows SIGNAL LOST and its reason; B closes it.
func test_a_lost_drone_shows_signal_lost() -> void:
	ProbeFixture.set_chances(_simulation.state, 0, 100)
	await _launch()
	SimClock.step_ticks(DroneRules.FLIGHT_TICKS)
	await get_tree().process_frame
	assert_int(_moth().get_phase()).is_equal(MothScreen.Phase.LOST)
	assert_str(_moth().get_frame().get_caption()).is_equal("SIGNAL LOST")
	assert_str(_moth().get_frame().get_reason()).contains("Cause unknown")
	assert_bool(_moth().get_close_button().is_visible_in_tree()).is_true()
	await get_tree().process_frame
	_moth().get_default_focus().grab_focus()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(_moth().get_close_button())
	await _push(&"ui_cancel")
	assert_bool(_moth().is_open()).is_false()


## Closing the wormhole on the Drone loses it; Close closes SIGNAL LOST.
func test_close_button_closes_signal_lost() -> void:
	await _launch()
	_simulation.submit(CloseWormholeCommand.new())
	SimClock.step_ticks(1)
	await get_tree().process_frame
	assert_int(_moth().get_phase()).is_equal(MothScreen.Phase.LOST)
	_moth().get_close_button().pressed.emit()
	assert_bool(_moth().is_open()).is_false()


## The frame is the world scene as it stands now: a recovered target leaves it.
func test_the_frame_shows_the_world_as_it_is_now() -> void:
	await _launch()
	var params: HorizonPhotoRules.Params = _moth().get_frame().get_params()
	assert_int(ScenePhotoRules.silhouette_of(params, ProbeFixture.ANCHOR_ID)).is_greater_equal(0)
	_simulation.state.worlds.targets.raise(
		ProbeFixture.WORLD_ID, ProbeFixture.ANCHOR_ID, TargetStates.State.RECOVERED
	)
	_moth().refresh()
	params = _moth().get_frame().get_params()
	assert_int(ScenePhotoRules.silhouette_of(params, ProbeFixture.ANCHOR_ID)).is_equal(-1)
