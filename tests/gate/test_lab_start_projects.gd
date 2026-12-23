## The Research Lab's start projects (S15 Dial records, S16 Ring echo analysis, S17 Power
## profiling): two show at the start, the third waits for the study of the Spine; and what each
## changes once done.
## Bible: docs/content/research-and-progression.md section 10 (S15-S17)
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


## Appends a dial of world [param world_id] with [param outcome] at [param tick] to the Dial
## Log, and returns its entry.
func _dialed(world_id: StringName, outcome: DialOutcome.Kind, tick: int) -> DialLogEntry:
	var entry := DialLogEntry.new()
	entry.tick = tick
	entry.address = DialFixture.address_of(_state.galaxy, world_id)
	entry.outcome = outcome
	entry.world_id = world_id
	_state.gate.dial_log.append(entry)
	return entry


func test_two_show_at_the_start_in_the_lab() -> void:
	var shown: Array[StringName] = []
	for def: ResearchDef in ResearchRules.visible_projects(_state):
		shown.append(def.id)
	for project: StringName in [&"dial_records", &"ring_echo_analysis"]:
		assert_array(shown).contains([project])
		var def: ResearchDef = _state.research_defs[project]
		assert_str(String(def.discipline)).is_equal("science")
		assert_int(def.tier).is_equal(1)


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


func test_dial_records_list_earlier_dials_only_once_researched() -> void:
	var address: GateAddress = DialFixture.address_of(_state.galaxy, DialFixture.OPEN_ID)
	_dialed(DialFixture.OPEN_ID, DialOutcome.Kind.NO_GATE, 10)
	assert_array(DialRecords.earlier(_state, address)).is_empty()
	assert_str(DialRecordText.record_line(_state, address)).is_empty()
	_done(&"dial_records")
	assert_int(DialRecords.earlier(_state, address).size()).is_equal(1)
	assert_str(DialRecordText.record_line(_state, address)).starts_with("Dialed once before")
	_dialed(DialFixture.OPEN_ID, DialOutcome.Kind.LOCK, 20)
	var line: String = DialRecordText.record_line(_state, address)
	assert_str(line).starts_with("Dialed 2 times before")
	assert_str(line).contains(GateRoomFormat.outcome_name(DialOutcome.Kind.LOCK))
	assert_str(DialRecordText.record_line(_state, null)).is_empty()
	var other: GateAddress = DialFixture.address_of(_state.galaxy, DialFixture.GUARDED_ID)
	assert_str(DialRecordText.record_line(_state, other)).is_empty()


func test_ring_echo_names_buried_and_shielded_rings() -> void:
	var buried: DialLogEntry = _dialed(DialFixture.BURIED_ID, DialOutcome.Kind.BLOCKED, 5)
	assert_str(String(DialRecords.echo_of_entry(_state, buried))).is_empty()
	_done(&"ring_echo_analysis")
	assert_str(String(DialRecords.echo_of_entry(_state, buried))).is_equal("buried")
	var shielded: DialLogEntry = _dialed(DialFixture.SHIELDED_ID, DialOutcome.Kind.BLOCKED, 6)
	assert_str(String(DialRecords.echo_of_entry(_state, shielded))).is_equal("shielded")
	var no_gate: DialLogEntry = _dialed(DialFixture.OPEN_ID, DialOutcome.Kind.NO_GATE, 7)
	assert_str(String(DialRecords.echo_of_entry(_state, no_gate))).is_empty()


func test_ring_echo_goes_into_the_log_line() -> void:
	var key: String = _dialed(DialFixture.BURIED_ID, DialOutcome.Kind.BLOCKED, 5).address.key()
	var args: Array = [DialOutcome.Kind.BLOCKED as int, key]
	var before: Array[LogEntry] = LogRules.entries_for(&"dial_resolved", args, _state, 5)
	assert_bool(before[0].args.has("echo")).is_false()
	assert_str(LogLineText.line_for(before[0], _state)).is_equal("Dialed: Blocked")
	_done(&"ring_echo_analysis")
	var after: Array[LogEntry] = LogRules.entries_for(&"dial_resolved", args, _state, 5)
	assert_str(str(after[0].args["echo"])).is_equal("buried")
	assert_str(LogLineText.line_for(after[0], _state)).is_equal(
		"Dialed: Blocked. The far Ring is buried."
	)
	assert_str(String(after[0].world_id)).is_empty()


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
	assert_int(def.cost_k).is_less_equal(50)
	assert_bool(ResearchPerks.has(_state, project)).is_false()
	_done(project)
	assert_bool(ResearchPerks.has(_state, project)).is_true()
