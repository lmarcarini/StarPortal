## Tests for the Lab station's refusal when a project's building does not stand: it names the
## building to build.
## Bible: docs/content/research-and-progression.md section 7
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


## Without its building, START and ADD TO QUEUE name the one to build, whatever the discipline.
func test_a_refused_project_names_the_building_it_needs() -> void:
	var id: StringName = ResearchRules.visible_projects(_state(), &"engineering")[0].id
	for room: RoomState in ResearchRules.buildings(_state(), &"engineering"):
		_state().base.remove_room(room.id)
	_view.start(id)
	assert_str(_view.get_panel().get_notice()).is_equal("Needs a Workshop.")
	_view.get_panel().show_notice("")
	_view.add_to_queue(id)
	assert_str(_view.get_panel().get_notice()).is_equal("Needs a Workshop.")
	var names: Dictionary[String, String] = {
		"science": "Research Lab",
		"xenotech": "Xenotech Lab",
		"office": "Personnel Office",
		"xenobiology": "Bio Lab",
	}
	for discipline: String in names:
		var refused: CommandResult = CommandResult.fail(&"needs_building", discipline)
		var wanted: String = "Needs a %s." % names[discipline]
		assert_str(LabText.refusal(refused, _state())).is_equal(wanted)
