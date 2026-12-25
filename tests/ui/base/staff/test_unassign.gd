## Tests for taking a worker out of a room on the Base (owner playtest 2026-12-22): a press on
## their face in the room panel, a face dropped on the STAFF tray (also over another face), and
## a person dragged from the plan onto it.
## Bible: docs/content/interface-reference.md section 8
extends GdUnitTestSuite

const BASE_SCENE: String = "res://src/ui/views/base/base_view.tscn"

var _root: Control = null
var _view: BaseView = null
var _state: GameState = null


func before_test() -> void:
	_root = Control.new()
	_root.size = Vector2(1920, 1080)
	_view = (load(BASE_SCENE) as PackedScene).instantiate() as BaseView
	_root.add_child(_view)
	add_child(_root)
	_view.size = _root.size
	_state = ResearchFixture.state()
	_state.clock.is_paused = true
	var simulation := Simulation.new(_state)
	SimClock.start(simulation)
	_view.setup(simulation)


func after_test() -> void:
	SimClock.stop()
	_root.free()


func _lab() -> RoomState:
	return PowerFixture.first_room(_state, ResearchRules.LAB_DEF)


func _card() -> RoomCard:
	return _view.get_node(^"%RoomCard") as RoomCard


func _tray() -> StaffSubTab:
	return _view.find_child("StaffSubTab", true, false) as StaffSubTab


func test_a_press_on_a_face_unassigns() -> void:
	_view.get_plan().select(_lab().id)
	var faces: Array[RoomFaceKey] = _card().get_faces()
	assert_int(faces.size()).is_equal(2)
	var person: PersonState = faces[0].get_person()
	faces[0].pressed.emit()
	assert_bool(person.is_assigned()).is_false()
	_card()._sync_faces()
	assert_int(_card().get_faces().size()).is_equal(1)


## Someone resting shows a moon and says so (owner, 2026-12-25); someone at work does not.
func test_a_resting_face_shows_a_moon() -> void:
	_view.get_plan().select(_lab().id)
	var face: RoomFaceKey = _card().get_faces()[0]
	assert_bool(face.is_resting()).is_false()
	var person: PersonState = face.get_person()
	person.place(WalkRules.first_cell(_state, _lab()))
	person.purpose = PersonState.Purpose.REST
	_card()._sync_faces()
	var shown: Array[RoomFaceKey] = _card().get_faces().filter(
		func(key: RoomFaceKey) -> bool: return key.is_resting()
	)
	assert_int(shown.size()).is_equal(1)
	assert_object(shown[0].get_person()).is_same(person)
	assert_str(PersonCardText.activity(_state, person)).is_equal(tr("STAFF_ACT_REST"))


func test_a_face_dropped_on_another_face_unassigns() -> void:
	_view.get_sub_tabs().show_tab(BaseSubTabs.STAFF)
	var person: PersonState = StaffRules.assigned(_state, _lab())[0]
	var data: Dictionary = {"person": person.id}
	assert_bool(_tray()._can_drop_on(Vector2.ZERO, data, person.id)).is_false()
	assert_bool(_tray()._can_drop_on(Vector2.ZERO, data, &"someone_else")).is_true()
	_tray()._drop_data(Vector2.ZERO, data)
	assert_bool(person.is_assigned()).is_false()


func test_a_person_dragged_from_the_plan_to_the_tray() -> void:
	_view.get_sub_tabs().show_tab(BaseSubTabs.STAFF)
	var plan: BasePlan = _view.get_plan()
	var person: PersonState = StaffRules.assigned(_state, _lab())[0]
	await get_tree().process_frame
	plan.staff_layer.assign.start(_state, person.id)
	var at: Vector2 = _tray().get_global_rect().get_center()
	plan.drop_at(plan.get_global_transform().affine_inverse() * at)
	assert_bool(person.is_assigned()).is_false()
