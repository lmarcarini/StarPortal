## Tests for the daily settlement, simulated day by day on a real new game through
## EconomySystem.on_day(): the start's $397k of costs over 30 settlements with the carry (and
## the carry across a save and load), the fixed stipend, the red warning and the report
## history.
## Bible: docs/content/m27-daily-rhythm.md sections 1 and 7,
## docs/content/location-record.md section 6
extends GdUnitTestSuite

const SEED: int = 20260101

var _defs: GameDefs


func before() -> void:
	_defs = GameDefs.from_registry(Registry)


func _new_game() -> GameState:
	var state := ClassicStart.new_game(SEED, _defs.balance)
	assert_bool(GameSetup.build(state, _defs).is_ok).is_true()
	state.events.drain()
	return state


func _economy() -> EconomySystem:
	return EconomySystem.new(_defs.balance, _defs.rooms)


## Runs the settlements of days [param first] to [param last] (days since the start).
func _settle_days(state: GameState, first: int, last: int) -> void:
	var economy := _economy()
	for day: int in range(first, last + 1):
		state.clock.tick = day * TimeMath.TICKS_PER_DAY
		economy.on_day(state)


func _reloaded(state: GameState) -> GameState:
	var data: Dictionary = JSON.parse_string(JSON.stringify(state.to_dict()))
	assert_array(GameState.validate_dict(data)).is_empty()
	var loaded := GameState.from_dict(data)
	assert_bool(GameSetup.build(loaded, _defs).is_ok).is_true()
	return loaded


func _warnings(state: GameState) -> Array[StringName]:
	var reasons: Array[StringName] = []
	for event: SimEvent in state.events.drain():
		if event.name == &"committee_warning":
			reasons.append(event.args[0])
	return reasons


func test_start_pays_397k_over_30_settlements() -> void:
	var state := _new_game()
	var economy := _economy()
	assert_int(economy.costs_k(state)).is_equal(397)
	var charges: Array[int] = []
	for day: int in range(1, 31):
		state.clock.tick = day * TimeMath.TICKS_PER_DAY
		var before: int = state.budget.funds_k
		economy.on_day(state)
		charges.append(before + 15 - state.budget.funds_k)
	assert_int(charges.count(13)).is_equal(23)
	assert_int(charges.count(14)).is_equal(7)
	assert_int(state.budget.funds_k).is_equal(4000 + 30 * 15 - 397)
	assert_int(state.committee.cost_carry).is_equal(0)
	assert_int(state.committee.funds_history.size()).is_equal(30)


func test_carry_survives_a_save_and_load() -> void:
	var straight := _new_game()
	_settle_days(straight, 1, 40)
	var split := _new_game()
	_settle_days(split, 1, 17)
	assert_int(split.committee.cost_carry).is_greater(0)
	split = _reloaded(split)
	_settle_days(split, 18, 40)
	assert_int(split.budget.funds_k).is_equal(straight.budget.funds_k)
	assert_dict(split.committee.to_dict()).is_equal(straight.committee.to_dict())


func test_red_warning_every_7_settlements_and_reset_at_zero() -> void:
	var state := _new_game()
	state.budget.funds_k = -100000
	_settle_days(state, 1, 6)
	assert_array(_warnings(state)).is_empty()
	_settle_days(state, 7, 7)
	assert_array(_warnings(state)).is_equal([&"red_days"])
	_settle_days(state, 8, 21)
	assert_array(_warnings(state)).is_equal([&"red_days", &"red_days"])
	state.budget.funds_k = 1000
	_settle_days(state, 22, 22)
	assert_int(state.committee.days_in_red).is_equal(0)


func test_settlement_posts_one_budget_changed_and_no_log_line() -> void:
	var state := _new_game()
	var log_size: int = state.operations_log.entries.size()
	_settle_days(state, 1, 1)
	var budget_events: int = 0
	for event: SimEvent in state.events.drain():
		if event.name == &"budget_changed":
			budget_events += 1
	assert_int(budget_events).is_equal(1)
	assert_int(state.operations_log.entries.size()).is_equal(log_size)


func test_pays_the_fixed_stipend() -> void:
	var state := _new_game()
	assert_int(FundingRules.daily_k(state)).is_equal(15)
	var funds: int = state.budget.funds_k
	_settle_days(state, 1, 30)
	assert_int(state.budget.funds_k).is_equal(funds + 30 * 15 - 397)


func test_old_save_confidence_keys_are_ignored() -> void:
	var data: Dictionary = _new_game().committee.to_dict()
	data["confidence"] = 700
	data["causes"] = []
	data["commendation_paid"] = true
	assert_array(CommitteeState.validate_dict(data)).is_empty()
	assert_dict(CommitteeState.from_dict(data).to_dict()).is_equal(_new_game().committee.to_dict())


func test_report_payments_close_into_the_history_and_reload() -> void:
	var state := _new_game()
	state.committee.add_report_payment(400)
	_settle_days(state, 1, 1)
	state.committee.add_report_payment(250)
	assert_int(FundingRules.reports_last_period_k(state.committee)).is_equal(650)
	_settle_days(state, 2, 30)
	assert_int(FundingRules.reports_last_period_k(state.committee)).is_equal(250)
	var loaded := _reloaded(state)
	assert_array(loaded.committee.reports_history).is_equal(state.committee.reports_history)
	_settle_days(state, 31, 31)
	assert_int(FundingRules.reports_last_period_k(state.committee)).is_equal(0)
	assert_int(state.committee.reports_history.size()).is_equal(30)
