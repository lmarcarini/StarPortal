class_name FundingRules
extends RefCounted
## Pure rules of the base's government funding (docs/content/location-record.md section 6): a
## fixed daily stipend, the daily cost charge with its carried remainder, and the report
## income of the last 30 days for the Command tab. Committee Confidence is gone (noise audit,
## 2026-12-12): money is the only pressure from the government. No side effects, no autoloads.
## Bible: docs/content/location-record.md section 6

## Days the per-30-days figures (upkeep, salaries) cover.
const PERIOD_DAYS: int = 30
## Daily balances and report days kept in the save.
const FUNDS_HISTORY_KEPT: int = 30
## Settlements in a row in the red per warning.
const RED_DAYS_WARNING: int = 7
## committee_warning reason for a week in the red.
const WARN_RED_DAYS: StringName = &"red_days"


## Today's funding in $k: the fixed stipend; 0 without a balance.
static func daily_k(state: GameState) -> int:
	if state.balance == null:
		return 0
	return state.balance.daily_stipend_k


## Today's cost charge for [param per_period_k] (costs per 30 days) and the saved
## [param carry]: x is the charge in $k, y the new carry (0 to 29).
static func daily_charge(per_period_k: int, carry: int) -> Vector2i:
	var owed: int = per_period_k + carry
	return Vector2i(owed / PERIOD_DAYS, owed % PERIOD_DAYS)


## Report payments of the last 30 days in $k: the last 29 settled days plus today so far.
static func reports_last_period_k(committee: CommitteeState) -> int:
	var total: int = committee.reports_today_k
	var history: Array[int] = committee.reports_history
	var start: int = maxi(0, history.size() - (PERIOD_DAYS - 1))
	for index: int in range(start, history.size()):
		total += history[index]
	return total


## Every world ever locked in [param state], in id order.
static func locked_worlds(state: GameState) -> Array[StringName]:
	var ids: Array[StringName] = []
	for world_id: StringName in state.worlds.statuses:
		if state.worlds.has_reached(world_id, WorldsState.WorldStatus.LOCKED):
			ids.append(world_id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids
