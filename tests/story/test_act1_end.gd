## Tests for the end of Act 1 (M13-09): contact with any alien people ends the act at once,
## after the conversation that made it; the Committee liaison rings two hours after the
## first report on living people, and never without one.
## Bible: docs/content/act1-locations.md section 1
extends GdUnitTestSuite

const SEED: int = 20_261_026
const HEARTH: StringName = &"world_hearth"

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


func _people_on_file(state: GameState, world: StringName) -> void:
	state.worlds.statuses[world] = WorldsState.WorldStatus.VISITED
	var fact: WorldReport.Fact = WorldReport.Fact.INHABITANTS
	WorldProgress.raise_fact(
		state, WorldProgress.FactChange.create(world, fact, WorldReport.Confidence.GOOD, &"team")
	)


func _calls(state: GameState) -> int:
	var count: int = 0
	for contact: PendingContact in state.factions.pending:
		if contact.conversation == Act1Rules.CONVERSATION:
			count += 1
	return count


func test_nothing_happens_before_first_contact() -> void:
	var state: GameState = _state()
	assert_bool(Act1Rules.end_act(state)).is_false()
	assert_bool(Act1Rules.is_complete(state)).is_false()


func test_meeting_the_first_people_ends_act_1_on_the_next_tick_and_once() -> void:
	var state: GameState = _state()
	FactionRules.meet(state, Act1Rules.FIRST_PEOPLE)
	FactionSystem.new().tick(state)
	assert_bool(Act1Rules.is_complete(state)).is_true()
	assert_bool(Act1Rules.end_act(state)).is_false()


func test_any_alien_people_ends_act_1_but_no_earth_faction_does() -> void:
	var state: GameState = _state()
	FactionRules.meet(state, FactionRules.COMMITTEE)
	assert_bool(Act1Rules.is_due(state)).is_false()
	FactionRules.meet(state, &"faction_ossar")
	assert_bool(Act1Rules.is_due(state)).is_true()
	assert_int(Act1Rules.contact(state)).is_equal(Act1Rules.Contact.OTHERS)


func test_the_act_waits_for_the_first_conversation_to_end() -> void:
	var state: GameState = _state()
	FactionRules.meet(state, Act1Rules.FIRST_PEOPLE)
	state.conversations.active = ActiveConversation.new()
	assert_bool(Act1Rules.end_act(state)).is_false()
	state.conversations.active = null
	assert_bool(Act1Rules.end_act(state)).is_true()


func test_the_call_rings_two_hours_after_a_report_on_living_people() -> void:
	var state: GameState = _state()
	var system := FactionSystem.new()
	state.factions.met.append(FactionRules.COMMITTEE)
	state.clock.tick = 10 * TimeMath.TICKS_PER_DAY
	FactionRules.meet(state, Act1Rules.FIRST_PEOPLE)
	_people_on_file(state, HEARTH)
	system.tick(state)
	system.on_day(state)
	assert_int(_calls(state)).is_equal(0)
	state.factions.pending.clear()
	ReportWorldCommand.create(HEARTH).apply(state)
	assert_int(state.balance.people_call_minutes).is_equal(120)
	state.clock.tick += 119
	system.tick(state)
	system.on_day(state)
	assert_int(_calls(state)).is_equal(0)
	state.factions.pending.clear()
	state.clock.tick += 1
	system.tick(state)
	system.tick(state)
	assert_int(_calls(state)).is_equal(1)
	state.factions.pending.clear()
	state.conversations.count[Act1Rules.CONVERSATION] = 1
	system.tick(state)
	assert_int(_calls(state)).is_equal(0)


func test_reports_without_living_people_never_bring_the_call() -> void:
	var state: GameState = _state()
	FactionRules.meet(state, Act1Rules.FIRST_PEOPLE)
	for world: StringName in [HEARTH, &"world_sill"]:
		state.worlds.statuses[world] = WorldsState.WorldStatus.VISITED
		WorldProgress.raise_fact(
			state,
			WorldProgress.FactChange.create(
				world, WorldReport.Fact.TERRAIN, WorldReport.Confidence.GOOD, &"team"
			)
		)
		ReportWorldCommand.create(world).apply(state)
	_people_on_file(state, &"world_sill")
	ReportWorldCommand.create(&"world_sill").apply(state)
	assert_bool(state.flags.has(Act1Rules.REPORTED_FLAG)).is_false()


func test_the_wait_survives_a_save() -> void:
	var state: GameState = _state()
	_people_on_file(state, HEARTH)
	ReportWorldCommand.create(HEARTH).apply(state)
	var data: Dictionary = JSON.parse_string(JSON.stringify(state.to_dict()))
	var loaded: GameState = GameState.from_dict(data)
	loaded.balance = state.balance
	loaded.clock.tick += 119
	assert_bool(Act1Rules.call_due(loaded)).is_false()
	loaded.clock.tick += 1
	assert_bool(Act1Rules.call_due(loaded)).is_true()


func test_the_card_reads_in_both_locales() -> void:
	var state: GameState = _state()
	var def: ConversationDef = state.conversation_defs[Act1Rules.CONVERSATION]
	assert_str(def.faction).is_equal("faction_committee")
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for node: ConversationNodeDef in def.nodes:
			if not node.text_key.is_empty():
				var text: String = String(TranslationServer.translate(node.text_key))
				assert_str(text).is_not_equal(String(node.text_key))
				assert_bool(text.contains("[EN]")).is_false()
	TranslationServer.set_locale("pt_BR")
	assert_str(String(TranslationServer.translate(&"ACT_CARD_1_TITLE"))).contains("ATO 1")
