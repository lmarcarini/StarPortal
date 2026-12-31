## Tests for the first meeting (FirstMeeting): an answered hail is first contact, which ends Act 1
## once the Ushen have spoken; the leader of any team there calls once through the open Ring,
## which meets them, ends Act 1 and puts living people on the record; with the Ring closed the
## call waits for the way home.
## Design: docs/content/first-contact.md section 2
extends GdUnitTestSuite

const HEARTH: StringName = &"world_hearth"
const USHEN: StringName = &"faction_ushen"
const MEETING: StringName = &"conv_ushen_meeting"
const KNOCK: StringName = &"conv_ushen_knock"
## The second answer at each choice; none of them needs anything.
const ANSWERS: Array[int] = [1, 1]
const CONTACT := ExpeditionState.Purpose.CONTACT

var _state: GameState = null


func before_test() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = ClassicStart.new_game(11, defs.balance)
	assert_bool(GameSetup.build_new(_state, defs).is_ok).is_true()
	_state.factions.pending.clear()
	ResearchFixture.finish(_state, &"ring_radio")
	_open_ring(HEARTH)


func after_test() -> void:
	TranslationServer.set_locale("en")


func _open_ring(world: StringName) -> void:
	_state.gate.mode = GateState.RingMode.LOCKED
	_state.gate.connected_world_id = world


func _known() -> WorldReport.Confidence:
	return _state.worlds.report_of(HEARTH).confidence_of(WorldReport.Fact.INHABITANTS)


## A team sent to HEARTH now, led by the first person on the roster.
func _send(purpose: ExpeditionState.Purpose = CONTACT) -> ExpeditionState:
	var pick := TeamPick.new()
	pick.leader_id = _state.staff.people[0].id
	var plan: ExpeditionState = _state.expeditions.free_slot()
	plan.depart(pick, HEARTH, purpose, _state.clock.tick)
	plan.number = _state.expeditions.take_number()
	TripPages.open(_state, plan)
	return plan


func _tick_system(ticks: int) -> void:
	for tick: int in ticks:
		_state.clock.tick += 1
		ExpeditionSystem.new().tick(_state)


func test_an_answered_hail_is_first_contact() -> void:
	HailCommand.new().apply(_state)
	assert_str(String(_state.conversations.active.conversation)).is_equal(String(KNOCK))
	var header: String = ConversationText.header(_state, _state.conversation_defs[KNOCK])
	assert_str(header).is_equal("Unknown")
	assert_bool(Act1Rules.end_act(_state)).is_false()
	ConversationDriver.play(_state, ANSWERS)
	assert_bool(_state.factions.met.has(USHEN)).is_true()
	assert_int(_known()).is_equal(WorldReport.Confidence.GOOD)
	assert_int(Act1Rules.contact(_state)).is_equal(Act1Rules.Contact.VOICE)
	assert_bool(Act1Rules.end_act(_state)).is_true()
	HailCommand.new().apply(_state)
	assert_str(String(_state.conversations.active.conversation)).is_equal("conv_ushen_waiting")


func test_a_team_still_meets_them_after_a_hail() -> void:
	HailCommand.new().apply(_state)
	ConversationDriver.play(_state, ANSWERS)
	_send()
	_tick_system(FirstMeeting.WALK_TICKS)
	assert_str(String(_state.conversations.active.conversation)).is_equal(String(MEETING))
	ConversationDriver.play(_state, ANSWERS)
	assert_int(Act1Rules.contact(_state)).is_equal(Act1Rules.Contact.FACE_TO_FACE)


func test_any_team_meets_them_whatever_it_was_sent_for() -> void:
	for purpose: ExpeditionState.Purpose in [
		ExpeditionState.Purpose.SURVEY, ExpeditionState.Purpose.SALVAGE
	]:
		before_test()
		_send(purpose)
		_tick_system(FirstMeeting.WALK_TICKS)
		assert_str(String(_state.conversations.active.conversation)).is_equal(String(MEETING))
		ConversationDriver.play(_state, ANSWERS)
		assert_bool(Act1Rules.end_act(_state)).is_true()


func test_a_team_called_home_early_still_tells_of_them() -> void:
	var plan: ExpeditionState = _send(ExpeditionState.Purpose.SURVEY)
	plan.coming_home = true
	_tick_system(1)
	assert_bool(plan.is_out()).is_false()
	assert_str(String(_state.conversations.active.conversation)).is_equal(String(MEETING))


func test_the_leader_calls_once_the_team_is_through() -> void:
	var plan: ExpeditionState = _send()
	_tick_system(FirstMeeting.WALK_TICKS - 1)
	assert_object(_state.conversations.active).is_null()
	_tick_system(1)
	var active: ActiveConversation = _state.conversations.active
	assert_str(String(active.conversation)).is_equal(String(MEETING))
	assert_object(TeamContactRules.leader(_state)).is_same(_state.staff.people[0])
	assert_bool(_state.factions.met.has(USHEN)).is_true()
	assert_int(_known()).is_equal(WorldReport.Confidence.GOOD)
	assert_bool(Act1Rules.end_act(_state)).is_false()
	ConversationDriver.play(_state, ANSWERS)
	assert_bool(Act1Rules.end_act(_state)).is_true()
	assert_bool(FirstMeeting.ring(_state, HEARTH, plan.number)).is_false()


func test_with_the_ring_closed_the_call_waits() -> void:
	var plan: ExpeditionState = _send()
	_state.gate.mode = GateState.RingMode.IDLE
	_tick_system(FirstMeeting.WALK_TICKS + 5)
	assert_object(_state.conversations.active).is_null()
	assert_bool(_state.factions.met.has(USHEN)).is_false()
	_state.clock.tick = plan.next_day_end_tick() - 1
	while plan.is_out() and _state.clock.tick < 10 * TimeMath.TICKS_PER_DAY:
		plan.day_results.resize(plan.days() - 1)
		plan.day_results.fill(ExpeditionState.DAY_OK)
		_state.clock.tick = plan.next_day_end_tick()
		ExpeditionSystem.new().tick(_state)
	assert_str(String(_state.conversations.active.conversation)).is_equal(String(MEETING))
	assert_bool(_state.factions.met.has(USHEN)).is_true()


func test_only_their_world_through_the_open_ring_meets_them() -> void:
	_open_ring(&"world_lintel")
	assert_bool(FirstMeeting.ring(_state, &"world_lintel", 1)).is_false()
	assert_bool(FirstMeeting.ring(_state, HEARTH, 1)).is_false()
	assert_object(_state.conversations.active).is_null()


func test_admitting_the_column_needs_the_spine() -> void:
	var column: ConversationNodeDef = _state.conversation_defs[MEETING].node(&"ask_column")
	assert_bool(StoryRules.check_all(_state, column.choices[0].conditions)).is_false()
	StoryRulesItems.give_artefact(_state, &"spine")
	assert_bool(StoryRules.check_all(_state, column.choices[0].conditions)).is_true()


func test_every_word_is_real_in_both_languages() -> void:
	for id: StringName in [KNOCK, &"conv_ushen_waiting", MEETING]:
		for node: ConversationNodeDef in _state.conversation_defs[id].nodes:
			var keys: Array[StringName] = [node.text_key]
			for choice: ConversationChoiceDef in node.choices:
				keys.append(choice.text_key)
			for key: StringName in keys:
				if key.is_empty():
					continue
				TranslationServer.set_locale("en")
				var english: String = TranslationServer.translate(key)
				TranslationServer.set_locale("pt_BR")
				assert_str(english).is_not_equal(String(key))
				assert_str(TranslationServer.translate(key)).is_not_equal(english)


func test_the_knock_is_a_picture_of_the_portrait_size() -> void:
	var portrait: PortraitDef = Registry.portrait(&"portrait_ushen_knock")
	assert_array(portrait.get_content_errors({})).is_empty()
	var renderer: PortraitRenderer = PortraitRenderer.create(portrait)
	var texture: Texture2D = (renderer as PixelPortrait).get_texture()
	assert_vector(texture.get_size()).is_equal(Vector2.ONE * PortraitPainter.SIZE)
	renderer.free()
	portrait = portrait.duplicate() as PortraitDef
	portrait.params = {"picture": "res://art/portraits/nobody.png"}
	assert_int(portrait.get_content_errors({}).size()).is_equal(1)
