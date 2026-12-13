class_name DailySettlement
extends RefCounted
## The daily settlement at 00:00 (docs/content/m27-daily-rhythm.md section 1): pay the fixed
## stipend, charge today's costs with the carried remainder, record the balance, close
## today's report payments into the history, then warn every 7 settlements in a row in the
## red. Posts one budget_changed; no Log line of its own. Warnings only: nothing ends the game
## or pauses. Called only from EconomySystem.on_day().
## Bible: docs/content/m27-daily-rhythm.md section 1, docs/content/location-record.md section 6


## Settles the day on [param state] with [param stipend_k] (the day's stipend) and
## [param costs_k] (rooms and salaries per 30 days).
static func settle(state: GameState, stipend_k: int, costs_k: int) -> void:
	var committee: CommitteeState = state.committee
	state.budget.funds_k += stipend_k
	var charge: Vector2i = FundingRules.daily_charge(costs_k, committee.cost_carry)
	state.budget.funds_k -= charge.x
	committee.cost_carry = charge.y
	committee.add_funds_record(state.budget.funds_k)
	committee.close_report_day()
	state.events.post(&"budget_changed", [state.budget.funds_k])
	var in_red: bool = state.budget.funds_k < 0
	committee.days_in_red = committee.days_in_red + 1 if in_red else 0
	if in_red and committee.days_in_red % FundingRules.RED_DAYS_WARNING == 0:
		state.events.post(&"committee_warning", [FundingRules.WARN_RED_DAYS])
