## The person card over the 3D Base and the Gate hall (playtest 2026-12-09): its lines name the
## person, role and skill, assignment and what they are doing; a click pins it; nothing shows
## for nobody.
## Bible: docs/content/m26-staff-and-money.md section 6
extends GdUnitTestSuite

var _state: GameState = null


func before_test() -> void:
	TranslationServer.set_locale("en")
	_state = ConstructionFixture.state()


func test_the_lines_name_role_place_and_activity() -> void:
	var person: PersonState = _state.staff.people[0]
	person.walk_state = PersonState.WalkState.WALKING
	person.purpose = PersonState.Purpose.REST
	var lines: Array[String] = PersonCardText.lines(_state, person.id)
	assert_int(lines.size()).is_equal(4)
	assert_str(lines[0]).is_equal(person.name)
	assert_str(lines[1]).is_equal(
		"%s · Skill %d" % [PersonnelText.role_name(person.role), person.skill]
	)
	assert_str(lines[2]).is_equal(PersonnelText.where(_state, person))
	assert_str(lines[3]).is_equal("Walking to rest")
	person.walk_state = PersonState.WalkState.AT_ROOM
	person.purpose = PersonState.Purpose.WORK
	assert_str(PersonCardText.activity(_state, person)).is_equal("At work")
	assert_array(PersonCardText.lines(_state, &"nobody")).is_empty()


func test_the_card_follows_hover_and_a_click_pins_it() -> void:
	var card := PersonCard.new()
	add_child(card)
	var bounds := Rect2(0, 0, 800, 600)
	var first: StringName = _state.staff.people[0].id
	var second: StringName = _state.staff.people[1].id
	card.follow(_state, first, Vector2(100, 100), bounds)
	assert_bool(card.visible).is_true()
	assert_str(String(card.shown_person())).is_equal(String(first))
	card.follow(_state, &"", Vector2(100, 100), bounds)
	assert_bool(card.visible).is_false()
	card.click(second)
	card.follow(_state, first, Vector2(790, 590), bounds)
	assert_str(String(card.shown_person())).is_equal(String(second))
	assert_bool(bounds.encloses(card.get_rect())).is_true()
	card.click(&"")
	card.follow(_state, &"", Vector2(100, 100), bounds)
	assert_bool(card.visible).is_false()
	card.free()
