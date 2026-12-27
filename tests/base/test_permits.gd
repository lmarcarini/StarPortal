## Permits (owner, 2026-12-27): projects that only let the player build or install something cost
## time alone. They need no building, staff or money, go on day and night and through an
## incursion, one at a time with a queue, beside the buildings' own research; an older save's
## permits move to the permit desk with their progress.
## Bible: docs/content/research-and-progression.md section 3 (Permits)
extends GdUnitTestSuite

const OFFICE: StringName = &"plan_personnel_office"
const DRONES: StringName = &"survey_drones"
const DESK: StringName = ResearchRules.PERMIT_DESK
## Effects that only let the player build, dig or install; a flag counts when it is a plan's.
const PLAN_FLAGS: Array[StringName] = [&"survey_drones_researched"]

var _state: GameState
var _system: ResearchSystem


func before_test() -> void:
	_state = ConstructionFixture.state()
	PowerFixture.load_room_defs(_state)
	ResearchFixture.load_research_defs(_state)
	_system = ResearchSystem.new()


func _ticks(count: int) -> void:
	for _tick: int in count:
		_system.tick(_state)
		_state.clock.tick += 1


func _only_lets_build(def: ResearchDef) -> bool:
	for effect: EffectDef in def.effects:
		if effect is SetFlagEffect:
			var flag: StringName = (effect as SetFlagEffect).flag
			if not String(flag).begins_with("plan_") and not flag in PLAN_FLAGS:
				return false
		elif not (
			effect is UnlockRoomEffect or effect is DigDepthEffect or effect is AddDocumentEffect
		):
			return false
	return true


func test_every_project_that_only_lets_you_build_is_a_permit() -> void:
	for def: ResearchDef in _state.research_defs.values():
		# "What the Ring remembers" and "The old writing" give a paper and an address.
		assert_bool(def.is_permit()).override_failure_message(String(def.id)).is_equal(
			_only_lets_build(def)
		)
		if def.is_permit():
			assert_int(def.cost_k + def.piece_count + def.specimen_count).is_equal(0)


func test_a_permit_needs_no_building_staff_or_money() -> void:
	_state.budget.funds_k = 0
	assert_array(ResearchRules.buildings(_state, &"engineering")).is_empty()
	var result: CommandResult = ConstructionFixture.run(_state, StartResearchCommand.create(OFFICE))
	assert_bool(result.is_ok).is_true()
	assert_int(_state.budget.funds_k).is_equal(0)
	var wanted: int = ResearchRules.total_ticks(_state.research_defs[OFFICE])
	assert_int(ResearchSpeed.permit_ticks_left(_state)).is_equal(wanted)
	_ticks(wanted - 1)
	assert_bool(_state.research.is_done(OFFICE)).is_false()
	_ticks(1)
	assert_bool(_state.research.is_done(OFFICE)).is_true()
	assert_bool(_state.unlocks.has_room(&"room_personnel_office")).is_true()


func test_permits_run_one_at_a_time_beside_the_labs() -> void:
	_state.budget.funds_k = 10000
	ResearchFixture.workshop(_state)
	for command: Command in [
		StartResearchCommand.create(&"bank_array"),
		StartResearchCommand.create(OFFICE),
		QueueResearchCommand.new(DRONES, DESK),
	]:
		assert_bool(ConstructionFixture.run(_state, command).is_ok).is_true()
	assert_array(_state.research.running()).contains([&"bank_array", OFFICE])
	assert_str(String(_state.research.room_queuing(DRONES))).is_equal(String(DESK))
	_ticks(ResearchRules.total_ticks(_state.research_defs[OFFICE]))
	assert_str(String(_state.research.bench_of(DESK).active)).is_equal(String(DRONES))


func test_a_permit_goes_on_through_an_incursion() -> void:
	ConstructionFixture.run(_state, StartResearchCommand.create(OFFICE))
	_state.incursion.phase = IncursionState.Phase.BREACH
	assert_bool(_state.incursion.is_active()).is_true()
	_ticks(10)
	assert_int(_state.research.bench_of(DESK).ticks_done).is_equal(10)


func test_a_permit_cannot_take_a_building_and_research_cannot_take_the_desk() -> void:
	_state.budget.funds_k = 10000
	var shop: RoomState = ResearchFixture.workshop(_state)
	assert_str(String(ResearchRules.can_start(_state, OFFICE, shop.id).error_code)).is_equal(
		"wrong_building"
	)
	assert_str(String(ResearchRules.can_start(_state, &"bank_array", DESK).error_code)).is_equal(
		"wrong_building"
	)


func test_an_older_saves_permits_move_to_the_desk() -> void:
	var shop: RoomState = ResearchFixture.workshop(_state)
	var bench: ResearchBench = _state.research.ensure_bench(shop.id)
	bench.active = OFFICE
	bench.ticks_done = 100
	bench.queue = [&"bank_array", DRONES]
	_state.research.paid = {&"bank_array": 0, DRONES: 30}
	ResearchSystem.move_permits(_state)
	ResearchSystem.drop_dead_queues(_state)
	var desk: ResearchBench = _state.research.bench_of(DESK)
	assert_str(String(desk.active)).is_equal(String(OFFICE))
	assert_int(desk.ticks_done).is_equal(100)
	assert_array(desk.queue).is_equal([DRONES])
	assert_bool(bench.is_running()).is_false()
	assert_array(bench.queue).is_equal([&"bank_array"])
	assert_dict(_state.research.paid).is_equal({&"bank_array": 0, DRONES: 30})
	var saved: Dictionary = _state.research.to_dict()
	assert_array(ResearchState.validate_dict(saved)).is_empty()
	assert_dict(ResearchState.from_dict(saved).to_dict()).is_equal(saved)
