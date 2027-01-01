## Tests for the team report (M4.9-15): a return opens it by itself and holds the clock, CLOSE
## releases it; with the setting off it waits on the team card, which opens it; a Log return
## row reopens it.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home), issue #478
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


func _return() -> void:
	var summary: Dictionary = {
		"objective": 1, "success": true, "early": false, "team": ["Ana"], "days": 2
	}
	EventBus.team_debrief.emit(Fixture.DialFixture.OPEN_ID, summary)


func test_opens_by_itself_and_holds_the_clock() -> void:
	Settings.set_value(&"gameplay", SETTING, true)
	var opened: Array[bool] = []
	_view.report_opened.connect(func() -> void: opened.append(true))
	_return()
	var report: TeamReportScreen = _view.get_team_report()
	assert_bool(report.visible).is_true()
	assert_array(opened).has_size(1)
	assert_int(SimClock.get_mode()).is_equal(ClockState.Mode.HELD)
	assert_int(report.get_debrief().days).is_equal(2)
	assert_object(report.get_action(&"gate")).is_not_null()
	report.get_close_key().activated.emit()
	assert_bool(report.visible).is_false()
	assert_int(SimClock.get_mode()).is_not_equal(ClockState.Mode.HELD)


func test_setting_off_waits_on_the_team_card() -> void:
	Settings.set_value(&"gameplay", SETTING, false)
	_return()
	var report: TeamReportScreen = _view.get_team_report()
	assert_bool(report.visible).is_false()
	var card: TeamCard = _view.get_team_card()
	assert_bool(card.report_waiting).is_true()
	card.pressed.emit()
	assert_bool(report.visible).is_true()
	assert_bool(card.report_waiting).is_false()
	report.close()


func test_log_return_entry_reopens_it() -> void:
	Settings.set_value(&"gameplay", SETTING, false)
	var details: Dictionary = {
		"reason": "returned", "objective": "survey", "team": "Ana, Ben", "success": true
	}
	var entry: LogEntry = LogEntry.create(10, &"expedition", Fixture.DialFixture.OPEN_ID, details)
	assert_bool(DebriefRules.is_return_entry(entry)).is_true()
	_view.show_log_report(entry)
	var report: TeamReportScreen = _view.get_team_report()
	assert_bool(report.visible).is_true()
	assert_str(report.get_debrief().leader).is_equal("Ana")
	report.close()


## The debrief shows the purpose stamp and the leader's face first, with the brass tab (M9-07).
func test_leader_first_with_the_tab_and_the_stamp() -> void:
	Settings.set_value(&"gameplay", SETTING, true)
	var people: Array[PersonState] = _simulation.state.staff.people
	var names: Array = [people[1].name, people[0].name]
	var summary: Dictionary = {
		"purpose": ExpeditionState.Purpose.ARCHAEOLOGICAL,
		"success": true,
		"early": false,
		"team": names,
		"days": 2,
	}
	EventBus.team_debrief.emit(Fixture.DialFixture.OPEN_ID, summary)
	var report: TeamReportScreen = _view.get_team_report()
	assert_str(report.get_debrief().people[0].name).is_equal(people[1].name)
	var faces: Node = report.find_child("Faces", true, false)
	var leader: Node = faces.get_child(0).get_child(0)
	assert_str(String(leader.name)).is_equal("Leader")
	assert_object(leader.get_node_or_null(^"LeaderTab")).is_instanceof(LeaderTab)
	var stamp: PurposeStamp = report.find_child("Stamp", true, false) as PurposeStamp
	assert_int(stamp.purpose).is_equal(ExpeditionState.Purpose.ARCHAEOLOGICAL)
	# The days moved from the stamp to their own line (owner request 2026-12-10).
	assert_str(stamp.days).is_empty()
	assert_str(DebriefParts.text_of(report, "Time")).contains("2 days in the field")


## Owner playtest 2026-12-27: FINDS opened under the report. The report closes first.
func test_finds_closes_the_report_then_asks() -> void:
	Settings.set_value(&"gameplay", SETTING, true)
	StoryRulesItems.give_artefact(_simulation.state, &"artefact_plain")
	_return()
	var report: TeamReportScreen = _view.get_team_report()
	var asked: Array[bool] = []
	report.holding_requested.connect(func() -> void: asked.append(report.visible))
	report.call(&"_ask_for_finds")
	assert_array(asked).is_equal([false])
	assert_bool(_view.get_locker().get_screen().visible).is_true()


## Owner, 2027-01-01: a team home from a location with no name: the report asks for one, and no
## way out opens until it has it. Enter saves it.
func test_the_report_asks_for_a_name() -> void:
	Settings.set_value(&"gameplay", SETTING, true)
	var world: StringName = Fixture.DialFixture.OPEN_ID
	var worlds: WorldsState = _simulation.state.worlds
	WorldProgress.raise_status(_simulation.state, world, WorldsState.WorldStatus.VISITED)
	_return()
	var report: TeamReportScreen = _view.get_team_report()
	var slip: NameSlip = report.get_name_slip()
	assert_bool(slip.is_asking()).is_true()
	assert_bool(report.get_close_key().disabled).is_true()
	var asked: Array[bool] = []
	report.world_requested.connect(func(_world: StringName) -> void: asked.append(true))
	report.call(&"_ask_for_world")
	assert_array(asked).is_empty()
	assert_bool(report.visible).is_true()
	slip.get_field().text_submitted.emit("")
	assert_str(worlds.name_of(world)).is_empty()
	slip.get_field().text = "New Eden"
	slip.get_field().text_submitted.emit("New Eden")
	assert_str(worlds.name_of(world)).is_equal("New Eden")
	report.get_close_key().activated.emit()
	assert_bool(report.visible).is_false()
	assert_int(SimClock.get_mode()).is_not_equal(ClockState.Mode.HELD)
	_return()
	assert_bool(slip.is_asking()).is_false()
	report.close()


## Nobody came home, so nobody has seen the place.
func test_a_lost_team_names_nothing() -> void:
	var world: StringName = Fixture.DialFixture.OPEN_ID
	WorldProgress.raise_status(_simulation.state, world, WorldsState.WorldStatus.VISITED)
	var debrief := DebriefRules.Debrief.new()
	debrief.world_id = world
	debrief.outcome = DebriefRules.Outcome.LOST
	var report: TeamReportScreen = _view.get_team_report()
	report.open(debrief)
	assert_bool(report.get_name_slip().is_asking()).is_false()
	report.close()
