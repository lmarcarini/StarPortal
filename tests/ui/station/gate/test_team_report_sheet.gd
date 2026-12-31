## Tests for the team report's sheet: its short screen opens first and DETAILS swaps it for the
## rest (owner, 2026-12-31). There the trip line names purpose, world and team number, the field
## days and what each profession added come from the trip's page, findings carry their names and
## each member shows how they came home. The keys are labelled, and the video link shows the
## leader's own staff portrait. The words of the short screen are in test_debrief_outcome.gd.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")
const SETTING: StringName = &"auto_open_team_report"

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null
var _was_on: bool = true


func before_test() -> void:
	_was_on = Settings.get_bool(&"gameplay", SETTING)
	Settings.set_value(&"gameplay", SETTING, true)
	_simulation = Fixture.simulation()
	SimClock.start(_simulation)
	_holder = Control.new()
	_holder.size = Vector2(1920, 1080)
	_holder.theme = UiThemeBuilder.build(1.0)
	add_child(_holder)
	_view = VIEW.instantiate() as GateStationView
	_holder.add_child(_view)
	_view.setup(_simulation)


func after_test() -> void:
	Settings.set_value(&"gameplay", SETTING, _was_on)
	SimClock.stop()
	_holder.free()


func _people() -> Array[PersonState]:
	return _simulation.state.staff.people


func _text(root: Node, label: String) -> String:
	return DebriefParts.text_of(root, label)


## Files a closed page for a two-person trip and emits its return.
func _return_with_page(success: bool, injuries: Dictionary = {}) -> TeamReportScreen:
	var state: GameState = _simulation.state
	var leader: PersonState = _people()[0]
	var medic: PersonState = _people()[1]
	var page := TripPage.new()
	page.number = 3
	page.world_id = Fixture.DialFixture.OPEN_ID
	page.purpose = ExpeditionState.Purpose.SURVEY
	page.departed_tick = 0
	page.ended_tick = state.clock.tick
	page.outcome = "success" if success else "failed"
	page.people = [
		{"id": String(leader.id), "name": leader.name, "role": String(leader.role)},
		{"id": String(medic.id), "name": medic.name, "role": String(medic.role)},
	]
	page.days = [{"event_id": "", "roller": "", "outcome": "quiet"}]
	page.added = {String(leader.id): [WorldReport.FACT_NAMES[WorldReport.Fact.WATER]]}
	page.injuries = injuries
	state.expeditions.trips.append(page)
	var summary: Dictionary = {
		"purpose": ExpeditionState.Purpose.SURVEY,
		"success": success,
		"early": false,
		"team": [leader.name, medic.name],
		"days": 1,
		"specimens": 1,
		"found": [&"threat"],
	}
	EventBus.team_debrief.emit(Fixture.DialFixture.OPEN_ID, summary)
	return _view.get_team_report()


func test_details_swap_with_the_short_screen() -> void:
	var report: TeamReportScreen = _return_with_page(true)
	var sheet: DebriefSheet = report.get_sheet()
	var details: IconKey = report.get_action(&"list")
	assert_bool(sheet.get_short().visible).is_true()
	assert_bool(sheet.get_details().visible).is_false()
	assert_bool(report.get_action(&"gate").visible).is_false()
	assert_str(details.label).is_equal("DEBRIEF_KEY_DETAILS")
	details.pressed.emit()
	assert_bool(sheet.get_short().visible).is_false()
	assert_bool(sheet.get_details().visible).is_true()
	assert_bool(report.get_action(&"gate").visible).is_true()
	assert_str(details.label).is_equal("DEBRIEF_KEY_BACK")
	details.pressed.emit()
	assert_bool(sheet.get_short().visible).is_true()


func test_the_outcome_and_the_trip_read_as_words() -> void:
	var sheet: DebriefSheet = _return_with_page(true).get_sheet()
	assert_str(_text(sheet, "Outcome")).is_equal("Job done, nobody hurt")
	assert_str(_text(sheet, "Words")).is_not_empty()
	assert_object(sheet.find_child("Why", true, false)).is_null()
	var trip: String = _text(sheet, "Trip")
	assert_str(trip).contains("T-3")
	assert_str(trip).contains(ExpeditionText.purpose_name(ExpeditionState.Purpose.SURVEY))
	assert_str(_text(sheet, "Time")).contains("1 day in the field")


func test_a_failed_trip_says_so() -> void:
	var sheet: DebriefSheet = _return_with_page(false).get_sheet()
	assert_str(_text(sheet, "Outcome")).is_equal("Job not done, nobody hurt")
	assert_str(_text(sheet, "Why")).is_not_empty()


func test_days_findings_and_added_by_profession() -> void:
	var sheet: DebriefDetails = _return_with_page(true).get_sheet().get_details()
	var day: Node = sheet.find_child("Day1", true, false)
	assert_object(day).is_not_null()
	assert_str((day.find_child("Text", true, false) as Label).text).is_equal("A quiet day.")
	var threat: Node = sheet.find_child("Found_threat", true, false)
	assert_str((threat.find_child("Text", true, false) as Label).text).is_equal("Threat confirmed")
	var specimen: Node = sheet.find_child("Found_specimen", true, false)
	assert_str((specimen.find_child("Text", true, false) as Label).text).contains("1 specimen")
	var added: String = _text(sheet, "Added")
	assert_str(added).contains(PersonnelText.role_name(_people()[0].role) + " +1")
	assert_str(added).not_contains("Water")


func test_each_member_shows_role_and_state() -> void:
	var medic: PersonState = _people()[1]
	var sheet: DebriefSheet = _return_with_page(true, {String(medic.id): "light"}).get_sheet()
	var faces: Node = sheet.find_child("Faces", true, false)
	assert_int(faces.get_child_count()).is_equal(2)
	var first: Node = faces.get_child(0)
	assert_str((first.find_child("Name", true, false) as Label).text).is_equal(_people()[0].name)
	assert_str((first.find_child("Role", true, false) as Label).text).starts_with("Leader · ")
	assert_str((first.find_child("Status", true, false) as Label).text).is_equal("Fit")
	var second: Node = faces.get_child(1)
	assert_str((second.find_child("Status", true, false) as Label).text).is_equal("Light injury")


func test_keys_are_labelled() -> void:
	var report: TeamReportScreen = _return_with_page(true)
	var world: IconKey = report.get_action(&"gate")
	assert_str(world.label).is_equal("DEBRIEF_KEY_WORLD")
	assert_str(world.tr(world.label)).is_equal("WORLD REPORT")


func test_the_link_shows_the_leaders_own_portrait() -> void:
	var leader: PersonState = _people()[0]
	if leader.appearance.is_empty():
		leader.appearance = AppearanceRules.roll_seeded("leader", AppearanceRules.DEFAULT_FIELD, "")
	var report: TeamReportScreen = _return_with_page(true)
	var windows: Array[Node] = report.find_children("*", "PortraitWindow", true, false)
	assert_int(windows.size()).is_equal(1)
	var window: PortraitWindow = windows[0] as PortraitWindow
	var renderer: PixelPortrait = window.get_renderer() as PixelPortrait
	assert_object(renderer).is_not_null()
	var own: Texture2D = PortraitCache.figure_for(leader.id, leader.appearance)
	assert_object(renderer.get_texture()).is_same(own)


func test_a_lost_team_lists_the_missing() -> void:
	var state: GameState = _simulation.state
	var page := TripPage.new()
	page.number = 4
	page.world_id = Fixture.DialFixture.OPEN_ID
	page.ended_tick = state.clock.tick
	page.outcome = "lost"
	page.people = [{"id": "gone_1", "name": "Sam Gone", "role": "soldier"}]
	state.expeditions.trips.append(page)
	EventBus.team_lost.emit(Fixture.DialFixture.OPEN_ID, &"overdue")
	var sheet: DebriefSheet = _view.get_team_report().get_sheet()
	assert_str(_text(sheet, "Outcome")).is_equal("Team lost")
	assert_str(_text(sheet, "Status")).is_equal("Missing")


## Two people of one name: the report shows the ones who went, by id, not the first of that name.
func test_namesakes_are_not_mixed_up() -> void:
	var stay: PersonState = _people()[0]
	var leader: PersonState = _people()[1]
	var medic: PersonState = _people()[2]
	stay.name = leader.name
	medic.name = leader.name
	var world: StringName = Fixture.DialFixture.OPEN_ID
	var page := TripPage.new()
	page.world_id = world
	page.departed_tick = 0
	page.outcome = "success"
	page.ended_tick = _simulation.state.clock.tick
	for person: PersonState in [leader, medic]:
		page.people.append(
			{"id": String(person.id), "name": person.name, "role": String(person.role)}
		)
	_simulation.state.expeditions.trips.append(page)
	var team: Array = [leader.name, medic.name]
	var debrief: DebriefRules.Debrief = DebriefRules.of_return(
		_simulation.state, world, {"team": team}
	)
	assert_array(debrief.people).contains_exactly([leader, medic])
	assert_str(String(debrief.leader_id)).is_equal(String(leader.id))
	assert_array(RampCrew.team_ids(_simulation.state, world, team)).contains_exactly(
		[leader.id, medic.id]
	)
