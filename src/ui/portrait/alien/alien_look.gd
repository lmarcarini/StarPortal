class_name AlienLook
extends RefCounted
## The appearance record of somebody who is not staff: which people they belong to, what they
## do there, and the traits that tell them from the next one, rolled from a seed. Plain data,
## like the staff's record, and drawn by PortraitPainter: the same record always gives the same
## picture. A record of the Kindred is a human one (AppearanceRules) in their own clothes; the
## other peoples have traits of their own.
## Bible: docs/content/portraits.md ("Other peoples")

## What each people's members can be; the first is the plain one.
const ROLES: Dictionary[String, Array] = {
	"ushen": ["tender", "lampbearer", "elder"],
	"oru": ["trader", "boatman", "matriarch"],
	"ossar": ["acolyte", "warden", "envoy"],
	"kindred": ["weaver", "carter", "elder"],
}
## Number of options of each numbered trait, per people.
const TRAITS: Dictionary[String, Dictionary] = {
	"ushen": {"bark": 5, "eye": 4, "crown": 3, "veil": 5, "lichen": 3, "width": 3, "robe": 5},
	"oru": {"hide": 5, "eye": 4, "marks": 3, "fin": 3, "coat": 5, "width": 3},
	"ossar": {"hide": 4, "eye": 3, "crest": 3, "jaw": 3, "robe": 4, "width": 3},
}
const _KINDRED: String = "kindred"


## The record of a [param role] of [param people] seeded with [param seed_text]. An unknown role
## is rolled as the people's first; an unknown people gives an empty record.
static func roll(people: String, role: String, seed_text: String) -> Dictionary:
	if not ROLES.has(people):
		return {}
	var known: String = role if role in ROLES[people] else str(ROLES[people][0])
	if people == _KINDRED:
		return _kindred(known, seed_text)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%s" % [people, seed_text])
	var record: Dictionary = {"people": people, "role": known, "seed": seed_text}
	for key: String in TRAITS[people]:
		var options: int = TRAITS[people][key]
		record[key] = rng.randi_range(0, options - 1)
	return record


## A human record in Kindred clothes. Elders are old and wear their hair long; nobody has
## Earth's glasses or eye patches.
static func _kindred(role: String, seed_text: String) -> Dictionary:
	var record: Dictionary = AppearanceRules.roll_seeded(seed_text, "office")
	record["field"] = _KINDRED
	record["variant"] = role
	if record["accessory"] != "scar":
		record["accessory"] = "none"
	if record["hair"] in ["military", "buzz"]:
		record["hair"] = "messy"
	if role != "elder":
		return record
	record["age"] = "older"
	record["hair"] = "long"
	record["hair_colour"] = AppearanceRules.HAIR_COLOURS - 1 - absi(hash(seed_text)) % 2
	if record["sex"] == "male":
		record["facial_hair"] = "beard"
	return record
