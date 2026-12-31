## Tests for the 3D Ring (M5-03): the Blender model with eight clamps clear of the ramp, built
## with the game's 36 glyphs, lamps light with the seals while the clamps lock, the glyph track
## turns while dialing,
## a failed dial flashes, a lock opens the horizon with its surge and lights the hall, the
## Shutter's iris closes over the hole, reduced motion stills the horizon, and the 2D ring
## layers stand down while the 3D Ring shows.
## Bible: docs/content/interface-reference.md sections 5 and 7
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")
const SCENE: PackedScene = preload("res://src/ui/station/station_scene.tscn")

var _simulation: Simulation = null
var _station: StationScene = null
var _ring: RingLayer = null


func before_test() -> void:
	Station3D.force_enabled = true
	_simulation = Fixture.simulation()
	SimClock.start(_simulation)
	_station = SCENE.instantiate() as StationScene
	add_child(_station)
	_station.size = Vector2(1920, 1080)
	_station.setup(Registry.get_def(&"station_gate") as StationSceneDef)
	_ring = RingLayer.install(_station, _simulation)


func after_test() -> void:
	Station3D.force_enabled = false
	SimClock.stop()
	_station.free()
	Settings.set_value(&"display", &"ambient_movement", true)


func _dial(kind: int) -> void:
	var address: GateAddress = Fixture.address_for(_simulation.state, kind)
	assert_bool(_simulation.submit(DialCommand.create(address)).is_ok).is_true()


func _run_dial() -> void:
	for i: int in _simulation.state.balance.dial_duration_ticks:
		_simulation.advance_tick()


func _step(seconds: float) -> void:
	_ring.advance(seconds)
	_ring.ring_3d.advance(seconds)


func test_the_ring_is_3d_and_the_2d_layers_stand_down() -> void:
	assert_object(_ring.ring_3d).is_not_null()
	assert_bool((_station.find_child("Horizon", true, false) as CanvasItem).visible).is_false()
	var glyphs: MeshInstance3D = _ring.ring_3d.get_node("Track/Glyphs") as MeshInstance3D
	assert_int(glyphs.mesh.get_surface_count()).is_equal(1)
	assert_int(GateAddress.GLYPH_COUNT).is_equal(36)


func test_lamps_light_with_the_seals_and_a_failure_flashes() -> void:
	_dial(DialOutcome.Kind.LOCK)
	_simulation.advance_tick()
	_step(0.0)
	assert_int(_ring.ring_3d.lit_lamps()).is_equal(_ring.look.seals)
	_run_dial()
	_step(0.0)
	assert_int(_ring.ring_3d.lit_lamps()).is_equal(RingLook.SEALS)


func test_lock_opens_the_horizon_with_a_surge_and_light() -> void:
	_dial(DialOutcome.Kind.LOCK)
	_run_dial()
	_step(0.1)
	_step(HorizonMotion.SURGE_AT + HorizonMotion.SURGE_SECONDS * HorizonMotion.PEAK)
	assert_float(_ring.ring_3d.get_motion().surge()).is_greater(0.5)
	assert_bool(_ring.ring_3d.get_light().visible).is_true()
	_step(2.0)
	assert_float(_ring.ring_3d.get_motion().surge()).is_equal(0.0)
	assert_float(_ring.ring_3d.get_light().light_energy).is_greater(Ring3D.LIGHT_ENERGY * 0.7)


func test_shutter_iris_closes() -> void:
	_simulation.state.gate.shutter = GateState.Shutter.CLOSED
	_step(RingLayer.SHUTTER_SECONDS)
	assert_float(_ring.ring_3d.iris_amount()).is_equal(1.0)


func test_reduced_motion_stills_the_horizon() -> void:
	Settings.set_value(&"display", &"ambient_movement", false)
	_dial(DialOutcome.Kind.LOCK)
	_run_dial()
	_step(0.1)
	_step(HorizonMotion.SURGE_AT + 0.2)
	assert_float(_ring.ring_3d.get_motion().surge()).is_equal(0.0)
	var time: Variant = _ring.ring_3d.get_horizon_material().get_shader_parameter(&"time")
	_step(1.0)
	assert_that(_ring.ring_3d.get_horizon_material().get_shader_parameter(&"time")).is_equal(time)


func test_a_failed_dial_flashes_then_goes_dark() -> void:
	_dial(DialOutcome.Kind.NO_GATE)
	_run_dial()
	_step(1.5)
	assert_int(_ring.ring_3d.lit_lamps()).is_greater_equal(RingLook.SEALS - 1)
	assert_float(_ring.open_amount).is_between(0.3, 0.6)
	_step(HorizonFailure.SECONDS[HorizonFailure.Kind.NO_ANSWER])
	assert_float(_ring.open_amount).is_equal(0.0)
	var lit: int = _ring.ring_3d.lit_lamps()
	assert_bool(lit == 0 or lit == RingLook.SEALS).is_true()
	_step(1.0)
	assert_int(_ring.ring_3d.lit_lamps()).is_equal(0)


func test_a_ripple_runs_out_as_the_surge_falls_back() -> void:
	_dial(DialOutcome.Kind.LOCK)
	_run_dial()
	_step(0.1)
	_step(HorizonMotion.SURGE_AT)
	assert_int(_ring.ring_3d.get_ripples().count()).is_equal(0)
	_step(HorizonMotion.SURGE_SECONDS)
	assert_int(_ring.ring_3d.get_ripples().count()).is_equal(1)


## Owner 2026-12-28: the opening played behind the dialing screen. While the lock sequence holds
## the clock the Ring shows all its seals but stays shut; it opens from the start once it is let
## go.
func test_the_horizon_waits_for_the_lock_sequence_to_leave_the_screen() -> void:
	_dial(DialOutcome.Kind.LOCK)
	_run_dial()
	var clock: ClockState = _simulation.state.clock
	TimeControl.add_hold(clock, GateDialFlow.HOLD)
	_step(0.5)
	_step(2.0)
	assert_int(_simulation.state.gate.mode).is_equal(GateState.RingMode.LOCKED)
	assert_float(_ring.open_amount).is_equal(0.0)
	assert_int(_ring.ring_3d.lit_lamps()).is_equal(RingLook.SEALS)
	assert_float(_ring.ring_3d.track_speed()).is_equal(0.0)
	TimeControl.release_hold(clock, GateDialFlow.HOLD)
	_step(0.1)
	assert_float(_ring.open_amount).is_between(0.01, 0.5)
	_step(HorizonMotion.SURGE_AT + 0.2)
	assert_float(_ring.ring_3d.get_motion().surge()).is_greater(0.0)


func test_a_close_drains_the_horizon_and_stops_its_ripples() -> void:
	_dial(DialOutcome.Kind.LOCK)
	_run_dial()
	_step(5.0)
	_ring.splash()
	assert_int(_ring.ring_3d.get_ripples().count()).is_equal(1)
	_simulation.submit(CloseWormholeCommand.new())
	_step(0.5)
	assert_bool(_ring.ring_3d.get_motion().is_closing()).is_true()
	assert_float(_ring.open_amount).is_between(0.1, 0.9)
	_step(1.0)
	assert_float(_ring.open_amount).is_equal(0.0)
	assert_int(_ring.ring_3d.get_ripples().count()).is_equal(0)


func test_the_ring_is_the_blender_model_with_eight_clamps_clear_of_the_ramp() -> void:
	for part: String in ["GateBody", "GateCradle", "GateCrown", "Track/GlyphTrack"]:
		var mesh: MeshInstance3D = _ring.ring_3d.get_node(part) as MeshInstance3D
		assert_object(mesh).is_not_null()
		assert_object(mesh.mesh).is_not_null()
	for i: int in RingLook.SEALS:
		assert_object(_ring.ring_3d.get_node("Clamp%d/Bolt" % i)).is_not_null()
		# The bottom, where the ramp meets the Ring, stays clear.
		assert_float(absf(Ring3DBuild.lock_angle(i) - 180.0)).is_greater(10.0)


func test_clamps_lock_as_their_seals_do_and_let_go_once_idle() -> void:
	_dial(DialOutcome.Kind.LOCK)
	_run_dial()
	for i: int in 10:
		_step(0.1)
	for i: int in RingLook.SEALS:
		assert_float(_ring.ring_3d.lock_amount(i)).is_equal(1.0)
	var bolt: Node3D = _ring.ring_3d.get_node("Clamp0/Bolt") as Node3D
	var rest: Transform3D = bolt.get_meta(&"rest")
	assert_float(rest.origin.y - bolt.position.y).is_equal_approx(Ring3DBuild.BOLT_TRAVEL, 0.001)
	assert_float((_ring.ring_3d.get_node("Clamp0/JawL") as Node3D).rotation.z).is_equal(0.0)
	_simulation.state.gate.mode = GateState.RingMode.IDLE
	for i: int in 10:
		_step(0.1)
	assert_float(_ring.ring_3d.lock_amount(0)).is_equal(0.0)
	var jaw: Node3D = _ring.ring_3d.get_node("Clamp0/JawL") as Node3D
	assert_float(jaw.rotation.z).is_equal_approx(-Ring3DBuild.JAW_OPEN, 0.001)


func test_the_glyph_track_turns_while_dialing_and_stops_once_open() -> void:
	_dial(DialOutcome.Kind.LOCK)
	_simulation.advance_tick()
	var track: Node3D = _ring.ring_3d.get_node("Track") as Node3D
	for i: int in 4:
		_step(0.5)
	assert_float(_ring.ring_3d.track_speed()).is_greater(0.0)
	assert_float(track.rotation.z).is_less(0.0)
	_run_dial()
	_step(2.0)
	assert_float(_ring.ring_3d.track_speed()).is_equal(0.0)


func test_reduced_motion_stills_the_track_and_snaps_the_clamps() -> void:
	Settings.set_value(&"display", &"ambient_movement", false)
	_dial(DialOutcome.Kind.LOCK)
	_simulation.advance_tick()
	_step(0.05)
	_step(1.0)
	assert_float(_ring.ring_3d.track_speed()).is_equal(0.0)
	assert_float((_ring.ring_3d.get_node("Track") as Node3D).rotation.z).is_equal(0.0)
	if _ring.look.seals > 0:
		assert_float(_ring.ring_3d.lock_amount(0)).is_equal(1.0)


## Owner 2026-12-21: each member of a team ripples the horizon where they step through.
func test_a_ripple_runs_where_someone_goes_through() -> void:
	var ring: Ring3D = _ring.ring_3d
	_dial(DialOutcome.Kind.LOCK)
	_run_dial()
	for i: int in 3:
		_step(HorizonMotion.OPENING_OVER)
	var ramp: TeamOnRamp = _station.get_3d().get_root().get_node(^"TeamOnRamp") as TeamOnRamp
	ramp.went_through.emit(ring.to_global(Vector3(0.6, -2.0, 0)))
	assert_int(ring.get_ripples().count()).is_equal(1)
	_step(0.4)
	var sent: PackedVector4Array = ring.get_horizon_material().get_shader_parameter(&"ripples")
	assert_int(sent.size()).is_equal(HorizonRipples.MOST)
	assert_float(sent[0].x).is_greater(0.0)
	assert_float(sent[0].y).is_less(0.0)
	assert_float(sent[0].z).is_equal_approx(0.4 / HorizonRipples.SECONDS, 0.001)
	assert_float(sent[1].z).is_less(0.0)
	_step(HorizonRipples.SECONDS)
	assert_int(ring.get_ripples().count()).is_equal(0)


func test_no_ripple_runs_with_reduced_motion() -> void:
	Settings.set_value(&"display", &"ambient_movement", false)
	_ring.ring_3d.ripple_at(Vector3.ZERO)
	assert_int(_ring.ring_3d.get_ripples().count()).is_equal(0)
