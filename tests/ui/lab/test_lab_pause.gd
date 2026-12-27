## A running project that stands still says why on its tile, its bench, the Lab's panel and the
## building's card (owner, 2026-12-25), in both languages and within its space.
## Bible: docs/content/interface-reference.md section 9
extends GdUnitTestSuite

const VIEW_SCENE: String = "res://src/ui/views/research/research_view.tscn"
const PROJECT: StringName = &"gate_calibration"
const NIGHT: int = 23 * 60
## A tile's status line starts here, and keeps this much free at its right.
const TILE_TEXT_X: float = 68.0
const MARGIN: float = 8.0

var _view: ResearchView = null
var _simulation: Simulation = null
var _lab: RoomState = null
var _real_locale: String = ""


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var state: GameState = ResearchFixture.state()
	state.budget.funds_k = 100000
	state.clock.tick = 12 * 60
	_simulation = Simulation.new(state)
	_lab = PowerFixture.first_room(state, ResearchRules.LAB_DEF)
	_view = (load(VIEW_SCENE) as PackedScene).instantiate() as ResearchView
	add_child(_view)
	_view.size = Vector2(1920, 1080)
	_view.setup(_simulation)
	_view.start(PROJECT)


func after_test() -> void:
	EventBus.bind_simulation(null)
	_view.free()
	TranslationServer.set_locale(_real_locale)


# Everyone of the lab off the night shift and in bed, at night.
func _send_to_bed() -> void:
	var state: GameState = _simulation.state
	state.clock.tick = NIGHT
	for person: PersonState in StaffRules.assigned(state, _lab):
		if ShiftRules.on_shift(person.id, 0):
			person.id = StringName(String(person.id) + "y")
		assert_bool(ShiftRules.on_shift(person.id, 0)).is_false()
		person.place(WalkRules.first_cell(state, WalkRules.first_room(state, &"room_control")))


func _tile_line() -> String:
	return _view.get_board().tile_of(PROJECT).texts()[1]


func test_resting_staff_are_named_everywhere() -> void:
	assert_str(_view.get_panel().paused_line()).is_empty()
	assert_str(_view.get_benches().benches()[0].paused_line()).is_empty()
	_send_to_bed()
	EventBus.tick_advanced.emit(NIGHT)
	assert_str(_tile_line()).is_equal("0% · staff resting")
	var panel: LabPanel = _view.get_panel()
	assert_str(panel.paused_line()).is_equal(
		"Paused: the staff are resting. They work from 06:00 to 22:00."
	)
	assert_str(panel.start_key.label).is_equal("LAB_PAUSED_KEY")
	assert_str(_view.get_benches().benches()[0].paused_line()).is_equal("Paused · staff resting")
	var room_def: RoomDef = _simulation.state.room_defs[_lab.def_id]
	assert_str(RoomCardText.staff(_simulation.state, _lab, room_def)).ends_with("STAFF RESTING")


## Work is counted in research points, and each building shows what it puts out now (owner,
## 2026-12-27): 60 an hour for the standard crew, nothing while its staff rest.
func test_a_building_shows_the_points_it_puts_out_now() -> void:
	var bench: LabBench = _view.get_benches().benches()[0]
	var room_def: RoomDef = _simulation.state.room_defs[_lab.def_id]
	var def: ResearchDef = _simulation.state.research_defs[&"instability_gauge"]
	assert_str(bench.rate_line()).is_equal("60 pts/h")
	assert_str(_tile_line()).is_equal("0% · 60 pts/h")
	assert_str(RoomCardText.staff(_simulation.state, _lab, room_def)).ends_with("60 PTS/H")
	assert_str(_view.get_board().tile_of(def.id).texts()[1]).is_equal("480 pts · $200K")
	assert_array(LabText.needs_tiles(def)[0]).is_equal([&"lab", "480 pts"])
	_send_to_bed()
	EventBus.tick_advanced.emit(NIGHT)
	assert_str(bench.rate_line()).is_equal("0 pts/h")


## The hour does not change here: the reason alone must redraw the screen.
func test_the_screen_follows_the_reason_within_the_hour() -> void:
	_simulation.state.incursion.phase = IncursionState.Phase.WARNING
	EventBus.tick_advanced.emit(0)
	assert_str(_tile_line()).ends_with("intruder alert")
	_simulation.state.incursion.phase = IncursionState.Phase.NONE
	EventBus.tick_advanced.emit(0)
	assert_str(_tile_line()).ends_with("pts/h")
	assert_str(_view.get_panel().start_key.label).is_equal("LAB_RUNNING")


func test_every_reason_has_words_that_fit_its_tile() -> void:
	var style: RefText = RefText.make(RefText.MONO, 13, RefPaint.AMBER, 1.0)
	var room: float = LabLayout.TILE.x - TILE_TEXT_X - MARGIN
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for reason: ResearchPause.Reason in ResearchPause.Reason.values():
			if reason == ResearchPause.Reason.NONE:
				continue
			var why: StringName = LabPauseText.WHY_KEYS[reason]
			assert_str(String(TranslationServer.translate(why))).is_not_equal(String(why))
			var line: String = "99%% · %s" % LabPauseText.short(reason)
			(
				assert_float(style.width(line))
				. override_failure_message("%s: '%s' is too wide" % [locale, line])
				. is_less_equal(room)
			)
