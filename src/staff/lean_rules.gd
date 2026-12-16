class_name LeanRules
extends RefCounted
## Pure rules of a person's lean (owner decision 2026-12-16,
## docs/content/m26-staff-and-money.md section 2): every candidate leans Base or Field.
## Base counts one skill point more in their room's work (research and build speed); Field
## counts one more in expedition checks. Shown on the candidate card, kept when hired.
## Bible: docs/content/m26-staff-and-money.md section 2

## Lean: one skill point more in room work.
const BASE: StringName = &"base"
## Lean: one skill point more in expedition checks.
const FIELD: StringName = &"field"
## Every lean, in order; a saved lean must be one of these or empty.
const ALL: Array[StringName] = [BASE, FIELD]
## Skill points a lean adds where it applies.
const BONUS: int = 1


## The lean of a drawn candidate named [param display_name]: taken from the name's hash, so
## it needs no draw from the recruitment stream (earlier seeded lists stay the same).
static func for_name(display_name: String) -> StringName:
	return ALL[absi(display_name.hash()) % ALL.size()]


## True when saved [param value] is a String naming a known lean, or empty (no lean).
static func is_saved(value: Variant) -> bool:
	if not value is String:
		return false
	var lean := StringName(str(value))
	return lean.is_empty() or lean in ALL


## The skill [param person] counts as in their room's work: skill, plus BONUS when Base.
static func room_skill(person: PersonState) -> int:
	return person.skill + (BONUS if person.lean == BASE else 0)


## The skill points [param person]'s lean adds to an expedition check: BONUS when Field.
static func field_bonus(person: PersonState) -> int:
	return BONUS if person.lean == FIELD else 0
