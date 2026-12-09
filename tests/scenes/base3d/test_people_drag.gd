## Drag to assign over the 3D view (M16-13): the plan finds the person under the pointer through
## the staff layer's person picker, the room under it through the cell picker, and submits the
## same assign command as the 2D plan; a face tile dropped on the plan assigns too.
## Design: docs/content/base-3d.md section 4
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null


func before_test() -> void:
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 31
	ClassicStart.use_in_shell()
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()
	_shell.view_switcher.show_view(ViewSwitcher.BASE)
	await _runner.simulate_frames(2)


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()


func _plan() -> BasePlan:
	return (_shell.view_switcher.get_view(ViewSwitcher.BASE) as BaseView).get_plan()


# A person (made unassigned) and a room on level 1 that can take them.
func _pair() -> Array[StringName]:
	var state: GameState = SimClock.simulation.state
	for person: PersonState in StaffLayer.on_base(state):
		var mode := AssignMode.new()
		mode.start(state, person.id)
		for room_id: StringName in mode.allowed_rooms():
			if state.base.find_room(room_id).level == 1:
				SimClock.simulation.submit(UnassignStaffCommand.create(person.id))
				return [person.id, room_id] as Array[StringName]
	return [] as Array[StringName]


# Makes the plan answer as it does over the 3D view: the person under any point is [param
# person_id] and the floor under any point is the middle of [param room_id].
func _look_through_3d(person_id: StringName, room_id: StringName) -> void:
	var state: GameState = SimClock.simulation.state
	var room: RoomState = state.base.find_room(room_id)
	var area: Rect2i = BaseRules.footprint(room, state.room_defs[room.def_id])
	var middle: Vector2 = Vector2(area.position) + Vector2(area.size) * 0.5
	_plan().cell_picker = func(_point: Vector2) -> Vector2: return middle
	_plan().staff_layer.person_picker = func(_point: Vector2) -> StringName: return person_id


func test_dragging_a_figure_onto_a_room_assigns_the_person() -> void:
	var pair: Array[StringName] = _pair()
	assert_array(pair).is_not_empty()
	var plan: BasePlan = _plan()
	plan.show_level(1)
	_look_through_3d(pair[0], pair[1])
	var layer: StaffLayer = plan.staff_layer
	var at := Vector2(100.0, 100.0)
	assert_str(String(layer.token_at(at))).is_equal(String(pair[0]))
	layer.drag.press(pair[0], at)
	assert_bool(layer.drag.move(at + Vector2(30.0, 0.0))).is_true()
	layer.assign.start(SimClock.simulation.state, pair[0])
	assert_bool(plan.drop_at(at + Vector2(30.0, 0.0))).is_true()
	var person: PersonState = SimClock.simulation.state.staff.find_person(pair[0])
	assert_str(String(person.room_id)).is_equal(String(pair[1]))


func test_a_face_tile_dropped_on_the_view_assigns_the_person() -> void:
	var pair: Array[StringName] = _pair()
	var plan: BasePlan = _plan()
	plan.show_level(1)
	_look_through_3d(&"", pair[1])
	assert_bool(plan._can_drop_data(Vector2.ZERO, {"person": pair[0]})).is_true()
	plan._drop_data(Vector2(10.0, 10.0), {"person": pair[0]})
	var person: PersonState = SimClock.simulation.state.staff.find_person(pair[0])
	assert_str(String(person.room_id)).is_equal(String(pair[1]))


func test_placing_with_the_pad_cursor_ignores_the_view_picker() -> void:
	var pair: Array[StringName] = _pair()
	var plan: BasePlan = _plan()
	plan.show_level(1)
	plan.cell_picker = func(_point: Vector2) -> Vector2: return Vector2(-1000.0, -1000.0)
	plan.start_placing(pair[0])
	var room: RoomState = SimClock.simulation.state.base.find_room(pair[1])
	plan.cursor = room.origin
	await _runner.simulate_action_pressed(&"ui_accept")
	var person: PersonState = SimClock.simulation.state.staff.find_person(pair[0])
	assert_str(String(person.room_id)).is_equal(String(pair[1]))
