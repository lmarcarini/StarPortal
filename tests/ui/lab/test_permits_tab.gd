## Tests for the Lab's Permits tab: the permits' time and "Free", no staff, and the permit desk
## in place of the buildings' benches.
## Bible: docs/content/interface-reference.md section 9
extends GdUnitTestSuite

const VIEW_SCENE: String = "res://src/ui/views/research/research_view.tscn"
const SIZE: Vector2 = Vector2(1920, 1080)

var _root: Control = null
var _view: ResearchView = null
var _runner: GdUnitSceneRunner = null
var _simulation: Simulation = null
var _real_locale: String = ""


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var state: GameState = ResearchFixture.state()
	state.budget.funds_k = 100000
	_simulation = Simulation.new(state)
	_root = Control.new()
	_root.size = SIZE
	_view = (load(VIEW_SCENE) as PackedScene).instantiate() as ResearchView
	_root.add_child(_view)
	_view.size = SIZE
	_runner = scene_runner(_root)
	_view.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_view.size = SIZE
	_view.setup(_simulation)
	await _runner.await_input_processed()


func after_test() -> void:
	EventBus.bind_simulation(null)
	if is_instance_valid(_root):
		_root.free()
	TranslationServer.set_locale(_real_locale)


func _state() -> GameState:
	return _simulation.state


## Permits (owner, 2026-12-27): free, no staff, their own desk on their own tab.
func test_the_permits_tab_shows_time_only_and_the_permit_desk() -> void:
	_view.show_discipline(ResearchDef.PERMITS)
	var benches: Array[LabBench] = _view.get_benches().benches()
	assert_int(benches.size()).is_equal(1)
	assert_array(benches[0].texts()).is_equal(["Permits", "no staff needed", ""])
	var id: StringName = &"plan_personnel_office"
	_view.select_project(id)
	assert_str(_view.get_board().tile_of(id).texts()[1]).is_equal("6H · Free")
	var def: ResearchDef = _state().research_defs[id]
	assert_array(LabText.needs_tiles(def)).is_equal([[&"clock", "6H"], [&"funds", "Free"]])
	var funds: int = _state().budget.funds_k
	_view.get_panel().start_key.pressed.emit()
	assert_str(_view.get_panel().get_notice()).is_empty()
	assert_int(_state().budget.funds_k).is_equal(funds)
	assert_str(_view.get_board().tile_of(id).texts()[1]).is_equal("0% · 6 h left")
	assert_str(benches[0].texts()[2]).is_equal("Personnel Office")
	_view.get_panel().queue_pressed.emit(&"excavation_survey")
	assert_str(_view.get_board().tile_of(&"excavation_survey").texts()[1]).is_equal("Queued 1")
	_view.get_panel().queue_pressed.emit(&"excavation_survey")
	assert_str(_view.get_board().tile_of(&"excavation_survey").texts()[1]).is_equal("6H · Free")
	_view.select_project(&"excavation_survey")
	assert_str(_view.get_panel().paid_line()).is_empty()
	_view.show_discipline(&"science")
	assert_str(_view.get_benches().benches()[0].texts()[0]).is_equal("Research Lab")
