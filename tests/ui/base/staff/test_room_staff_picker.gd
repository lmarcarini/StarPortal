## Tests for filling a room's empty place from its card (owner playtest 2026-12-26): a press on
## the + opens the picker beside the card, a row puts the person in the room, and a room that is
## not built has no way in.
## Bible: docs/content/interface-reference.md section 8
extends GdUnitTestSuite

const BASE_SCENE: String = "res://src/ui/views/base/base_view.tscn"
const VIEW: Vector2 = Vector2(1920, 1080)

var _root: Control = null
var _view: BaseView = null
var _state: GameState = null


func before_test() -> void:
	_root = Control.new()
	_root.size = VIEW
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


## Empties the lab's second place and selects the lab; returns who was taken out.
func _free_a_place() -> PersonState:
	var person: PersonState = StaffRules.assigned(_state, _lab())[-1]
	person.room_id = &""
	_view.get_plan().select(_lab().id)
	return person


func _open() -> RoomStaffPicker:
	_card().get_slots()[0].pressed.emit()
	return _card().picker


func _row(person: PersonState) -> PickerRow:
	for row: PickerRow in _card().picker.get_rows():
		if row.get_person() == person:
			return row
	return null


func test_a_press_on_an_empty_place_fills_it() -> void:
	var person: PersonState = _free_a_place()
	var places: int = _card().get_slots().size()
	assert_int(places).is_greater(0)
	var picker: RoomStaffPicker = _open()
	assert_bool(picker.visible).is_true()
	for row: PickerRow in picker.get_rows():
		assert_str(String(row.get_person().role)).is_equal(String(person.role))
	assert_str(_row(person).get_status()).is_equal(tr("PICKER_FREE"))
	_row(person).pressed.emit()
	assert_str(String(person.room_id)).is_equal(String(_lab().id))
	assert_bool(picker.visible).is_false()
	_card()._sync_faces()
	assert_int(_card().get_slots().size()).is_equal(places - 1)


func test_someone_in_another_room_moves() -> void:
	var person: PersonState = _free_a_place()
	var other: RoomState = RoomState.create(&"room_lab_2", ResearchRules.LAB_DEF, 1, Vector2i.ZERO)
	_state.base.rooms.append(other)
	person.room_id = other.id
	_open()
	assert_bool(_row(person).disabled).is_false()
	assert_str(_row(person).get_status()).is_not_equal(tr("PICKER_FREE"))
	_row(person).pressed.emit()
	assert_str(String(person.room_id)).is_equal(String(_lab().id))


func test_someone_on_a_team_cannot_be_picked() -> void:
	var person: PersonState = _free_a_place()
	var team: ExpeditionState = _state.expeditions.free_slot()
	team.leader_id = person.id
	team.mode = ExpeditionState.Mode.AWAY
	_open()
	assert_bool(_row(person).disabled).is_true()
	assert_str(_row(person).get_status()).is_equal(tr("PICKER_ON_TEAM"))


func test_the_plus_and_esc_close_the_picker() -> void:
	_free_a_place()
	var picker: RoomStaffPicker = _open()
	_card().get_slots()[0].pressed.emit()
	assert_bool(picker.is_open()).is_false()
	_open()
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	picker._unhandled_input(esc)
	assert_bool(picker.is_open()).is_false()
	_open()
	_view.get_plan().select(PowerFixture.first_room(_state, &"room_gate").id)
	assert_bool(picker.is_open()).is_false()


func test_nobody_of_the_role_says_so() -> void:
	var role: StringName = _free_a_place().role
	for person: PersonState in _state.staff.people.duplicate():
		if person.role == role and person.room_id != _lab().id:
			_state.staff.people.erase(person)
	var picker: RoomStaffPicker = _open()
	assert_int(picker.get_rows().size()).is_equal(0)
	assert_str(picker.get_note()).contains(PersonnelText.role_name(role).to_lower())


func test_an_unfinished_room_cannot_be_filled() -> void:
	_free_a_place()
	_lab().build_ticks_left = 100
	_card()._sync_faces()
	var slot: RoomSlotKey = _card().get_slots()[0]
	assert_bool(slot.disabled).is_true()
	assert_str(slot.get_help()).is_equal("STAFF_ERR_NOT_BUILT")


func test_the_picker_stands_beside_the_card_on_screen() -> void:
	var size := Vector2(RoomStaffPicker.WIDTH, 400)
	for on_left: bool in [false, true]:
		for x: float in [300.0, 700.0, 1100.0, 1474.0]:
			var card := Rect2(x, 600, RoomCard.WIDTH, 190)
			var at: Vector2 = RoomStaffPicker.stand(card, size, VIEW, on_left)
			var picker := Rect2(at, size)
			assert_bool(picker.intersects(card)).is_false()
			assert_bool(Rect2(Vector2.ZERO, VIEW).encloses(picker)).is_true()
			assert_bool(picker.intersects(BaseLayout.REGIONS[&"base_levels"])).is_false()
			assert_bool(picker.intersects(BaseLayout.REGIONS[&"base_console_tray"])).is_false()
