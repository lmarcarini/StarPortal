## Tests for the Drone's flight screen over the Gate station (2026-12-13): the rail's DRONE key
## flies the Drone at once and opens the feed, full screen over the frame; the feed runs the
## sweep, takes its photo at PHOTO_AT and ends in the summary; Return (or B) cuts the feed
## short; Back (or B) dismisses the summary; a lost Drone's feed cuts to static and its summary
## says so; the launch flies from the DRONE key into the Ring.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)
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
	ProbeFixture.set_loss(game, 0)
	_simulation = ProbeFixture.simulation(game)
	SimClock.start(_simulation)
	_holder = Fixture.mount_view()
	add_child(_holder)
	_view = Fixture.view_of(_holder)
	_view.setup(_simulation)
	ProbeFixture.open(_simulation)
	_simulation.state.worlds.names[ProbeFixture.WORLD_ID] = "Verdant"
	SimClock.pause()
	await get_tree().process_frame


func after_test() -> void:
	SimClock.stop()
	if is_instance_valid(_holder):
		_holder.free()
	TranslationServer.set_locale(_real_locale)


func _screen() -> DroneScreen:
	return _view.get_drone_screen()


## Presses DRONE and plays the launch through to the feed.
func _launch() -> void:
	_view.get_rail().press(&"drone")
	await get_tree().process_frame
	_screen().get_launch().advance(DroneLaunch.SECONDS)


func _cancel() -> void:
	var event := InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	_screen()._unhandled_input(event)


## DRONE flies at once, with the clock still: the Drone is first seen leaving for the Ring over
## the hall (no black screen yet), then the feed opens full screen above the frame.
func test_the_drone_key_opens_the_feed() -> void:
	var tick: int = _simulation.state.clock.tick
	_view.get_rail().press(&"drone")
	assert_int(_simulation.state.clock.tick).is_equal(tick)
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.LAUNCH)
	assert_bool(_screen().is_away()).is_true()
	assert_bool(_screen().get_launch().is_running()).is_true()
	_screen().get_launch().advance(DroneLaunch.SECONDS * 0.5)
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.LAUNCH)
	_screen().get_launch().advance(DroneLaunch.SECONDS)
	assert_bool(_screen().is_open()).is_true()
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.FEED)
	assert_int(_screen().layer).is_greater(0)
	assert_int(_screen().get_feed().get_phase()).is_equal(DroneFeed.Phase.FLYING)
	assert_bool(_screen().get_return_button().visible).is_true()


## The sweep takes its photo at PHOTO_AT and ends in the summary with the outcome and the
## photo's estimates.
func test_the_sweep_ends_in_the_summary() -> void:
	await _launch()
	var feed: DroneFeed = _screen().get_feed()
	feed.advance(DroneSweepRules.SECONDS * (DroneSweepRules.PHOTO_AT - 0.05))
	assert_bool(feed.is_photo_taken()).is_false()
	feed.advance(DroneSweepRules.SECONDS * 0.1)
	assert_bool(feed.is_photo_taken()).is_true()
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.FEED)
	feed.advance(DroneSweepRules.SECONDS)
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.SUMMARY)
	assert_str(_screen().get_headline()).starts_with("The Drone is back")
	assert_int(_screen().get_lines().size()).is_greater(0)
	assert_bool(_screen().get_back_button().is_visible_in_tree()).is_true()
	assert_bool(_screen().get_return_button().visible).is_false()


## Return (or B) cuts the feed short; Back (or B) closes the summary.
func test_return_and_back() -> void:
	await _launch()
	_cancel()
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.SUMMARY)
	_cancel()
	assert_bool(_screen().is_open()).is_false()
	await _launch()
	_screen().get_return_button().pressed.emit()
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.SUMMARY)
	_screen().get_back_button().pressed.emit()
	assert_bool(_screen().is_open()).is_false()


## A lost Drone's feed goes to static after the photo, then the summary says it is lost.
func test_a_lost_drone_cuts_to_static() -> void:
	ProbeFixture.set_loss(_simulation.state, 100)
	await _launch()
	var feed: DroneFeed = _screen().get_feed()
	feed.advance(DroneSweepRules.SECONDS * (DroneSweepRules.LOSS_AT + 0.01))
	assert_bool(feed.is_photo_taken()).is_true()
	assert_int(feed.get_phase()).is_equal(DroneFeed.Phase.STATIC)
	feed.advance(DroneFeed.STATIC_SECONDS + 0.1)
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.SUMMARY)
	assert_str(_screen().get_headline()).contains("Cause unknown")


## The launch flies from the DRONE key into the Ring's centre on screen, shrinking.
func test_the_launch_path() -> void:
	var path: Array = DroneLaunchPath.of(
		_view.get_node("%Station") as StationScene, _view.get_rail(), _view.portal
	)
	assert_int(path.size()).is_equal(3)
	var from: Rect2 = path[0]
	var to: Vector2 = path[1]
	assert_vector(DroneLaunch.position_at(0.0, from.get_center(), to)).is_equal(from.get_center())
	var end: float = DroneLaunch.LIFT + DroneLaunch.FLIGHT
	assert_vector(DroneLaunch.position_at(end, from.get_center(), to)).is_equal_approx(
		to, Vector2.ONE
	)
	assert_float(DroneLaunch.size_at(end, 100.0, 10.0)).is_equal_approx(10.0, 0.01)
	assert_float(DroneLaunch.size_at(0.0, 100.0, 10.0)).is_equal(100.0)


## The THERMAL toggle shows on the feed only with the thermal camera (E16), turns the feed's
## thermal camera on, and is off again at the next flight.
func test_the_thermal_toggle() -> void:
	await _launch()
	assert_bool(_screen().get_thermal_button().visible).is_false()
	_screen().cut_short()
	_screen().close()
	_simulation.state.research.done.append(DroneRules.THERMAL_RESEARCH)
	await _launch()
	var toggle: Button = _screen().get_thermal_button()
	assert_bool(toggle.visible).is_true()
	toggle.button_pressed = true
	assert_bool(_screen().get_feed().is_thermal()).is_true()
	_screen().cut_short()
	assert_bool(toggle.visible).is_false()
	_screen().close()
	await _launch()
	assert_bool(toggle.button_pressed).is_false()
	assert_bool(_screen().get_feed().is_thermal()).is_false()


## From the launch to the card there is no music, and the feed carries the Drone's own sound.
func test_the_feed_is_heard_as_the_drone_alone() -> void:
	var music: MusicAudioDriver = null
	for driver: AudioDriver in Audio.drivers:
		if driver is MusicAudioDriver:
			music = driver
	await _launch()
	await get_tree().process_frame
	assert_str(music.current_cover()).is_equal(MusicAudioDriver.SILENCE)
	assert_bool(Audio.is_loop_running(AudioService.DRONE_KEY)).is_true()
	_cancel()
	assert_bool(AudioBuses.is_muted(AudioBuses.WORLD)).is_false()
	_cancel()
	assert_str(music.current_cover()).is_empty()


## With a team out on the world, the flight's picture gets that team; with none, nobody.
func test_a_team_on_the_world_is_in_the_picture() -> void:
	await _launch()
	var state: GameState = _simulation.state
	var spec: DroneSetSpec = DroneSetBuilder.for_scene(SceneNow.of(state, ProbeFixture.WORLD_ID))
	assert_object(_screen()._make_team(spec)).is_null()
	var person := PersonState.new()
	person.id = &"scout"
	state.staff.people.append(person)
	var pick := TeamPick.new()
	pick.leader_id = person.id
	state.expeditions.free_slot().depart(
		pick, ProbeFixture.WORLD_ID, ExpeditionState.Purpose.SURVEY, state.clock.tick
	)
	var team: DroneTeam = auto_free(_screen()._make_team(spec))
	assert_int(team.sprites().size()).is_equal(1)
	assert_str(String(team.sprites()[0].name)).is_equal("Staff_scout")


func _land() -> void:
	await _launch()
	_screen().cut_short()


func test_the_summary_offers_no_manual_before_it_is_in_documents() -> void:
	await _land()
	assert_bool(_screen().get_manual().get_key().visible).is_false()


## The manual opens beside the photo, fits without scrolling and counts as read; Esc closes it
## before the summary.
func test_the_manual_opens_beside_the_photo() -> void:
	DeliverDocumentCommand.deliver(_simulation.state, DroneAdvice.MANUAL)
	await _land()
	var manual: DroneManualSheet = _screen().get_manual()
	assert_bool(manual.get_key().is_visible_in_tree()).is_true()
	manual.set_anchors_preset(Control.PRESET_TOP_LEFT)
	manual.size = Vector2(1920, 1080)
	manual.get_key().pressed.emit()
	assert_bool(manual.is_open()).is_true()
	assert_str(String(manual.get_reader().get_document_id())).is_equal(String(DroneAdvice.MANUAL))
	assert_bool(_simulation.state.archive.is_read(DroneAdvice.MANUAL)).is_true()
	var pane: ScrollPane = manual.get_reader().get_scroll()
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for _frame: int in 3:
			await get_tree().process_frame
		assert_int(pane.max_scroll()).is_equal(0)
	_cancel()
	assert_bool(manual.is_open()).is_false()
	assert_int(_screen().get_phase()).is_equal(DroneScreen.Phase.SUMMARY)
	_cancel()
	assert_bool(_screen().is_open()).is_false()


## Owner, 2027-01-01: the first look at a location asks for its name. Time is held, and neither
## Back nor Esc leaves until there is one; the next flight asks nothing.
func test_the_first_flight_asks_for_a_name() -> void:
	_simulation.state.worlds.names.clear()
	await _land()
	var slip: NameSlip = _screen().get_name_slip()
	assert_bool(slip.is_asking()).is_true()
	assert_object(_screen().get_default_focus()).is_same(slip.get_field())
	assert_bool(_screen().get_back_button().disabled).is_true()
	assert_int(SimClock.get_mode()).is_equal(ClockState.Mode.HELD)
	_cancel()
	assert_bool(_screen().is_open()).is_true()
	slip.get_field().text = "   "
	slip.get_field().text_changed.emit("   ")
	assert_bool(_screen().get_back_button().disabled).is_true()
	slip.get_field().text = " New Eden "
	slip.get_field().text_changed.emit(" New Eden ")
	assert_bool(_screen().get_back_button().disabled).is_false()
	_screen().get_back_button().pressed.emit()
	assert_bool(_screen().is_open()).is_false()
	assert_int(SimClock.get_mode()).is_not_equal(ClockState.Mode.HELD)
	assert_str(_simulation.state.worlds.name_of(ProbeFixture.WORLD_ID)).is_equal("New Eden")
	await _land()
	assert_bool(slip.is_asking()).is_false()
	assert_bool(_screen().get_back_button().disabled).is_false()
