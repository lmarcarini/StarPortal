## Tests for the start of the Kindred story: the footprints under the base arrive with the first
## dig, the old writing with a team, the research turns it into the dead city's address (the same
## the Spine spells, behind a buried Ring), and the Committee closes the file after the report,
## whatever does not fit.
## Bible: docs/content/first-contact.md section 3 (steps 1 and 2)
extends GdUnitTestSuite

const WritingArt := preload("res://tools/document_art/writing_art.gd")
const FOOTPRINTS: StringName = &"doc_footprints"
const REPORT: StringName = &"doc_old_writing"
const WRITINGS: Dictionary[StringName, StringName] = {
	&"world_harbour": &"doc_writing_harbour",
	&"world_vigil": &"doc_writing_vigil",
	&"world_market": &"doc_writing_market",
}
const LIAISON: StringName = KindredTrail.CONVERSATION

var _state: GameState


func before_test() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = GameState.new_game(20_261_224, defs.balance)
	assert_bool(GameSetup.build(_state, defs).is_ok).is_true()
	if not _state.factions.met.has(FactionRules.COMMITTEE):
		_state.factions.met.append(FactionRules.COMMITTEE)
	_state.factions.pending.clear()


func _address() -> GateAddress:
	return _state.galaxy.address_of(KindredTrail.CITY, _state.galaxy.home().origin_glyph)


## Digs level [param level] of the base to its end.
func _dig(level: int) -> void:
	var dug := LevelState.new()
	dug.dig_ticks_left = 1
	_state.base.levels.append(dug)
	assert_int(_state.base.digging_level()).is_equal(level)
	ConstructionSystem.new().tick(_state)


## The player knows the findings [param lore] of the dead city and reports it.
func _report(lore: Array[StringName]) -> void:
	var city: StringName = KindredTrail.CITY
	if _state.worlds.status_of(city) == WorldsState.WorldStatus.UNKNOWN:
		WorldProgress.raise_status(_state, city, WorldsState.WorldStatus.PROBED)
	for id: StringName in lore:
		_state.worlds.lore.add(city, id, LoreRules.TEAM_SOURCE, _state.clock.tick)
	var command := ReportWorldCommand.create(city)
	assert_bool(command.validate(_state).is_ok).is_true()
	command.apply(_state)


func _rings() -> bool:
	FactionSystem.new().tick(_state)
	return _state.factions.pending.any(
		func(each: PendingContact) -> bool: return each.conversation == LIAISON
	)


## The texts of the answers the liaison's question offers now.
func _answers() -> Array[StringName]:
	var found: Array[StringName] = []
	var def: ConversationDef = _state.conversation_defs[LIAISON]
	for node: ConversationNodeDef in def.nodes:
		for choice: ConversationChoiceDef in node.choices:
			if StoryRules.check_all(_state, choice.conditions):
				found.append(choice.text_key)
	return found


func test_the_first_dig_uncovers_the_footprints_once() -> void:
	assert_bool(_state.archive.has_document(FOOTPRINTS)).is_false()
	_dig(2)
	assert_bool(_state.archive.has_document(FOOTPRINTS)).is_true()
	assert_object(WireRules.new_papers(_state)).is_not_null()
	var held: int = _state.archive.received.size()
	_dig(3)
	assert_int(_state.archive.received.size()).is_equal(held)


func test_an_analyst_or_an_archaeologist_files_the_writing() -> void:
	for world: StringName in WRITINGS:
		var found: Array[StringName] = []
		var rng := RandomNumberGenerator.new()
		PurposeReturns.archaeological(_state, world, rng, found)
		assert_bool(_state.archive.has_document(WRITINGS[world])).is_true()


func test_any_one_writing_shows_the_research() -> void:
	var project: ResearchDef = _state.research_defs[&"old_writing"]
	assert_bool(StoryRules.check_all(_state, project.reveal_when)).is_false()
	for paper: StringName in WRITINGS.values():
		_state.archive.received.clear()
		DeliverDocumentCommand.deliver(_state, paper)
		assert_bool(StoryRules.check_all(_state, project.reveal_when)).is_true()


func test_the_research_files_the_report_and_the_address() -> void:
	var project: ResearchDef = _state.research_defs[&"old_writing"]
	assert_int(StoryRules.apply_all(_state, project.effects, project.id)).is_equal(2)
	assert_bool(_state.archive.has_document(REPORT)).is_true()
	assert_object(_state.address_book.find(_address().key())).is_not_null()


func test_the_rubbings_and_the_spine_spell_the_same_buried_ring() -> void:
	assert_array(WritingArt.ROAD_HOME).is_equal(SpineDiscs.CALL)
	assert_array(_address().coordinates).is_equal(WritingArt.ROAD_HOME)
	var closed: Dictionary = DialResolver.resolve(_address(), _state.galaxy)
	assert_int(closed["outcome"]).is_equal(DialOutcome.Kind.BLOCKED)
	var breached: Dictionary = DialResolver.resolve(_address(), _state.galaxy, true)
	assert_int(breached["outcome"]).is_equal(DialOutcome.Kind.LOCK)


## The writing is read on its own world: it must be dialed there as it is dialed at home.
func test_the_writing_is_true_where_it_was_written() -> void:
	for world: StringName in WRITINGS:
		var origin: int = _state.galaxy.get_world(world).origin_glyph
		var from_there: GateAddress = _state.galaxy.address_of(KindredTrail.CITY, origin)
		assert_array(from_there.coordinates).is_equal(WritingArt.ROAD_HOME)


func test_nobody_lives_in_the_city_and_any_team_sees_it_was_human() -> void:
	var def: WorldDef = Registry.get_def(KindredTrail.CITY) as WorldDef
	assert_int(def.life).is_not_equal(WorldDef.Life.PEOPLE)
	assert_array(def.out_links).is_empty()
	for role: DefBase in Registry.get_all_of(RoleDef):
		_state.worlds.lore = LoreStates.new()
		var found: Array[StringName] = LoreRules.reveal_role(_state, def.id, role.id)
		assert_array(found).override_failure_message(String(role.id)).contains([&"city"])


func test_the_liaison_calls_after_the_report_and_only_once() -> void:
	assert_bool(_rings()).is_false()
	_report([&"city"])
	assert_bool(_rings()).is_false()
	_state.clock.tick += _state.balance.people_call_minutes
	assert_bool(_rings()).is_true()
	_state.factions.pending.clear()
	_state.conversations.count[LIAISON] = 1
	assert_bool(_rings()).is_false()


func test_a_report_without_the_city_brings_no_call() -> void:
	_report([&"names"])
	_state.clock.tick += _state.balance.people_call_minutes * 2
	assert_bool(_rings()).is_false()


func test_the_player_can_only_point_out_what_was_reported() -> void:
	_report([&"city"])
	assert_array(_answers()).is_equal([&"CONV_DEAD_CITY_CLOSE"])
	_report([&"graves", &"carts"])
	assert_array(_answers()).is_equal(
		[&"CONV_DEAD_CITY_GRAVES", &"CONV_DEAD_CITY_CARTS", &"CONV_DEAD_CITY_CLOSE"]
	)


func test_a_doubt_is_remembered() -> void:
	var def: ConversationDef = _state.conversation_defs[LIAISON]
	for node: ConversationNodeDef in def.nodes:
		if node.id == &"doubt":
			StoryRules.apply_all(_state, node.effects, def.id)
	assert_bool(_state.flags.get(KindredTrail.DOUBT_FLAG, false)).is_true()
