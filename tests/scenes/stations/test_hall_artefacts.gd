## Tests for the artefacts in the 3D Gate hall: they stand on hover pallets, a new one comes
## through the open Ring, one that is moved glides out, and the Spine's discs follow the dial.
## Bible: docs/content/m4-core-systems.md section 5 (The hover pallet)
extends GdUnitTestSuite

const SCENE: PackedScene = preload("res://src/ui/station/station_scene.tscn")
const SEEN: PalletTrip.Sight = PalletTrip.Sight.SEEN
const COVERED: PalletTrip.Sight = PalletTrip.Sight.COVERED
const AWAY: PalletTrip.Sight = PalletTrip.Sight.AWAY

var _station: StationScene = null
var _hall: HallArtefacts = null
var _ring: RingLayer = null
var _state: GameState = null


func before_test() -> void:
	Station3D.force_enabled = true
	Station3D.skip_lightmaps = true
	_station = SCENE.instantiate() as StationScene
	add_child(_station)
	_station.size = Vector2(1920, 1080)
	_station.setup(Registry.get_def(&"station_gate") as StationSceneDef)
	_ring = RingLayer.new()
	_ring.name = "RingLayer"
	_station.add_layer(_ring, 40)
	_ring.set_process(false)
	_ring.ring_3d = Ring3D.install(_station, _ring)
	_hall = HallArtefacts.install(_station, _station.get_3d())
	_hall.set_process(false)
	_state = ConstructionFixture.state()
	_state.artefact_defs[&"spine"] = Registry.get_def(&"spine")


func after_test() -> void:
	Station3D.force_enabled = false
	Station3D.skip_lightmaps = false
	_station.free()


func _run(seconds: float, sight: PalletTrip.Sight = SEEN) -> void:
	for step: int in ceili(seconds / 0.1):
		_hall.advance(_state, 0.1, sight)


func _look(phase: RingLook.Phase, seals: int) -> void:
	_ring.look = RingLook.new()
	_ring.look.phase = phase
	_ring.look.seals = seals


func test_a_loaded_artefact_stands_on_its_spot() -> void:
	var uid: int = StoryRulesItems.give_artefact(_state, &"spine")
	_run(0.1)
	var trip: PalletTrip = _hall.trip_of(uid)
	assert_vector(trip.pallet.position).is_equal(HallArtefacts.SPOTS[0])
	assert_float(trip.pallet.lift()).is_equal(0.0)


func test_a_new_one_comes_through_the_open_ring_and_settles() -> void:
	_run(0.1)
	_look(RingLook.Phase.OPEN, 8)
	var trip: PalletTrip = _hall.trip_of(_give_and_run(1.0))
	assert_bool(trip.pallet.visible).is_false()
	_run(HallArtefacts.TEAM_GAP + 1.5)
	assert_bool(trip.pallet.visible).is_true()
	assert_float(trip.pallet.position.z).is_less(1.0)
	assert_float(trip.pallet.position.y).is_greater(1.5)
	assert_float(trip.pallet.lift()).is_equal(1.0)
	_run(30.0)
	assert_vector(trip.pallet.position).is_equal(HallArtefacts.SPOTS[0])
	assert_float(trip.pallet.lift()).is_equal(0.0)


func test_with_the_wormhole_closed_behind_it_starts_at_the_ramps_foot() -> void:
	_run(0.1)
	_look(RingLook.Phase.OPEN, 8)
	var uid: int = _give_and_run(1.0, COVERED)
	_look(RingLook.Phase.IDLE, 0)
	_run(60.0, COVERED)
	assert_bool(_hall.trip_of(uid).pallet.visible).is_false()
	_run(0.2)
	assert_float(_hall.trip_of(uid).pallet.position.y).is_equal_approx(0.0, 0.05)
	assert_float(_hall.trip_of(uid).pallet.position.z).is_greater(6.0)


func test_a_moved_one_glides_out_once_the_screen_closes() -> void:
	var uid: int = StoryRulesItems.give_artefact(_state, &"spine")
	_run(0.1)
	ArtefactRules.move(_state, uid, 7)
	_run(40.0, COVERED)
	assert_vector(_hall.trip_of(uid).pallet.position).is_equal(HallArtefacts.SPOTS[0])
	_run(5.0)
	assert_float(_hall.trip_of(uid).pallet.position.x).is_less(HallArtefacts.SPOTS[0].x)
	_run(15.0)
	assert_object(_hall.trip_of(uid)).is_null()


func test_a_move_nobody_watches_is_over_after_a_while() -> void:
	var uid: int = StoryRulesItems.give_artefact(_state, &"spine")
	_run(0.1)
	ArtefactRules.move(_state, uid, 7)
	_run(PalletTrip.HOLD_SECONDS - 2.0, AWAY)
	assert_object(_hall.trip_of(uid)).is_not_null()
	_run(3.0, AWAY)
	assert_object(_hall.trip_of(uid)).is_null()


func test_one_called_back_while_leaving_returns_to_its_spot() -> void:
	var uid: int = StoryRulesItems.give_artefact(_state, &"spine")
	_run(0.1)
	ArtefactRules.move(_state, uid, 7)
	_run(4.0)
	ArtefactRules.move(_state, uid, ArtefactRecord.IN_HOLDING)
	_run(40.0)
	assert_vector(_hall.trip_of(uid).pallet.position).is_equal(HallArtefacts.SPOTS[0])


func test_one_carried_off_is_gone_at_once() -> void:
	var uid: int = StoryRulesItems.give_artefact(_state, &"spine")
	_run(0.1)
	ArtefactRules.carry(_state, uid)
	_run(0.1)
	assert_object(_hall.trip_of(uid)).is_null()


func test_the_discs_of_the_locked_glyphs_swing_out_and_light() -> void:
	var uid: int = StoryRulesItems.give_artefact(_state, &"spine")
	var coordinates: Array[int] = [4, 9, 15, 19, 24, 28, 33]
	_state.gate.current_address = GateAddress.create(coordinates, 0)
	_look(RingLook.Phase.DIALING, 2)
	_run(4.0)
	var discs: SpineDiscs = _hall.discs_of(uid)
	assert_float(discs.angle(4)).is_equal_approx(SpineDiscs.OUT, 0.05)
	assert_float(discs.angle(9)).is_equal_approx(-SpineDiscs.OUT, 0.05)
	assert_bool(discs.is_lit(9)).is_true()
	assert_bool(discs.is_lit(15)).is_false()
	_state.gate.current_address = null
	_look(RingLook.Phase.IDLE, 0)
	_run(4.0)
	assert_float(absf(discs.angle(4))).is_less(0.05)
	assert_bool(discs.is_lit(4)).is_false()


func _give_and_run(seconds: float, sight: PalletTrip.Sight = SEEN) -> int:
	var uid: int = StoryRulesItems.give_artefact(_state, &"spine")
	_run(seconds, sight)
	return uid
