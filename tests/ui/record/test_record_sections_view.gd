## Tests for the folder's field notes view (M18-05): each group's title then its rows as field
## and value, the value's hover its source; no folding and no knowledge icons.
## Bible: docs/content/m18-simple-record.md section 3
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


func test_groups_show_their_rows_with_the_source() -> void:
	var change := WorldProgress.FactChange.create(
		W, WorldReport.Fact.TERRAIN, WorldReport.Confidence.FAIR, &"team"
	)
	WorldProgress.raise_fact(_game, change)
	_view.show_sections(RecordFolderText.notes(_game, W))
	assert_array(Array(_view.get_section_titles())).is_equal(["Terrain", "Expedition history"])
	var line: String = _view.get_rows_text()[0]
	assert_str(line).starts_with("Terrain | ")
	assert_str(line).contains("1 Jan")
	for child: Node in _view.get_children():
		assert_bool(child is Button).is_false()
