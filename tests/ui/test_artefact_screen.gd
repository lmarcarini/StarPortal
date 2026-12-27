## Tests for the artefacts screen: choosing, moving straight between places, the study key
## without a Vault, the close look and the 3D stage's turn and zoom.
## Bible: docs/content/m4-core-systems.md section 5 (The artefacts screen)
extends GdUnitTestSuite

const SPINE: StringName = &"spine"
const LATTICE: StringName = &"resonant_lattice"

var _state: GameState
var _screen: ArtefactScreen
var _vault: int


func before_test() -> void:
	TranslationServer.set_locale("en")
	_state = ConstructionFixture.unlock_all(ConstructionFixture.grown())
	_state.clock.mode = ClockState.Mode.PAUSED
	for id: StringName in [SPINE, LATTICE]:
		_state.artefact_defs[id] = Registry.get_def(id) as ArtefactDef
	var room: RoomState = _state.base.add_room(&"room_artefact_vault", 2, Vector2i(4, 10))
	_vault = ArtefactRules.room_uid_of(room.id)
	_screen = ArtefactScreen.new()
	add_child(_screen)
	_screen.setup(Simulation.new(_state, []))


func after_test() -> void:
	_screen.free()


func test_opens_only_with_an_artefact() -> void:
	_screen.open()
	assert_bool(_screen.visible).is_false()
	StoryRulesItems.give_artefact(_state, SPINE)
	_screen.open()
	assert_bool(_screen.visible).is_true()
	assert_str(_screen.get_info().get_text()).contains("The Spine")
	assert_bool(_screen.get_info().get_study_key().visible).is_true()


func test_our_ring_is_first_and_stays_where_it_is() -> void:
	_state.artefact_defs[&"earth_ring"] = Registry.get_def(&"earth_ring") as ArtefactDef
	_screen.open()
	assert_bool(_screen.visible).is_true()
	assert_int(_screen.get_rows().size()).is_equal(1)
	assert_str(_screen.get_info().get_text()).contains("The Ring").contains(
		"stays in the Gate Room"
	)
	assert_int(_screen.get_info().get_place_buttons().size()).is_equal(0)
	assert_bool(_screen.get_info().get_study_key().visible).is_false()
	assert_int(StoryRules.count_held(_state, &"earth_ring")).is_equal(0)
	_screen.close()
	var uid: int = StoryRulesItems.give_artefact(_state, SPINE)
	EventBus.artefact_arrived.emit(uid)
	_screen.open()
	assert_int(_screen.get_rows().size()).is_equal(2)
	assert_str(_screen.get_rows()[0].text).contains("The Ring")
	assert_int(_screen.get_uid()).is_equal(uid)


func test_choose_and_move() -> void:
	StoryRulesItems.give_artefact(_state, SPINE)
	StoryRulesItems.give_artefact(_state, LATTICE)
	var other: RoomState = _state.base.add_room(&"room_artefact_vault", 2, Vector2i(14, 10))
	var second: int = ArtefactRules.room_uid_of(other.id)
	_screen.open()
	assert_int(_screen.get_rows().size()).is_equal(2)
	_screen.get_rows()[1].pressed.emit()
	var lattice: ArtefactRecord = _state.artefacts.items[1]
	assert_int(_screen.get_uid()).is_equal(lattice.uid)
	var places: Array[int] = ArtefactMoves.places(_state)
	assert_array(places).is_equal([ArtefactRecord.IN_HOLDING, _vault, second])
	assert_bool(_screen.get_info().get_place_buttons()[0].disabled).is_true()
	assert_str(_screen.get_info().get_place_buttons()[0].text).contains("it is here")
	for index: int in [1, 2, 0]:
		_screen.get_info().get_place_buttons()[index].pressed.emit()
		assert_int(lattice.room_uid).is_equal(places[index])
		assert_str(_screen.get_message()).is_empty()


func test_full_place_says_why() -> void:
	for index: int in 3:
		StoryRulesItems.give_artefact(_state, SPINE)
	_screen.open()
	_screen.choose(_state.artefacts.items[2].uid)
	var gate_room: Button = _screen.get_info().get_place_buttons()[0]
	assert_bool(gate_room.disabled).is_true()
	assert_str(gate_room.text).contains("2/2").contains("Gate Room is full")
	assert_str(_screen.get_info().get_place_buttons()[1].text).contains("Gate Room first")


func test_study_starts_without_a_vault() -> void:
	StoryRulesItems.give_artefact(_state, LATTICE)
	_screen.open()
	var study: BigKey = _screen.get_info().get_study_key()
	assert_bool(study.visible).is_true()
	assert_bool(study.disabled).is_true()
	assert_str(_screen.get_info().get_text()).contains("Needs a Xenotech Lab.")
	_state.base.add_room(&"room_xenotech_lab", 2, Vector2i(14, 10))
	_state.budget.funds_k = 5000
	_screen.refresh()
	assert_bool(study.disabled).is_false()
	study.activated.emit()
	assert_str(_screen.get_message()).is_empty()
	assert_str(String(_state.research.room_running(&"study_resonant_lattice"))).is_not_empty()
	assert_int(_state.artefacts.items[0].room_uid).is_equal(ArtefactRecord.IN_HOLDING)
	assert_str(_screen.get_info().get_text()).contains("Being studied")


func test_close_look_steps_back_before_closing() -> void:
	StoryRulesItems.give_artefact(_state, SPINE)
	_screen.open()
	_screen.get_info().get_examine_key().activated.emit()
	assert_bool(_screen.is_examining()).is_true()
	assert_str(_screen.get_notes()).contains("thread of light")
	_screen.get_close_key().activated.emit()
	assert_bool(_screen.is_examining()).is_false()
	assert_bool(_screen.visible).is_true()
	_screen.get_close_key().activated.emit()
	assert_bool(_screen.visible).is_false()


func test_stage_turns_and_zooms_within_limits() -> void:
	var stage: ArtefactStage = _screen.get_stage()
	stage.show_artefact(null)
	var before: Vector2 = stage.get_turn()
	stage.turn(Vector2(0.4, 9.0))
	assert_float(stage.get_turn().x).is_equal_approx(before.x + 0.4, 0.001)
	assert_float(stage.get_turn().y).is_equal_approx(ArtefactStage.MOST_TILT, 0.001)
	stage.zoom(50)
	assert_float(stage.get_zoom()).is_equal_approx(ArtefactStage.NEAREST, 0.001)
	stage.zoom(-50)
	assert_float(stage.get_zoom()).is_equal_approx(1.0, 0.001)


func test_spine_model_has_one_free_disc_per_glyph() -> void:
	var def: ArtefactDef = _state.artefact_defs[SPINE]
	var model: Node = auto_free(def.model.instantiate())
	for index: int in 36:
		assert_object(model.find_child("Disc%02d" % index, true, false)).is_not_null()
	assert_object(model.find_child("SpineLight", true, false)).is_not_null()
