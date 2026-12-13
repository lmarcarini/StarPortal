class_name DroneRules
extends RefCounted
## The numbers and pure rules of the Drone (docs/content/location-record.md section 4, Steps 2
## and 3), which replaced the pole camera, the sample canister and the MOTH (M11-04). Since
## 2026-12-13 it is a scout: a flight is free and instant, it measures nothing, and its only
## upgrades are ways of seeing (the thermal camera). Here: the bay in the Gate Room that holds
## it, the real levels a flight rolls against, the loss chances (BalanceConfig), and which
## category a loss points at. Pure static.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## How a flight ends: the Drone comes back, or it is lost.
enum Outcome { OK, LOST }

## Saved names of the outcomes, indexed by Outcome value.
const OUTCOME_NAMES: Array[String] = ["ok", "lost"]
## The Drone bay: the Gate Room installation that holds the Drone (its saved id is the old MOTH
## rack's; it needs E03 Survey Drone).
const BAY_DEF: StringName = &"installation_moth_rack"
## Drones the bay holds: one, in the bay or being rebuilt.
const BAY_SIZE: int = 1
## Rebuilding a lost Drone in the Workshop: cost in $k, and ticks until it is back (1 day).
const REBUILD_COST_K: int = 150
const REBUILD_TICKS: int = TimeMath.TICKS_PER_DAY
## The research whose flag gives the Drone's feed its thermal toggle (E16; the id stays for
## saves).
const THERMAL_RESEARCH: StringName = &"moth_mk2"
## The categories every flight rolls against.
const RISK_CATEGORIES: Array[ThreatRules.Category] = [
	ThreatRules.Category.ENVIRONMENTAL, ThreatRules.Category.HOSTILE
]
## Loss chances when the state has no balance (the doc's starting values).
const DEFAULT_LOSS_PERCENT: Array[int] = [0, 0, 3, 12]


## True when the Gate Room of [param state] has a built Drone bay.
static func has_bay(state: GameState) -> bool:
	for room: RoomState in state.base.rooms:
		if room.def_id == StartingBase.GATE_ROOM_DEF:
			var item: InstallationState = InstallationRules.find(room.installations, BAY_DEF)
			return item != null and item.is_built()
	return false


## True when the Drone of [param state] has its thermal camera (E16 done).
static func has_thermal(state: GameState) -> bool:
	return state.research.is_done(THERMAL_RESEARCH)


## Drones owned by [param state]: in the bay and being rebuilt.
static func owned(state: GameState) -> int:
	return state.probes.rack + state.probes.reorders.size()


## The highest real level of [param facts] in the categories a flight rolls against.
static func risk_level(facts: WorldFacts) -> ThreatRules.Level:
	var level: int = ThreatRules.Level.NONE
	for category: ThreatRules.Category in RISK_CATEGORIES:
		level = maxi(level, ThreatRules.level_of(facts, category))
	return level as ThreatRules.Level


## The category a loss on [param facts] points at: the first, in risk order, at the highest real
## level a flight rolls against.
static func likeliest_category(facts: WorldFacts) -> ThreatRules.Category:
	var best: ThreatRules.Category = ThreatRules.Category.ENVIRONMENTAL
	var best_level: int = -1
	for category: ThreatRules.Category in RISK_CATEGORIES:
		var level: int = ThreatRules.level_of(facts, category)
		if level > best_level:
			best = category
			best_level = level
	return best


## Percent chance a flight loses the Drone at [param level], from [param balance] (null: the
## defaults).
static func loss_percent(balance: BalanceConfig, level: ThreatRules.Level) -> int:
	var table: Array[int] = DEFAULT_LOSS_PERCENT
	if balance != null and balance.drone_loss_percent.size() > level:
		table = balance.drone_loss_percent
	return table[level]


## How a flight ends for [param roll] (0 to 99): lost below the loss chance [param loss], else
## OK.
static func outcome(roll: int, loss: int) -> Outcome:
	return Outcome.LOST if roll < loss else Outcome.OK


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


## True when people live on the world of [param facts] (the thermal camera shows them warm).
static func has_people(facts: WorldFacts) -> bool:
	return facts.life == WorldDef.Life.PEOPLE or facts.structures == WorldDef.Structures.SETTLEMENT
