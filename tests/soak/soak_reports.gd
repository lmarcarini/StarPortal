class_name SoakReports
extends RefCounted
## The soak bot's reports (M11-09): once a day, at 10:00 while the clock runs, it sends the
## report of the first known world (by id) with something new to pay (ReportRules.due), as the
## record's REPORT key does. It also gives the 30-day block a tick falls in, so the soak can
## total report income per block against the balance target (about $2-3M per 30 days over the
## first 60 days, docs/content/location-record.md section 6).
## Bible: docs/content/location-record.md section 6, technical-architecture.md#testing-and-tooling

## Ticks into the day when the bot reports: 10:00.
const AT_TICK: int = 600


## Sends at most one report on [param simulation]'s report tick; true when it sent one.
static func work(simulation: Simulation) -> bool:
	var state: GameState = simulation.state
	if state.clock.is_paused or state.clock.tick % TimeMath.TICKS_PER_DAY != AT_TICK:
		return false
	var world_id: StringName = first_due(state)
	if world_id.is_empty():
		return false
	return simulation.submit(ReportWorldCommand.create(world_id)).is_ok


## The first known world, by id, with something to pay; &"" when there is none.
static func first_due(state: GameState) -> StringName:
	var ids: Array[StringName] = []
	ids.assign(state.worlds.statuses.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for world_id: StringName in ids:
		if state.worlds.status_of(world_id) == WorldsState.WorldStatus.UNKNOWN:
			continue
		if state.galaxy == null or state.galaxy.get_world(world_id) == null:
			continue
		if ReportRules.total_k(ReportRules.due(state, world_id)) > 0:
			return world_id
	return &""


## Adds a world_reported payment ([param event_name] with [param args]) at [param tick] to
## [param income], by 30-day block; other events are ignored.
static func count(income: Array[int], tick: int, event_name: StringName, args: Array) -> void:
	if event_name != &"world_reported":
		return
	var period: int = period_of(tick)
	while income.size() <= period:
		income.append(0)
	var amount_k: int = type_convert(args[1], TYPE_INT)
	income[period] += amount_k


## Every payment in [param income], in $k.
static func total(income: Array[int]) -> int:
	var sum: int = 0
	for amount_k: int in income:
		sum += amount_k
	return sum


## The 30-day block (0 for days 1 to 30) that [param tick] falls in.
static func period_of(tick: int) -> int:
	return TimeMath.day_index(tick) / ConfidenceRules.PERIOD_DAYS
