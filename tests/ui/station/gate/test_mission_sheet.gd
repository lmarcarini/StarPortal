## Tests for the mission sheet (M9-02 behaviour; M9-05 gives the final look): TEAM opens it
## empty, the first person picked leads and sets the purpose, GO sends at once, refusals show
## beside the team, and injured people are not offered.
## Bible: docs/content/m9-expeditions-first.md sections 2 and 3
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null


func before_test() -> void:
	_simulation = Fixture.simulation(Fixture.state())
	SimClock.start(_simulation)
	_holder = Control.new()
	_holder.size = Vector2(1920, 1080)
	_holder.theme = UiThemeBuilder.build(1.0)
	add_child(_holder)
	_view = VIEW.instantiate() as GateStationView
	_holder.add_child(_view)
	_view.setup(_simulation)
	ProbeFixture.open(_simulation)
	_view.get_rail().refresh()


func after_test() -> void:
	SimClock.stop()
	_holder.free()


func test_team_opens_empty_then_pick_and_go_sends() -> void:
	_view.get_rail().press(&"team")
	var sheet: MissionSheet = _view.get_mission_sheet()
	assert_bool(sheet.visible).is_true()
	assert_array(sheet.get_draft().people).is_empty()
	assert_str(String(sheet.reason())).is_equal("no_leader")
	var state: GameState = _simulation.state
	var soldier: PersonState = Fixture.person_of(state, StartingStaff.SOLDIER)
	var scientist: PersonState = Fixture.person_of(state, StartingStaff.SCIENTIST)
	sheet.pick(soldier.id)
	sheet.pick(scientist.id)
	assert_int(sheet.get_draft().purpose(state)).is_equal(ExpeditionState.Purpose.MILITARY)
	sheet.make_leader(scientist.id)
	assert_int(sheet.get_draft().purpose(state)).is_equal(ExpeditionState.Purpose.SCIENTIFIC)
	assert_str(String(sheet.reason())).is_empty()
	sheet.go()
	assert_int(state.expedition.mode).is_equal(ExpeditionState.Mode.AWAY)
	assert_str(String(state.expedition.leader_id)).is_equal(String(scientist.id))
	assert_array(state.expedition.members).is_equal([soldier.id])
	assert_bool(sheet.visible).is_false()


func test_injured_people_are_not_offered() -> void:
	var state: GameState = _simulation.state
	var hurt: PersonState = Fixture.person_of(state, StartingStaff.ENGINEER)
	InjuryRules.injure(hurt, PersonState.Injury.SERIOUS)
	assert_bool(ExpeditionRules.free_people(state).has(hurt)).is_false()
	_view.get_rail().press(&"team")
	var sheet: MissionSheet = _view.get_mission_sheet()
	assert_object(sheet.find_child("Free_" + String(hurt.id), true, false)).is_null()


func test_refusal_without_wormhole() -> void:
	_view.get_rail().press(&"team")
	_simulation.submit(CloseWormholeCommand.new())
	assert_str(String(_view.get_mission_sheet().reason())).is_not_empty()


func test_sheet_closes_when_the_wormhole_closes() -> void:
	_view.get_rail().press(&"team")
	assert_bool(_view.get_mission_sheet().visible).is_true()
	_simulation.submit(CloseWormholeCommand.new())
	_simulation.advance_tick()
	await get_tree().process_frame
	assert_bool(_view.get_mission_sheet().visible).is_false()


func test_sheet_closes_for_the_alien_panel_and_on_cancel() -> void:
	_view.get_rail().press(&"team")
	_view.open_alien_panel()
	assert_bool(_view.get_mission_sheet().visible).is_false()
	_view.get_alien_panel().close()
	_view.get_rail().press(&"team")
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	_view.get_mission_sheet()._unhandled_input(cancel)
	assert_bool(_view.get_mission_sheet().visible).is_false()


func test_sheet_closes_when_the_station_hides() -> void:
	_view.get_rail().press(&"team")
	_view.hide()
	assert_bool(_view.get_mission_sheet().visible).is_false()
