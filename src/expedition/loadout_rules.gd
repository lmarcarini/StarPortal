class_name LoadoutRules
extends RefCounted
## Pure rules of a team's loadout (M13-02, docs/content/act1-locations.md section 3): the kits it
## takes through the Ring. A team takes up to BASE_KITS kits (MAX_KITS with the Ready Room's kit
## rack, the EXTRA_KIT_FLAG flag; no research sets it yet, so for now every team has BASE_KITS),
## each one developed (ResearchState.kits). Against the real conditions of the world
## (ConditionRules) a team without the kit meets: a Harsh condition as +1 difficulty on the checks
## of its category (harsh_penalty); an Extreme one by turning back at once, unhurt, with the
## condition confirmed in the record (turned_back_by); a Beyond one by being refused (the sheet and
## SendTeamCommand; only the Drone can go). These rules apply whether or not the player knows the
## condition; what the sheet shows is only what the record knows (lines with known_only). No side
## effects.
## Bible: docs/content/act1-locations.md section 3 (the loadout)

## Refusals.
const TOO_MANY_KITS: StringName = &"too_many_kits"
const KIT_NOT_DEVELOPED: StringName = &"kit_not_developed"
const DUPLICATE_KIT: StringName = &"duplicate_kit"
const BEYOND_ANY_TEAM: StringName = &"beyond_any_team"
## Kits every team can take, and with the kit rack (flag set by a Ready Room upgrade).
const BASE_KITS: int = 2
const EXTRA_KIT_FLAG: StringName = &"ready_room_kit_rack"
## Difficulty a Harsh condition without its kit adds to its category's checks.
const HARSH_PENALTY: int = 1
## Source id of a condition a team confirmed by stepping through to it.
const SOURCE: StringName = &"team_turned_back"


## One condition of a world as the loadout meets it.
class Line:
	extends RefCounted
	## The condition.
	var condition: KitDef.Condition = KitDef.Condition.COLD
	## Its true band at the world.
	var band: KitDef.Band = KitDef.Band.NORMAL
	## Its band with the loadout (one lower when a kit covers it).
	var effective: KitDef.Band = KitDef.Band.NORMAL
	## True when a world record shows it.
	var known: bool = false
	## The kit that would cover it (&"" for Normal, Beyond or when none exists).
	var kit_id: StringName = &""

	## True when the loadout does not cover the band and a kit exists for it.
	func needs_kit() -> bool:
		return effective == band and not kit_id.is_empty()


## Most kits a team takes in [param state]: BASE_KITS, one more with the kit rack.
static func max_kits(state: GameState) -> int:
	var extra: int = 1 if ResearchPerks.has(state, EXTRA_KIT_FLAG) else 0
	return mini(BASE_KITS + extra, ExpeditionState.MAX_LOADOUT)


## Why [param loadout] cannot go in [param state], or &"": too many kits, one twice, or one
## that is not developed.
static func error(state: GameState, loadout: Array[StringName]) -> StringName:
	if loadout.size() > max_kits(state):
		return TOO_MANY_KITS
	var seen: Array[StringName] = []
	for kit: StringName in loadout:
		if kit in seen:
			return DUPLICATE_KIT
		seen.append(kit)
		if not kit in state.research.kits:
			return KIT_NOT_DEVELOPED
	return &""


## Why a team cannot go to [param world_id] whatever it carries, or &"": a Beyond condition (the
## real one, known or not).
static func beyond_error(state: GameState, world_id: StringName) -> StringName:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts != null and ConditionRules.worst_band(facts) == KitDef.Band.BEYOND:
		return BEYOND_ANY_TEAM
	return &""


## The conditions of [param world_id] that are not Normal, in condition order, met by
## [param loadout]; with [param known_only], only those a world record shows.
static func lines(
	state: GameState, world_id: StringName, loadout: Array[StringName], known_only: bool = false
) -> Array[Line]:
	var found: Array[Line] = []
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return found
	var report: WorldReport = state.worlds.reports.get(world_id)
	for index: int in KitDef.Condition.size():
		var condition: KitDef.Condition = index as KitDef.Condition
		var line := Line.new()
		line.condition = condition
		line.band = ConditionRules.band(facts, condition)
		if line.band == KitDef.Band.NORMAL:
			continue
		line.effective = ConditionRules.effective_band(facts, condition, loadout)
		line.known = ConditionRules.shown_band(facts, report, condition) >= 0
		line.kit_id = ConditionRules.kit_for(condition, line.band)
		if line.known or not known_only:
			found.append(line)
	return found


## The conditions of [param facts] that send a team with [param loadout] straight home: still
## Extreme (or worse) with its kits.
static func turned_back_by(
	facts: WorldFacts, loadout: Array[StringName]
) -> Array[KitDef.Condition]:
	var found: Array[KitDef.Condition] = []
	for index: int in KitDef.Condition.size():
		var condition: KitDef.Condition = index as KitDef.Condition
		var effective: KitDef.Band = ConditionRules.effective_band(facts, condition, loadout)
		if effective >= KitDef.Band.EXTREME:
			found.append(condition)
	return found


## Difficulty added to the checks of [param category] on a world of [param facts] for a team with
## [param loadout]: HARSH_PENALTY once when a condition of the category is still Harsh with the
## kits (cold, heat, air, radiation and terrain are Environmental; biohazard is Biological).
static func harsh_penalty(
	facts: WorldFacts, loadout: Array[StringName], category: ThreatRules.Category
) -> int:
	for index: int in KitDef.Condition.size():
		var condition: KitDef.Condition = index as KitDef.Condition
		if category_of(condition) != category:
			continue
		if ConditionRules.effective_band(facts, condition, loadout) == KitDef.Band.HARSH:
			return HARSH_PENALTY
	return 0


## The threat category whose checks [param condition] hardens.
static func category_of(condition: KitDef.Condition) -> ThreatRules.Category:
	if condition == KitDef.Condition.BIOHAZARD:
		return ThreatRules.Category.BIOLOGICAL
	return ThreatRules.Category.ENVIRONMENTAL


## Translation key of the name of kit [param kit_id] ("kit_cold_weather_gear" gives
## "KIT_COLD_WEATHER_GEAR_NAME", as every KitDef's name_key).
static func name_key(kit_id: StringName) -> StringName:
	return StringName(String(kit_id).to_upper() + "_NAME")
