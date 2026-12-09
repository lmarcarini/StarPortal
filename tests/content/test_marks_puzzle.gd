## Tests for the traveller's marks puzzle (M13-07): seven marks in seven worlds, filed by an
## Analyst on any trip, by an Archaeological trip and by the Drone's close look; the notch
## counts put the seven glyphs in HEARTH's address and nothing else (a wrong order or a partial
## address fails to lock); the validator proves it and fails clearly on a broken mark; every
## mark reads in both locales.
## Bible: docs/content/act1-locations.md section 5
extends GdUnitTestSuite

const TEST_SEED: int = 20_261_024
const HEARTH: Array[int] = [35, 19, 24, 10, 29, 22, 5]

var _locale: String = ""


func before_test() -> void:
	_locale = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func _defs() -> GameDefs:
	return GameDefs.from_registry(Registry)


func _state() -> GameState:
	var defs: GameDefs = _defs()
	var state := GameState.new_game(TEST_SEED, defs.balance)
	assert_bool(GameSetup.build(state, defs).is_ok).is_true()
	return state


func _mark_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for mark: Dictionary in ContentCheckMarks.MARKS:
		var id: StringName = mark["doc"]
		ids.append(id)
	return ids


func _world_of(mark: Dictionary) -> StringName:
	var id: StringName = mark["world"]
	return id


func _dial(state: GameState, glyphs: Array) -> Dictionary:
	var coordinates: Array[int] = []
	coordinates.assign(glyphs)
	var address := GateAddress.create(coordinates, state.galaxy.home().origin_glyph)
	return DialResolver.resolve(address, state.galaxy)


func test_the_marks_in_notch_order_are_hearths_address() -> void:
	assert_array(ContentCheckMarks.notch_order()).is_equal(HEARTH)
	var state: GameState = _state()
	var outcome: Dictionary = _dial(state, ContentCheckMarks.notch_order())
	assert_int(outcome["outcome"]).is_equal(DialOutcome.Kind.LOCK)
	var world_id: StringName = outcome["world_id"]
	assert_str(String(world_id)).is_equal("world_hearth")


func test_wrong_orders_and_partial_addresses_never_lock() -> void:
	var state: GameState = _state()
	assert_array(ContentCheckMarks.decoys()).is_not_empty()
	for decoy: PackedInt32Array in ContentCheckMarks.decoys():
		assert_int(_dial(state, Array(decoy))["outcome"]).is_equal(DialOutcome.Kind.NO_GATE)
	for size: int in range(1, HEARTH.size()):
		var partial: Array = HEARTH.slice(0, size)
		assert_int(_dial(state, partial)["outcome"]).is_equal(DialOutcome.Kind.NO_GATE)


func test_the_validator_passes_and_reports_broken_marks() -> void:
	var defs: GameDefs = _defs()
	var anchors: Array[Vector3i] = defs.anchors.positions_ly
	var errors: Array[String] = ContentCheckMarks.check(
		defs.documents, defs.authored_worlds, anchors
	)
	assert_array(errors).override_failure_message("\n".join(errors)).is_empty()
	var documents: Array[DocumentDef] = defs.documents.duplicate()
	var broken: DocumentDef = (Registry.get_def(&"doc_mark_furrow") as DocumentDef).duplicate()
	broken.answer_glyphs = PackedInt32Array([35, 19, 24, 10, 29, 22, 5])
	documents[documents.find(Registry.get_def(&"doc_mark_furrow"))] = broken
	var found: Array[String] = ContentCheckMarks.check(documents, defs.authored_worlds, anchors)
	assert_array(found).contains(["mark doc_mark_furrow: a mark must give no address of its own"])
	var none: Array[DocumentDef] = []
	assert_array(ContentCheckMarks.check(none, defs.authored_worlds, anchors)).is_not_empty()


func test_an_analyst_on_any_trip_files_the_mark_of_the_world() -> void:
	for mark: Dictionary in ContentCheckMarks.MARKS:
		var state: GameState = _state()
		var analyst := PersonState.new()
		analyst.name = "Test"
		analyst.role = StartingStaff.ANALYST
		analyst.skill = 3
		state.staff.add_person(analyst)
		var found: Array[StringName] = []
		ProfessionReturns.fill(state, _world_of(mark), [analyst], found)
		var id: StringName = mark["doc"]
		assert_array(state.archive.received).is_equal([id])


func test_an_archaeological_trip_files_the_mark_and_a_soldier_does_not() -> void:
	var mark: Dictionary = ContentCheckMarks.MARKS[0]
	var state: GameState = _state()
	var soldier := PersonState.new()
	soldier.name = "Test"
	soldier.role = StartingStaff.SOLDIER
	soldier.skill = 3
	state.staff.add_person(soldier)
	ProfessionReturns.fill(state, _world_of(mark), [soldier], [])
	assert_array(state.archive.received).is_empty()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	PurposeReturns.archaeological(state, _world_of(mark), rng, [])
	var id: StringName = mark["doc"]
	assert_array(state.archive.received).contains([id])


func test_every_mark_loads_with_its_image_and_texts_in_both_locales() -> void:
	for id: StringName in _mark_ids():
		var document: DocumentDef = Registry.get_def(id) as DocumentDef
		assert_object(document).override_failure_message(String(id)).is_not_null()
		assert_object(document.image).is_not_null()
		for locale: String in ["en", "pt_BR"]:
			TranslationServer.set_locale(locale)
			for key: StringName in [document.title_key, document.source_key, document.body_key]:
				assert_str(tr(key)).override_failure_message("%s %s" % [key, locale]).is_not_equal(
					String(key)
				)
	for mark: Dictionary in ContentCheckMarks.MARKS:
		var world: WorldDef = Registry.get_def(_world_of(mark)) as WorldDef
		TranslationServer.set_locale("pt_BR")
		for target: WorldTargetDef in world.targets:
			assert_str(tr(target.name_key)).is_not_equal(String(target.name_key))
