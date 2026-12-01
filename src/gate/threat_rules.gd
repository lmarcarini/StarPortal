class_name ThreatRules
extends RefCounted
## The threat categories of a world, each with a level (None, Low, Moderate or High) and its
## reasons, derived from its true facts alone (ThreatReasons.findings: a category's level is
## the highest of its reasons). Environmental, Biological, Hostile, Technological and Anomalous
## feed the field checks from the start; Inhabitants is real from the first but shown only once
## people have been found on any world; Operational is logistics (the Ring site, water, gravity,
## day length) with a level and notes but no check. The world's single threat
## (WorldFacts.threat, read by the dice, the drone and the report) is the highest check
## category, Inhabitants included, shown or not. Pure static.
## Bible: docs/content/location-record.md section 3 (threat categories) and section 9

## A threat category. INHABITANTS is hidden until people are found; OPERATIONAL has no check.
enum Category {
	ENVIRONMENTAL,
	BIOLOGICAL,
	HOSTILE,
	TECHNOLOGICAL,
	ANOMALOUS,
	INHABITANTS,
	OPERATIONAL,
}
## How dangerous one category is.
enum Level { NONE, LOW, MODERATE, HIGH }

## The categories a field check can roll against, in panel order.
const CHECK_CATEGORIES: Array[Category] = [
	Category.ENVIRONMENTAL,
	Category.BIOLOGICAL,
	Category.HOSTILE,
	Category.TECHNOLOGICAL,
	Category.ANOMALOUS,
	Category.INHABITANTS,
]
## The single threat each level makes (indexed by Level): None counts as LOW, since
## WorldDef.Threat has no None.
const _WORLD_THREAT: Array[WorldDef.Threat] = [
	WorldDef.Threat.LOW, WorldDef.Threat.LOW, WorldDef.Threat.MED, WorldDef.Threat.HIGH
]
const _CATEGORY_KEYS: Array[StringName] = [
	&"THREAT_CATEGORY_ENVIRONMENTAL",
	&"THREAT_CATEGORY_BIOLOGICAL",
	&"THREAT_CATEGORY_HOSTILE",
	&"THREAT_CATEGORY_TECHNOLOGICAL",
	&"THREAT_CATEGORY_ANOMALOUS",
	&"THREAT_CATEGORY_INHABITANTS",
	&"THREAT_CATEGORY_OPERATIONAL",
]
const _LEVEL_KEYS: Array[StringName] = [
	&"THREAT_LEVEL_NONE", &"THREAT_LEVEL_LOW", &"THREAT_LEVEL_MODERATE", &"THREAT_LEVEL_HIGH"
]


## One category of one world: its level and the reasons for it (translation keys, in a fixed
## order). For OPERATIONAL the reasons are notes and may include some at NONE.
class Assessment:
	extends RefCounted
	## The category assessed.
	var category: Category = Category.ENVIRONMENTAL
	## The highest level of its reasons; NONE with no reason.
	var level: Level = Level.NONE
	## The reasons, as ThreatReasons keys.
	var reasons: Array[StringName] = []


## The assessment of [param category] on [param facts].
static func assess(facts: WorldFacts, category: Category) -> Assessment:
	var assessment := Assessment.new()
	assessment.category = category
	var found: Dictionary[StringName, int] = ThreatReasons.findings(facts, category)
	for key: StringName in found:
		assessment.reasons.append(key)
		assessment.level = maxi(assessment.level, found[key]) as Level
	return assessment


## The level of [param category] on [param facts].
static func level_of(facts: WorldFacts, category: Category) -> Level:
	return assess(facts, category).level


## The check categories the player sees, in panel order: the first five, and INHABITANTS once
## [param people_found] (people have been found on any world). Never OPERATIONAL.
static func visible_categories(people_found: bool) -> Array[Category]:
	var shown: Array[Category] = CHECK_CATEGORIES.duplicate()
	if not people_found:
		shown.erase(Category.INHABITANTS)
	return shown


## The assessments of the visible check categories of [param facts] (visible_categories).
static func panel(facts: WorldFacts, people_found: bool) -> Array[Assessment]:
	var assessments: Array[Assessment] = []
	for category: Category in visible_categories(people_found):
		assessments.append(assess(facts, category))
	return assessments


## The highest level of any check category of [param facts], INHABITANTS included.
static func highest_level(facts: WorldFacts) -> Level:
	var highest: Level = Level.NONE
	for category: Category in CHECK_CATEGORIES:
		highest = maxi(highest, level_of(facts, category)) as Level
	return highest


## The single threat of [param facts]: the highest check category as a WorldDef.Threat
## (None and Low are LOW, Moderate is MED, High is HIGH). Never UNKNOWN.
static func world_threat(facts: WorldFacts) -> WorldDef.Threat:
	return to_world_threat(highest_level(facts))


## The single threat [param level] makes.
static func to_world_threat(level: Level) -> WorldDef.Threat:
	return _WORLD_THREAT[level]


## Translation key of [param category]'s name.
static func category_key(category: Category) -> StringName:
	return _CATEGORY_KEYS[category]


## Translation key of [param level]'s name.
static func level_key(level: Level) -> StringName:
	return _LEVEL_KEYS[level]
