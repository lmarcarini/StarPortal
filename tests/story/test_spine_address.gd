## Tests for the Spine's address: the seven drifting discs and the research "What the Ring
## remembers" give the same address, whose Ring is closed in with stone, so the dial is Blocked
## and files one note, once.
## Bible: docs/content/act1-locations.md section 5 (The Spine's address)
extends GdUnitTestSuite

const WORLD: StringName = &"world_barrow"
const NOTE: StringName = &"doc_buried_ring"
const MEMORY: StringName = &"doc_ring_memory"

var _state: GameState


func before_test() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = GameState.new_game(20_261_223, defs.balance)
	assert_bool(GameSetup.build(_state, defs).is_ok).is_true()


func _address() -> GateAddress:
	return GateAddress.create(SpineDiscs.CALL, _state.galaxy.home().origin_glyph)


func _dial() -> void:
	RingControl.start_dial(_state.gate, _address(), 0.0, _state.clock.tick)
	GateSystem.new()._resolve(_state, _state.clock.tick)


func test_the_discs_spell_the_buried_ring() -> void:
	var origin: int = _state.galaxy.home().origin_glyph
	assert_array(_state.galaxy.address_of(WORLD, origin).coordinates).is_equal(SpineDiscs.CALL)
	var answer: Dictionary = DialResolver.resolve(_address(), _state.galaxy)
	assert_int(answer["outcome"]).is_equal(DialOutcome.Kind.BLOCKED)
	var found: StringName = answer["world_id"]
	assert_str(String(found)).is_equal(String(WORLD))


func test_each_seal_drifts_less_than_the_one_before() -> void:
	for seal: int in range(1, SpineDiscs.CALL.size()):
		var before: float = SpineDiscs.drift(SpineDiscs.CALL[seal - 1])
		assert_float(SpineDiscs.drift(SpineDiscs.CALL[seal])).is_less(before)
	assert_float(SpineDiscs.drift(SpineDiscs.CALL[-1])).is_greater(0.1)
	assert_float(SpineDiscs.drift(0)).is_equal(0.0)
	assert_float(SpineDiscs.tide(0.0)).is_equal(0.0)
	assert_float(SpineDiscs.tide(SpineDiscs.DRIFT_SECONDS * 0.5)).is_equal(1.0)


func test_the_research_files_the_address_and_its_report() -> void:
	var project: ResearchDef = _state.research_defs[&"ring_memory"]
	assert_array(project.needs).contains([&"study_spine"])
	assert_int(StoryRules.apply_all(_state, project.effects, project.id)).is_equal(2)
	assert_bool(_state.archive.has_document(MEMORY)).is_true()
	assert_object(_state.address_book.find(_address().key())).is_not_null()


func test_the_first_blocked_dial_files_one_note() -> void:
	_dial()
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.IDLE)
	assert_bool(_state.archive.has_document(NOTE)).is_true()
	assert_bool(_state.archive.has_document(MEMORY)).is_false()
	var held: int = _state.archive.received.size()
	_dial()
	assert_int(_state.archive.received.size()).is_equal(held)
