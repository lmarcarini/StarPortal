## Tests for paying for research and switching projects (owner, 2026-12-24): a project is paid for
## in full when it starts or joins a queue, once; starting another on a busy bench sets the
## running one aside with its progress; an older save's unpaid queue; the saved "paid" key.
## Bible: docs/content/research-and-progression.md section 3
extends GdUnitTestSuite

var _state: GameState
var _lab: RoomState


func before_test() -> void:
	_state = ConstructionFixture.state()
	PowerFixture.load_room_defs(_state)
	_state.research_defs.clear()
	for id: StringName in [&"t_sci", &"t_sci_b"]:
		var def := ResearchDef.new()
		def.id = id
		def.discipline = &"science"
		def.hours = 4
		def.cost_k = 100
		def.order = _state.research_defs.size()
		_state.research_defs[id] = def
	_lab = PowerFixture.lab(_state)
	StaffFixture.fill(_state, _lab)
	_state.events.drain()


func _run(command: Command) -> CommandResult:
	return ConstructionFixture.run(_state, command)


func _ticks(count: int) -> void:
	var system := ResearchSystem.new()
	for i: int in count:
		system.tick(_state)
		_state.clock.tick += 1


## Owner, 2026-12-24: a project is paid for in full when it joins the queue, never again.
func test_queueing_pays_at_once_and_only_once() -> void:
	_run(StartResearchCommand.create(&"t_sci"))
	var funds: int = _state.budget.funds_k
	assert_bool(_run(QueueResearchCommand.new(&"t_sci_b", _lab.id)).is_ok).is_true()
	assert_int(_state.budget.funds_k).is_equal(funds - 100)
	_run(UnqueueResearchCommand.new(&"t_sci_b"))
	assert_bool(_state.research.is_paid(&"t_sci_b")).is_true()
	_state.budget.funds_k = 0
	assert_bool(_run(QueueResearchCommand.new(&"t_sci_b", _lab.id)).is_ok).is_true()
	_ticks(ResearchRules.total_ticks(_state.research_defs[&"t_sci"]) + 2)
	assert_str(String(_state.research.bench_of(_lab.id).active)).is_equal("t_sci_b")
	assert_int(_state.budget.funds_k).is_equal(0)
	assert_bool(_state.research.is_paid(&"t_sci_b")).is_false()


func test_what_cannot_be_paid_for_cannot_be_queued() -> void:
	_run(StartResearchCommand.create(&"t_sci"))
	_state.budget.funds_k = 0
	var poor: CommandResult = _run(QueueResearchCommand.new(&"t_sci_b", _lab.id))
	assert_str(String(poor.error_code)).is_equal("insufficient_funds")
	assert_str(poor.detail).is_equal("100")
	assert_str(String(_state.research.room_queuing(&"t_sci_b"))).is_empty()


## A save from before still has unpaid projects in its queues: they pay when they start.
func test_an_unpaid_queue_of_an_old_save_pays_on_start() -> void:
	_state.research.ensure_bench(_lab.id).queue.append(&"t_sci")
	var funds: int = _state.budget.funds_k
	assert_bool(ResearchSystem.start_next(_state, _lab.id)).is_true()
	assert_int(_state.budget.funds_k).is_equal(funds - 100)


## Owner, 2026-12-24: starting another project on a busy bench sets the first aside, first in
## the queue, with its progress; going back to it costs nothing.
func test_switching_projects_keeps_progress() -> void:
	_run(StartResearchCommand.create(&"t_sci"))
	_ticks(60)
	var bench: ResearchBench = _state.research.bench_of(_lab.id)
	var done: int = bench.ticks_done
	assert_int(done).is_greater(0)
	assert_bool(_run(StartResearchCommand.create(&"t_sci_b", _lab.id)).is_ok).is_true()
	assert_str(String(bench.active)).is_equal("t_sci_b")
	assert_int(bench.ticks_done).is_equal(0)
	assert_array(bench.queue).is_equal([&"t_sci"])
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state.research.to_dict()))
	assert_array(ResearchState.validate_dict(data)).is_empty()
	assert_int(ResearchState.from_dict(data).paid[&"t_sci"]).is_equal(done)
	_state.budget.funds_k = 0
	assert_bool(_run(StartResearchCommand.create(&"t_sci", _lab.id)).is_ok).is_true()
	assert_int(bench.ticks_done).is_equal(done)
	assert_array(bench.queue).is_equal([&"t_sci_b"])
	assert_int(_state.budget.funds_k).is_equal(0)


func test_a_full_queue_leaves_the_project_set_aside_out() -> void:
	_run(StartResearchCommand.create(&"t_sci"))
	_state.balance = _state.balance.duplicate() as BalanceConfig
	_state.balance.research_queue_max = 0
	assert_bool(_run(StartResearchCommand.create(&"t_sci_b", _lab.id)).is_ok).is_true()
	assert_array(_state.research.bench_of(_lab.id).queue).is_empty()
	assert_bool(_state.research.is_paid(&"t_sci")).is_true()


func test_paid_progress_is_validated() -> void:
	var data: Dictionary = _state.research.to_dict()
	assert_bool(data.has("paid")).is_false()
	for wrong: Variant in [3, {"t_sci": -1}, {"t_sci": "a"}, {"": 1}]:
		data["paid"] = wrong
		assert_array(ResearchState.validate_dict(data)).is_not_empty()
