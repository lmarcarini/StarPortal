class_name LoadoutRules
extends RefCounted
## Pure rules of a team's loadout (M13-02, docs/content/act1-locations.md section 3): the kits it
## takes through the Ring. A team takes up to BASE_KITS kits, one more with the Gear rack (E34, the
## EXTRA_KIT_FLAG flag), with which a kit against an Extreme condition also leaves no difficulty,
## each one developed (ResearchState.kits). Against the real conditions of the world
## (ConditionRules) a team without the kit meets: a Harsh condition as +1 difficulty on the checks
## of its category (harsh_penalty); an Extreme one by turning back at once, unhurt, with the
## condition confirmed in the record (turned_back_by); a Beyond one by being refused (the sheet and
## SendTeamCommand; only the Drone can go). These rules apply whether or not the player knows the
## condition; what the sheet shows is only what the record knows (lines with known_only). The
## team packs itself (noise audit, 2026-12-12): needed() gives the developed kits the known
## conditions call for, Extreme ones first, and pack() fills the slots with them; the player only
## chooses when more are needed than there are slots. No side effects.
## Bible: docs/content/act1-locations.md section 3 (the loadout)

## Refusals.
const TOO_MANY_KITS: StringName = &"too_many_kits"
const KIT_NOT_DEVELOPED: StringName = &"kit_not_developed"
const DUPLICATE_KIT: StringName = &"duplicate_kit"
const BEYOND_ANY_TEAM: StringName = &"beyond_any_team"
## Kits every team can take, and the flag of the Gear rack (E34) for one more.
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
		line.effective = effective_band(state, facts, condition, loadout)
		line.known = ConditionRules.shown_band(facts, report, condition) >= 0
		line.kit_id = ConditionRules.kit_for(condition, line.band)
		if line.known or not known_only:
			found.append(line)
	return found


## The developed kits the conditions a record shows on [param world_id] call for, without
## repeats: those for Extreme conditions first, then Harsh ones. A Harsh condition whose own kit is
## not developed takes its Extreme kit when that is (it covers the Harsh band too).
static func needed(state: GameState, world_id: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	var known: Array[Line] = lines(state, world_id, [], true)
	for band: KitDef.Band in [KitDef.Band.EXTREME, KitDef.Band.HARSH]:
		for line: Line in known:
			if line.band != band:
				continue
			var kit: StringName = _developed_kit(state, line.condition, band)
			if not kit.is_empty() and not kit in found:
				found.append(kit)
	return found


## The kits a team takes to [param world_id]: every needed() kit when they fit in max_kits();
## otherwise [param chosen] where the player has picked (only needed kits, at most max_kits()),
## else the first needed kits that fit.
static func pack(
	state: GameState, world_id: StringName, chosen: Array[StringName], has_chosen: bool
) -> Array[StringName]:
	var want: Array[StringName] = needed(state, world_id)
	var limit: int = max_kits(state)
	if want.size() <= limit or not has_chosen:
		return want.slice(0, limit)
	var kept: Array[StringName] = []
	for kit: StringName in chosen:
		if kit in want and kept.size() < limit:
			kept.append(kit)
	return kept


static func _developed_kit(
	state: GameState, condition: KitDef.Condition, band: KitDef.Band
) -> StringName:
	var kit: StringName = ConditionRules.kit_for(condition, band)
	if not kit.is_empty() and kit in state.research.kits:
		return kit
	if band == KitDef.Band.HARSH:
		var extreme: StringName = ConditionRules.kit_for(condition, KitDef.Band.EXTREME)
		if not extreme.is_empty() and extreme in state.research.kits:
			return extreme
	return &""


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


## ConditionRules.effective_band() in [param state]: with the Gear rack, a kit that covers an
## Extreme condition brings it down to Normal, not only to Harsh.
static func effective_band(
	state: GameState, facts: WorldFacts, condition: KitDef.Condition, loadout: Array[StringName]
) -> KitDef.Band:
	var band: KitDef.Band = ConditionRules.effective_band(facts, condition, loadout)
	var was_extreme: bool = ConditionRules.band(facts, condition) == KitDef.Band.EXTREME
	if was_extreme and band == KitDef.Band.HARSH and ResearchPerks.has(state, EXTRA_KIT_FLAG):
		return KitDef.Band.NORMAL
	return band


## Difficulty added to the checks of [param category] on a world of [param facts] for a team with
## [param loadout]: HARSH_PENALTY once when a condition of the category is still Harsh with the
## kits (cold, heat, air, radiation and terrain are Environmental; biohazard is Biological).
static func harsh_penalty(
	state: GameState, facts: WorldFacts, loadout: Array[StringName], category: ThreatRules.Category
) -> int:
	for index: int in KitDef.Condition.size():
		var condition: KitDef.Condition = index as KitDef.Condition
		if category_of(condition) != category:
			continue
		if effective_band(state, facts, condition, loadout) == KitDef.Band.HARSH:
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
