## Tests for the check shown on a team leader's call about trouble (TroubleRow): the day, the check
## with its chance and who rolls, and what each answer costs; other talks show none of it.
## Bible: docs/content/interface-rethink.md section 4 (A team in trouble calls)
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/dialog/dialogue_fixture.gd")

var _fixture: Fixture


func before_test() -> void:
	_fixture = Fixture.new(self)
	_fixture.screen.opening_seconds = 0.0


func after_test() -> void:
	_fixture.dispose()


# The team at LINTEL is in trouble over a check of its leader, at 35%, and has the base on the line.
func _call() -> void:
	var state: GameState = _fixture.state
	var plan: ExpeditionState = state.expedition
	plan.number = 1
	plan.world_id = &"world_lintel"
	plan.mode = ExpeditionState.Mode.AWAY
	plan.departed_tick = 0
	var leader: PersonState = state.staff.people[0]
	plan.leader_id = leader.id
	plan.trouble = HeldTrouble.create(&"loose_scree", FieldEventDef.Setback.LIGHT, leader)
	plan.trouble.chance = 35
	state.gate.connected_world_id = &"world_lintel"
	state.gate.incoming_faction = TeamContactRules.TEAM_CALLER
	_fixture.start(FieldTrouble.RING_CONVERSATION, &"incoming")


func _text_of(label_name: String) -> String:
	var label: Label = _fixture.screen.trouble.find_child(label_name, true, false) as Label
	return "" if label == null else label.text


func test_the_call_shows_the_check_and_its_chance() -> void:
	_call()
	assert_bool(_fixture.screen.trouble.visible).is_true()
	assert_str(_text_of("Event")).is_equal("Loose scree")
	assert_str(_text_of("Chance")).is_equal("35% chance")
	assert_str(_text_of("Result")).is_equal("Going wrong")
	assert_str(_fixture.screen.get_strip_texts()[2]).contains("OPENED ITS RING")


func test_each_answer_says_what_it_costs() -> void:
	_call()
	for guard: int in 10:
		if _fixture.state.conversations.active.phase == ActiveConversation.Phase.CHOICE:
			break
		_fixture.screen.continue_pressed()
	var notes: Array[String] = []
	for button: Button in _fixture.screen.answers.get_buttons():
		notes.append((button.get_node("Note") as Label).text)
	assert_int(notes.size()).is_equal(4)
	assert_str(notes[0]).is_equal("Nobody is hurt. The trip takes a day longer.")
	assert_str(notes[2]).is_equal("Nobody is hurt. The job is not done.")
	assert_str(notes[3]).is_equal("35% chance to pull it off. If not, a light injury.")


func test_another_talk_shows_no_check() -> void:
	_fixture.start(TeamContactRules.HAIL_CONVERSATION)
	assert_bool(_fixture.screen.trouble.visible).is_false()
	assert_str(TroubleRow.note(_fixture.state, &"CONV_TEAM_ORDER_COME_HOME")).is_empty()
