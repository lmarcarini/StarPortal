## Tests for the record's sections view (noise audit, 2026-12-12): a profession's section is a
## button with its one-line summary and its rows folded until pressed, what is open stays open
## when the record refreshes, other sections are always open, and each row's knowledge is a dial
## whose hover is the knowledge and source.
## Bible: docs/content/location-record.md section 5 (the record)
extends GdUnitTestSuite

const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const W := DialFixture.OPEN_ID

var _real_locale: String = ""
var _game: GameState = null
var _view: RecordSectionsView = null


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_game = DialFixture.state()
	WorldProgress.raise_status(_game, W, WorldsState.WorldStatus.LOCKED)
	_view = auto_free(RecordSectionsView.new())
	add_child(_view)


func after_test() -> void:
	TranslationServer.set_locale(_real_locale)


func test_profession_sections_fold_until_pressed() -> void:
	_view.show_sections(RecordText.sections(_game, W))
	assert_bool(_view.is_folded("Overview")).is_false()
	assert_bool(_view.is_folded("Threat assessment")).is_false()
	assert_object(_view.get_fold_button("Overview")).is_null()
	var button: Button = _view.get_fold_button("Scientist findings")
	assert_str(button.text).contains("Scientist findings · 0 of ")
	assert_bool(_view.is_folded("Scientist findings")).is_true()
	button.pressed.emit()
	assert_bool(_view.is_folded("Scientist findings")).is_false()
	_view.show_sections(RecordText.sections(_game, W))
	assert_bool(_view.is_folded("Scientist findings")).is_false()
	assert_bool(_view.is_folded("Medic findings")).is_true()
	_view.toggle("Scientist findings")
	assert_bool(_view.is_folded("Scientist findings")).is_true()


func test_rows_of_folded_sections_are_still_listed() -> void:
	_view.show_sections(RecordText.sections(_game, W))
	var labels: PackedStringArray = []
	for line: String in _view.get_rows_text():
		labels.append(line.split(" | ")[0])
	assert_bool("Climate" in labels).is_true()
	assert_bool("Water" in labels).is_true()


func test_knowledge_icon_carries_the_note() -> void:
	var icon: KnowledgeIcon = auto_free(KnowledgeIcon.new())
	icon.show_knowledge(WorldReport.Confidence.FAIR, "Measured · Drone 2 Jan")
	assert_int(icon.get_knowledge()).is_equal(WorldReport.Confidence.FAIR)
	assert_str(icon.tooltip_text).is_equal("Measured · Drone 2 Jan")
