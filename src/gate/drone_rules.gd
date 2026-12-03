class_name DroneRules
extends RefCounted
## The numbers and pure rules of the Drone (docs/content/location-record.md section 4, Steps 2
## and 3), which replaced the pole camera, the sample canister and the MOTH (M11-04): the bay
## in the Gate Room that holds it, its modules (Gate Room installations, each built once its
## research is done), how long a flight takes, the real levels a flight rolls against, the
## failure and loss chances (BalanceConfig), and which category a loss points at. One tick is
## one minute. Pure static.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## The Drone's modules, in the order the doc lists them (the camera is the Drone itself).
enum Module { SENSOR, SAMPLER, LONG_RANGE, SPECTROMETER }
## How a flight ends: it brings back everything, part of its readings, or the Drone is lost.
enum Outcome { OK, FAILED, LOST }

## Saved names of the modules, indexed by Module value.
const MODULE_NAMES: Array[String] = ["sensor", "sampler", "long_range", "spectrometer"]
## Installation def id of each module, indexed by Module value.
const MODULE_DEFS: Array[StringName] = [
	&"installation_drone_sensor",
	&"installation_drone_sampler",
	&"installation_drone_long_range",
	&"installation_drone_spectrometer",
]
## Saved names of the outcomes, indexed by Outcome value.
const OUTCOME_NAMES: Array[String] = ["ok", "failed", "lost"]
## The Drone bay: the Gate Room installation that holds the Drone (its saved id is the old MOTH
## rack's; it needs E03 Survey Drone).
const BAY_DEF: StringName = &"installation_moth_rack"
## Drones the bay holds: one, in the bay, out or being rebuilt.
const BAY_SIZE: int = 1
## Rebuilding a lost Drone in the Workshop: cost in $k, and ticks until it is back (1 day).
const REBUILD_COST_K: int = 150
const REBUILD_TICKS: int = TimeMath.TICKS_PER_DAY
## Ticks of a flight: through, the photos, and back.
const FLIGHT_TICKS: int = 5
## Ticks the Long-range flight module adds (a short flight around the Ring site).
const LONG_RANGE_TICKS: int = 5
## Percent chance each module's readings survive a failed flight.
const FAILURE_KEEP_PERCENT: int = 50
## Failure and loss chances when the state has no balance (the doc's starting values).
const DEFAULT_FAILURE_PERCENT: Array[int] = [0, 0, 10, 25]
const DEFAULT_LOSS_PERCENT: Array[int] = [0, 0, 3, 12]


## True when the Gate Room of [param state] has a built Drone bay.
static func has_bay(state: GameState) -> bool:
	return _is_built(state, BAY_DEF)


## Drones owned by [param state]: in the bay, out and being rebuilt.
static func owned(state: GameState) -> int:
	var probes: ProbesState = state.probes
	return probes.rack + probes.reorders.size() + (1 if probes.is_flight_out() else 0)


## The modules built in the Gate Room of [param state], in Module order.
static func fitted(state: GameState) -> Array[Module]:
	var modules: Array[Module] = []
	for module: int in MODULE_DEFS.size():
		if _is_built(state, MODULE_DEFS[module]):
			modules.append(module as Module)
	return modules


## Ticks a flight with [param modules] takes.
static func flight_ticks(modules: Array[Module]) -> int:
	return FLIGHT_TICKS + (LONG_RANGE_TICKS if modules.has(Module.LONG_RANGE) else 0)


## The categories a flight with [param modules] rolls against: Environmental and Hostile, and
## Technological with the Long-range flight.
static func risk_categories(modules: Array[Module]) -> Array[ThreatRules.Category]:
	var categories: Array[ThreatRules.Category] = [
		ThreatRules.Category.ENVIRONMENTAL, ThreatRules.Category.HOSTILE
	]
	if modules.has(Module.LONG_RANGE):
		categories.append(ThreatRules.Category.TECHNOLOGICAL)
	return categories


## The highest real level of [param facts] in the categories a flight with [param modules]
## rolls against.
static func risk_level(facts: WorldFacts, modules: Array[Module]) -> ThreatRules.Level:
	var level: int = ThreatRules.Level.NONE
	for category: ThreatRules.Category in risk_categories(modules):
		level = maxi(level, ThreatRules.level_of(facts, category))
	return level as ThreatRules.Level


## The category a loss on [param facts] points at: the first, in risk order, at the highest real
## level a flight with [param modules] rolls against.
static func likeliest_category(facts: WorldFacts, modules: Array[Module]) -> ThreatRules.Category:
	var best: ThreatRules.Category = ThreatRules.Category.ENVIRONMENTAL
	var best_level: int = -1
	for category: ThreatRules.Category in risk_categories(modules):
		var level: int = ThreatRules.level_of(facts, category)
		if level > best_level:
			best = category
			best_level = level
	return best


## Percent chance a flight fails at [param level], from [param balance] (null: the defaults).
static func failure_percent(balance: BalanceConfig, level: ThreatRules.Level) -> int:
	var table: Array[int] = DEFAULT_FAILURE_PERCENT
	if balance != null and balance.drone_failure_percent.size() > level:
		table = balance.drone_failure_percent
	return table[level]


## Percent chance a flight loses the Drone at [param level], from [param balance] (null: the
## defaults).
static func loss_percent(balance: BalanceConfig, level: ThreatRules.Level) -> int:
	var table: Array[int] = DEFAULT_LOSS_PERCENT
	if balance != null and balance.drone_loss_percent.size() > level:
		table = balance.drone_loss_percent
	return table[level]


## How a flight ends for [param roll] (0 to 99): lost below the loss chance, failed below the
## loss and failure chances together, else OK.
static func outcome(roll: int, failure: int, loss: int) -> Outcome:
	if roll < loss:
		return Outcome.LOST
	if roll < loss + failure:
		return Outcome.FAILED
	return Outcome.OK


## [param estimate] (PhotoCues) raised [param steps] steps for Drone losses that pointed at its
## category: its top rises, never past High, and an Unknown category becomes Low to that top.
## A certain estimate does not change. Returns a new estimate.
static func estimate_after_losses(estimate: PhotoCues.Estimate, steps: int) -> PhotoCues.Estimate:
	var result := PhotoCues.Estimate.new()
	result.category = estimate.category
	result.is_known = estimate.is_known
	result.low = estimate.low
	result.high = estimate.high
	result.is_certain = estimate.is_certain
	result.cues = estimate.cues.duplicate()
	if steps <= 0 or result.is_certain:
		return result
	if not result.is_known:
		result.is_known = true
		result.low = ThreatRules.Level.LOW
		result.high = ThreatRules.Level.LOW
		steps -= 1
	result.high = mini(ThreatRules.Level.HIGH, result.high + steps) as ThreatRules.Level
	return result


static func _is_built(state: GameState, def_id: StringName) -> bool:
	for room: RoomState in state.base.rooms:
		if room.def_id == StartingBase.GATE_ROOM_DEF:
			var item: InstallationState = InstallationRules.find(room.installations, def_id)
			return item != null and item.is_built()
	return false
