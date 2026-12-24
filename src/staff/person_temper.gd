class_name PersonTemper
extends RefCounted
## The hidden temper of a person (owner, 2026-12-24): how they speak on the radio. It is never
## shown and changes no number. It comes from who they are (id and name), so it is the same in
## every save and needs no saved key.
## Bible: docs/content/recruitment.md (Hidden temper)

## The tempers.
enum Temper { STEADY, CHEERFUL, DRY, WARY, CURIOUS }

## Names used in text keys and saves, indexed by Temper value.
const NAMES: Array[String] = ["steady", "cheerful", "dry", "wary", "curious"]


## The temper of [param person].
static func of(person: PersonState) -> Temper:
	var roll: int = hash("temper %s %s" % [person.id, person.name])
	return posmod(roll, NAMES.size()) as Temper
