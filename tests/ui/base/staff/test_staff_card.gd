## The chosen person's card in the STAFF mode (owner request, 2027-01-02): it shows who is
## chosen and nothing else does, it stands over the tabs and clear of the room card, it follows
## the state, and its key lets go of the person. A face under the pointer writes no second name.
## Bible: docs/content/interface-reference.md section 8
extends GdUnitTestSuite

const BASE_SCENE: String = "res://src/ui/views/base/base_view.tscn"

var _root: Control = null
var _view: BaseView = null
var _tabs: BaseViewTabs = null
var _card: StaffCard = null
var _state: GameState = null


func before_test() -> void:
	TranslationServer.set_locale("en")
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
	_tabs = _view.get_node(^"Tabs") as BaseViewTabs
	_card = _view.get_node(^"StaffCard") as StaffCard
	_view.get_sub_tabs().show_tab(BaseSubTabs.STAFF)
	_card.refresh()


func after_test() -> void:
	SimClock.stop()
	_root.free()


func _choose(index: int) -> PersonState:
	var tile: StaffFaceKey = _tabs.staff_tab.rows()[index] as StaffFaceKey
	var person: PersonState = tile.person
	tile.pressed.emit()
	_card.refresh()
	return person


func test_choosing_a_face_shows_their_card_over_the_tabs() -> void:
	assert_bool(_card.visible).is_false()
	var first: PersonState = _choose(0)
	assert_str(String(_card.shown_person())).is_equal(String(first.id))
	assert_array(_card.get_rows()).contains(
		[PersonnelText.place(_state, first), PersonnelText.salary(first.salary_k)]
	)
	var modes: Control = _view.get_node(^"ModeKeys") as Control
	assert_float(_card.get_rect().end.y).is_less(modes.position.y)
	var second: PersonState = _choose(1)
	assert_str(String(_card.shown_person())).is_equal(String(second.id))


func test_the_card_goes_with_the_mode_and_with_its_key() -> void:
	var person: PersonState = _choose(0)
	_view.get_sub_tabs().show_tab(BaseSubTabs.BUILD)
	_card.refresh()
	assert_bool(_card.visible).is_false()
	_view.get_sub_tabs().show_tab(BaseSubTabs.STAFF)
	_card.refresh()
	assert_str(String(_card.shown_person())).is_equal(String(person.id))
	_card.close_key.pressed.emit()
	_card.refresh()
	assert_bool(_card.visible).is_false()
	assert_str(String(_view.get_plan().staff_layer.selected())).is_empty()
	assert_bool(_view.get_plan().staff_layer.assign.is_active()).is_false()


func test_an_injury_comes_first_and_empty_lines_are_left_out() -> void:
	var person: PersonState = _choose(0)
	var before: int = _card.get_rows().size()
	person.lean = LeanRules.FIELD
	person.injury = PersonState.Injury.LIGHT
	person.recovery_left = 100
	_card.refresh()
	assert_int(_card.get_rows().size()).is_equal(before + 2)
	assert_str(_card.get_rows()[0]).starts_with("Light injury")
	assert_array(_card.get_rows()).not_contains([""])


func test_the_room_card_stands_clear_of_it() -> void:
	_choose(0)
	var at: Vector2 = BaseLayout.card_position(
		Vector2(200, 700), Vector2(336, 190), _view.size, _card.right_edge()
	)
	assert_float(at.x).is_greater_equal(_card.get_rect().end.x)


func test_a_face_never_writes_its_name_twice() -> void:
	var tile: Button = _tabs.staff_tab.rows()[0]
	for ink: StringName in [
		&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"
	]:
		assert_float(tile.get_theme_color(ink).a).is_equal(0.0)
