## Tests for the Expedition history's trip pages (M12-04, TripPages and TripPage): a page opens
## when a team goes through with who went, each field day adds its event and outcome, the
## return closes it with what each member added and the injuries; a lost team's page says so;
## pages survive a save and bad ones are named; v39 saves gain an empty list; the record shows
## the pages and the Drone's flights as one-line entries, newest first.
## Bible: docs/content/location-record.md section 5 (Expedition history)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const DAY: int = TimeMath.TICKS_PER_DAY

var _state: GameState
var _locale: String = ""


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_state = Fixture.state()


func after_test() -> void:
	TranslationServer.set_locale(_locale)


## Sends a soldier-led Survey through the open wormhole with field events on and runs it home.
func _trip() -> Simulation:
	var simulation: Simulation = Fixture.simulation(_state, true)
	ProbeFixture.open(simulation)
	var sent: CommandResult = simulation.submit(
		SendTeamCommand.create(Fixture.team(_state, StartingStaff.SOLDIER))
	)
	assert_bool(sent.is_ok).override_failure_message(str(sent.error_code)).is_true()
	return simulation


func test_a_page_opens_at_departure_and_closes_at_the_return() -> void:
	var simulation: Simulation = _trip()
	assert_int(_state.expeditions.trips.size()).is_equal(1)
	var page: TripPage = _state.expeditions.trips[0]
	assert_bool(page.is_open()).is_true()
	assert_int(page.number).is_equal(_state.expedition.number)
	assert_int(page.purpose).is_equal(ExpeditionState.Purpose.SURVEY)
	assert_int(page.people.size()).is_equal(_state.expedition.member_ids().size())
	assert_str(str(page.people[0]["role"])).is_equal(String(StartingStaff.SOLDIER))
	simulation.submit(CloseWormholeCommand.new())
	Fixture.advance(simulation, _state.expedition.days() * DAY + 1)
	if _state.expedition.mode != ExpeditionState.Mode.IDLE:
		return
	assert_bool(page.is_open()).is_false()
	assert_bool(page.outcome in ["success", "failed"]).is_true()
	assert_int(page.days.size()).is_equal(1)
	assert_bool(page.days[0].has("event_id")).is_true()
	assert_bool(page.added.has(str(page.people[0]["id"]))).is_true()
	assert_int(page.ended_tick).is_greater(page.departed_tick)


func test_close_records_added_and_injuries() -> void:
	Fixture.set_trip(_state, ExpeditionState.Purpose.SURVEY, Fixture.WORLD_ID)
	var plan: ExpeditionState = _state.expedition
	TripPages.open(_state, plan)
	TripPages.add_day(_state, plan, &"", TripPages.QUIET, "")
	var hurt: PersonState = _state.staff.find_person(plan.members[0])
	InjuryRules.injure(hurt, PersonState.Injury.LIGHT)
	TripPages.close(_state, plan, "success", {plan.leader_id: ["climate"]})
	var page: TripPage = _state.expeditions.trips.back()
	assert_str(page.outcome).is_equal("success")
	assert_array(page.added[String(plan.leader_id)]).is_equal(["climate"])
	assert_str(str(page.injuries[String(hurt.id)])).is_equal("light")
	assert_object(TripPages.open_page(_state, plan.number)).is_null()


func test_a_lost_team_closes_its_page_as_lost() -> void:
	Fixture.set_trip(_state, ExpeditionState.Purpose.SURVEY, Fixture.WORLD_ID)
	TripPages.open(_state, _state.expedition)
	_state.expeditions.acting = _state.expedition
	ExpeditionRescue.lose_team(_state, &"window")
	_state.expeditions.acting = null
	var page: TripPage = _state.expeditions.trips.back()
	assert_str(page.outcome).is_equal("lost")
	assert_bool(page.people.is_empty()).is_false()


func test_pages_survive_a_save_and_bad_ones_are_named() -> void:
	Fixture.set_trip(_state, ExpeditionState.Purpose.SALVAGE, Fixture.WORLD_ID)
	TripPages.open(_state, _state.expedition)
	TripPages.add_day(_state, _state.expedition, &"thin_ice", "light", "Dr X")
	TripPages.note_day(_state, _state.expedition, "chance", 35)
	TripPages.add_day(_state, _state.expedition, &"", TripPages.TURNED_BACK, "")
	TripPages.note_day(_state, _state.expedition, "conditions", [KitDef.Condition.TERRAIN])
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state.expeditions.to_dict()))
	assert_array(ExpeditionsState.validate_dict(data)).is_empty()
	var loaded: ExpeditionsState = ExpeditionsState.from_dict(data)
	assert_dict(loaded.trips[0].to_dict()).is_equal(_state.expeditions.trips[0].to_dict())
	var page: Dictionary = data["trips"][0]
	page["outcome"] = "vanished"
	page["injuries"] = {"x": "bruised"}
	assert_int(ExpeditionsState.validate_dict(data).size()).is_equal(2)
	data["trips"] = "none"
	assert_array(ExpeditionsState.validate_dict(data)).is_not_empty()


## The chance a check had is kept with its day, passed or failed (owner, 2026-12-31).
func test_every_check_keeps_its_chance() -> void:
	Fixture.set_trip(_state, ExpeditionState.Purpose.SURVEY, Fixture.WORLD_ID)
	TripPages.open(_state, _state.expedition)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for day: int in 6:
		_state.expedition.trouble = null
		var result: String = ExpeditionFieldDay.resolve(_state, day, rng)
		if result.is_empty():
			ExpeditionFieldDay.land(_state, _state.expedition.trouble)
	var checked: int = 0
	for day: Dictionary in _state.expeditions.trips[0].days:
		if DebriefDayText.has_check(day):
			checked += 1
			assert_int(day["chance"]).is_between(5, 100)
			assert_str(TripPageText.check(day)).contains("%d%% chance" % day["chance"])
	assert_int(checked).is_greater(0)


func test_v39_saves_gain_an_empty_list() -> void:
	var data: Dictionary = {"format_version": 39, "state": {"expeditions": {"teams": []}}}
	var migrated: Dictionary = SaveStepV40.migrate(data)
	assert_array(migrated["state"]["expeditions"]["trips"]).is_empty()
	var original: Dictionary = data["state"]["expeditions"]
	assert_bool(original.has("trips")).is_false()
	assert_dict(SaveStepV40.migrate(migrated)).is_equal(migrated)


func test_the_record_shows_pages_and_drone_lines_newest_first() -> void:
	var world: StringName = Fixture.WORLD_ID
	assert_str(RecordText.history_rows(_state, world)[0].label).is_equal("Nothing yet.")
	_state.clock.tick = 10
	for entry: LogEntry in LogRules.entries_for(&"drone_lost", [world, &"hazard"], _state, 10):
		_state.operations_log.entries.append(entry)
	_state.clock.tick = 20
	Fixture.set_trip(_state, ExpeditionState.Purpose.SURVEY, world)
	TripPages.open(_state, _state.expedition)
	var rows: Array[RecordText.Row] = RecordText.history_rows(_state, world)
	assert_str(rows[0].value).starts_with("T-%d · Survey" % _state.expedition.number)
	assert_str(rows[1].value).contains("(leader, ")
	assert_str(rows.back().value).contains("cause unknown")
	var lines: PackedStringArray = []
	for row: RecordText.Row in rows:
		lines.append(row.value)
	assert_str("\n".join(lines)).contains("None yet")


func test_a_page_keeps_its_place_among_the_worlds_trips_as_the_photo_pose() -> void:
	var world: StringName = Fixture.WORLD_ID
	Fixture.set_trip(_state, ExpeditionState.Purpose.SURVEY, world)
	var first: TripPage = TripPages.open(_state, _state.expedition)
	var second: TripPage = TripPages.open(_state, _state.expedition)
	assert_int(first.photo_pose).is_equal(0)
	assert_int(second.photo_pose).is_equal(1)
	var round_trip: TripPage = TripPage.from_dict(second.to_dict())
	assert_int(round_trip.photo_pose).is_equal(1)


func test_the_photo_pose_is_optional_in_a_save() -> void:
	Fixture.set_trip(_state, ExpeditionState.Purpose.SURVEY, Fixture.WORLD_ID)
	var data: Dictionary = TripPages.open(_state, _state.expedition).to_dict()
	assert_array(TripPage.validate_dict(data)).is_empty()
	data.erase("photo_pose")
	assert_array(TripPage.validate_dict(data)).is_empty()
	assert_int(TripPage.from_dict(data).photo_pose).is_equal(-1)
	assert_bool(TripPage.from_dict(data).has_photos()).is_false()
	data["photo_pose"] = -3
	assert_array(TripPage.validate_dict(data)).is_not_empty()
	data["photo_pose"] = "a"
	assert_array(TripPage.validate_dict(data)).is_not_empty()


## The page and the team's report say which profession a check tested and who rolled (owner,
## 2026-12-24).
func test_a_day_names_what_its_check_tested() -> void:
	var ice: Dictionary = {"event_id": "thin_ice", "outcome": "finding", "roller": "Dr Ana Reis"}
	assert_str(TripPageText.day(ice)).ends_with("(Engineer check: Dr Ana Reis passed)")
	ice["outcome"] = "light"
	assert_str(TripPageText.day(ice)).ends_with("(Engineer check: Dr Ana Reis failed)")
	ice["roller"] = ""
	assert_str(TripPageText.day(ice)).ends_with(
		"(Engineer check: failed with nobody of that profession)"
	)
	ice["roller"] = "Dr Ana Reis"
	ice["untrained"] = true
	assert_str(TripPageText.day(ice)).ends_with(
		"(Engineer check: Dr Ana Reis stepped in untrained and failed)"
	)
	assert_str(TripPageText.day({"event_id": "", "outcome": "quiet"})).is_equal("A quiet day.")


func test_only_a_team_that_came_back_has_photos() -> void:
	Fixture.set_trip(_state, ExpeditionState.Purpose.SURVEY, Fixture.WORLD_ID)
	var page: TripPage = TripPages.open(_state, _state.expedition)
	assert_bool(page.has_photos()).is_false()
	assert_str(TripPageText.photos(page)).is_equal("None yet")
	for outcome: String in ["success", "failed", "early", "rescued"]:
		page.outcome = outcome
		assert_bool(page.has_photos()).is_true()
	assert_str(TripPageText.photos(page)).contains("landmark")
	page.outcome = "lost"
	assert_bool(page.has_photos()).is_false()
