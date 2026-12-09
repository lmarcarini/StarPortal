class_name ReportRules
extends RefCounted
## What a report on one world to the government pays (docs/content/location-record.md section 6).
## Each finding has a full value (BalanceConfig.report_prices_k) and pays a share of it by its state
## of knowledge (report_state_percent: 10% Estimated, 50% Measured, 100% Confirmed), at a rate fixed
## the first time it is reported: report_first_percent (x2) for the first location with that kind of
## finding, then report_repeat_step_percent less per location before it, down to
## report_repeat_floor_percent. A later report pays only the difference between the new share and
## the share already paid (ReportedFindings). Findings: the visible threat categories; climate,
## atmosphere, temperature, gravity, radiation, terrain, weather and day length; the star system;
## water, plants and animals when present; landmarks; inscriptions and historical discoveries where
## there is carved or cut stone; minerals (and whether they can be worked, +100), rare materials,
## energy and biological resources when present; "no inhabitants" once known on a world without
## people; each lore finding uncovered (LoreRules) as a historical discovery in full, its own
## kind "lore"; each retrievable located and recovered and the far Ring's log copied (an
## address), which pay in full. Pure static.
## Bible: docs/content/location-record.md section 6 (money: reports)

const _F := WorldReport.Fact
## Price key and kind name of each simple fact finding; the kind adds the value for enums.
const _FACT_FINDINGS: Dictionary = {
	_F.CLIMATE: "climate",
	_F.ATMOSPHERE: "atmosphere",
	_F.TEMPERATURE: "temperature",
	_F.GRAVITY: "gravity",
	_F.RADIATION: "radiation",
	_F.TERRAIN: "terrain",
	_F.WEATHER: "weather",
	_F.DAY_LENGTH: "day_length",
	_F.STAR_SYSTEM: "star_system",
	_F.LANDMARKS: "landmark",
}
## Facts whose finding exists only when its value is present, with their price keys.
const _PRESENT_FINDINGS: Dictionary = {
	_F.WATER: "water",
	_F.PLANTS: "plants",
	_F.ANIMALS: "animals",
	_F.INSCRIPTIONS: "inscriptions",
	_F.STRUCTURES: "historical",
	_F.MINERALS: "minerals",
	_F.WORKABLE: "minerals_workable",
	_F.RARE_MATERIAL: "rare_material",
	_F.ENERGY_POTENTIAL: "energy_potential",
	_F.BIOLOGICAL_RESOURCES: "biological_resources",
}


## One finding on a world: what it is, its kind, its price key and the share of its value the
## base's knowledge pays.
class Finding:
	extends RefCounted
	## Unique on the world: "climate", "threat_hostile", "retrievable_located:<target>".
	var id: String = ""
	## Kind counted for first-of-a-kind and repeats: "climate:frozen", "animals".
	var kind: String = ""
	## Key in BalanceConfig.report_prices_k.
	var price_key: StringName = &""
	## Share of the full value the knowledge pays, in percent.
	var percent: int = 0


## One line of a report: a finding newly known or raised in state, and what it pays now.
class Line:
	extends RefCounted
	## The finding.
	var finding: Finding = null
	## The rate it is paid at, in percent of its full value.
	var rate: int = 100
	## What this report pays for it, in $k.
	var amount_k: int = 0


## The findings of [param world_id] the base knows something about, with their shares.
static func findings(state: GameState, world_id: StringName) -> Array[Finding]:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return []
	var report: WorldReport = state.worlds.report_of(world_id)
	var shares: Array[int] = state.balance.report_state_percent
	var found: Array[Finding] = []
	for category: ThreatRules.Category in ThreatRules.CHECK_CATEGORIES:
		var fact: WorldReport.Fact = WorldProgress.category_fact(category)
		var name: String = _enum_name(ThreatRules.Category.keys(), category)
		found.append_array(
			_one("threat_" + name, "threat_" + name, &"threat", shares[report.confidence_of(fact)])
		)
	for fact: WorldReport.Fact in _FACT_FINDINGS:
		var key: String = _FACT_FINDINGS[fact]
		found.append_array(
			_one(key, _kind(key, facts, fact), StringName(key), shares[report.confidence_of(fact)])
		)
	for fact: WorldReport.Fact in _PRESENT_FINDINGS:
		if is_present(facts, fact):
			var key: String = _PRESENT_FINDINGS[fact]
			found.append_array(_one(key, key, StringName(key), shares[report.confidence_of(fact)]))
	if facts.life != WorldDef.Life.PEOPLE:
		var known: int = report.confidence_of(_F.INHABITANTS)
		found.append_array(
			_one("no_inhabitants", "no_inhabitants", &"no_inhabitants", shares[known])
		)
	_add_retrievables(state, world_id, facts, found)
	for entry: WorldLoreDef in LoreRules.known(state, world_id):
		found.append_array(_one("lore:%s" % entry.id, "lore", &"historical", 100))
	if state.worlds.is_log_copied(world_id):
		found.append_array(_one("address", "address", &"address", 100))
	return found


## The lines a report on [param world_id] would pay now: every finding whose share is above what
## was paid, with its amount.
static func due(state: GameState, world_id: StringName) -> Array[Line]:
	var lines: Array[Line] = []
	for finding: Finding in findings(state, world_id):
		var paid: ReportedFindings.Paid = state.worlds.reported.paid_of(world_id, finding.id)
		var paid_percent: int = 0 if paid == null else paid.percent
		if finding.percent <= paid_percent:
			continue
		var line := Line.new()
		line.finding = finding
		line.rate = rate_for(state, finding.kind, world_id) if paid == null else paid.rate
		var price: int = state.balance.report_prices_k.get(finding.price_key, 0)
		line.amount_k = (
			value_k(price, finding.percent, line.rate) - value_k(price, paid_percent, line.rate)
		)
		if line.amount_k > 0:
			lines.append(line)
	return lines


## The sum of [param lines], in $k.
static func total_k(lines: Array[Line]) -> int:
	var total: int = 0
	for line: Line in lines:
		total += line.amount_k
	return total


## The rate (percent of the full value) a finding of [param kind] first reported on
## [param world_id] gets: report_first_percent when no other world has reported that kind, else
## 100 less report_repeat_step_percent per such world, never below report_repeat_floor_percent.
static func rate_for(state: GameState, kind: String, world_id: StringName) -> int:
	var others: int = state.worlds.reported.worlds_with_kind(kind, world_id)
	var balance: BalanceConfig = state.balance
	if others == 0:
		return balance.report_first_percent
	return maxi(
		balance.report_repeat_floor_percent, 100 - balance.report_repeat_step_percent * others
	)


## [param price_k] at [param percent] share and [param rate] percent, rounded down, in $k.
static func value_k(price_k: int, percent: int, rate: int) -> int:
	return price_k * percent * rate / 10000


## True when the finding of [param fact] exists on [param facts] (its value is present).
static func is_present(facts: WorldFacts, fact: WorldReport.Fact) -> bool:
	match fact:
		_F.WATER:
			return facts.water != WorldDef.Water.NONE
		_F.PLANTS:
			return facts.plants != WorldDef.Plants.NONE
		_F.ANIMALS:
			return facts.animals != WorldDef.Animals.NONE
		_F.INSCRIPTIONS, _F.STRUCTURES:
			return (
				facts.structures in [WorldDef.Structures.RUINS, WorldDef.Structures.WORKED_STONE]
				or facts.location_type == WorldDef.LocationType.RUINS
			)
		_F.MINERALS, _F.WORKABLE:
			return facts.minerals != WorldDef.Amount.NONE
		_F.RARE_MATERIAL:
			return facts.rare_material != WorldDef.Amount.NONE
		_F.ENERGY_POTENTIAL:
			return facts.energy_potential != WorldDef.Amount.NONE
		_F.BIOLOGICAL_RESOURCES:
			return facts.plants != WorldDef.Plants.NONE or facts.animals != WorldDef.Animals.NONE
	return true


## Each object target marked recoverable is a retrievable located; one recovered is also a
## retrievable recovered. Both pay in full.
static func _add_retrievables(
	state: GameState, world_id: StringName, facts: WorldFacts, found: Array[Finding]
) -> void:
	for target: WorldTarget in facts.targets:
		var target_state: TargetStates.State = state.worlds.targets.state_of(world_id, target.id)
		if target_state == TargetStates.State.NONE:
			continue
		var located: String = "retrievable_located"
		found.append_array(
			_one("%s:%s" % [located, target.id], located, &"retrievable_located", 100)
		)
		if target_state == TargetStates.State.RECOVERED:
			var recovered: String = "retrievable_recovered"
			found.append_array(
				_one("%s:%s" % [recovered, target.id], recovered, &"retrievable_recovered", 100)
			)


## The kind of the finding [param key]: the key, with the value for the enum facts that have
## kinds of their own (climate, atmosphere, terrain, weather).
static func _kind(key: String, facts: WorldFacts, fact: WorldReport.Fact) -> String:
	match fact:
		_F.CLIMATE:
			return "%s:%s" % [key, _enum_name(WorldDef.Climate.keys(), facts.climate)]
		_F.ATMOSPHERE:
			return "%s:%s" % [key, _enum_name(WorldDef.Atmosphere.keys(), facts.atmosphere)]
		_F.TERRAIN:
			return "%s:%s" % [key, _enum_name(WorldDef.Terrain.keys(), facts.terrain)]
		_F.WEATHER:
			return "%s:%s" % [key, _enum_name(WorldDef.Weather.keys(), facts.weather)]
	return key


## The lower-case name of [param value] among the enum [param names].
static func _enum_name(names: Array, value: int) -> String:
	var name: String = names[value]
	return name.to_lower()


## The finding [param id] of [param kind] at [param percent], in a list; empty at 0%.
static func _one(id: String, kind: String, price_key: StringName, percent: int) -> Array[Finding]:
	if percent <= 0:
		return []
	var finding := Finding.new()
	finding.id = id
	finding.kind = kind
	finding.price_key = price_key
	finding.percent = percent
	return [finding]
