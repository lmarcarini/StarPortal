## Tests for the Archive's Worlds section and the location folder (M11-06, M18-05): after SILL is
## locked and the Drone has flown, Worlds lists it as "Unnamed location (code)  ·  PROBED", never
## by its authored name; the folder shows the photo, the code and status line, Biome, Temperature
## and Atmosphere, NOT SURVEYED on the threat stamp until a Survey, the study subjects on file, and
## DIAL and PLAN TRIP ready; the Name field renames it; REPORT pays; it refreshes while paused;
## mouse and gamepad reach it; it fits the minimum window in en and pt_BR.
## Bible: docs/content/location-record.md section 5 (the record), m3-beyond-the-ring.md
## section 7 (gamepad: Worlds)
extends GdUnitTestSuite

const M15Player := preload("res://tests/gate/m15_player.gd")
const UiInput := preload("res://tests/ui/fixtures/ui_input.gd")
const VIEW_SCENE: String = "res://src/ui/views/archive/archive_view.tscn"
const VIEW_SIZE: Vector2 = Vector2(1280, 600)
const SILL: StringName = &"world_sill"
const LINTEL: StringName = &"world_lintel"
const SLACK: float = 1.0

var _player: M15Player
var _holder: Control = null
var _view: ArchiveView = null
var _real_locale: String = ""


func before() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var built: Result = GameSetup.build_new(ClassicStart.new_game(20261107, defs.balance), defs)
	var simulation: Simulation = built.value
	_player = M15Player.new(simulation)
	_player.step()
	_player.build_bank()
	var sill: GateAddress = _player.address(M15Player.PUZZLES[0]["glyphs"])
	_player.wait_for_charge(sill)
	_player.dial(sill)
	_player.fly_drone()
	_player.close_wormhole()


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	SimClock.start(_player.simulation)
	_holder = Control.new()
	_holder.size = VIEW_SIZE
	_holder.add_child((load(VIEW_SCENE) as PackedScene).instantiate())
	add_child(_holder)
	_view = _holder.get_child(0) as ArchiveView
	_view.setup(_player.simulation)
	_view.show_worlds()
	await UiInput.settle(_view)


func after_test() -> void:
	SimClock.stop()
	if is_instance_valid(_holder):
		_holder.free()
	TranslationServer.set_locale(_real_locale)


func _worlds() -> WorldsSection:
	return _view.get_worlds()


func _report() -> LocationRecordPanel:
	return _worlds().get_report()


## The Archive has Documents, Worlds and Log; Worlds lists SILL with its state.
func test_worlds_lists_the_locked_world() -> void:
	var sections: TabContainer = _view.get_node("%Sections") as TabContainer
	assert_int(sections.get_tab_count()).is_equal(4)
	assert_str(sections.tr(sections.get_tab_title(1))).is_equal("Worlds")
	assert_bool(_worlds().get_world_ids().has(SILL)).is_true()
	var row: Button = _worlds().get_rows()[_worlds().get_world_ids().find(SILL)]
	var code: String = AddressCode.of_world(SILL, _player.state())
	assert_str(row.text).is_equal("Unnamed location (%s)  ·  PROBED" % code)
	assert_str(row.text).not_contains("SILL")
	assert_str(_report().get_world_id()).is_empty()


## The folder shows the photo, the address code (never the authored name), the objective block
## by what is on file, the threat stamp before a Survey and the keys.
func test_record_shows_fields_by_state() -> void:
	_worlds().open_world(SILL)
	var code: String = AddressCode.of_world(SILL, _player.state())
	assert_str(_report().get_title_text()).is_equal("Unnamed location")
	assert_str(_report().get_subtitle_text()).is_equal("IMAGED")
	assert_str(_report().get_code_text()).is_equal(code)
	assert_bool(_report().get_no_photo_label().is_visible_in_tree()).is_false()
	assert_str(_report().get_value_of("Biome")).is_not_equal("—")
	assert_str(_report().get_value_of("Temperature")).is_not_equal("—")
	assert_str(_report().get_value_of("Atmosphere")).is_not_equal("—")
	assert_str(_report().get_facts().get_stamp().get_words()).is_equal("NOT SURVEYED")
	assert_array(Array(_report().get_section_titles())).not_contains(["Civilisation"])
	assert_array(Array(_report().get_section_titles())).contains(["Expedition history"])
	for button: Button in [_report().get_dial_button(), _report().get_plan_button()]:
		assert_bool(button.is_visible_in_tree()).is_true()
		assert_bool(button.disabled).is_false()


## A study subject lights once on file; a Survey's threat level shows on the stamp.
func test_study_icons_and_stamp_follow_the_record() -> void:
	var state: GameState = _player.state()
	var terrain := WorldProgress.FactChange.create(
		SILL, WorldReport.Fact.TERRAIN, WorldReport.Confidence.FAIR, &"team"
	)
	WorldProgress.raise_fact(state, terrain)
	var threat := WorldProgress.FactChange.create(
		SILL, WorldReport.Fact.THREAT, WorldReport.Confidence.GOOD, &"team"
	)
	WorldProgress.raise_fact(state, threat)
	_worlds().open_world(SILL)
	var icons: Array[StudyIcon] = _report().get_facts().get_study_icons()
	assert_bool(icons[StudySubjects.Subject.TERRAIN].is_lit).is_true()
	assert_bool(icons[StudySubjects.Subject.THREATS].is_lit).is_true()
	assert_bool(icons[StudySubjects.Subject.RUINS].is_lit).is_false()
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, SILL)
	var level: int = ThreatRules.highest_level(facts)
	assert_int(_report().get_facts().get_stamp().level).is_equal(level)
	assert_str(_report().get_section_titles()[0]).is_equal("Terrain")


## The Name field renames the world; the record and its row show the new name.
func test_name_field_renames() -> void:
	_worlds().open_world(SILL)
	var field: LineEdit = _report().get_name_field()
	field.text = "  Frost Gate "
	field.text_submitted.emit(field.text)
	await UiInput.settle(_view)
	assert_str(_player.state().worlds.name_of(SILL)).is_equal("Frost Gate")
	assert_str(_report().get_title_text()).is_equal("Frost Gate")
	var row: Button = _worlds().get_rows()[_worlds().get_world_ids().find(SILL)]
	var code: String = AddressCode.of_world(SILL, _player.state())
	assert_str(row.text).is_equal("Frost Gate (%s)  ·  PROBED" % code)
	field.text = ""
	field.text_submitted.emit(field.text)
	await UiInput.settle(_view)
	assert_str(_report().get_title_text()).is_equal("Unnamed location")


## REPORT shows what a report pays now; pressing it pays at once and greys it (M11-07).
func test_report_key_pays() -> void:
	var change := WorldProgress.FactChange.create(
		SILL, WorldReport.Fact.TERRAIN, WorldReport.Confidence.FAIR, &"team"
	)
	WorldProgress.raise_fact(_player.state(), change)
	_worlds().open_world(SILL)
	var key: RefKey = _report().get_report_button()
	var total: int = ReportRules.total_k(ReportRules.due(_player.state(), SILL))
	assert_int(total).is_greater(0)
	assert_str(key.corner).is_equal("+" + MoneyLabel.format_k(total))
	assert_bool(key.disabled).is_false()
	assert_str(key.tooltip_text).contains("Terrain: $")
	var funds: int = _player.state().budget.funds_k
	key.pressed.emit()
	await UiInput.settle(_view)
	assert_int(_player.state().budget.funds_k).is_equal(funds + total)
	assert_str(key.corner).is_empty()
	assert_bool(key.disabled).is_true()
	assert_str(key.tooltip_text).is_equal("Nothing new to report.")


## A world's state and a fact rising while paused show without reopening the Archive.
func test_refreshes_while_paused() -> void:
	assert_bool(_player.state().clock.is_paused).is_true()
	var simulation: Simulation = _player.simulation
	var lock: CommandResult = simulation.submit(
		RaiseWorldStatusCommand.create(LINTEL, WorldsState.WorldStatus.LOCKED)
	)
	assert_bool(lock.is_ok).is_true()
	await UiInput.settle(_view)
	assert_bool(_worlds().get_world_ids().has(LINTEL)).is_true()
	_worlds().open_world(LINTEL)
	assert_str(_report().get_value_of("Biome")).is_equal("—")
	assert_bool(_report().get_no_photo_label().is_visible_in_tree()).is_true()
	var change := WorldProgress.FactChange.create(
		LINTEL, WorldReport.Fact.CLIMATE, WorldReport.Confidence.FAIR, &"drone"
	)
	assert_bool(simulation.submit(RaiseWorldFactCommand.create(change)).is_ok).is_true()
	await UiInput.settle(_view)
	assert_str(_report().get_value_of("Biome")).is_not_equal("—")


## Clicking a row opens its record.
func test_mouse_opens_a_record() -> void:
	var index: int = _worlds().get_world_ids().find(SILL)
	await UiInput.click(_worlds().get_rows()[index])
	assert_str(_report().get_world_id()).is_equal(SILL)


## Down from the section tabs reaches the first row, A opens it, Right reaches Dial, REPORT and
## then Plan expedition; Left walks back to the row.
func test_gamepad_path() -> void:
	var tabs: TabBar = (_view.get_node("%Sections") as TabContainer).get_tab_bar()
	tabs.grab_focus()
	await UiInput.pad(tabs, JOY_BUTTON_DPAD_DOWN)
	var first: Button = _worlds().get_rows()[0]
	assert_object(_view.get_viewport().gui_get_focus_owner()).is_same(first)
	await UiInput.pad(first, JOY_BUTTON_A)
	assert_str(_report().get_world_id()).is_equal(_worlds().get_world_ids()[0])
	await UiInput.pad(first, JOY_BUTTON_DPAD_RIGHT)
	var dial: Button = _report().get_dial_button()
	assert_object(_view.get_viewport().gui_get_focus_owner()).is_same(dial)
	await UiInput.pad(dial, JOY_BUTTON_DPAD_RIGHT)
	var report_key: Button = _report().get_report_button()
	assert_object(_view.get_viewport().gui_get_focus_owner()).is_same(report_key)
	await UiInput.pad(report_key, JOY_BUTTON_DPAD_RIGHT)
	var plan: Button = _report().get_plan_button()
	assert_object(_view.get_viewport().gui_get_focus_owner()).is_same(plan)
	await UiInput.pad(plan, JOY_BUTTON_DPAD_LEFT)
	assert_object(_view.get_viewport().gui_get_focus_owner()).is_same(report_key)
	await UiInput.pad(report_key, JOY_BUTTON_DPAD_LEFT)
	assert_object(_view.get_viewport().gui_get_focus_owner()).is_same(dial)
	await UiInput.pad(dial, JOY_BUTTON_DPAD_LEFT)
	assert_object(_view.get_viewport().gui_get_focus_owner()).is_same(first)
	await UiInput.pad(first, JOY_BUTTON_DPAD_UP)
	assert_object(_view.get_viewport().gui_get_focus_owner()).is_same(tabs)


@warning_ignore("unused_parameter")
func test_fits_the_minimum_window(
	locale: String, test_parameters: Array = [["en"], ["pt_BR"]]  # gdlint: ignore=unused-argument
) -> void:
	TranslationServer.set_locale(locale)
	_worlds().open_world(SILL)
	await UiInput.settle(_view)
	var needed: Vector2 = _worlds().get_combined_minimum_size()
	assert_float(needed.x).is_less_equal(VIEW_SIZE.x)
	assert_float(needed.y).is_less_equal(VIEW_SIZE.y)
	assert_array(_problems(_worlds())).is_empty()


## Visible single-line labels and buttons narrower than their text, or with a character the
## font lacks.
func _problems(root: Node) -> Array[String]:
	var found: Array[String] = []
	for child: Node in root.get_children():
		found.append_array(_problems(child))
	if not (root is Label or root is Button) or not (root as Control).is_visible_in_tree():
		return found
	var control: Control = root as Control
	var text: String = (root as Label).text if root is Label else (root as Button).text
	text = control.tr(text) if control.can_auto_translate() else text
	var font: Font = control.get_theme_font(&"font")
	for index: int in text.length():
		var code: int = text.unicode_at(index)
		if code >= 0x20 and not font.has_char(code):
			found.append("%s: no glyph for U+%04X" % [control.name, code])
	var wraps: bool = root is Label and (root as Label).autowrap_mode != TextServer.AUTOWRAP_OFF
	var size: int = control.get_theme_font_size(&"font_size")
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var padding: float = 8.0 if root is Button else 0.0
	if not wraps and width + padding > control.size.x + SLACK:
		found.append("%s: '%s' needs %d px, has %d" % [control.name, text, width, control.size.x])
	return found
