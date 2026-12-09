## Tests for the end of Act 1 (M13-09): meeting the Kindred (HEARTH or SHEAF) sets act1_complete
## once and lets the Committee liaison ring with the "Act 1 complete" card; nothing earlier does.
## Bible: docs/content/act1-locations.md section 1
extends GdUnitTestSuite

const SEED: int = 20_261_026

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


func test_nothing_happens_before_first_contact() -> void:
	var state: GameState = _state()
	assert_bool(Act1Rules.on_day(state)).is_false()
	assert_bool(Act1Rules.is_complete(state)).is_false()


func test_meeting_the_kindred_completes_act_1_once() -> void:
	var state: GameState = _state()
	FactionRules.meet(state, Act1Rules.KINDRED)
	assert_bool(Act1Rules.on_day(state)).is_true()
	assert_bool(Act1Rules.is_complete(state)).is_true()
	assert_bool(Act1Rules.on_day(state)).is_false()


func test_the_liaison_rings_after_first_contact_only() -> void:
	var state: GameState = _state()
	var committee: FactionDef = state.faction_defs[&"faction_committee"]
	state.factions.met.append(committee.id)
	assert_bool(committee.contacts.has(Act1Rules.CONVERSATION)).is_true()
	assert_str(ContactRules.pick_contact(state, committee)).is_not_equal(
		String(Act1Rules.CONVERSATION)
	)
	FactionRules.meet(state, Act1Rules.KINDRED)
	Act1Rules.on_day(state)
	assert_str(ContactRules.pick_contact(state, committee)).is_equal(String(Act1Rules.CONVERSATION))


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
	assert_str(String(TranslationServer.translate(&"CONV_ACT1_CARD_TITLE"))).contains("ATO 1")
