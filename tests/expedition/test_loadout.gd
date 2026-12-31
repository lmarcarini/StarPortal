## Tests for the loadout (M13-02): the kit limit and its hook, kits that must be developed, the
## pick carrying its kits (optional when saved), Beyond refusing the team, Harsh without its kit
## making its category's checks 1 harder, and an Extreme condition without its kit sending the
## team home at once, unhurt, with the condition confirmed in the record.
## Bible: docs/content/act1-locations.md section 3 (the loadout)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

var _state: GameState


func before_test() -> void:
	_state = Fixture.state()


func _facts() -> WorldFacts:
	return _state.galaxy.get_world(Fixture.WORLD_ID).authored_facts


func _develop(kits: Array[StringName]) -> void:
	for kit: StringName in kits:
		_state.research.kits.append(kit)


func _send(loadout: Array[StringName] = []) -> Simulation:
	var simulation: Simulation = Fixture.simulation(_state)
	ProbeFixture.open(simulation)
	var pick: TeamPick = Fixture.team(_state)
	pick.loadout = loadout
	var result: CommandResult = simulation.submit(SendTeamCommand.create(pick))
	assert_str(String(result.error_code)).is_empty()
	return simulation


func test_two_kits_and_a_hook_for_three() -> void:
	assert_int(LoadoutRules.max_kits(_state)).is_equal(2)
	_state.flags[LoadoutRules.EXTRA_KIT_FLAG] = true
	assert_int(LoadoutRules.max_kits(_state)).is_equal(3)


func test_kits_must_be_developed_distinct_and_within_the_limit() -> void:
	var cold: Array[StringName] = [ConditionRules.COLD_WEATHER_GEAR]
	assert_str(String(LoadoutRules.error(_state, cold))).is_equal("kit_not_developed")
	_develop(
		[ConditionRules.COLD_WEATHER_GEAR, ConditionRules.DESERT_GEAR, ConditionRules.REBREATHERS]
	)
	assert_str(String(LoadoutRules.error(_state, cold))).is_empty()
	var twice: Array[StringName] = [
		ConditionRules.COLD_WEATHER_GEAR, ConditionRules.COLD_WEATHER_GEAR
	]
	assert_str(String(LoadoutRules.error(_state, twice))).is_equal("duplicate_kit")
	var three: Array[StringName] = [
		ConditionRules.COLD_WEATHER_GEAR, ConditionRules.DESERT_GEAR, ConditionRules.REBREATHERS
	]
	assert_str(String(LoadoutRules.error(_state, three))).is_equal("too_many_kits")
	_state.flags[LoadoutRules.EXTRA_KIT_FLAG] = true
	assert_str(String(LoadoutRules.error(_state, three))).is_empty()


func test_the_pick_saves_its_kits_only_when_it_has_some() -> void:
	var pick: TeamPick = TeamPick.create(&"a", [&"b"])
	assert_bool(pick.to_dict().has("loadout")).is_false()
	pick.loadout = [ConditionRules.DOSIMETRY]
	var read: TeamPick = TeamPick.from_dict(pick.to_dict()).value
	assert_array(read.loadout).is_equal([ConditionRules.DOSIMETRY])
	assert_array(pick.duplicate().loadout).is_equal([ConditionRules.DOSIMETRY])
	assert_array(TeamPick.from_dict({"leader_id": "a"}).value.loadout).is_empty()


func test_the_kits_go_on_the_expedition_and_clear_with_it() -> void:
	_develop([ConditionRules.COLD_WEATHER_GEAR])
	_send([ConditionRules.COLD_WEATHER_GEAR])
	assert_array(_state.expedition.loadout).is_equal([ConditionRules.COLD_WEATHER_GEAR])
	var data: Dictionary = _state.expedition.to_dict()
	assert_array(ExpeditionState.from_dict(data).loadout).is_equal(
		[ConditionRules.COLD_WEATHER_GEAR]
	)
	_state.expedition.clear()
	assert_array(_state.expedition.loadout).is_empty()


func test_an_undeveloped_kit_is_refused_on_send() -> void:
	var simulation: Simulation = Fixture.simulation(_state)
	ProbeFixture.open(simulation)
	var pick: TeamPick = Fixture.team(_state)
	pick.loadout = [ConditionRules.COLD_WEATHER_GEAR]
	var result: CommandResult = simulation.submit(SendTeamCommand.create(pick))
	assert_str(String(result.error_code)).is_equal("kit_not_developed")


func test_beyond_refuses_the_team_known_or_not() -> void:
	_facts().ring_site = WorldDef.RingSite.SEABED
	var simulation: Simulation = Fixture.simulation(_state)
	ProbeFixture.open(simulation)
	var result: CommandResult = simulation.submit(SendTeamCommand.create(Fixture.team(_state)))
	assert_str(String(result.error_code)).is_equal("beyond_any_team")
	var draft: ExpeditionPlanDraft = ExpeditionPlanDraft.for_world(Fixture.WORLD_ID)
	draft.people = Fixture.team(_state).ids()
	assert_str(String(draft.error(_state))).is_equal("beyond_any_team")


func test_harsh_without_its_kit_adds_one_to_its_category_only() -> void:
	_facts().temperature_coldest_c = -30
	var none: Array[StringName] = []
	var env := ThreatRules.Category.ENVIRONMENTAL
	assert_int(LoadoutRules.harsh_penalty(_state, _facts(), none, env)).is_equal(1)
	(
		assert_int(LoadoutRules.harsh_penalty(_state, _facts(), none, ThreatRules.Category.HOSTILE))
		. is_equal(0)
	)
	var kit: Array[StringName] = [ConditionRules.COLD_WEATHER_GEAR]
	assert_int(LoadoutRules.harsh_penalty(_state, _facts(), kit, env)).is_equal(0)
	_state.expedition.loadout = none
	var in_env: Array[FieldEventDef] = []
	in_env.assign(
		FieldEvents.all().filter(func(e: FieldEventDef) -> bool: return e.category == env)
	)
	var def: FieldEventDef = in_env[0]
	var plain: int = FieldCheck.difficulty(def, _facts())
	assert_int(ExpeditionFieldDay.difficulty(_state, _state.expedition, def, _facts())).is_equal(
		plain + 1
	)
	_state.expedition.loadout = kit
	assert_int(ExpeditionFieldDay.difficulty(_state, _state.expedition, def, _facts())).is_equal(
		plain
	)


func test_an_extreme_kit_leaves_harsh_and_a_harsh_kit_none() -> void:
	_facts().temperature_coldest_c = -80
	var arctic: Array[StringName] = [ConditionRules.ARCTIC_HABITAT]
	var env := ThreatRules.Category.ENVIRONMENTAL
	assert_int(LoadoutRules.harsh_penalty(_state, _facts(), arctic, env)).is_equal(1)
	assert_array(LoadoutRules.turned_back_by(_facts(), arctic)).is_empty()
	var cold: Array[StringName] = [ConditionRules.COLD_WEATHER_GEAR]
	assert_array(LoadoutRules.turned_back_by(_facts(), cold)).is_equal([KitDef.Condition.COLD])


func test_with_the_gear_rack_an_extreme_kit_leaves_no_difficulty() -> void:
	_facts().temperature_coldest_c = -80
	var rack: ResearchDef = Registry.get_def(&"gear_rack") as ResearchDef
	StoryRules.apply_all(_state, rack.effects, rack.id)
	assert_int(LoadoutRules.max_kits(_state)).is_equal(3)
	var arctic: Array[StringName] = [ConditionRules.ARCTIC_HABITAT]
	var env := ThreatRules.Category.ENVIRONMENTAL
	assert_int(LoadoutRules.harsh_penalty(_state, _facts(), arctic, env)).is_equal(0)
	_facts().temperature_coldest_c = -30
	assert_int(LoadoutRules.harsh_penalty(_state, _facts(), [], env)).is_equal(1)


func test_an_extreme_world_sends_the_team_home_at_once_and_confirms_it() -> void:
	_facts().temperature_coldest_c = -80
	var simulation: Simulation = _send()
	assert_int(_state.expedition.mode).is_equal(ExpeditionState.Mode.AWAY)
	var names: Array[String] = ExpeditionSystem.team_names(_state)
	Fixture.advance(simulation, 3)
	assert_int(_state.expedition.mode).is_equal(ExpeditionState.Mode.IDLE)
	var report: WorldReport = _state.worlds.reports[Fixture.WORLD_ID]
	var fact := WorldReport.Fact.TEMPERATURE_EXTREMES
	assert_int(report.confidence_of(fact)).is_equal(WorldReport.Confidence.GOOD)
	for person: PersonState in _state.staff.people:
		assert_bool(person.is_injured()).is_false()
	var page: TripPage = _state.expeditions.trips[-1]
	assert_str(page.outcome).is_equal("early")
	assert_str(page.days[0]["outcome"]).is_equal(TripPages.TURNED_BACK)
	assert_int(names.size()).is_greater(0)


func test_the_right_kit_keeps_the_team_out() -> void:
	_facts().temperature_coldest_c = -80
	_develop([ConditionRules.ARCTIC_HABITAT])
	var simulation: Simulation = _send([ConditionRules.ARCTIC_HABITAT])
	Fixture.advance(simulation, 3)
	assert_int(_state.expedition.mode).is_equal(ExpeditionState.Mode.AWAY)


func test_lines_show_only_what_the_record_knows() -> void:
	_facts().temperature_coldest_c = -80
	var none: Array[StringName] = []
	assert_array(LoadoutRules.lines(_state, Fixture.WORLD_ID, none, true)).is_empty()
	assert_int(LoadoutRules.lines(_state, Fixture.WORLD_ID, none).size()).is_equal(1)
	var change := WorldProgress.FactChange.create(
		Fixture.WORLD_ID,
		WorldReport.Fact.TEMPERATURE_EXTREMES,
		WorldReport.Confidence.GOOD,
		&"test"
	)
	WorldProgress.raise_fact(_state, change)
	var lines: Array[LoadoutRules.Line] = LoadoutRules.lines(_state, Fixture.WORLD_ID, none, true)
	assert_int(lines.size()).is_equal(1)
	assert_int(lines[0].band).is_equal(KitDef.Band.EXTREME)
	assert_str(String(lines[0].kit_id)).is_equal(String(ConditionRules.ARCTIC_HABITAT))
	assert_bool(lines[0].needs_kit()).is_true()


## The team packs itself (noise audit): developed kits for the known conditions, Extreme first, a
## Harsh condition falling back on its Extreme kit, never a repeat; the player's pick only counts
## when the needed kits outnumber the slots.
func test_needed_and_pack() -> void:
	_facts().temperature_coldest_c = -30
	_facts().atmosphere = WorldDef.Atmosphere.TOXIC
	_facts().radiation = WorldDef.Radiation.RAISED
	for fact: WorldReport.Fact in [
		WorldReport.Fact.TEMPERATURE_EXTREMES,
		WorldReport.Fact.ATMOSPHERE,
		WorldReport.Fact.RADIATION
	]:
		WorldProgress.raise_fact(
			_state,
			WorldProgress.FactChange.create(
				Fixture.WORLD_ID, fact, WorldReport.Confidence.GOOD, &"test"
			)
		)
	assert_array(LoadoutRules.needed(_state, Fixture.WORLD_ID)).is_empty()
	_develop([ConditionRules.ARCTIC_HABITAT, ConditionRules.SEALED_SUITS, ConditionRules.DOSIMETRY])
	assert_array(LoadoutRules.needed(_state, Fixture.WORLD_ID)).is_equal(
		[ConditionRules.SEALED_SUITS, ConditionRules.ARCTIC_HABITAT, ConditionRules.DOSIMETRY]
	)
	var none: Array[StringName] = []
	assert_array(LoadoutRules.pack(_state, Fixture.WORLD_ID, none, false)).is_equal(
		[ConditionRules.SEALED_SUITS, ConditionRules.ARCTIC_HABITAT]
	)
	var chosen: Array[StringName] = [ConditionRules.DOSIMETRY, &"kit_unneeded"]
	assert_array(LoadoutRules.pack(_state, Fixture.WORLD_ID, chosen, true)).is_equal(
		[ConditionRules.DOSIMETRY]
	)
	_state.flags[LoadoutRules.EXTRA_KIT_FLAG] = true
	assert_int(LoadoutRules.pack(_state, Fixture.WORLD_ID, chosen, true).size()).is_equal(3)


## The team turned back before WalkSystem saw it leave, and stayed called to the Gate Room for ever
## (playtest 2026-12-31).
func test_a_team_turned_back_at_once_is_no_longer_called() -> void:
	_facts().temperature_coldest_c = -80
	var ids: Array[StringName] = Fixture.team(_state).ids()
	MusterRules.call_team(_state, ids)
	Fixture.advance(_send(), 3)
	assert_int(_state.expedition.mode).is_equal(ExpeditionState.Mode.IDLE)
	for person_id: StringName in ids:
		var person: PersonState = _state.staff.find_person(person_id)
		assert_int(person.purpose).is_not_equal(PersonState.Purpose.MUSTER)
