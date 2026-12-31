class_name TripPage
extends RefCounted
## The saved page of one trip through the Ring for the location record's Expedition history
## (M12-04, docs/content/location-record.md section 5): the team number, the world, the
## purpose, who went (leader first, with their professions), when it left and ended, each field
## day's event with its check and outcome, what each member added to the record, the injuries
## and how it ended. Written as the trip goes (TripPages); a page stays "away" until the team
## is home, rescued or lost.
## Saved shape: {"number", "world_id", "purpose": PURPOSE_NAMES, "departed_tick", "ended_tick"
## (-1 while away), "outcome": OUTCOMES, "people": [{"id", "name", "role"}], "days":
## [{"event_id" ("" for a quiet day), "roller", "outcome", "untrained" (optional): true, "chance"
## (optional): the check's success chance in percent, "conditions" (optional): the
## KitDef.Condition values that turned the team back}],
## "added": {person id: [fact name]},
## "injuries": {person id: "light" | "serious" | "critical" | "deceased"}, "photo_pose" (optional,
## written when >= 0), "brought" (optional, written when not empty): [{"kind", "id", "n" for
## specimens}]}.
## Bible: docs/content/location-record.md section 5 (Expedition history)

## How a trip ended; "away" while it runs.
const OUTCOMES: Array[String] = ["away", "success", "failed", "early", "rescued", "lost"]
## Injuries a page records.
const INJURIES: Array[String] = ["light", "serious", "critical", "deceased"]

## The outcomes with photos: not away, and not lost with the camera.
const PHOTO_OUTCOMES: Array[String] = ["success", "failed", "early", "rescued"]

## The team number (T-n).
var number: int = 0
## The world.
var world_id: StringName = &""
## The purpose (ExpeditionState.Purpose).
var purpose: int = ExpeditionState.Purpose.NONE
## Ticks it left and ended (-1 while away).
var departed_tick: int = 0
var ended_tick: int = -1
## One of OUTCOMES.
var outcome: String = "away"
## Who went, leader first: {"id", "name", "role"}.
var people: Array[Dictionary] = []
## One entry per field day: {"event_id", "roller", "outcome"}, "untrained" when who rolled had not
## the check's profession, the check's "chance", or the "conditions" that turned the team back.
var days: Array[Dictionary] = []
## Saved fact names each member added, by person id.
var added: Dictionary = {}
## Injuries by person id (INJURIES).
var injuries: Dictionary = {}
## Everything the team brought home, most important first (TripFinds): {"kind", "id"}, and "n"
## for specimens. Empty while away, and on a page saved before finds were kept.
var brought: Array[Dictionary] = []
## The index of this trip among the world's trips: the seed of the camera angles of its ground
## photos (DroneGroundPose), so the photos are drawn again, never stored. -1 for a page saved
## before ground photos: it has none.
var photo_pose: int = -1


## True while the trip runs.
func is_open() -> bool:
	return outcome == "away"


## True when the team brought ground photos home: it came back (or was rescued) and the page
## has a pose index.
func has_photos() -> bool:
	return photo_pose >= 0 and outcome in PHOTO_OUTCOMES


## The name of [param person_id] on this page; "" when not on it.
func name_of(person_id: String) -> String:
	for person: Dictionary in people:
		if str(person.get("id", "")) == person_id:
			return str(person.get("name", ""))
	return ""


## The profession of the person called [param person_name] on this page; &"" when not on it.
func role_of(person_name: String) -> StringName:
	for person: Dictionary in people:
		if str(person.get("name", "")) == person_name:
			return StringName(str(person.get("role", "")))
	return &""


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	var data: Dictionary = {
		"number": number,
		"world_id": String(world_id),
		"purpose": PurposeRules.name_of(purpose),
		"departed_tick": departed_tick,
		"ended_tick": ended_tick,
		"outcome": outcome,
		"people": people.duplicate(true),
		"days": days.duplicate(true),
		"added": added.duplicate(true),
		"injuries": injuries.duplicate(true),
	}
	if photo_pose >= 0:
		data["photo_pose"] = photo_pose
	if not brought.is_empty():
		data["brought"] = brought.duplicate(true)
	return data


## Builds a page from saved [param data]. Call validate_dict() first.
static func from_dict(data: Dictionary) -> TripPage:
	var page := TripPage.new()
	page.number = type_convert(data.get("number", 0), TYPE_INT)
	page.world_id = StringName(str(data.get("world_id", "")))
	page.purpose = PurposeRules.from_name(str(data.get("purpose", "none")))
	page.departed_tick = type_convert(data.get("departed_tick", 0), TYPE_INT)
	page.ended_tick = type_convert(data.get("ended_tick", -1), TYPE_INT)
	page.outcome = str(data.get("outcome", "away"))
	page.people = _objects(data.get("people", []))
	page.days = _objects(data.get("days", []))
	for day: Dictionary in page.days:  # JSON reads every number back as a float
		if day.has("chance"):
			day["chance"] = type_convert(day["chance"], TYPE_INT)
		if day.get("conditions") is Array:
			var conditions: Array = day["conditions"]
			day["conditions"] = conditions.map(
				func(c: Variant) -> int: return type_convert(c, TYPE_INT)
			)
	page.brought = _objects(data.get("brought", []))
	for find: Dictionary in page.brought:
		if find.has("n"):  # JSON reads every number back as a float
			find["n"] = type_convert(find["n"], TYPE_INT)
	page.added = _dict_copy(data.get("added", {}))
	page.injuries = _dict_copy(data.get("injuries", {}))
	page.photo_pose = type_convert(data.get("photo_pose", -1), TYPE_INT)
	return page


## Errors for saved [param data], empty when valid: a team number of at least 1, a world id,
## a known purpose and outcome, ticks, "people" and "days" arrays of objects, "added" and
## "injuries" objects (injuries among INJURIES), an optional "photo_pose" of at least 0 and an
## optional "brought" array of objects with a kind and an id.
static func validate_dict(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var number_value: Variant = data.get("number")
	if not (JsonLimits.is_exact_int(number_value) and number_value >= 1):
		errors.append("trip 'number' is not a whole number of at least 1")
	if not data.get("world_id") is String:
		errors.append("trip 'world_id' is not a string")
	if not ExpeditionState.PURPOSE_NAMES.has(data.get("purpose")):
		errors.append("trip 'purpose' is not a purpose")
	if not OUTCOMES.has(data.get("outcome")):
		errors.append("trip 'outcome' is not one of %s" % str(OUTCOMES))
	for key: String in ["departed_tick", "ended_tick"]:
		if not (JsonLimits.is_exact_int(data.get(key)) and data[key] >= -1):
			errors.append("trip '%s' is not -1 or a tick" % key)
	for key: String in ["people", "days"]:
		if not _is_object_list(data.get(key)):
			errors.append("trip '%s' is not an array of objects" % key)
	if (
		data.has("photo_pose")
		and not (JsonLimits.is_exact_int(data["photo_pose"]) and data["photo_pose"] >= 0)
	):
		errors.append("trip 'photo_pose' is not a whole number of at least 0")
	if data.has("brought") and not _is_find_list(data["brought"]):
		errors.append("trip 'brought' is not an array of finds")
	if not data.get("added") is Dictionary:
		errors.append("trip 'added' is not an object")
	var injury_data: Variant = data.get("injuries")
	if not injury_data is Dictionary:
		errors.append("trip 'injuries' is not an object")
		return errors
	var injury_dict: Dictionary = injury_data
	for value: Variant in injury_dict.values():
		if not value in INJURIES:
			errors.append("trip 'injuries' are not among %s" % str(INJURIES))
			break
	return errors


static func _dict_copy(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var dict: Dictionary = value
	return dict.duplicate(true)


static func _objects(value: Variant) -> Array[Dictionary]:
	var objects: Array[Dictionary] = []
	if not value is Array:
		return objects
	var entries: Array = value
	for entry: Variant in entries:
		if entry is Dictionary:
			var entry_dict: Dictionary = entry
			objects.append(entry_dict.duplicate(true))
	return objects


static func _is_find_list(value: Variant) -> bool:
	if not _is_object_list(value):
		return false
	var list: Array = value
	return list.all(
		func(entry: Dictionary) -> bool:
			if (
				entry.get("kind") == TripFinds.SPECIMENS
				and not JsonLimits.is_exact_int(entry.get("n"))
			):
				return false
			return entry.get("kind") is String and entry.get("id") is String
	)


static func _is_object_list(value: Variant) -> bool:
	if not value is Array:
		return false
	var list: Array = value
	return list.all(func(entry: Variant) -> bool: return entry is Dictionary)
