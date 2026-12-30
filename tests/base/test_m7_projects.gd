## M7-04: the Engineering (E01-E24) and Science (S01-S13) projects as data, what shows at the
## start and what reveals the rest, and each project's effect.
## Bible: docs/content/research-and-progression.md section 10
extends GdUnitTestSuite

const KINDRED_HAIL: StringName = &"conv_kindred_first_hail"

const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

var _state: GameState


func before_test() -> void:
	TranslationServer.set_locale("en")
	_state = ResearchFixture.state()
	for id: StringName in [
		KINDRED_HAIL,
		TeamContactRules.HAIL_CONVERSATION,
		TeamContactRules.CALL_CONVERSATION,
		&"conv_find_object"
	]:
		_state.conversation_defs[id] = Registry.get_def(id) as ConversationDef


func _shown() -> Array[StringName]:
	var found: Array[StringName] = []
	for def: ResearchDef in ResearchRules.visible_projects(_state):
		found.append(def.id)
	return found


func _done(project: StringName) -> void:
	_state.research.revealed.append(project)
	ResearchSystem.finish(_state, _state.research_defs[project], &"")


func test_the_start_shows_e01_to_e04_and_s01_then_s02_after_a_lock() -> void:
	var start: Array[StringName] = [
		&"excavation_survey",
		&"plan_personnel_office",
		&"survey_drones",
		&"fast_charging",
		&"gate_calibration",
		&"ring_radio",
		&"instability_gauge",
	]
	for project: StringName in start:
		assert_array(_shown()).contains([project])
	for def: ResearchDef in ResearchRules.visible_projects(_state):
		if def.discipline in [&"engineering", &"science"] and def.order < 29:
			assert_array(start).override_failure_message(String(def.id)).contains([def.id])


func test_reveal_conditions() -> void:
	var cases: Array = [
		[&"team_sent", &"plan_ready_room"],
	]
	assert_array(_shown()).not_contains([&"origin_tracing"])
	_done(&"gate_calibration")
	assert_array(_shown()).contains([&"origin_tracing"])
	for case: Array in cases:
		var event: StringName = case[0]
		var project: StringName = case[1]
		assert_array(_shown()).not_contains([project])
		ProgressCounters.count(_state, event, [])
		assert_array(_shown()).contains([project])
	assert_array(_shown()).not_contains([&"xenolinguistics"])
	ProgressCounters.count(_state, &"conversation_started", [KINDRED_HAIL, &"phone"])
	assert_array(_shown()).not_contains([&"xenolinguistics"])
	ProgressCounters.count(_state, &"conversation_started", [KINDRED_HAIL, &"wormhole"])
	assert_array(_shown()).contains([&"xenolinguistics"])


func test_held_things_reveal_plans() -> void:
	assert_array(_shown()).not_contains([&"xenoarchaeology", &"artefact_vault", &"exobiology"])
	StoryRulesItems.give_artefact(_state, &"kindred_loom")
	assert_array(_shown()).contains([&"xenoarchaeology", &"artefact_vault"])
	_state.galaxy = ProbeFixture.galaxy()
	for world: WorldRecord in _state.galaxy.all_worlds():
		if SpecimenRules.add(_state, world.id) >= 0:
			break
	assert_array(_shown()).contains([&"exobiology"])


func test_ten_locks_reveal_iris_studies_and_story_never_shows() -> void:
	for lock: int in 9:
		ProgressCounters.bump(_state, ProgressCounters.LOCKS)
	assert_array(_shown()).not_contains([&"iris_studies"])
	ProgressCounters.bump(_state, ProgressCounters.LOCKS)
	assert_array(_shown()).contains([&"iris_studies"])
	_done(&"wormhole_stabiliser")
	assert_array(_shown()).not_contains([&"outpost_kit", &"long_range_dialing"])


func test_plans_and_boosts() -> void:
	_done(&"plan_personnel_office")
	assert_bool(_state.unlocks.has_room(&"room_personnel_office")).is_true()
	_done(&"plan_security_post")
	assert_bool(_state.unlocks.has_room(&"room_security_post")).is_true()
	_done(&"prefab_modules")
	assert_int(ModifierRules.total(_state, &"build_speed_pct")).is_equal(100)
	var minutes: int = GateQueries.max_open_ticks(_state)
	_done(&"wormhole_stabiliser")
	assert_int(GateQueries.max_open_ticks(_state)).is_equal(minutes * 2)
	_done(&"moth_mk2")
	assert_bool(_state.flags.get(&"drone_thermal", false)).is_true()


func test_blast_doors_need_their_plan() -> void:
	var refused: CommandResult = DoorRules.can_build(_state, 1, Vector2i(0, 10))
	assert_str(String(refused.error_code)).is_equal("needs_research")
	assert_array(ResearchPerks.plans(_state)).not_contains([ResearchPerks.DOOR_ID])
	_done(&"blast_doors")
	assert_array(ResearchPerks.plans(_state)).contains([ResearchPerks.DOOR_ID])
	var after: CommandResult = DoorRules.can_build(_state, 1, Vector2i(0, 10))
	assert_str(String(after.error_code)).is_not_equal("needs_research")


func test_shutter_mk2_stops_a_wave_for_free() -> void:
	_state.gate.shutter = GateState.Shutter.CLOSED
	_state.power.stored_mwh = 0.0
	assert_bool(ShutterRules.stops_wave(_state, null)).is_false()
	_done(&"shutter_mk2")
	assert_bool(ShutterRules.stops_wave(_state, null)).is_true()
	assert_float(_state.power.stored_mwh).is_equal(0.0)


func test_the_long_stay_is_gone() -> void:
	# Removed until it has a real reward (owner 2026-12-18): no Field camp, days by purpose only.
	assert_bool(_state.research_defs.has(&"field_camp")).is_false()
	var outpost: ResearchDef = _state.research_defs.get(&"outpost_kit")
	assert_array(outpost.needs).is_equal([&"plan_ready_room"])
	_state.expedition.purpose = ExpeditionState.Purpose.SCIENTIFIC
	assert_int(_state.expedition.days()).is_equal(2)


## The Relay is cut (owner 2026-12-24): a save that names it loads without it, its bench free.
func test_the_relay_is_gone_from_the_game_and_from_saves() -> void:
	const RELAY: StringName = &"moth_mk3"
	assert_bool(_state.research_defs.has(RELAY)).is_false()
	var saved := ResearchState.new()
	saved.done.assign([RELAY, &"survey_drones"])
	saved.revealed.assign([RELAY])
	saved.paid[RELAY] = 5
	var bench: ResearchBench = saved.ensure_bench(&"r1")
	bench.active = RELAY
	bench.ticks_done = 40
	saved.ensure_bench(&"r2").queue.assign([RELAY, &"lift_shaft"])
	var loaded: ResearchState = ResearchState.from_dict(saved.to_dict())
	assert_array(loaded.done).is_equal([&"survey_drones"])
	assert_array(loaded.revealed).is_empty()
	assert_bool(loaded.is_paid(RELAY)).is_false()
	assert_bool(loaded.is_running()).is_false()
	assert_int(loaded.bench_of(&"r1").ticks_done).is_equal(0)
	assert_array(loaded.bench_of(&"r2").queue).is_equal([&"lift_shaft"])


## Glyph frequency is cut (owner 2026-12-26: every clue shows its glyphs): the game no longer has
## it, and a save that finished it or was running it loads without it.
func test_glyph_frequency_is_gone_from_the_game_and_from_saves() -> void:
	const CUT: StringName = &"glyph_frequency"
	assert_bool(_state.research_defs.has(CUT)).is_false()
	var saved := ResearchState.new()
	saved.done.assign([CUT, &"survey_drones"])
	saved.ensure_bench(&"r1").active = CUT
	var loaded: ResearchState = ResearchState.from_dict(saved.to_dict())
	assert_array(loaded.done).is_equal([&"survey_drones"])
	assert_bool(loaded.is_running()).is_false()


## Bank array was split in two (owner 2026-12-28): a save that has it, or pays for it, has its
## first half too; one from after the split is left alone.
func test_an_older_saves_bank_array_brings_its_first_half() -> void:
	var saved := ResearchState.new()
	saved.done.assign([&"lift_shaft", &"bank_array"])
	var loaded: ResearchState = ResearchState.from_dict(saved.to_dict())
	assert_array(loaded.done).is_equal([&"lift_shaft", &"fast_charging", &"bank_array"])
	saved.done.clear()
	saved.ensure_bench(&"r1").active = &"bank_array"
	loaded = ResearchState.from_dict(saved.to_dict())
	assert_array(loaded.done).is_equal([&"fast_charging"])
	saved.ensure_bench(&"r1").active = &"fast_charging"
	saved.ensure_bench(&"r1").queue.assign([&"bank_array"])
	saved.paid[&"bank_array"] = 0
	loaded = ResearchState.from_dict(saved.to_dict())
	assert_array(loaded.done).is_empty()
	assert_array(loaded.bench_of(&"r1").queue).is_equal([&"bank_array"])


func test_origin_tracing_names_the_caller_and_the_objective() -> void:
	for faction: FactionDef in GameDefs.from_registry(Registry).factions:
		_state.faction_defs[faction.id] = faction
	_state.gate.incoming_faction = &"faction_kindred"
	assert_str(OriginText.incoming(_state)).is_empty()
	_done(&"origin_tracing")
	assert_str(OriginText.incoming(_state)).is_equal(" · THE KINDRED")


## S11 moves its faction one step when it finishes (M12-05: no daily favour any more).
func test_envoys_move_a_step_once() -> void:
	_state.faction_defs[&"faction_kindred"] = Registry.get_def(&"faction_kindred") as FactionDef
	FactionRules.meet(_state, &"faction_kindred")
	_state.factions.alignment[&"faction_kindred"] = FactionRules.Attitude.FRIENDLY
	var def: ResearchDef = Registry.get_def(&"cultural_exchange_kindred") as ResearchDef
	StoryRules.apply_all(_state, def.effects, def.id)
	assert_bool(ResearchPerks.has(_state, &"envoys_kindred")).is_true()
	assert_int(FactionRules.attitude(_state, &"faction_kindred")).is_equal(
		FactionRules.Attitude.ALLIED
	)
	_state.factions.alignment[&"faction_kindred"] = FactionRules.Attitude.FRIENDLY
	FactionSystem.new().on_day(_state)
	assert_int(FactionRules.attitude(_state, &"faction_kindred")).is_equal(
		FactionRules.Attitude.FRIENDLY
	)


func test_xenolinguistics_glosses_alien_text() -> void:
	var rubbing: DocumentDef = Registry.get_def(&"doc_lintel_rubbing") as DocumentDef
	assert_str(DocumentText.gloss(rubbing, _state)).is_empty()
	_done(&"xenolinguistics")
	assert_str(DocumentText.gloss(rubbing, _state)).contains("Partial translation")
	var note: DocumentDef = Registry.get_def(&"doc_lintel_note") as DocumentDef
	assert_str(DocumentText.gloss(note, _state)).is_empty()


## The defence layer waits for first contact (noise audit, 2026-12-12): the Security Post's
## plan, which every other defence project hangs off, shows only after a talk with aliens.
func test_the_security_post_plan_waits_for_first_contact() -> void:
	_done(&"plan_personnel_office")
	assert_array(_shown()).not_contains([&"plan_security_post"])
	ProgressCounters.count(_state, &"conversation_started", [KINDRED_HAIL, &"phone"])
	assert_array(_shown()).not_contains([&"plan_security_post"])
	ProgressCounters.count(_state, &"conversation_started", [KINDRED_HAIL, &"wormhole"])
	assert_array(_shown()).contains([&"plan_security_post"])


## Hailing one's own team, or its leader's call, is no talk with aliens (owner 2026-12-24).
func test_talking_to_a_team_is_not_first_contact() -> void:
	for own: StringName in [
		TeamContactRules.HAIL_CONVERSATION, TeamContactRules.CALL_CONVERSATION, &"conv_find_object"
	]:
		ProgressCounters.count(_state, &"conversation_started", [own, &"wormhole"])
	assert_array(_shown()).not_contains([&"xenolinguistics"])
