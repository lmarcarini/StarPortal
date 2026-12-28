class_name FieldCheck
extends RefCounted
## Pure rules of a field event's check (docs/content/m3-beyond-the-ring.md section 4, Risk
## model; location-record.md section 3): the best person of the event category's lead
## profession rolls Success = 50% + 15% x (skill - difficulty), between 10% and 95%, where
## difficulty is the event's base plus the location's one threat level (the highest of its
## categories, None 0 to High 3; M18).
## A seriously injured person counts as skill 1; with no one of the role on the team, someone else
## steps in (stand_in()) at skill 0 and carries the risk, never below UNTRAINED_MIN_PERCENT (owner,
## 2026-12-28: a weak specialist beats none). Each other member of the role (a backup, not
## seriously injured) adds BACKUP_PERCENT before the bounds (M10-07).
## Bible: docs/content/m3-beyond-the-ring.md section 4; m10-many-teams.md section 4;
## location-record.md section 3

## Chance at skill equal to difficulty, and per point of difference, in percent.
const BASE_PERCENT: int = 50
const STEP_PERCENT: int = 15
## Chance each backup of the role adds, in percent (M10-07).
const BACKUP_PERCENT: int = 5
## Bounds of the chance, in percent.
const MIN_PERCENT: int = 10
const MAX_PERCENT: int = 95
## Lowest chance of someone untrained, below a specialist's.
const UNTRAINED_MIN_PERCENT: int = 5
## Chance of every check on the scripted first trip (M14-04): the roll (0 to 99) always passes.
const SCRIPTED_PERCENT: int = 100


## The success chance in percent at [param skill] against [param difficulty], with
## [param backups] other members of the role helping and at least [param lowest].
static func chance(skill: int, difficulty: int, backups: int = 0, lowest: int = MIN_PERCENT) -> int:
	var percent: int = BASE_PERCENT + STEP_PERCENT * (skill - difficulty)
	percent += BACKUP_PERCENT * maxi(0, backups)
	return clampi(percent, lowest, MAX_PERCENT)


## [param percent] as it stands on [param plan]'s trip: forced to 100 on the scripted first
## trip (M14-04), which cannot fail.
static func for_trip(plan: ExpeditionState, percent: int) -> int:
	return SCRIPTED_PERCENT if plan.scripted else percent


## [param def]'s difficulty on a world of [param facts]: its base plus the location's one threat
## level, whatever the event's category (ThreatRules.highest_level: None 0, Low 1, Moderate 2,
## High 3; m18-simple-record.md section 1, item 4).
static func difficulty(def: FieldEventDef, facts: WorldFacts) -> int:
	return def.difficulty + ThreatRules.highest_level(facts)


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


## Who of [param members] steps in when nobody has the check's role: one of the least hurt, drawn
## with [param rng]; null only with nobody there.
static func stand_in(members: Array[PersonState], rng: RandomNumberGenerator) -> PersonState:
	var fittest: Array[PersonState] = []
	for person: PersonState in members:
		if not fittest.is_empty() and person.injury > fittest[0].injury:
			continue
		if not fittest.is_empty() and person.injury < fittest[0].injury:
			fittest.clear()
		fittest.append(person)
	return null if fittest.is_empty() else fittest[rng.randi_range(0, fittest.size() - 1)]


## The members of [param members] of [param role] other than [param roller] who back the roll
## up: everyone of the role but the seriously injured.
static func backups(members: Array[PersonState], role: StringName, roller: PersonState) -> int:
	var count: int = 0
	for person: PersonState in members:
		var helps: bool = person.injury < PersonState.Injury.SERIOUS
		if person != roller and person.role == role and helps:
			count += 1
	return count


## The check skill [param person] rolls with: 0 when null.
static func skill_of(person: PersonState) -> int:
	return 0 if person == null else InjuryRules.check_skill(person)


## True when a roll of [param roll] (0 to 99) succeeds at [param percent].
static func succeeds(roll: int, percent: int) -> bool:
	return roll < percent
