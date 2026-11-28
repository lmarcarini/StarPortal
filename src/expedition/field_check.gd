class_name FieldCheck
extends RefCounted
## Pure rules of a field event's check (docs/content/m3-beyond-the-ring.md section 4, Risk
## model): the team's best person in the event's role rolls
## Success = 50% + 15% x (skill - difficulty), between 10% and 95%, where difficulty is the
## event's own, +1 on MED worlds, +2 on HIGH, +1 if airless or below -20 °C (true facts).
## A seriously injured person counts as skill 1; with no one of the role on the team, the
## check is rolled at skill 0. Each other member of the role (a backup, not seriously injured)
## adds BACKUP_PERCENT before the bounds (M10-07).
## Bible: docs/content/m3-beyond-the-ring.md section 4; m10-many-teams.md section 4

## Chance at skill equal to difficulty, and per point of difference, in percent.
const BASE_PERCENT: int = 50
const STEP_PERCENT: int = 15
## Chance each backup of the role adds, in percent (M10-07).
const BACKUP_PERCENT: int = 5
## Bounds of the chance, in percent.
const MIN_PERCENT: int = 10
const MAX_PERCENT: int = 95
## Difficulty added by the world's true threat, indexed by WorldDef.Threat (UNKNOWN, LOW, MED,
## HIGH).
const THREAT_MODIFIER: Array[int] = [0, 0, 1, 2]
## Difficulty added on an airless or very cold world (SurvivalRules.is_harsh).
const HARSH_MODIFIER: int = 1


## The success chance in percent at [param skill] against [param difficulty], with
## [param backups] other members of the role helping.
static func chance(skill: int, difficulty: int, backups: int = 0) -> int:
	var percent: int = BASE_PERCENT + STEP_PERCENT * (skill - difficulty)
	percent += BACKUP_PERCENT * maxi(0, backups)
	return clampi(percent, MIN_PERCENT, MAX_PERCENT)


## [param def]'s difficulty on a world of [param facts], with the section 4 modifiers.
static func difficulty(def: FieldEventDef, facts: WorldFacts) -> int:
	var result: int = def.difficulty
	result += THREAT_MODIFIER[clampi(facts.threat, 0, THREAT_MODIFIER.size() - 1)]
	if SurvivalRules.is_harsh(facts):
		result += HARSH_MODIFIER
	return result


## The member of [param members] of [param role] with the best check skill (the first on a
## tie), or null when none has that role.
static func roller(members: Array[PersonState], role: StringName) -> PersonState:
	var best: PersonState = null
	for person: PersonState in members:
		if person.role != role:
			continue
		if best == null or InjuryRules.check_skill(person) > InjuryRules.check_skill(best):
			best = person
	return best


## The members of [param members] of [param role] other than [param roller] who back the roll
## up: everyone of the role but the seriously injured.
static func backups(members: Array[PersonState], role: StringName, roller: PersonState) -> int:
	var count: int = 0
	for person: PersonState in members:
		var helps: bool = person.injury != PersonState.Injury.SERIOUS
		if person != roller and person.role == role and helps:
			count += 1
	return count


## The check skill [param person] rolls with: 0 when null.
static func skill_of(person: PersonState) -> int:
	return 0 if person == null else InjuryRules.check_skill(person)


## True when a roll of [param roll] (0 to 99) succeeds at [param percent].
static func succeeds(roll: int, percent: int) -> bool:
	return roll < percent
