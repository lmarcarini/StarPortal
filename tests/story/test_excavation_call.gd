## Tests for the liaison's second call (M14-03) on the real new start: it waits for the first
## call and a finished opening checklist, hands over the excavation photo of SILL's seven
## glyphs, latches its flag so it fires once, and the 1961 order and sketch are no longer in
## the start delivery.
## Bible: docs/content/location-record.md section 1
extends GdUnitTestSuite

const EXCAVATION: StringName = &"conv_committee_excavation"
const PHOTO: StringName = &"doc_excavation_photo"
const FLAG: StringName = &"excavation_call_made"

var _state: GameState
var _committee: FactionDef


func before_test() -> void:
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = GameState.new_game(3, defs.balance)
	GameSetup.build_new(_state, defs)
	_committee = _state.faction_defs[&"faction_committee"]


func _room(def_id: StringName) -> RoomState:
	for room: RoomState in _state.base.rooms:
		if room.def_id == def_id:
			return room
	return null


func _hear(conversation: StringName) -> void:
	ConversationRules.start(_state, conversation, &"phone", &"")
	ConversationDriver.play(_state)


func _do_all() -> void:
	_room(StartingBase.PLANT_DEF).powered_on = true
	_state.base.add_room(StartingBase.CAPACITOR_BANK_DEF, 1, Vector2i(14, 8))
	var person := PersonState.new()
	person.id = &"p1"
	person.room_id = _room(OpeningChecklist.CONTROL_DEF).id
	_state.staff.people.append(person)


func test_a_new_game_delivers_no_documents() -> void:
	assert_array(_state.archive.received).is_empty()
	for id: StringName in [&"doc_sill_order", &"doc_sill_sketch"]:
		var def: DocumentDef = Registry.get_def(id) as DocumentDef
		assert_int(def.arrival).is_equal(DocumentDef.Arrival.NEVER)


func test_the_call_waits_for_the_first_call_and_the_checklist() -> void:
	_do_all()
	assert_str(ContactRules.pick_contact(_state, _committee)).is_not_equal(EXCAVATION)
	_hear(OpeningChecklist.BRIEFING)
	assert_str(ContactRules.pick_contact(_state, _committee)).is_equal(EXCAVATION)


func test_not_while_the_checklist_is_open() -> void:
	_hear(OpeningChecklist.BRIEFING)
	assert_str(ContactRules.pick_contact(_state, _committee)).is_not_equal(EXCAVATION)
	_room(StartingBase.PLANT_DEF).powered_on = true
	assert_str(ContactRules.pick_contact(_state, _committee)).is_not_equal(EXCAVATION)


func test_the_call_hands_over_the_photo_and_latches() -> void:
	_hear(OpeningChecklist.BRIEFING)
	_do_all()
	_hear(EXCAVATION)
	assert_bool(_state.archive.has_document(PHOTO)).is_true()
	assert_bool(_state.flags.get(FLAG, false)).is_true()
	_room(StartingBase.PLANT_DEF).powered_on = false
	_room(StartingBase.PLANT_DEF).powered_on = true
	assert_str(ContactRules.pick_contact(_state, _committee)).is_not_equal(EXCAVATION)


func test_the_flag_survives_a_save_and_keeps_it_from_firing_again() -> void:
	_hear(OpeningChecklist.BRIEFING)
	_do_all()
	_state.flags[FLAG] = true
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state.to_dict()))
	var loaded: GameState = GameState.from_dict(data)
	assert_bool(loaded.flags.get(FLAG, false)).is_true()
	assert_bool(StoryRules.check_all(loaded, _excavation_conditions())).is_false()


## Owner playtest 2026-12-10: the call rang only in a day round past the 4-day cooldown the
## first call (tick 0) started, so it never came. It now rings on the next tick.
func test_the_call_rings_on_the_tick_the_checklist_completes() -> void:
	_hear(OpeningChecklist.BRIEFING)
	_state.factions.pending.clear()
	_state.clock.tick = TimeMath.TICKS_PER_DAY / 2
	var system := FactionSystem.new()
	system.tick(_state)
	assert_bool(ContactRules.has_pending(_state, &"faction_committee")).is_false()
	_do_all()
	system.tick(_state)
	assert_int(_state.factions.pending.size()).is_equal(1)
	assert_str(String(_state.factions.pending[0].conversation)).is_equal(String(EXCAVATION))
	system.tick(_state)
	assert_int(_state.factions.pending.size()).is_equal(1)
	_state.factions.pending.clear()
	_hear(EXCAVATION)
	system.tick(_state)
	assert_array(_state.factions.pending).is_empty()


func test_the_call_still_rings_when_the_control_room_empties_first() -> void:
	_hear(OpeningChecklist.BRIEFING)
	_state.factions.pending.clear()
	_do_all()
	RequestRules.check_all(_state)
	_state.staff.people.back().room_id = &""
	assert_str(ContactRules.pick_contact(_state, _committee)).is_equal(EXCAVATION)
	FactionSystem.new().tick(_state)
	assert_int(_state.factions.pending.size()).is_equal(1)


func test_the_photo_shows_sills_seven_glyphs() -> void:
	var def: DocumentDef = Registry.get_def(PHOTO) as DocumentDef
	assert_bool(def.image != null).is_true()
	assert_int(def.kind).is_equal(DocumentDef.Kind.IMAGE)
	assert_array(Array(def.answer_glyphs)).is_equal([35, 24, 29, 10, 19, 22, 8])
	assert_str(String(def.world_id)).is_equal("world_sill")


func test_the_call_asks_for_a_team_in_both_languages() -> void:
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for key: String in [
			"CONV_EXCAVATION_1",
			"CONV_EXCAVATION_2",
			"CONV_EXCAVATION_3",
			"DOC_EXCAVATION_PHOTO_TITLE",
			"DOC_EXCAVATION_PHOTO_SOURCE",
			"COND_OPENING_COMPLETE",
		]:
			var text: String = TranslationServer.translate(key)
			assert_str(text).is_not_equal(key)
			assert_str(text).not_contains("[EN]")
	TranslationServer.set_locale("pt_BR")
	assert_str(TranslationServer.translate("CONV_EXCAVATION_3")).contains("equipe")
	TranslationServer.set_locale("en")
	assert_str(TranslationServer.translate("CONV_EXCAVATION_3")).contains("team")


func _excavation_conditions() -> Array[ConditionDef]:
	var def: ConversationDef = Registry.get_def(EXCAVATION) as ConversationDef
	return def.conditions
