class_name AncestryRules
extends RefCounted
## Where a person's family is from (docs/content/portraits.md, "Ancestry"): one people or two, drawn
## with the appearance record, whose skin, hair and eye colours follow it. A family of two peoples
## takes its colours from between them, and dark hair and eyes win over light ones.
## The faces themselves are the UI's (PersonAncestry). Rules only.
## Bible: docs/content/portraits.md

## Out of 100 people, how many have a family of two peoples.
const MIXED_PERCENT: int = 40
## Out of 100 people whose surname tells a people, how many are of it.
const NAMED_PERCENT: int = 85
## Out of 100 whose drawn hair or beard is rare among their people, how many get a likelier one.
const FIT_PERCENT: int = 85
## Each people: how common it is, then the weights of the skin tones, the natural hair colours and
## the eye colours (PortraitRamp: skin from fair to dark; hair brown, brown, light brown, dark
## blond, dark gold, blond, auburn, red, black; eyes blue, green, brown, dark, grey).
const PEOPLES: Dictionary[String, Dictionary] = {
	"italian":
	{
		"share": 10,
		"skin": [22, 52, 24, 2, 0, 0],
		"hair": [30, 26, 14, 5, 3, 2, 2, 1, 17],
		"eyes": [6, 12, 48, 30, 4],
	},
	"portuguese":
	{
		"share": 12,
		"skin": [24, 48, 26, 2, 0, 0],
		"hair": [26, 32, 18, 7, 3, 2, 2, 1, 9],
		"eyes": [6, 14, 52, 24, 4],
	},
	"irish":
	{
		"share": 7,
		"skin": [92, 8, 0, 0, 0, 0],
		"hair": [8, 14, 20, 14, 8, 6, 14, 14, 2],
		"eyes": [40, 28, 14, 2, 16],
	},
	"german":
	{
		"share": 7,
		"skin": [80, 20, 0, 0, 0, 0],
		"hair": [6, 14, 22, 20, 14, 18, 3, 2, 1],
		"eyes": [42, 18, 20, 2, 18],
	},
	"russian":
	{
		"share": 7,
		"skin": [82, 18, 0, 0, 0, 0],
		"hair": [8, 18, 24, 22, 10, 14, 2, 1, 1],
		"eyes": [36, 14, 22, 4, 24],
	},
	"lebanese":
	{
		"share": 8,
		"skin": [12, 46, 36, 6, 0, 0],
		"hair": [38, 18, 6, 2, 1, 1, 1, 0, 33],
		"eyes": [3, 12, 46, 36, 3],
	},
	"japanese":
	{
		"share": 8,
		"skin": [48, 48, 4, 0, 0, 0],
		"hair": [22, 5, 1, 0, 0, 0, 0, 0, 72],
		"eyes": [0, 0, 26, 74, 0],
	},
	"chinese":
	{
		"share": 7,
		"skin": [34, 52, 14, 0, 0, 0],
		"hair": [20, 3, 0, 0, 0, 0, 0, 0, 77],
		"eyes": [0, 0, 24, 76, 0],
	},
	"korean":
	{
		"share": 6,
		"skin": [62, 36, 2, 0, 0, 0],
		"hair": [22, 6, 1, 0, 0, 0, 0, 0, 71],
		"eyes": [0, 0, 26, 74, 0],
	},
	"peruvian":
	{
		"share": 7,
		"skin": [0, 4, 48, 42, 6, 0],
		"hair": [20, 4, 0, 0, 0, 0, 0, 0, 76],
		"eyes": [0, 0, 24, 76, 0],
	},
	"amazonian":
	{
		"share": 7,
		"skin": [0, 2, 40, 48, 10, 0],
		"hair": [14, 2, 0, 0, 0, 0, 0, 0, 84],
		"eyes": [0, 0, 16, 84, 0],
	},
	"west_african":
	{
		"share": 14,
		"skin": [0, 0, 1, 16, 45, 38],
		"hair": [30, 6, 1, 0, 0, 0, 0, 0, 63],
		"eyes": [0, 0, 26, 74, 0],
	},
	"indian":
	{
		"share": 7,
		"skin": [0, 4, 30, 44, 20, 2],
		"hair": [24, 4, 1, 0, 0, 0, 0, 0, 71],
		"eyes": [0, 1, 28, 71, 0],
	},
}
## Surnames that tell a people. Portuguese ones do not: in Brazil every people has them.
const SURNAMES: Dictionary[String, Array] = {
	"west_african": ["Okafor"],
	"japanese": ["Arai", "Tanaka", "Sato"],
	"italian": ["Rossi"],
	"lebanese": ["Haddad"],
	"irish": ["Clarke"],
	"russian": ["Kowalski", "Novak", "Kovacs", "Varga", "Petrova"],
	"german": ["Brandt", "Weber", "Keller", "Haas", "Lind", "Nilsen", "Ibsen", "Berg"],
}
## Peoples whose hair is seldom curly, and whose men seldom have a full beard.
const STRAIGHT_HAIRED: Array[String] = ["japanese", "chinese", "korean", "peruvian", "amazonian"]
## Peoples whose hair is tightly curled, and what they wear in place of hair that falls straight.
const TIGHT_HAIRED: Array[String] = ["west_african"]
const FALLING_HAIR: Array[String] = ["side", "messy", "long"]
const TIGHT_MEN: Array[String] = ["buzz", "military", "curly"]
## Adds this part of the plain mean of two peoples' weights to that of what they share.
const _EITHER: float = 0.12


## The generator of one person's family, from one draw of [param rng].
static func family_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var own := RandomNumberGenerator.new()
	own.seed = rng.randi()
	return own


## The people, or two, of someone called [param surname], drawn with [param rng].
static func draw(rng: RandomNumberGenerator, surname: String = "") -> Array[String]:
	var first: String = _any(rng)
	var named: String = people_of(surname)
	if rng.randi_range(1, 100) <= NAMED_PERCENT and not named.is_empty():
		first = named
	var second: String = _any(rng)
	return [first, second if rng.randi_range(1, 100) <= MIXED_PERCENT else first]


## The people that the last word of [param full_name] tells, or "".
static func people_of(full_name: String) -> String:
	var surname: String = full_name.get_slice(" ", full_name.get_slice_count(" ") - 1)
	for people: String in SURNAMES:
		if surname in SURNAMES[people]:
			return people
	return ""


## The weights of "skin", "hair" or "eyes" (the [param trait_name]) in a family of
## [param peoples].
static func weights(peoples: Array[String], trait_name: String) -> Array[int]:
	var one: Array = PEOPLES[peoples[0]][trait_name]
	var two: Array = PEOPLES[peoples[1]][trait_name]
	if trait_name == "skin" and peoples[0] != peoples[1]:
		return _between(one, two)
	var out: Array[int] = []
	for index: int in one.size():
		var a: float = float(str(one[index]))
		var b: float = float(str(two[index]))
		var shared: float = sqrt(a * b) + (a + b) * 0.5 * _EITHER
		out.append(maxi(1, roundi(shared * 10.0)) if trait_name != "skin" else roundi(a * 10.0))
	return out


## The families of [param record]: its own, or for a record saved before 2026-12-30 one that
## goes with its skin, always the same.
static func peoples(record: Dictionary) -> Array[String]:
	var first: String = record.get("ancestry", "")
	if PEOPLES.has(first):
		var second: String = record.get("ancestry_two", first)
		return [first, second if PEOPLES.has(second) else first]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(record))
	var skin: int = clampi(int(str(record.get("skin", 0))), 0, 5)
	var chances: Array[int] = []
	for people: String in PEOPLES:
		var tones: Array = PEOPLES[people]["skin"]
		chances.append(int(str(tones[skin])) * int(str(PEOPLES[people]["share"])))
	var found: String = PEOPLES.keys()[_index(rng, chances)]
	return [found, found]


## Changes hair and beard that are rare among [param record]'s peoples to likelier ones, most of
## the time, with [param rng].
static func fit_hair(record: Dictionary, rng: RandomNumberGenerator) -> void:
	var own: Array[String] = peoples(record)
	var fits: bool = rng.randi_range(1, 100) <= FIT_PERCENT
	var pick: int = rng.randi_range(0, 2)
	if not fits:
		return
	var is_man: bool = record["sex"] == "male"
	if own.all(func(people: String) -> bool: return people in STRAIGHT_HAIRED):
		if record["hair"] == "curly":
			record["hair"] = "messy" if is_man else "long"
		if record["facial_hair"] == "beard":
			record["facial_hair"] = ["none", "stubble", "moustache"][pick]
	elif own.all(func(people: String) -> bool: return people in TIGHT_HAIRED):
		if record["hair"] in FALLING_HAIR:
			record["hair"] = TIGHT_MEN[pick] if is_man else "curly"


## Errors of the ancestry of saved [param record]; none for a record without one.
static func validate(record: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for key: String in ["ancestry", "ancestry_two"]:
		if record.has(key) and not PEOPLES.has(str(record[key])):
			errors.append("appearance '%s' is not a known people" % key)
	return errors


static func _any(rng: RandomNumberGenerator) -> String:
	var shares: Array[int] = []
	for people: String in PEOPLES:
		shares.append(int(str(PEOPLES[people]["share"])))
	return PEOPLES.keys()[_index(rng, shares)]


## The chances of each tone halfway between one parent's and the other's.
static func _between(one: Array, two: Array) -> Array[int]:
	var out: Array[int] = [0, 0, 0, 0, 0, 0]
	for a: int in one.size():
		for b: int in two.size():
			var both: int = int(str(one[a])) * int(str(two[b]))
			out[(a + b) / 2] += both
			out[(a + b + 1) / 2] += both
	return out


static func _index(rng: RandomNumberGenerator, chances: Array[int]) -> int:
	return maxi(0, rng.rand_weighted(PackedFloat32Array(chances)))
