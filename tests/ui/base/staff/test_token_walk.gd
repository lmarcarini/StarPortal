## Reassigning a person walks their token on the plan while the simulation has already
## moved them; a level change snaps everyone home.
## Bible: docs/content/interface-pass.md section 5 (Staff walk)
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null


func before_test() -> void:
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 4
	ClassicStart.use_in_shell()
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()
	_shell.view_switcher.show_view(ViewSwitcher.BASE)
	await _runner.simulate_frames(2)


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()


func _layer() -> StaffLayer:
	var base: BaseView = _shell.view_switcher.get_view(ViewSwitcher.BASE) as BaseView
	return base.get_plan().staff_layer


func _cell_of(token: StaffToken) -> Vector2i:
	return Vector2i(
		floori(token.position.x / BasePlanPainter.CELL),
		floori(token.position.y / BasePlanPainter.CELL)
	)


func test_a_token_is_drawn_where_the_simulation_puts_its_person() -> void:
	var state: GameState = SimClock.simulation.state
	SimClock.step_ticks(1)
	var person: PersonState = null
	for candidate: PersonState in StaffLayer.on_base(state):
		if candidate.room_id != &"" and candidate.has_position() and not candidate.lent:
			person = candidate
	assert_object(person).is_not_null()
	SimClock.simulation.submit(UnassignStaffCommand.create(person.id))
	SimClock.step_ticks(1)
	var token: StaffToken = _layer().token_for(person.id)
	_layer().snap()
	assert_str(String(state.staff.find_person(person.id).room_id)).is_equal("")
	for _tick: int in 6:
		SimClock.step_ticks(1)
		_layer().snap()
		assert_int(token.level).is_equal(person.level)
		assert_int(_cell_of(token).distance_squared_to(Vector2i(person.cell))).is_equal(0)


func test_a_token_moves_between_ticks_along_the_path() -> void:
	var state: GameState = SimClock.simulation.state
	state.clock.tick = 12 * 60
	SimClock.step_ticks(1)
	var person: PersonState = _send_to_a_room(state)
	assert_object(person).is_not_null()
	var walker: TokenWalker = _layer().walker
	_layer().snap()
	var token: StaffToken = _layer().token_for(person.id)
	var tokens: Dictionary[StringName, StaffToken] = {person.id: token}
	var before: Vector2 = token.position
	SimClock.step_ticks(1)
	walker.observe(state)
	walker.follow(tokens, 0.0)
	var start: Vector2 = token.position
	walker.follow(tokens, 0.5)
	var middle: Vector2 = token.position
	walker.follow(tokens, 1.0)
	var end: Vector2 = token.position
	assert_float(start.distance_to(before)).is_less(BasePlanPainter.CELL)
	assert_bool(middle != start and middle != end).is_true()
	assert_float(end.distance_to(start)).is_greater(BasePlanPainter.CELL * 0.5)
	assert_bool(walker.is_placed(person.id)).is_true()


# Calls someone to the Gate Room (MUSTER) and returns the first who sets off walking.
func _send_to_a_room(state: GameState) -> PersonState:
	for person: PersonState in state.staff.people:
		if person.lent or MusterRules.in_gate_room(state, person):
			continue
		SimClock.simulation.submit(MusterCommand.create(person.id))
		SimClock.step_ticks(1)
		if person.walk_state == PersonState.WalkState.WALKING:
			return person
	return null
