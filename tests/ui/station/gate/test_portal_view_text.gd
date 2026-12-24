## Tests for the portal view's plate: it names the world, and says when the far side is guarded.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")

var _simulation: Simulation = null


func before_test() -> void:
	_simulation = Fixture.simulation()


## Act 1 playtest: the red horizon was never explained, and the console cut the world's code.
func test_a_guarded_far_side_is_named_on_the_plate() -> void:
	var state: GameState = _simulation.state
	state.gate.mode = GateState.RingMode.LOCKED
	state.gate.connected_world_id = &"world_sill"
	var world: String = LocationName.of(&"world_sill", state).to_upper()
	assert_str(PortalViewText.plate_line(state)).is_equal("OPEN · " + world)
	state.gate.is_hostile = true
	assert_str(PortalViewText.plate_line(state)).is_equal("GUARDED · " + world)
