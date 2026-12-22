## Tests for the caller (M13-08): on balance.caller_day the base phone rings from no number
## unless inhabitants were reported first; answering plays the short conversation, which files
## WAYSTATION's address; it rings once; missing it costs nothing; both locales read.
## Bible: docs/content/act1-locations.md section 5 (The caller)
extends GdUnitTestSuite

const SEED: int = 20_261_025

var _locale: String = ""


func before_test() -> void:
	_locale = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func _state() -> GameState:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var state := GameState.new_game(SEED, defs.balance)
	assert_bool(GameSetup.build(state, defs).is_ok).is_true()
	return state


func _at_day(state: GameState, day: int) -> void:
	state.clock.tick = day * TimeMath.TICKS_PER_DAY


func _report_inhabitants(state: GameState) -> void:
	var paid := ReportedFindings.Paid.new()
	paid.kind = "threat_inhabitants"
	paid.percent = 100
	state.worlds.reported.record(&"world_hearth", CallerRules.INHABITANTS_FINDING, paid)


func test_living_people_reported_since_m18_cancel_it_too() -> void:
	var state: GameState = _state()
	var paid := ReportedFindings.Paid.new()
	paid.kind = ReportRules.INHABITANTS
	paid.percent = 100
	state.worlds.reported.record(&"world_hearth", ReportRules.INHABITANTS, paid)
	assert_bool(CallerRules.inhabitants_reported(state)).is_true()


func test_balance_day_is_25() -> void:
	assert_int(_state().balance.caller_day).is_equal(25)


func test_nothing_rings_before_the_day() -> void:
	var state: GameState = _state()
	_at_day(state, 24)
	assert_bool(CallerRules.on_day(state)).is_false()
	assert_int(ContactRules.next_pending(state, &"phone")).is_equal(-1)


func test_rings_on_the_day_from_no_number_and_only_once() -> void:
	var state: GameState = _state()
	_at_day(state, 25)
	assert_bool(CallerRules.on_day(state)).is_true()
	var index: int = ContactRules.next_pending(state, &"phone")
	assert_int(index).is_not_equal(-1)
	var contact: PendingContact = state.factions.pending[index]
	assert_str(String(contact.conversation)).is_equal("conv_caller_waystation")
	assert_int(contact.expires_tick).is_equal(-1)
	_at_day(state, 26)
	assert_bool(CallerRules.on_day(state)).is_false()
	assert_int(state.factions.pending.size()).is_equal(1)


func test_reported_inhabitants_cancel_it_for_good() -> void:
	var state: GameState = _state()
	_report_inhabitants(state)
	_at_day(state, 25)
	assert_bool(CallerRules.on_day(state)).is_false()
	assert_int(ContactRules.next_pending(state, &"phone")).is_equal(-1)
	state.worlds.reported.by_world.clear()
	_at_day(state, 40)
	assert_bool(CallerRules.on_day(state)).is_false()


func test_the_daily_faction_round_rings_it() -> void:
	var state: GameState = _state()
	_at_day(state, 25)
	FactionSystem.new().on_day(state)
	var rang: bool = false
	for contact: PendingContact in state.factions.pending:
		rang = rang or contact.faction == CallerRules.CALLER_ID
	assert_bool(rang).is_true()


func test_answering_files_waystation_and_hangs_up() -> void:
	var state: GameState = _state()
	_at_day(state, 25)
	CallerRules.on_day(state)
	AnswerCallCommand.new().apply(state)
	assert_int(ContactRules.next_pending(state, &"phone")).is_equal(-1)
	var guard: int = 0
	while state.conversations.active != null and guard < 20:
		guard += 1
		if state.conversations.active.phase == ActiveConversation.Phase.CHOICE:
			ConversationRules.choose(state, 0)
		else:
			ConversationRules.advance(state)
	assert_int(guard).is_less(20)
	var key: String = (
		state.galaxy.address_of(&"world_waystation", state.galaxy.home().origin_glyph).key()
	)
	assert_object(state.address_book.find(key)).is_not_null()


func test_the_call_goes_by_no_number_in_both_locales() -> void:
	TranslationServer.set_locale("en")
	assert_str(CallerRules.name_of(CallerRules.CALLER_ID)).is_equal("No number")
	TranslationServer.set_locale("pt_BR")
	assert_str(CallerRules.name_of(CallerRules.CALLER_ID)).is_equal("Sem número")
	assert_str(CallerRules.name_of(&"faction_committee")).is_empty()


func test_every_line_reads_in_both_locales() -> void:
	var state: GameState = _state()
	var def: ConversationDef = state.conversation_defs[CallerRules.CONVERSATION]
	assert_bool(CallerRules.is_nameless(def)).is_true()
	var keys: Array[StringName] = []
	for node: ConversationNodeDef in def.nodes:
		if not node.text_key.is_empty():
			keys.append(node.text_key)
		for choice: ConversationChoiceDef in node.choices:
			keys.append(choice.text_key)
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for key: StringName in keys:
			assert_str(String(TranslationServer.translate(key))).is_not_equal(String(key))
	TranslationServer.set_locale("pt_BR")
	assert_str(String(TranslationServer.translate(&"CONV_CALLER_3"))).contains("esperam")
