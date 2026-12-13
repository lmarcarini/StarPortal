## Tests for saved teams (card #587): SavedTeamRules (save errors, find, load, free count,
## equality), SaveTeamCommand and ForgetTeamCommand, StaffState saving (optional key, validation,
## round trip) and remove_person stripping saved teams.
## Bible: docs/content/m9-expeditions-first.md section 10
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

var _state: GameState = null
var _simulation: Simulation = null


func before_test() -> void:
	_state = Fixture.state()
	_state.research.kits.append_array([ConditionRules.ARCTIC_HABITAT, ConditionRules.DESERT_GEAR])
	_simulation = Fixture.simulation(_state)


func _save(pick: TeamPick) -> CommandResult:
	return _simulation.submit(SaveTeamCommand.create(pick))


func _pick(leader_role: StringName = StartingStaff.SCIENTIST) -> TeamPick:
	var pick: TeamPick = Fixture.team(_state, leader_role)
	pick.loadout = [ConditionRules.ARCTIC_HABITAT]
	return pick


func test_save_keeps_people_and_kits_but_not_target_or_stay() -> void:
	var pick: TeamPick = _pick()
	pick.target_id = &"anything"
	pick.long_stay = true
	assert_bool(_save(pick).is_ok).is_true()
	var saved: SavedTeam = SavedTeamRules.find(_state, pick.leader_id)
	assert_array(saved.ids()).is_equal(pick.ids())
	assert_array(saved.loadout).is_equal([ConditionRules.ARCTIC_HABITAT])
	assert_dict(saved.to_dict()).contains_keys(["leader_id", "member_ids", "loadout"])
	assert_dict(saved.to_dict()).not_contains_keys(["target_id", "long_stay"])


func test_save_refusals() -> void:
	var nobody: CommandResult = _save(TeamPick.create(&""))
	assert_str(String(nobody.error_code)).is_equal("no_leader")
	var stranger: CommandResult = _save(TeamPick.create(&"person_999"))
	assert_str(String(stranger.error_code)).is_equal(String(StaffRules.UNKNOWN_PERSON))
	var pick: TeamPick = _pick()
	pick.loadout = [&"not_a_kit"]
	assert_str(String(_save(pick).error_code)).is_equal(String(LoadoutRules.KIT_NOT_DEVELOPED))


func test_saving_does_not_need_the_people_free() -> void:
	var pick: TeamPick = _pick()
	InjuryRules.injure(_state.staff.find_person(pick.leader_id), PersonState.Injury.SERIOUS)
	assert_bool(_save(pick).is_ok).is_true()


func test_one_team_per_leader_updates_in_place() -> void:
	var first: TeamPick = _pick(StartingStaff.SCIENTIST)
	var second: TeamPick = _pick(StartingStaff.ENGINEER)
	_save(first)
	_save(second)
	first.member_ids = []
	first.loadout = []
	assert_bool(_save(first).is_ok).is_true()
	assert_int(_state.staff.saved_teams.size()).is_equal(2)
	assert_str(String(_state.staff.saved_teams[0].leader_id)).is_equal(String(first.leader_id))
	assert_array(_state.staff.saved_teams[0].member_ids).is_empty()
	assert_bool(SavedTeamRules.would_update(_state, _pick(StartingStaff.SCIENTIST))).is_true()


func test_a_sixth_leader_is_refused_but_a_fifth_update_is_not() -> void:
	var ids: Array[StringName] = []
	for person: PersonState in _state.staff.people:
		ids.append(person.id)
	for index: int in SavedTeamRules.MAX_SAVED:
		assert_bool(_save(TeamPick.create(ids[index])).is_ok).is_true()
	var sixth: CommandResult = _save(TeamPick.create(ids[SavedTeamRules.MAX_SAVED]))
	assert_str(String(sixth.error_code)).is_equal("saved_teams_full")
	assert_bool(_save(TeamPick.create(ids[0], [ids[5]])).is_ok).is_true()


func test_forget() -> void:
	var pick: TeamPick = _pick()
	_save(pick)
	assert_bool(_simulation.submit(ForgetTeamCommand.create(pick.leader_id)).is_ok).is_true()
	assert_array(_state.staff.saved_teams).is_empty()
	var again: CommandResult = _simulation.submit(ForgetTeamCommand.create(pick.leader_id))
	assert_str(String(again.error_code)).is_equal("no_saved_team")


func test_load_gives_the_free_people_in_saved_order_and_the_kits() -> void:
	var pick: TeamPick = _pick()
	_save(pick)
	var loaded: SavedTeamRules.Loaded = SavedTeamRules.load_team(
		_state, SavedTeamRules.find(_state, pick.leader_id)
	)
	assert_array(loaded.people).is_equal(pick.ids())
	assert_array(loaded.loadout).is_equal(pick.loadout)
	assert_array(loaded.left_out).is_empty()


func test_load_leaves_out_the_injured_and_those_on_another_team() -> void:
	var pick: TeamPick = _pick()
	_save(pick)
	var saved: SavedTeam = SavedTeamRules.find(_state, pick.leader_id)
	InjuryRules.injure(_state.staff.find_person(pick.leader_id), PersonState.Injury.SERIOUS)
	var out: StringName = pick.member_ids[0]
	ProbeFixture.open(_simulation)
	assert_bool(_simulation.submit(SendTeamCommand.create(TeamPick.create(out))).is_ok).is_true()
	var loaded: SavedTeamRules.Loaded = SavedTeamRules.load_team(_state, saved)
	assert_array(loaded.left_out).is_equal([pick.leader_id, out])
	assert_str(String(loaded.reasons[pick.leader_id])).is_equal(ExpeditionRules.MEMBER_INJURED)
	assert_str(String(loaded.reasons[out])).is_equal(String(StaffRules.ON_EXPEDITION))
	assert_str(String(loaded.people[0])).is_equal(String(pick.member_ids[1]))
	assert_int(SavedTeamRules.free_count(_state, saved)).is_equal(pick.ids().size() - 2)
	assert_int(SavedTeamRules.team_number_of(_state, out)).is_greater(0)


func test_load_cuts_to_the_team_size_and_the_kit_limit() -> void:
	var pick: TeamPick = _pick()
	pick.loadout = [ConditionRules.ARCTIC_HABITAT, ConditionRules.DESERT_GEAR]
	_save(pick)
	var saved: SavedTeam = SavedTeamRules.find(_state, pick.leader_id)
	saved.member_ids = [&"person_1", &"person_2", &"person_3", &"person_4", &"person_5"]
	saved.loadout = [ConditionRules.ARCTIC_HABITAT, ConditionRules.DESERT_GEAR, &"x"]
	var loaded: SavedTeamRules.Loaded = SavedTeamRules.load_team(_state, saved)
	assert_int(loaded.people.size()).is_less_equal(OfficePerks.team_size(_state))
	assert_int(loaded.loadout.size()).is_equal(2)


## Kits are left out: a team packs them for each destination (noise audit).
func test_equals_ignores_order_of_members_and_kits() -> void:
	var pick: TeamPick = _pick()
	var saved: SavedTeam = SavedTeam.of_pick(pick)
	var same: TeamPick = pick.duplicate()
	same.member_ids.reverse()
	assert_bool(SavedTeamRules.equals(saved, same)).is_true()
	same.loadout = []
	assert_bool(SavedTeamRules.equals(saved, same)).is_true()
	same.member_ids = []
	assert_bool(SavedTeamRules.equals(saved, same)).is_false()


func test_staff_round_trip_and_optional_key() -> void:
	assert_bool(_state.staff.to_dict().has("saved_teams")).is_false()
	_save(_pick())
	var data: Dictionary = _state.staff.to_dict()
	assert_array(StaffState.validate_dict(data)).is_empty()
	var back: StaffState = StaffState.from_dict(data)
	assert_dict(back.saved_teams[0].to_dict()).is_equal(_state.staff.saved_teams[0].to_dict())
	data.erase("saved_teams")
	assert_array(StaffState.validate_dict(data)).is_empty()
	assert_array(StaffState.from_dict(data).saved_teams).is_empty()


func test_validate_rejects_malformed_saved_teams() -> void:
	var data: Dictionary = _state.staff.to_dict()
	data["saved_teams"] = [{"leader_id": "", "member_ids": [1], "loadout": "x"}]
	assert_int(StaffState.validate_dict(data).size()).is_equal(3)
	data["saved_teams"] = "nope"
	assert_array(StaffState.validate_dict(data)).is_not_empty()
	var good: Dictionary = {"leader_id": "person_1", "member_ids": [], "loadout": []}
	data["saved_teams"] = [good, good]
	assert_str("; ".join(StaffState.validate_dict(data))).contains("leads another")


func test_remove_person_strips_members_and_forgets_a_led_team() -> void:
	var pick: TeamPick = _pick()
	_save(pick)
	_save(TeamPick.create(pick.member_ids[0], [pick.leader_id]))
	_state.staff.remove_person(pick.member_ids[1])
	assert_array(_state.staff.saved_teams[0].member_ids).not_contains([pick.member_ids[1]])
	_state.staff.remove_person(pick.leader_id)
	assert_int(_state.staff.saved_teams.size()).is_equal(1)
	assert_array(_state.staff.saved_teams[0].member_ids).is_empty()
	_state.staff.remove_person(pick.member_ids[0])
	assert_array(_state.staff.saved_teams).is_empty()
