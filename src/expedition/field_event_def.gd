class_name FieldEventDef
extends RefCounted
## One field event of the pool (docs/content/location-record.md section 3): the threat category
## it belongs to (its lead profession's best member rolls), its base difficulty (0 to 3: the
## location's real level in the category is added), the reasons of that category it needs on the
## world (ThreatReasons keys; empty for any) and its setback on failure. Its texts are
## FIELD_EVENT_<ID>_TITLE, _SUCCESS (the finding, or nothing bad), _FAILURE and _REASON (the
## reason the record shows once the event confirms its category).
## Bible: docs/content/location-record.md section 3; m3-beyond-the-ring.md section 4

## What a failed check costs: a wasted day (no finding), a light or a serious injury to the
## member who rolled (serious only at the highest base difficulty), or a missed check-in.
enum Setback { WASTED, LIGHT, SERIOUS, MISSED }

## Saved and reported names of the setbacks, indexed by Setback value.
const SETBACK_NAMES: Array[String] = ["wasted", "light", "serious", "missed"]
## Lowest and highest base difficulty. A base is one lower than the M3 scale's, so a Low
## category (+1) keeps the M3 odds.
const MIN_DIFFICULTY: int = 0
const MAX_DIFFICULTY: int = 3
## The profession that leads each threat category's checks, indexed by ThreatRules.Category
## (Operational has no check).
const LEAD_ROLES: Array[StringName] = [
	StartingStaff.ENGINEER,
	StartingStaff.MEDIC,
	StartingStaff.SOLDIER,
	StartingStaff.ENGINEER,
	StartingStaff.SCIENTIST,
	StartingStaff.ANALYST,
	&"",
]

## Stable id; the text keys derive from it.
var id: StringName = &""
## The threat category it belongs to.
var category: ThreatRules.Category = ThreatRules.Category.ENVIRONMENTAL
## Role id (StartingStaff) whose best team member rolls: the category's lead profession.
var role: StringName:
	get:
		return lead_role(category)
## The base difficulty, 0 to 3.
var difficulty: int = MIN_DIFFICULTY
## The setback on failure.
var setback: Setback = Setback.WASTED
## Reasons of its category (ThreatReasons keys) one of which the world must have; empty for any.
var needs: Array[StringName] = []
## Purposes (ExpeditionState.Purpose) it can happen on; empty for any (every event of the pool).
var purposes: Array[int] = []


## A new event [param event_id] of [param event_category] at base [param base_difficulty],
## costing [param event_setback] on failure; set needs after.
static func create(
	event_id: StringName,
	event_category: ThreatRules.Category,
	base_difficulty: int,
	event_setback: Setback
) -> FieldEventDef:
	var def := FieldEventDef.new()
	def.id = event_id
	def.category = event_category
	def.difficulty = base_difficulty
	def.setback = event_setback
	return def


## The profession that leads [param threat_category]'s checks; &"" for Operational.
static func lead_role(threat_category: ThreatRules.Category) -> StringName:
	return LEAD_ROLES[threat_category]


## True when it can happen on a trip of [param purpose] on a world of [param facts]: its
## category is above None there and the world has one of its needs.
func fits(purpose: int, facts: WorldFacts) -> bool:
	if not purposes.is_empty() and not purpose in purposes:
		return false
	var assessment: ThreatRules.Assessment = ThreatRules.assess(facts, category)
	if assessment.level == ThreatRules.Level.NONE:
		return false
	return (
		needs.is_empty()
		or needs.any(func(key: StringName) -> bool: return key in assessment.reasons)
	)


## True for a mild event: the lowest base difficulty and no needs. Only mild events happen on a
## world where no category's events fit.
func is_mild() -> bool:
	return difficulty == MIN_DIFFICULTY and needs.is_empty()


## The translation key of its [param part]: "TITLE", "SUCCESS", "FAILURE" or "REASON".
func text_key(part: String) -> String:
	return "FIELD_EVENT_%s_%s" % [String(id).to_upper(), part]
