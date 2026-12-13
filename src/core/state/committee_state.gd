class_name CommitteeState
extends RefCounted
## Saved state of the Committee's money and the daily settlement
## (docs/content/m27-daily-rhythm.md section 1): the cost carry, the last 30 daily balances,
## settlements in a row in the red and the report payments. Committee Confidence was removed
## on 2026-12-12 (noise audit); older saves' Confidence keys are ignored.
## Only EconomySystem (through DailySettlement) and report payments change it.
## Saved shape: {"cost_carry", "days_in_red", "funds_history": [int...], "reports_today_k"
## and "reports_history": [int...] (optional, M11-08: missing = none)}.
## Bible: docs/content/m27-daily-rhythm.md section 1

## Saved count keys.
const COUNT_KEYS: Array[String] = ["cost_carry", "days_in_red"]

## Remainder of the daily cost division carried to the next settlement, 0 to 29.
var cost_carry: int = 0
## Settlements in a row that ended below zero; reset by one at or above zero.
var days_in_red: int = 0
## The balance after each of the last 30 settlements, oldest first, in $k.
var funds_history: Array[int] = []
## Report payments since today's settlement, in $k (M11-08).
var reports_today_k: int = 0
## Report payments of each of the last 30 settled days, oldest first, in $k (M11-08).
var reports_history: Array[int] = []


## Records [param funds_k] as the newest daily balance, keeping the last 30.
func add_funds_record(funds_k: int) -> void:
	funds_history.append(funds_k)
	while funds_history.size() > FundingRules.FUNDS_HISTORY_KEPT:
		funds_history.pop_front()


## Adds [param amount_k] to today's report payments.
func add_report_payment(amount_k: int) -> void:
	reports_today_k += maxi(0, amount_k)


## Closes today's report payments into the history at the settlement, keeping the last 30.
func close_report_day() -> void:
	reports_history.append(reports_today_k)
	reports_today_k = 0
	while reports_history.size() > FundingRules.FUNDS_HISTORY_KEPT:
		reports_history.pop_front()


## Returns JSON-safe data for saving.
func to_dict() -> Dictionary:
	return {
		"cost_carry": cost_carry,
		"days_in_red": days_in_red,
		"funds_history": funds_history.duplicate(),
		"reports_today_k": reports_today_k,
		"reports_history": reports_history.duplicate(),
	}


## Builds a CommitteeState from saved [param data] (whole floats become ints). Call
## validate_dict() first for untrusted data.
static func from_dict(data: Dictionary) -> CommitteeState:
	var committee := CommitteeState.new()
	for key: String in COUNT_KEYS:
		committee.set(key, RoomState.read_count(data.get(key)))
	var balance_data: Variant = data.get("funds_history")
	if balance_data is Array:
		var list: Array = balance_data
		for item: Variant in list:
			if JsonLimits.is_exact_int(item):
				var amount_k: int = type_convert(item, TYPE_INT)
				committee.add_funds_record(amount_k)
	committee.reports_today_k = RoomState.read_count(data.get("reports_today_k"))
	var reports_data: Variant = data.get("reports_history")
	if reports_data is Array:
		var reports_list: Array = reports_data
		for item: Variant in reports_list:
			if JsonLimits.is_exact_int(item):
				committee.reports_history.append(type_convert(item, TYPE_INT))
	while committee.reports_history.size() > FundingRules.FUNDS_HISTORY_KEPT:
		committee.reports_history.pop_front()
	return committee


## Returns human-readable errors for saved [param data], empty when it is valid: the carry 0
## to 29, days in the red a count and at most 30 whole balances. Keys of the removed
## Confidence (older saves) are not checked.
static func validate_dict(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not _is_in_range(data.get("cost_carry"), FundingRules.PERIOD_DAYS - 1):
		errors.append("'cost_carry' is not a whole number from 0 to 29")
	if not RoomState.is_count(data.get("days_in_red")):
		errors.append("'days_in_red' is not a whole number of at least 0")
	if not _is_int_list(data.get("funds_history"), FundingRules.FUNDS_HISTORY_KEPT):
		errors.append("'funds_history' is not at most 30 whole numbers")
	if data.has("reports_today_k") and not RoomState.is_count(data["reports_today_k"]):
		errors.append("'reports_today_k' is not a whole number of at least 0")
	var reports: Variant = data.get("reports_history", [])
	if not _is_int_list(reports, FundingRules.FUNDS_HISTORY_KEPT):
		errors.append("'reports_history' is not at most 30 whole numbers")
	return errors


static func _is_in_range(value: Variant, top: int) -> bool:
	if not RoomState.is_count(value):
		return false
	var number: float = value
	return number <= top


static func _is_int_list(value: Variant, longest: int) -> bool:
	if not value is Array:
		return false
	var list: Array = value
	if list.size() > longest:
		return false
	for item: Variant in list:
		if not JsonLimits.is_exact_int(item):
			return false
	return true
