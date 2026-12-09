## Work counts only in the room (M16-05): a room's working staff are the people assigned to it
## and inside it. A person with no position yet counts as inside; a walker, or someone standing
## elsewhere, does not; research gets no skill from them until they arrive; a squad's soldiers
## count once they stand in the post or with their squad.
## Bible: docs/content/base-3d.md section 6
extends GdUnitTestSuite

## Noon: by day nobody rests (M16-06 shifts), so walkers head for their room.
const NOON: int = 12 * 60

var _state: GameState
var _lab: RoomState
var _walk: WalkSystem


func before_test() -> void:
	_state = ConstructionFixture.grown()
	_lab = _state.base.add_room(&"room_research_lab", 3, Vector2i(20, 16))
	_walk = WalkSystem.new()
	_state.clock.tick = NOON


func _scientist() -> PersonState:
	return StaffFixture.assign(_state, _lab, StartingStaff.SCIENTIST, [3])[0]


func test_a_person_with_no_position_counts_as_present() -> void:
	var person: PersonState = _scientist()
	assert_array(StaffRules.present(_state, _lab)).contains_exactly([person])
	assert_int(ResearchSpeed.skill(_state, _lab)).is_equal(3)


func test_a_walker_is_assigned_but_not_working() -> void:
	var person: PersonState = _scientist()
	person.place(WalkRules.first_cell(_state, WalkRules.first_room(_state, &"room_control")))
	person.walk_state = PersonState.WalkState.WALKING
	assert_array(StaffRules.assigned(_state, _lab)).contains_exactly([person])
	assert_array(StaffRules.working(_state, _lab)).is_empty()
	assert_int(ResearchSpeed.skill(_state, _lab)).is_equal(0)


func test_standing_elsewhere_does_not_count_and_standing_inside_does() -> void:
	var person: PersonState = _scientist()
	person.place(Vector3i(0, 0, 3))
	assert_bool(StaffRules.is_present(_state, person, _lab)).is_false()
	person.place(WalkRules.first_cell(_state, _lab))
	assert_bool(StaffRules.is_present(_state, person, _lab)).is_true()
	person.place(Vector3i(20, 16, 2))
	assert_bool(StaffRules.is_present(_state, person, _lab)).is_false()


func test_a_scientist_walking_from_another_level_works_only_on_arrival() -> void:
	var person: PersonState = _scientist()
	var quarters: RoomState = WalkRules.first_room(_state, &"room_quarters")
	person.place(WalkRules.first_cell(_state, quarters))
	_walk.tick(_state)
	for index: int in 200:
		_state.clock.tick += 1
		_walk.tick(_state)
		if StaffRules.is_present(_state, person, _lab):
			break
		assert_int(ResearchSpeed.skill(_state, _lab)).is_equal(0)
	if person.walk_state == PersonState.WalkState.AT_ROOM:
		assert_int(ResearchSpeed.skill(_state, _lab)).is_equal(3)


func test_soldiers_walking_to_a_post_form_no_squad_until_they_arrive() -> void:
	var post: RoomState = _state.base.add_room(SquadRules.POST_DEF, 3, Vector2i(8, 16))
	var soldier: PersonState = StaffFixture.assign(_state, post, SquadRules.SOLDIER, [3])[0]
	assert_array(SquadRules.members(_state, post.id)).contains_exactly([soldier.id])
	soldier.place(Vector3i(0, 0, 3))
	soldier.walk_state = PersonState.WalkState.WALKING
	assert_array(SquadRules.members(_state, post.id)).is_empty()
	soldier.place(WalkRules.first_cell(_state, post))
	soldier.walk_state = PersonState.WalkState.AT_ROOM
	assert_array(SquadRules.members(_state, post.id)).contains_exactly([soldier.id])
