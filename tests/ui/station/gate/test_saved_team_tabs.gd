## Tests for the saved-team tabs and the SAVE TEAM key on the mission sheet (card #587): the sheet
## opens empty with its tabs, a save then a load gives the same team and keeps the target and the
## long stay, a leader who is not free hands the lead on and the left-out line says why, a team
## with nobody free cannot load, UPDATE TEAM and the five-team limit, the two-press forget, the
## order sheet, and the gamepad X key.
## Bible: docs/content/m9-expeditions-first.md section 10
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null
var _sheet: MissionSheet = null


func before_test() -> void:
	var game: GameState = Fixture.state()
	game.research.kits.append_array([ConditionRules.ARCTIC_HABITAT, ConditionRules.DESERT_GEAR])
	_simulation = Fixture.simulation(game)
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
	_view.get_rail().press(&"team")
	_sheet = _view.get_mission_sheet()


func after_test() -> void:
	SimClock.stop()
	_holder.free()


func _tabs() -> SavedTeamTabs:
	return _sheet.find_child("SavedTeams", true, false) as SavedTeamTabs


func _key() -> SavedTeamKey:
	return _sheet.find_child("SaveTeam", true, false) as SavedTeamKey


## Picks the Fixture team (leader first), taps a kit (no condition is known, so the team packs
## none), and presses SAVE TEAM.
func _pick_and_save(leader_role: StringName = StartingStaff.SCIENTIST) -> TeamPick:
	var pick: TeamPick = Fixture.team(_simulation.state, leader_role)
	for person_id: StringName in pick.ids():
		_sheet.pick(person_id)
	_sheet.toggle_kit(ConditionRules.ARCTIC_HABITAT)
	_key().get_key().pressed.emit()
	return pick


func _reopen() -> void:
	_sheet.close()
	_sheet.open_for(Fixture.WORLD_ID)


func test_the_sheet_opens_empty_and_a_tab_never_loads_by_itself() -> void:
	_pick_and_save()
	_reopen()
	assert_int(_tabs().get_tabs().size()).is_equal(1)
	assert_array(_sheet.get_draft().people).is_empty()
	assert_array(_sheet.get_draft().loadout).is_empty()
	assert_bool(_key().get_key().disabled).is_true()


func test_save_then_load_gives_the_same_team_and_keeps_target_and_stay() -> void:
	var pick: TeamPick = _pick_and_save()
	assert_str(_key().get_key().label).is_equal("SAVED_TEAM_SAVED")
	_reopen()
	_sheet.choose_target(&"some_target")
	_sheet.get_draft().long_stay = true
	_tabs().get_tabs()[0].pressed.emit()
	var draft: ExpeditionPlanDraft = _sheet.get_draft()
	assert_array(draft.people).is_equal(pick.ids())
	assert_array(draft.loadout).is_empty()
	assert_str(String(draft.target_id)).is_equal("some_target")
	assert_bool(draft.long_stay).is_true()
	assert_bool(_tabs().get_tabs()[0].matches).is_true()
	assert_str(_key().get_line()).is_empty()


func test_leader_not_free_hands_the_lead_on_and_the_line_says_why() -> void:
	var pick: TeamPick = _pick_and_save()
	var leader: PersonState = _simulation.state.staff.find_person(pick.leader_id)
	InjuryRules.injure(leader, PersonState.Injury.SERIOUS)
	_reopen()
	_tabs().get_tabs()[0].pressed.emit()
	assert_str(String(_sheet.get_draft().leader_id())).is_equal(String(pick.member_ids[0]))
	var line: String = _key().get_line()
	assert_str(line).contains("Left out:")
	assert_str(line).contains(SavedTeamTabs.surname(leader))
	assert_str(line).contains("injured")
	_sheet.pick(pick.member_ids[0])
	assert_str(_key().get_line()).is_empty()


func test_a_member_on_another_team_shows_on_team_n_and_nobody_free_cannot_load() -> void:
	var state: GameState = _simulation.state
	var pick: TeamPick = _pick_and_save()
	_sheet.close()
	var send: CommandResult = _simulation.submit(SendTeamCommand.create(Fixture.team(state)))
	assert_bool(send.is_ok).is_true()
	_sheet.open_for(Fixture.WORLD_ID)
	var tab: SavedTeamTabs.Tab = _tabs().get_tabs()[0]
	assert_int(tab.free).is_equal(0)
	assert_bool(tab.can_load()).is_false()
	assert_str(SavedTeamTabs.card_text(state, SavedTeamRules.find(state, pick.leader_id))).contains(
		"on Team"
	)
	tab.pressed.emit()
	assert_array(_sheet.get_draft().people).is_empty()


func test_update_team_replaces_in_place_and_the_sixth_leader_is_refused() -> void:
	var pick: TeamPick = _pick_and_save()
	_sheet.pick(pick.member_ids[0])
	assert_str(_key().get_key().label).is_equal("SAVED_TEAM_UPDATE")
	_key().get_key().pressed.emit()
	var saved: SavedTeam = _simulation.state.staff.saved_teams[0]
	assert_bool(pick.member_ids[0] in saved.member_ids).is_false()
	assert_int(_simulation.state.staff.saved_teams.size()).is_equal(1)
	var others: Array[PersonState] = []
	for person: PersonState in _simulation.state.staff.people:
		if person.id != pick.leader_id:
			others.append(person)
	for index: int in SavedTeamRules.MAX_SAVED - 1:
		_simulation.submit(SaveTeamCommand.create(TeamPick.create(others[index].id)))
	_reopen()
	_sheet.pick(others[SavedTeamRules.MAX_SAVED].id)
	assert_int(_simulation.state.staff.saved_teams.size()).is_equal(SavedTeamRules.MAX_SAVED)
	assert_bool(_key().get_key().disabled).is_true()
	assert_str(_key().get_key().get_node("HoverCard").get("_label").text).is_equal(
		"SAVED_TEAM_FULL"
	)


func test_forget_takes_two_presses_and_anything_else_cancels() -> void:
	var pick: TeamPick = _pick_and_save()
	_reopen()
	var tab: SavedTeamTabs.Tab = _tabs().get_tabs()[0]
	var cross: Button = tab.get_node("Cross")
	cross.pressed.emit()
	assert_bool(tab.confirming).is_true()
	tab.pressed.emit()
	assert_bool(tab.confirming).is_false()
	assert_int(_simulation.state.staff.saved_teams.size()).is_equal(1)
	assert_array(_sheet.get_draft().people).is_empty()
	cross.pressed.emit()
	cross.pressed.emit()
	assert_array(_simulation.state.staff.saved_teams).is_empty()
	assert_array(_tabs().get_tabs()).is_empty()
	assert_str(String(pick.leader_id)).is_not_empty()


func test_a_first_forget_press_times_out() -> void:
	_pick_and_save()
	_reopen()
	var tab: SavedTeamTabs.Tab = _tabs().get_tabs()[0]
	tab.request_forget()
	tab._timer.timeout.emit()
	assert_bool(tab.confirming).is_false()


func test_gamepad_x_forgets_in_two_presses() -> void:
	_pick_and_save()
	_reopen()
	var tab: SavedTeamTabs.Tab = _tabs().get_tabs()[0]
	tab.grab_focus()
	var x: InputEventJoypadButton = InputEventJoypadButton.new()
	x.button_index = JOY_BUTTON_X
	x.pressed = true
	_tabs()._unhandled_input(x)
	assert_bool(tab.confirming).is_true()
	_tabs()._unhandled_input(x)
	assert_array(_simulation.state.staff.saved_teams).is_empty()


func test_the_order_sheet_loads_the_same_way_and_a_busy_person_still_fails() -> void:
	var pick: TeamPick = _pick_and_save()
	_sheet.close()
	var address: GateAddress = GateAddress.create([0, 1, 2, 3, 4, 5, 6], 7)
	_sheet.open_for(Fixture.WORLD_ID, address)
	assert_bool(_sheet.is_order()).is_true()
	_tabs().get_tabs()[0].pressed.emit()
	assert_array(_sheet.get_draft().people).is_equal(pick.ids())
	var hurt: PersonState = _simulation.state.staff.find_person(pick.member_ids[0])
	InjuryRules.injure(hurt, PersonState.Injury.SERIOUS)
	assert_str(String(_sheet.get_draft().error(_simulation.state))).is_equal(
		ExpeditionRules.MEMBER_INJURED
	)
	assert_str(String(_sheet.reason())).is_not_empty()
