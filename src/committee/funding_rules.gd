class_name FundingRules
extends RefCounted
## Pure rules of the base's government funding (docs/content/location-record.md section 6):
## while Committee Confidence is parked (BalanceConfig.confidence_parked, M11-08) it is a fixed
## daily stipend; otherwise the old allocation set by Confidence (m27-daily-rhythm.md
## section 1). Also the report income of the last 30 days, for the Command tab.
## No side effects, no autoloads.
## Bible: docs/content/location-record.md section 6


## True when [param state]'s balance parks Committee Confidence.
static func is_parked(state: GameState) -> bool:
	return state.balance != null and state.balance.confidence_parked


## Today's funding in $k: the fixed stipend while Confidence is parked, else the allocation
## for today's Confidence; 0 without a balance.
static func daily_k(state: GameState) -> int:
	if state.balance == null:
		return 0
	if state.balance.confidence_parked:
		return state.balance.daily_stipend_k
	return ConfidenceRules.daily_allocation_k(
		state.balance.daily_allocation_k, state.committee.whole()
	)


## Report payments of the last 30 days in $k: the last 29 settled days plus today so far.
static func reports_last_period_k(committee: CommitteeState) -> int:
	var total: int = committee.reports_today_k
	var history: Array[int] = committee.reports_history
	var start: int = maxi(0, history.size() - (ConfidenceRules.PERIOD_DAYS - 1))
	for index: int in range(start, history.size()):
		total += history[index]
	return total
