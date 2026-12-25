## The field reports on the Office desk (owner, 2026-12-16): the most recently changed known
## worlds (never home), the six study subjects each lit once on file, the tab in the threat
## level's colour once surveyed, the slip with the unreported money, the empty outline before
## any world is known, and a folder opening its record.
## Bible: docs/content/interface-reference.md section 10
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null
var _real_locale: String = ""


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 6
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()
	GameStart.reset()
	TranslationServer.set_locale(_real_locale)


func _state() -> GameState:
	return SimClock.simulation.state


func _desk() -> OfficeView:
	return _shell.view_switcher.get_view(ViewSwitcher.OFFICE) as OfficeView


## Marks [param count] worlds known (not home), each with [param facts] known at its own tick.
func _know_worlds(count: int, facts: Array[WorldReport.Fact]) -> Array[StringName]:
	var state: GameState = _state()
	var ids: Array[StringName] = []
	for record: WorldRecord in state.galaxy.all_worlds():
		if record.id == state.galaxy.home().id or ids.size() >= count:
			continue
		state.worlds.statuses[record.id] = WorldsState.WorldStatus.PROBED
		var report: WorldReport = WorldReport.new()
		for fact: WorldReport.Fact in facts:
			report.raise(fact, WorldReport.Confidence.FAIR, &"drone", 10 + ids.size())
		state.worlds.reports[record.id] = report
		ids.append(record.id)
	return ids


func test_no_known_world_leaves_the_empty_outline() -> void:
	_desk().refresh()
	assert_array(FieldReportRules.recent_worlds(_state())).is_empty()
	assert_array(_desk().reports.get_folders()).is_empty()


func test_the_newest_three_known_worlds_get_folders() -> void:
	var ids: Array[StringName] = _know_worlds(4, [WorldReport.Fact.TERRAIN])
	var recent: Array[StringName] = FieldReportRules.recent_worlds(_state())
	assert_int(recent.size()).is_equal(FieldReportRules.SHOWN)
	assert_str(String(recent[0])).is_equal(String(ids[3]))
	assert_bool(recent.has(_state().galaxy.home().id)).is_false()
	_desk().refresh()
	assert_int(_desk().reports.get_folders().size()).is_equal(3)


func test_a_study_subject_lights_once_on_file() -> void:
	var ids: Array[StringName] = _know_worlds(1, [WorldReport.Fact.WATER])
	var lit: Array[bool] = FieldReportRules.on_file(_state(), ids[0])
	assert_int(lit.size()).is_equal(6)
	for subject: StudySubjects.Subject in StudySubjects.all():
		assert_bool(lit[subject]).is_equal(subject == StudySubjects.Subject.HYDROLOGY)
	_desk().refresh()
	var folder: ReportFolder = _desk().reports.get_folders()[0]
	var water: StudyIcon = folder.get_study_icons()[StudySubjects.Subject.HYDROLOGY]
	assert_bool(water.is_lit).is_true()
	assert_str(water.tooltip_text).contains("on file")
	assert_bool(folder.get_study_icons()[StudySubjects.Subject.RUINS].is_lit).is_false()


func test_the_tab_is_grey_until_a_survey_learns_the_threat_level() -> void:
	var ids: Array[StringName] = _know_worlds(1, [WorldReport.Fact.TERRAIN])
	var state: GameState = _state()
	assert_object(FieldReportRules.class_color(state, ids[0])).is_equal(
		FieldReportRules.UNCLASSIFIED
	)
	state.worlds.report_of(ids[0]).raise(
		WorldReport.Fact.THREAT, WorldReport.Confidence.GOOD, &"team", 20
	)
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, ids[0])
	var level: int = ThreatRules.highest_level(facts)
	assert_object(FieldReportRules.class_color(state, ids[0])).is_equal(
		FieldReportRules.CLASS_COLORS[level]
	)


func test_the_slip_shows_the_unreported_money_and_a_folder_opens_the_record() -> void:
	var ids: Array[StringName] = _know_worlds(1, [WorldReport.Fact.TERRAIN])
	_desk().refresh()
	var folder: ReportFolder = _desk().reports.get_folders()[0]
	assert_int(folder.get_slip_k()).is_equal(FieldReportRules.unreported_k(_state(), ids[0]))
	folder.pressed.emit()
	assert_str(String(_desk().location_desk.get_record().get_world_id())).is_equal(String(ids[0]))
	assert_bool(_desk().location_desk.visible).is_true()


## The name was the button's text, which widened the folder over the next one (owner, 2026-12-25).
func test_a_long_name_leaves_the_folder_its_size() -> void:
	var ids: Array[StringName] = _know_worlds(3, [WorldReport.Fact.TERRAIN])
	_state().worlds.names[ids[1]] = "W".repeat(WorldNames.MAX_LENGTH)
	_desk().refresh()
	await _runner.simulate_frames(2)
	for folder: ReportFolder in _desk().reports.get_folders():
		assert_vector(folder.size).is_equal(FieldReports.FOLDER)
		for icon: StudyIcon in folder.get_study_icons():
			assert_bool(Rect2(Vector2.ZERO, folder.size).encloses(icon.get_rect())).is_true()


func test_folder_picture_is_only_the_drones_photo() -> void:
	var ids: Array[StringName] = _know_worlds(1, [WorldReport.Fact.TERRAIN])
	var state: GameState = _state()
	assert_bool(_folder_thumb().has_picture()).is_false()
	var image: Image = Image.create(16, 9, false, Image.FORMAT_RGB8)
	assert_bool(DronePhotoRules.save(ids[0], image)).is_true()
	state.probes.add_photo(ids[0], "wide", &"", 5)
	assert_bool(_folder_thumb().has_picture()).is_true()
	DirAccess.remove_absolute(DronePhotoRules.path_of(ids[0]))


## The photo comes by itself after the flight, on a picture already on screen, and needs no
## research (owner, 2026-12-22).
func test_a_picture_appears_when_the_drone_lands() -> void:
	var world: StringName = _know_worlds(1, [WorldReport.Fact.TERRAIN])[0]
	var thumb := WorldThumb.new()
	_shell.add_child(thumb)
	thumb.show_world(world)
	assert_bool(thumb.has_picture()).is_false()
	var image: Image = Image.create(16, 9, false, Image.FORMAT_RGB8)
	_state().probes.add_photo(world, "wide", &"", 5)
	thumb._on_drone_landed(world)
	assert_bool(DronePhotoRules.save(world, image)).is_true()
	await _runner.simulate_frames(2)
	assert_bool(thumb.has_picture()).is_true()
	DirAccess.remove_absolute(DronePhotoRules.path_of(world))


## The picture on the first folder, after the desk is refreshed.
func _folder_thumb() -> WorldThumb:
	_desk().refresh()
	var folder: ReportFolder = _desk().reports.get_folders()[0]
	return folder.find_children("*", "WorldThumb", true, false)[0] as WorldThumb
