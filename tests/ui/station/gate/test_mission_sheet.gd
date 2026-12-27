## Tests for the mission sheet (M9-02, M9-05): TEAM opens it empty, the first person picked leads
## and sets the purpose, the stamp follows the leader (NO LEADER with nobody), GO sends at once,
## refusals show beside GO, injured people are not offered, weak spots are the hazards nobody
## can roll (the picker and swaps: test_mission_sheet_places.gd), a Salvage offers its targets
## and Search, the long stay needs Field camp, Expedition training gives a fifth place, and the
## Hazards stars and Will study follow the pick (M10-05, M18-06).
## Bible: docs/content/m9-expeditions-first.md sections 2 and 3; m18-simple-record.md section 6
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
	assert_int(sheet.get_draft().purpose(state)).is_equal(ExpeditionState.Purpose.SURVEY)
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
	sheet.open_picker(0)
	assert_object(sheet.find_child("Pick_" + String(hurt.id), true, false)).is_null()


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


func _sheet_with_team() -> MissionSheet:
	_view.get_rail().press(&"team")
	return _view.get_mission_sheet()


func _id(role: StringName) -> StringName:
	return Fixture.person_of(_simulation.state, role).id


func test_stamp_follows_the_leader() -> void:
	var sheet: MissionSheet = _sheet_with_team()
	assert_int(sheet.get_purpose()).is_equal(ExpeditionState.Purpose.NONE)
	var expected: Dictionary[StringName, int] = {
		StartingStaff.SOLDIER: ExpeditionState.Purpose.SURVEY,
		StartingStaff.SCIENTIST: ExpeditionState.Purpose.SCIENTIFIC,
		StartingStaff.ENGINEER: ExpeditionState.Purpose.SALVAGE,
		StartingStaff.ANALYST: ExpeditionState.Purpose.ARCHAEOLOGICAL,
	}
	for role: StringName in expected:
		sheet.pick(_id(role))
		assert_int(sheet.get_purpose()).is_equal(expected[role])
		sheet.pick(_id(role))
	assert_int(sheet.get_purpose()).is_equal(ExpeditionState.Purpose.NONE)
	assert_str(PurposeLook.stamp_key(ExpeditionState.Purpose.NONE)).is_equal(
		"STATION_MISSION_KEY_NONE"
	)


func test_removing_the_leader_promotes_the_next() -> void:
	var sheet: MissionSheet = _sheet_with_team()
	sheet.pick(_id(StartingStaff.SOLDIER))
	sheet.pick(_id(StartingStaff.ANALYST))
	sheet.pick(_id(StartingStaff.SOLDIER))
	assert_int(sheet.get_purpose()).is_equal(ExpeditionState.Purpose.ARCHAEOLOGICAL)
	assert_array(sheet.get_draft().people).is_equal([_id(StartingStaff.ANALYST)])


## The weak spots are the hazards nobody on the team can roll: a lone soldier lacks a medic.
func test_weak_spots_are_the_uncovered_hazards() -> void:
	var sheet: MissionSheet = _sheet_with_team()
	sheet.pick(_id(StartingStaff.SOLDIER))
	var uncovered: int = 0
	for row: TeamStars.Row in sheet.get_stars().get_rows():
		uncovered += 1 if not row.is_passive() and row.roller_id.is_empty() else 0
	assert_int(sheet.get_weak_lines().size()).is_equal(uncovered)
	assert_str("\n".join(sheet.get_weak_lines())).contains("medic")


func test_stars_follow_the_pick_and_light_the_leader_rows() -> void:
	var sheet: MissionSheet = _sheet_with_team()
	var stars: TeamStarsPanel = sheet.get_stars()
	assert_float(stars.get_rows()[0].stars).is_equal(0.0)
	sheet.pick(_id(StartingStaff.ENGINEER))
	sheet.pick(_id(StartingStaff.SOLDIER))
	var rows: Array[TeamStars.Row] = stars.get_rows()
	var engineer: PersonState = _simulation.state.staff.find_person(_id(StartingStaff.ENGINEER))
	assert_float(rows[0].stars).is_equal(float(engineer.skill))
	assert_bool(rows[0].is_purpose).is_true()
	assert_bool(rows[3].is_purpose).is_true()
	assert_bool(rows[2].is_purpose).is_false()
	assert_float(rows[2].stars).is_greater(0.0)
	sheet.make_leader(_id(StartingStaff.SOLDIER))
	assert_bool(stars.get_rows()[2].is_purpose).is_true()
	assert_str(stars.help_text(rows[0], engineer.name)).contains(engineer.name)
	var study: WillStudyRow = sheet.get_will_study()
	assert_bool(study.get_studied().has(StudySubjects.Subject.THREATS)).is_true()
	assert_bool(study.get_studied().has(StudySubjects.Subject.TERRAIN)).is_true()
	assert_bool(study.get_studied().has(StudySubjects.Subject.HYDROLOGY)).is_false()
	var terrain: StudyIcon = study.get_icons()[StudySubjects.Subject.TERRAIN]
	assert_bool(terrain.is_lit).is_true()
	assert_bool(terrain.is_new).is_true()


func test_salvage_offers_search_and_targets() -> void:
	var state: GameState = _simulation.state
	WorldProgress.raise_target(
		state, Fixture.WORLD_ID, Fixture.ANCHOR_ID, TargetStates.State.RECOVERABLE
	)
	var sheet: MissionSheet = _sheet_with_team()
	sheet.pick(_id(StartingStaff.ENGINEER))
	var lines: Array[SalvageTargetLine] = _targets_of(sheet).get_lines()
	assert_int(lines.size()).is_equal(2)
	assert_str(lines[0].shown_name()).is_equal("Search for a target")
	assert_bool(lines[0].is_chosen).is_true()
	assert_str(String(lines[1].name_key)).is_equal("TARGET_ANCHOR")
	lines[1].pressed.emit()
	assert_str(String(sheet.get_draft().target_id)).is_equal(String(Fixture.ANCHOR_ID))
	assert_bool(_targets_of(sheet).get_lines()[1].is_chosen).is_true()
	assert_str(String(sheet.reason())).is_empty()
	sheet.go()
	assert_str(String(state.expedition.target_id)).is_equal(String(Fixture.ANCHOR_ID))


func _targets_of(sheet: MissionSheet) -> SalvageTargetRow:
	return sheet.find_child("SalvageTargets", true, false) as SalvageTargetRow


## Every target name fits its line in both languages.
func test_target_names_fit_their_line() -> void:
	var locale: String = TranslationServer.get_locale()
	for language: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(language)
		for def: WorldDef in Registry.get_all_of(WorldDef):
			for target: WorldTargetDef in def.targets:
				var line: SalvageTargetLine = auto_free(SalvageTargetLine.new())
				line.name_key = target.name_key
				line.size = SalvageTargetLine.SIZE
				var room: float = SalvageTargetLine.SIZE.x - SalvageTargetLine.TEXT_X
				var style := RefText.make(RefText.LABEL, line.font_size(), Color.BLACK, 0.3)
				assert_float(style.width(line.shown_name())).is_less(room)
	TranslationServer.set_locale(locale)


func test_training_adds_a_place() -> void:
	var state: GameState = _simulation.state
	var sheet: MissionSheet = _sheet_with_team()
	state.flags[OfficePerks.TEAMS_OF_FIVE] = true
	sheet.pick(_id(StartingStaff.SCIENTIST))
	assert_object(sheet.find_child("Face_4", true, false)).is_not_null()
	assert_object(sheet.find_child("LongStay", true, false)).is_null()
	sheet.go()
	assert_int(state.expedition.days()).is_equal(2)


func _cold_world() -> WorldFacts:
	var facts: WorldFacts = _simulation.state.galaxy.get_world(Fixture.WORLD_ID).authored_facts
	facts.temperature_coldest_c = -80
	return facts


func _know_cold() -> void:
	var change := WorldProgress.FactChange.create(
		Fixture.WORLD_ID,
		WorldReport.Fact.TEMPERATURE_EXTREMES,
		WorldReport.Confidence.GOOD,
		&"test"
	)
	WorldProgress.raise_fact(_simulation.state, change)


func test_loadout_slip_hides_with_no_known_condition() -> void:
	_cold_world()
	_view.get_rail().press(&"team")
	assert_bool(_view.get_mission_sheet().get_loadout().visible).is_false()


func test_loadout_slip_lists_known_conditions_and_the_missing_kit() -> void:
	_cold_world()
	_know_cold()
	_view.get_rail().press(&"team")
	var slip: LoadoutPanel = _view.get_mission_sheet().get_loadout()
	assert_bool(slip.visible).is_true()
	assert_int(slip.get_lines().size()).is_equal(1)
	assert_str(slip.needs_text(slip.get_lines()[0])).contains("Arctic habitat")


func test_go_warns_once_of_an_extreme_condition_then_sends() -> void:
	_cold_world()
	_know_cold()
	_view.get_rail().press(&"team")
	var sheet: MissionSheet = _view.get_mission_sheet()
	sheet.pick(Fixture.person_of(_simulation.state, StartingStaff.SCIENTIST).id)
	sheet.go()
	assert_bool(sheet.visible).is_true()
	assert_int(_simulation.state.expedition.mode).is_equal(ExpeditionState.Mode.IDLE)
	var warning: Label = sheet.get_loadout().find_child("Warning", true, false) as Label
	assert_bool(warning.visible).is_true()
	sheet.go()
	assert_int(_simulation.state.expedition.mode).is_equal(ExpeditionState.Mode.AWAY)


func test_go_does_not_warn_of_a_condition_the_record_does_not_show() -> void:
	_cold_world()
	_view.get_rail().press(&"team")
	var sheet: MissionSheet = _view.get_mission_sheet()
	sheet.pick(Fixture.person_of(_simulation.state, StartingStaff.SCIENTIST).id)
	sheet.go()
	assert_int(_simulation.state.expedition.mode).is_equal(ExpeditionState.Mode.AWAY)


## Owner playtest 2026-12-27: someone at work can be picked; the first GO says who leaves which
## room, the second sends them and frees the post.
func test_go_warns_that_people_leave_their_posts() -> void:
	var state: GameState = _simulation.state
	var worker: PersonState = Fixture.person_of(state, StartingStaff.SCIENTIST)
	var room: RoomState = WalkRules.first_room(state, &"room_control")
	worker.room_id = room.id
	_view.get_rail().press(&"team")
	var sheet: MissionSheet = _view.get_mission_sheet()
	sheet.open_picker(0)
	var row: Button = sheet.find_child("Pick_" + String(worker.id), true, false) as Button
	assert_bool(row.disabled).is_false()
	sheet.pick(worker.id)
	var slip: LeavePostsSlip = sheet.find_child("LeavePosts", true, false) as LeavePostsSlip
	assert_bool(slip.visible).is_false()
	sheet.go()
	assert_bool(slip.visible).is_true()
	assert_str(slip.get_text()).contains(worker.name).contains(PersonnelText.room_name(state, room))
	assert_str(String(worker.room_id)).is_equal(String(room.id))
	sheet.go()
	assert_int(state.expedition.mode).is_equal(ExpeditionState.Mode.AWAY)
	assert_bool(worker.is_assigned()).is_false()
