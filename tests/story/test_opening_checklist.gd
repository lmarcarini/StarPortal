## Tests for the opening checklist (M14-02) on the real new start: it is issued by the end of
## the liaison's first call, each line ticks from the state (plant on, a Capacitor Bank
## standing, someone in the Control Room), the wire card shows it and goes with the last
## line, and the briefing no longer files addresses or offers the HEARTH survey.
## Bible: docs/content/location-record.md section 1
extends GdUnitTestSuite

var _state: GameState


func before_test() -> void:
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = GameState.new_game(3, defs.balance)
	GameSetup.build_new(_state, defs)


func _room(def_id: StringName) -> RoomState:
	for room: RoomState in _state.base.rooms:
		if room.def_id == def_id:
			return room
	return null


func _hear_the_briefing() -> void:
	ConversationRules.start(_state, OpeningChecklist.BRIEFING, &"phone", &"")
	ConversationDriver.play(_state)


func _do_all() -> void:
	_room(StartingBase.PLANT_DEF).powered_on = true
	_state.base.add_room(StartingBase.CAPACITOR_BANK_DEF, 1, Vector2i(14, 8))
	var person := PersonState.new()
	person.id = &"p1"
	person.room_id = _room(OpeningChecklist.CONTROL_DEF).id
	_state.staff.people.append(person)


func test_nothing_is_done_at_the_start_and_it_is_not_on_the_wire_yet() -> void:
	assert_int(OpeningChecklist.done_count(_state)).is_equal(0)
	assert_bool(OpeningChecklist.is_complete(_state)).is_false()
	assert_bool(OpeningChecklist.is_issued(_state)).is_false()
	assert_bool(WireRules.extra_cards(_state).any(_is_checklist)).is_false()


func test_the_briefing_issues_it_as_an_active_request() -> void:
	var books: int = _state.address_book.entries.size()
	_hear_the_briefing()
	assert_bool(OpeningChecklist.is_issued(_state)).is_true()
	assert_int(_state.address_book.entries.size()).is_equal(books)
	assert_int(_state.requests.items.size()).is_equal(1)
	var record: RequestRecord = _state.requests.items[0]
	assert_str(String(record.request)).is_equal("request_opening")
	assert_int(record.state).is_equal(RequestRecord.RequestState.ACTIVE)


func test_the_opening_request_is_fulfilled_by_the_three_lines() -> void:
	_hear_the_briefing()
	var record: RequestRecord = _state.requests.items[0]
	_do_all()
	RequestRules.check_all(_state)
	assert_int(record.state).is_equal(RequestRecord.RequestState.FULFILLED)


func test_each_line_ticks_from_the_state() -> void:
	_room(StartingBase.PLANT_DEF).powered_on = true
	assert_bool(OpeningChecklist.is_done(_state, OpeningChecklist.PLANT)).is_true()
	assert_bool(OpeningChecklist.is_done(_state, OpeningChecklist.BANK)).is_false()
	_state.base.add_room(StartingBase.CAPACITOR_BANK_DEF, 1, Vector2i(14, 8))
	assert_bool(OpeningChecklist.is_done(_state, OpeningChecklist.BANK)).is_true()
	assert_bool(OpeningChecklist.is_done(_state, OpeningChecklist.STAFF)).is_false()
	assert_int(OpeningChecklist.done_count(_state)).is_equal(2)
	assert_bool(OpeningChecklist.is_complete(_state)).is_false()


func test_complete_when_all_three_hold() -> void:
	_do_all()
	assert_bool(OpeningChecklist.is_complete(_state)).is_true()
	_room(StartingBase.PLANT_DEF).powered_on = false
	assert_bool(OpeningChecklist.is_complete(_state)).is_false()


func test_the_card_lists_the_lines_and_goes_when_complete() -> void:
	_hear_the_briefing()
	var cards: Array[WireCardData] = WireRules.extra_cards(_state).filter(_is_checklist)
	assert_int(cards.size()).is_equal(1)
	assert_str(cards[0].detail).is_equal(
		(
			"[ ] Switch the Power Plant on\n[ ] Build a Capacitor Bank\n"
			+ "[ ] Put an analyst in the Control Room"
		)
	)
	assert_str(WireLine.of(cards[0], _state)).is_equal("Ring running · 0 of 3")
	_room(StartingBase.PLANT_DEF).powered_on = true
	cards = WireRules.extra_cards(_state).filter(_is_checklist)
	assert_str(cards[0].detail).starts_with("[x] Switch the Power Plant on")
	_do_all()
	assert_bool(WireRules.extra_cards(_state).any(_is_checklist)).is_false()


## Owner playtest 2026-12-31: taking the analyst out of the Control Room brought it back.
func test_a_finished_checklist_does_not_come_back() -> void:
	_hear_the_briefing()
	_do_all()
	RequestRules.check_all(_state)
	_state.staff.people.back().room_id = &""
	assert_bool(OpeningChecklist.is_complete(_state)).is_false()
	_assert_stays_finished(_state)
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state.to_dict()))
	_assert_stays_finished(GameState.from_dict(data))


func test_the_second_call_alone_keeps_it_finished() -> void:
	_hear_the_briefing()
	_state.requests.items.clear()
	assert_bool(OpeningChecklist.is_open(_state)).is_true()
	_state.flags[OpeningChecklist.EXCAVATION_FLAG] = true
	_assert_stays_finished(_state)


func _assert_stays_finished(state: GameState) -> void:
	assert_bool(OpeningChecklist.is_open(state)).is_false()
	assert_bool(DeskRules.shows_orders(state)).is_false()
	assert_bool(WireRules.extra_cards(state).any(_is_checklist)).is_false()


func test_pt_br_has_real_text() -> void:
	TranslationServer.set_locale("pt_BR")
	for key: String in [
		"CONV_BRIEFING_1",
		"CONV_BRIEFING_2",
		"CONV_BRIEFING_3",
		"WIRE_OPENING_CHECKLIST",
		"WIRE_LINE_CHECKLIST",
		"CHECKLIST_PLANT",
		"CHECKLIST_BANK",
		"CHECKLIST_STAFF",
	]:
		var text: String = TranslationServer.translate(key)
		assert_str(text).is_not_equal(key)
		assert_str(text).not_contains("[EN]")
		TranslationServer.set_locale("en")
		assert_str(text).is_not_equal(TranslationServer.translate(key))
		TranslationServer.set_locale("pt_BR")
	TranslationServer.set_locale("en")


func _is_checklist(card: WireCardData) -> bool:
	return card.kind == &"opening_checklist"


func test_the_first_call_rings_as_the_game_starts() -> void:
	assert_int(_state.clock.tick).is_equal(0)
	var phone: int = ContactRules.next_pending(_state, &"phone")
	assert_int(phone).is_greater_equal(0)
	var call: PendingContact = _state.factions.pending[phone]
	assert_str(String(call.conversation)).is_equal(String(OpeningChecklist.BRIEFING))
