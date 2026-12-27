## The Research Lab's gate projects: the Instability gauge and the Ring radio show at the start,
## Power profiling and the Wormhole stabiliser wait for the study of the Spine, and the Precise
## scale asks the player to see wormholes collapse first; and what each changes once done.
## Bible: docs/content/research-and-progression.md section 10 (S17-S21)
extends GdUnitTestSuite

const DialFixture := preload("res://tests/gate/dial_fixture.gd")

var _state: GameState


func before_test() -> void:
	TranslationServer.set_locale("en")
	_state = DialFixture.state()
	ResearchFixture.load_research_defs(_state)


func _done(project: StringName) -> void:
	_state.research.revealed.append(project)
	ResearchSystem.finish(_state, _state.research_defs[project], &"")


func test_two_gate_projects_wait_for_the_study_of_the_spine() -> void:
	_done(&"gate_calibration")
	ResearchFixture.bench_for(_state, &"xenotech")
	StoryRulesItems.give_artefact(_state, &"spine")
	for project: StringName in [&"wormhole_stabiliser", &"power_profiling"]:
		assert_bool(ResearchRules.visible(_state, _state.research_defs[project])).is_false()
	assert_bool(ResearchRules.visible(_state, _state.research_defs[&"study_spine"])).is_true()
	_done(&"study_spine")
	assert_int(_state.artefacts.items[0].state).is_equal(ArtefactRecord.ArtefactState.STUDIED)
	for project: StringName in [&"wormhole_stabiliser", &"power_profiling"]:
		assert_bool(ResearchRules.visible(_state, _state.research_defs[project])).is_true()


func test_power_profiling_cuts_the_dial_charge_by_a_quarter() -> void:
	var address: GateAddress = DialFixture.address_of(_state.galaxy, DialFixture.OPEN_ID)
	var before: float = GateQueries.lock_energy_mwh(_state, address)
	_done(&"power_profiling")
	var after: float = GateQueries.lock_energy_mwh(_state, address)
	assert_float(after).is_equal_approx(before * 0.75, 0.001)


func test_the_instability_gauge_is_a_start_project() -> void:
	var project: StringName = ResearchPerks.INSTABILITY_GAUGE
	assert_array(ResearchRules.visible_projects(_state)).contains([_state.research_defs[project]])
	assert_bool(ResearchPerks.has(_state, project)).is_false()
	_done(project)
	assert_bool(ResearchPerks.has(_state, project)).is_true()


func test_the_ring_radio_is_a_cheap_start_project_that_lets_the_base_hail() -> void:
	var project: StringName = ResearchPerks.RING_RADIO
	_state.flags.erase(project)
	var def: ResearchDef = _state.research_defs[project]
	assert_array(ResearchRules.visible_projects(_state)).contains([def])
	assert_int(def.cost_k).is_less_equal(100)
	assert_bool(ResearchPerks.has(_state, project)).is_false()
	_done(project)
	assert_bool(ResearchPerks.has(_state, project)).is_true()


func test_the_precise_scale_asks_for_collapsed_wormholes_first() -> void:
	const SCALE: StringName = &"gauge_scale"
	var def: ResearchDef = _state.research_defs[SCALE]
	ResearchFixture.bench_for(_state, &"science")
	assert_bool(ResearchRules.visible(_state, def)).is_false()
	_done(ResearchPerks.INSTABILITY_GAUGE)
	assert_bool(ResearchRules.visible(_state, def)).is_true()
	assert_str(String(ResearchRules.can_start(_state, SCALE).error_code)).is_equal(
		"requirement_unmet"
	)
	assert_str(ResearchText.lock_reason(_state, def)).is_equal("See 2 wormholes collapse")
	assert_str(LabText.task_count(_state, def)).is_equal("0/2")
	ProgressCounters.count(_state, &"wormhole_closed", [&"player"])
	ProgressCounters.count(_state, &"wormhole_closed", [InstabilityRules.REASON])
	assert_str(LabText.task_count(_state, def)).is_equal("1/2")
	ProgressCounters.count(_state, &"wormhole_closed", [InstabilityRules.REASON])
	assert_str(LabText.task_count(_state, def)).is_empty()
	assert_object(ResearchRules.first_failing(_state, def)).is_null()
	_done(SCALE)
	assert_bool(ResearchPerks.has(_state, ResearchPerks.GAUGE_SCALE)).is_true()
