## Tests for the mission sheet's places (M18-06): pressing a place opens the person picker,
## which fills it, swaps someone already on the team into it, filters by profession and takes
## its holder off; a drag or gamepad Y then Y swaps two places.
## Bible: docs/content/m18-simple-record.md section 6
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null


func before_test() -> void:
	_simulation = Fixture.simulation(Fixture.state())
	SimClock.start(_simulation)
	_holder = Control.new()
	_holder.size = Vector2(1920, 1080)
	_holder.theme = UiThemeBuilder.build(1.0)
	add_child(_holder)
	_view = VIEW.instantiate() as GateStationView
	_holder.add_child(_view)
	_view.setup(_simulation)
	ProbeFixture.open(_simulation)
	_view.get_rail().refresh()


func after_test() -> void:
	SimClock.stop()
	_holder.free()


## Y on one place then Y on another swaps them (a new leader re-stamps the purpose).
func test_gamepad_y_then_y_swaps_two_places() -> void:
	var sheet: MissionSheet = _sheet_with_team()
	sheet.pick(_id(StartingStaff.SOLDIER))
	sheet.pick(_id(StartingStaff.ENGINEER))
	await get_tree().process_frame
	for slot: int in [1, 0]:
		var face: FaceTile = sheet.find_child("Face_%d" % slot, true, false) as FaceTile
		face.grab_focus()
		var y := InputEventJoypadButton.new()
		y.button_index = JOY_BUTTON_Y
		y.pressed = true
		sheet._unhandled_input(y)
	assert_int(sheet.get_purpose()).is_equal(ExpeditionState.Purpose.SALVAGE)
	assert_str(String(sheet.get_draft().people[1])).is_equal(String(_id(StartingStaff.SOLDIER)))


## Pressing a place opens the person picker beside the sheet; choosing a row fills that place,
## choosing someone already on the team swaps them, TAKE OFF empties it.
func test_the_person_picker_fills_and_swaps_places() -> void:
	var sheet: MissionSheet = _sheet_with_team()
	await get_tree().process_frame
	var empty: FaceTile = sheet.find_child("Face_2", true, false) as FaceTile
	empty.pressed.emit()
	var picker: PersonPicker = sheet.get_picker()
	assert_bool(picker.visible).is_true()
	assert_int(picker.get_slot()).is_equal(2)
	var soldier: StringName = _id(StartingStaff.SOLDIER)
	var row: PickerRow = picker.find_child("Pick_" + String(soldier), true, false) as PickerRow
	assert_str(row.get_status()).is_equal("FREE")
	row.pressed.emit()
	assert_bool(picker.visible).is_false()
	assert_array(sheet.get_draft().people).is_equal([soldier])
	sheet.pick(_id(StartingStaff.ENGINEER))
	sheet.open_picker(0)
	picker.person_chosen.emit(0, _id(StartingStaff.ENGINEER))
	assert_str(String(sheet.get_draft().leader_id())).is_equal(String(_id(StartingStaff.ENGINEER)))
	sheet.open_picker(1)
	picker.set_filter(StartingStaff.MEDIC)
	for shown: PickerRow in picker.get_rows():
		assert_str(String(shown.get_person().role)).is_equal(String(StartingStaff.MEDIC))
	picker.take_off_requested.emit(1)
	assert_int(sheet.get_draft().people.size()).is_equal(1)


## Dropping one face on another place swaps them.
func test_dragging_a_face_swaps_places() -> void:
	var sheet: MissionSheet = _sheet_with_team()
	sheet.pick(_id(StartingStaff.SOLDIER))
	sheet.pick(_id(StartingStaff.ENGINEER))
	sheet.swap(1, 0)
	assert_str(String(sheet.get_draft().leader_id())).is_equal(String(_id(StartingStaff.ENGINEER)))
	sheet.swap(0, 3)
	assert_str(String(sheet.get_draft().people[1])).is_equal(String(_id(StartingStaff.ENGINEER)))


func _sheet_with_team() -> MissionSheet:
	_view.get_rail().press(&"team")
	return _view.get_mission_sheet()


func _id(role: StringName) -> StringName:
	return Fixture.person_of(_simulation.state, role).id


## Act 1 playtest: the room was printed over the name of a person at work.
func test_the_room_leaves_the_name_clear() -> void:
	var state: GameState = _simulation.state
	var row := PickerRow.new()
	_holder.add_child(row)
	row.size = Vector2(264, 52)
	var person: PersonState = state.staff.people[0]
	person.name = "Dr Bartholomew Kowalski"
	person.room_id = state.base.rooms[0].id
	row.show_person(state, person, false)
	assert_str(row.get_status()).contains("LEVEL")
	var name_width: float = RefText.make(RefText.LABEL, 17, RefPaint.INK, 1.0).width(person.name)
	var line: String = row.get_status_line()
	var line_width: float = RefText.make(RefText.LABEL, 13, RefPaint.INK, 1.0).width(line)
	assert_float(58.0 + name_width + line_width).is_less(row.size.x - 6.0)
