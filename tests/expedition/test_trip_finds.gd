## Tests for what a trip brings home (owner, 2026-12-24): everything the return hands out is on
## the trip's page and saved with it, most important first; the leader calls only about an object,
## a paper or an address, never after the scripted first trip; the call names them, speaks with
## its own trip's leader, and its transcript keeps both.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const STILLWATER: StringName = &"world_stillwater"
const MARK: StringName = &"doc_mark_stillwater"

var _state: GameState
var _locale: String = ""


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = ClassicStart.new_game(5, defs.balance)
	GameSetup.build_new(_state, defs)
	Fixture.add_soldiers(_state)
	_state.events.drain()


func after_test() -> void:
	TranslationServer.set_locale(_locale)


## A trip to [param world] led by [param role] comes home after quiet days; returns its page.
func _trip(role: StringName, world: StringName = STILLWATER, target: StringName = &"") -> TripPage:
	var purpose: ExpeditionState.Purpose = PurposeRules.BY_ROLE[role]
	var plan: ExpeditionState = _state.expeditions.free_slot()
	_state.expeditions.acting = plan
	plan.depart(Fixture.team(_state, role, target), world, purpose, _state.clock.tick)
	plan.number = _state.expeditions.take_number()
	var page: TripPage = TripPages.open(_state, plan)
	while plan.day_results.size() < plan.days() - 1:
		plan.day_results.append(ExpeditionState.DAY_OK)
	_state.clock.tick += plan.days() * TimeMath.TICKS_PER_DAY
	var system := ExpeditionSystem.new()
	system.resolve_day = func(_s: GameState, _d: int, _r: RandomNumberGenerator) -> String:
		return ExpeditionState.DAY_OK
	system.tick(_state)
	assert_bool(page.is_open()).is_false()
	return page


func _kinds(page: TripPage) -> Array:
	return page.brought.map(func(find: Dictionary) -> String: return find["kind"])


func _end_call() -> void:
	ConversationRules.finish(_state, false)
	RingControl.close(_state.gate)
	_state.gate.clear_incoming()


func test_an_archaeological_trip_lists_everything() -> void:
	var known: int = _state.address_book.entries.size()
	var page: TripPage = _trip(StartingStaff.ANALYST)
	var added: int = _state.address_book.entries.size() - known
	assert_int(added).is_greater(0)
	assert_int(TripFinds.of_kind(page.brought, TripFinds.ADDRESS).size()).is_equal(added)
	assert_array(page.brought).contains([TripFinds.find(TripFinds.PAPER, MARK)])
	assert_array(page.brought).contains([TripFinds.find(TripFinds.LEAD, &"iron_object")])
	assert_array(page.brought).contains([TripFinds.find(TripFinds.LORE, &"lore")])
	assert_array(_kinds(page)).contains([TripFinds.SPECIMENS])
	assert_str(_kinds(page)[0]).is_equal(TripFinds.PAPER)


func test_a_second_trip_does_not_repeat_the_first() -> void:
	_trip(StartingStaff.ANALYST)
	_end_call()
	var page: TripPage = _trip(StartingStaff.ANALYST)
	assert_array(_kinds(page)).is_equal([TripFinds.SPECIMENS])
	assert_object(_state.conversations.active).is_null()


## A Scientific trip brings a sample on top of the one any trip brings: the report said 1.
func test_specimens_are_counted() -> void:
	var page: TripPage = _trip(StartingStaff.SCIENTIST)
	var specimens: Array[Dictionary] = TripFinds.of_kind(page.brought, TripFinds.SPECIMENS)
	assert_int(specimens.size()).is_equal(1)
	assert_int(specimens[0]["n"]).is_equal(2)


func test_every_find_says_what_and_where() -> void:
	var page: TripPage = _trip(StartingStaff.ANALYST)
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for find: Dictionary in page.brought:
			var title: String = DebriefFinds.title(find, STILLWATER, _state)
			var place: String = DebriefFinds.place(find, STILLWATER, _state)
			assert_str(title).is_not_empty().is_not_equal(str(find["id"]))
			assert_str(place).is_not_empty().not_contains("DEBRIEF_")
			assert_str(title).not_contains("{").not_contains("_")


func test_the_page_keeps_its_finds_in_a_save() -> void:
	var page: TripPage = _trip(StartingStaff.ANALYST)
	var data: Dictionary = JSON.parse_string(JSON.stringify(page.to_dict()))
	assert_array(TripPage.validate_dict(data)).is_empty()
	var loaded: TripPage = TripPage.from_dict(data)
	assert_array(_kinds(loaded)).is_equal(_kinds(page))
	assert_array(loaded.brought).is_equal(page.brought)
	var specimens: Array[Dictionary] = TripFinds.of_kind(loaded.brought, TripFinds.SPECIMENS)
	assert_array(specimens).is_not_empty()
	for find: Dictionary in specimens:
		assert_int(typeof(find["n"])).is_equal(TYPE_INT)
	data["brought"] = [{"kind": "paper"}]
	assert_array(TripPage.validate_dict(data)).is_not_empty()
	data["brought"] = [{"kind": "specimens", "id": "plants"}]
	assert_array(TripPage.validate_dict(data)).is_not_empty()
	data.erase("brought")
	assert_array(TripPage.validate_dict(data)).is_empty()


func test_the_leader_calls_about_the_most_important_find() -> void:
	var page: TripPage = _trip(StartingStaff.ANALYST)
	var active: ActiveConversation = _state.conversations.active
	assert_object(active).is_not_null()
	assert_str(String(active.conversation)).is_equal("conv_find_paper")
	assert_int(active.trip).is_equal(page.number)
	var def: ConversationDef = ConversationRules.active_def(_state)
	var words: String = ConversationText.text(_state, def.node(&"l2"))
	for find: Dictionary in TripFinds.important(page.brought):
		assert_str(words).contains(DebriefFinds.title(find, STILLWATER, _state))
	assert_str(ConversationText.channel(_state, active)).starts_with("TRANSMISSION")


## Another team out does not take over the call or its transcript.
func test_the_call_speaks_with_its_own_leader() -> void:
	var page: TripPage = _trip(StartingStaff.ANALYST)
	var other: ExpeditionState = _state.expeditions.free_slot()
	other.depart(
		Fixture.team(_state, StartingStaff.SOLDIER),
		&"world_mire",
		ExpeditionState.Purpose.SURVEY,
		_state.clock.tick
	)
	var leader: String = str(page.people[0]["name"])
	assert_str(TeamContactRules.leader_name(_state)).is_equal(leader)
	ConversationRules.advance(_state)
	ConversationRules.advance(_state)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_state.conversations.active.to_dict()))
	assert_array(ActiveConversation.validate_dict(saved)).is_empty()
	assert_int(ActiveConversation.from_dict(saved).trip).is_equal(page.number)
	ConversationRules.finish(_state, false)
	var record: TranscriptRecord = _state.conversations.transcripts.back()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(record.to_dict()))
	record = TranscriptRecord.from_dict(kept)
	var lines: Array[String] = TranscriptText.lines(_state, record)
	assert_str(lines[0]).starts_with(leader)
	assert_str(lines[1]).contains("New address").not_contains("{")
	assert_str(TranscriptText.title(_state, record)).starts_with("Team leader")


func test_no_call_when_nothing_important_came_home() -> void:
	_state.archive.received.append(MARK)
	var page: TripPage = _trip(StartingStaff.ENGINEER)
	assert_array(TripFinds.of_kind(page.brought, TripFinds.LEAD)).is_not_empty()
	assert_array(TripFinds.important(page.brought)).is_empty()
	assert_object(_state.conversations.active).is_null()
	assert_str(DebriefFinds.salvage_note(page, _state)).contains("search")


func test_salvage_with_a_target_calls_about_the_object() -> void:
	_trip(StartingStaff.ENGINEER)
	_end_call()
	var page: TripPage = _trip(StartingStaff.ENGINEER, STILLWATER, &"iron_object")
	assert_str(_kinds(page)[0]).is_equal(TripFinds.OBJECT)
	assert_str(String(_state.conversations.active.conversation)).is_equal("conv_find_object")
	assert_str(DebriefFinds.salvage_note(page, _state)).is_empty()
	# The iron object is no artefact: the report must not send the player to Holding for it.
	assert_bool(DebriefFinds.is_in_holding(page.brought[0], STILLWATER, _state)).is_false()


func test_the_scripted_first_trip_leaves_the_call_to_the_liaison() -> void:
	_state.flags[ScriptedTrip.CALLED_FLAG] = true
	var plan: ExpeditionState = _state.expeditions.free_slot()
	_state.expeditions.acting = plan
	var pick: TeamPick = Fixture.team(_state, StartingStaff.SOLDIER)
	var tick: int = _state.clock.tick
	plan.depart(pick, ScriptedTrip.WORLD_ID, ExpeditionState.Purpose.SURVEY, tick)
	plan.number = _state.expeditions.take_number()
	plan.scripted = true
	var page: TripPage = TripPages.open(_state, plan)
	while plan.day_results.size() < plan.days():
		plan.day_results.append(ExpeditionState.DAY_OK)
	plan.coming_home = true
	ExpeditionSystem.new().tick(_state)
	assert_array(_kinds(page)).contains([TripFinds.ADDRESS])
	assert_object(_state.conversations.active).is_null()
