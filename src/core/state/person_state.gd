class_name PersonState
extends RefCounted
## Saved state of one person on the roster (docs/content/m26-staff-and-money.md section 1): a
## name, a role fixed for life, a skill from 1 to 5, a salary per 30 days, the room they work in
## (or none) and the tick they arrive on base. Points at its RoleDef and room by id.
## M3 adds whether the Directorate lent them (no bed) and their injury with the recovery left.
## Saved shape: {"id", "name", "role", "skill", "salary_k", "room_id", "arrives_tick", "lent",
## "injury", "recovery_left", "appearance"} and the optional "lean"; "appearance" is an
## AppearanceRules record (docs/content/portraits.md, M8-01).
## M16-04 adds where the person stands and walks (cell, level, walk_state, purpose, dest,
## stay_ticks, path_index), all optional keys written only once the person has a position.
## Bible: docs/content/m26-staff-and-money.md sections 1 and 3, docs/content/base-3d.md section 9,
## technical-architecture.md#data-model,
## docs/content/m3-beyond-the-ring.md section 4 (lent soldiers, injuries)

## How hurt a person is (section 4): light heals in 2 days, serious in 8 (at 1x).
enum Injury { NONE, LIGHT, SERIOUS }
## Where the person is (base-3d.md section 6): in a room, on a path, or off base.
enum WalkState { AT_ROOM, WALKING, AWAY }
## Why the person walks. Only WORK and REST are used so far.
enum Purpose { WORK, REST, DRIFT, MUSTER, HOME }

## Lowest skill.
const MIN_SKILL: int = 1
## Highest skill.
const MAX_SKILL: int = 5
## Saved keys, in to_dict() order.
const _KEYS: Array[String] = [
	"id",
	"name",
	"role",
	"skill",
	"salary_k",
	"room_id",
	"arrives_tick",
	"lent",
	"injury",
	"recovery_left",
	"appearance"
]
## Saved names of the injuries, indexed by Injury value.
const INJURY_NAMES: Array[String] = ["none", "light", "serious"]
## Saved names of the walk states and purposes, indexed by value.
const WALK_STATE_NAMES: Array[String] = ["at_room", "walking", "away"]
const PURPOSE_NAMES: Array[String] = ["work", "rest", "drift", "muster", "home"]
## Level meaning "no position yet" (levels start at 1).
const NO_LEVEL: int = 0

## Unique id on the roster, e.g. &"person_1"; never reused.
var id: StringName = &""
## Display name with any title ("Dr Ana Ferreira"); never translated.
var name: String = ""
## Id of the person's RoleDef, e.g. &"role_scientist".
var role: StringName = &""
## Skill in the role, [constant MIN_SKILL] to [constant MAX_SKILL].
var skill: int = MIN_SKILL
## Salary per 30 days in $k, fixed at hiring (StaffRules.salary_for_skill()).
var salary_k: int = 0
## Id of the room the person works in, or &"" when Unassigned.
var room_id: StringName = &""
## Tick the person arrives on base; at or before the clock's tick they are on base.
var arrives_tick: int = 0
## True for a soldier the Directorate lent: billeted off-base, so no bed (section 4).
var lent: bool = false
## The person's injury; NONE when well.
var injury: Injury = Injury.NONE
## Recovery left, in ticks at normal (1x) speed; 0 when well.
var recovery_left: int = 0
## The appearance record (AppearanceRules), rolled once when the person was drawn.
var appearance: Dictionary = {}
## LeanRules.BASE or FIELD, copied from the candidate; empty for older saves and lent people.
## Saved as the optional key "lean", written only when set.
var lean: StringName = &""
## Cell on the base grid the person stands on; meaningful only when has_position().
var cell: Vector2i = Vector2i.ZERO
## Level the person stands on; [constant NO_LEVEL] until placed (WalkSystem places them).
var level: int = NO_LEVEL
## In a room, walking, or away.
var walk_state: WalkState = WalkState.AT_ROOM
## Why the person is walking, or last walked.
var purpose: Purpose = Purpose.WORK
## Destination cell of the walk, and its level (NO_LEVEL when none).
var dest: Vector2i = Vector2i.ZERO
var dest_level: int = NO_LEVEL
## Ticks left waiting (no path: retries when it runs out); counts down in WalkSystem.
var stay_ticks: int = 0
## Index of the person's cell on the current path (the path itself is not saved).
var path_index: int = 0


## True once the person has a position on the base.
func has_position() -> bool:
	return level != NO_LEVEL


## The person's cell and level as Vector3i(x, y, level).
func pos() -> Vector3i:
	return Vector3i(cell.x, cell.y, level)


## Puts the person on [param at] (x, y, level).
func place(at: Vector3i) -> void:
	cell = Vector2i(at.x, at.y)
	level = at.z


## The destination as Vector3i(x, y, level).
func dest_pos() -> Vector3i:
	return Vector3i(dest.x, dest.y, dest_level)


## True when the person has a room.
func is_assigned() -> bool:
	return not room_id.is_empty()


## True when the person is on base at tick [param now] (not still arriving).
func is_on_base(now: int) -> bool:
	return arrives_tick <= now


## Returns JSON-safe data for saving.
func to_dict() -> Dictionary:
	var data: Dictionary = _base_dict()
	if not lean.is_empty():
		data["lean"] = String(lean)
	if has_position() or walk_state == WalkState.AWAY:
		data.merge(_walk_dict())
	return data


func _walk_dict() -> Dictionary:
	return {
		"cell": [cell.x, cell.y],
		"level": level,
		"walk_state": WALK_STATE_NAMES[walk_state],
		"purpose": PURPOSE_NAMES[purpose],
		"dest": [dest.x, dest.y],
		"dest_level": dest_level,
		"stay_ticks": stay_ticks,
		"path_index": path_index,
	}


func _base_dict() -> Dictionary:
	return {
		"id": String(id),
		"name": name,
		"role": String(role),
		"skill": skill,
		"salary_k": salary_k,
		"room_id": String(room_id),
		"arrives_tick": arrives_tick,
		"lent": lent,
		"injury": INJURY_NAMES[injury],
		"recovery_left": recovery_left,
		"appearance": appearance.duplicate(),
	}


## True while the person is injured (off work until healed).
func is_injured() -> bool:
	return injury != Injury.NONE


## Builds a PersonState from saved [param data] (whole floats become ints). Missing or
## unreadable values keep their defaults. Call validate_dict() first for untrusted data.
static func from_dict(data: Dictionary) -> PersonState:
	var person := PersonState.new()
	person.id = StringName(str(data.get("id", "")))
	person.name = str(data.get("name", ""))
	person.role = StringName(str(data.get("role", "")))
	person.skill = clampi(RoomState.read_count(data.get("skill")), MIN_SKILL, MAX_SKILL)
	person.salary_k = RoomState.read_count(data.get("salary_k"))
	person.room_id = StringName(str(data.get("room_id", "")))
	person.arrives_tick = RoomState.read_count(data.get("arrives_tick"))
	person.lent = data.get("lent") == true
	person.injury = maxi(0, INJURY_NAMES.find(str(data.get("injury", "none")))) as Injury
	person.recovery_left = RoomState.read_count(data.get("recovery_left"))
	var record: Variant = data.get("appearance", {})
	var saved: Dictionary = record if record is Dictionary else {}
	person.appearance = AppearanceRules.from_saved(saved)
	person.lean = StringName(str(data.get("lean", "")))
	_read_walk(person, data)
	return person


static func _read_walk(person: PersonState, data: Dictionary) -> void:
	person.cell = _read_cell(data.get("cell"))
	person.level = RoomState.read_count(data.get("level"))
	person.walk_state = maxi(0, WALK_STATE_NAMES.find(str(data.get("walk_state")))) as WalkState
	person.purpose = maxi(0, PURPOSE_NAMES.find(str(data.get("purpose")))) as Purpose
	person.dest = _read_cell(data.get("dest"))
	person.dest_level = RoomState.read_count(data.get("dest_level"))
	person.stay_ticks = RoomState.read_count(data.get("stay_ticks"))
	person.path_index = RoomState.read_count(data.get("path_index"))


static func _read_cell(value: Variant) -> Vector2i:
	if not _is_cell(value):
		return Vector2i.ZERO
	var pair: Array = value
	return Vector2i(RoomState.read_count(pair[0]), RoomState.read_count(pair[1]))


static func _is_cell(value: Variant) -> bool:
	if not value is Array:
		return false
	var pair: Array = value
	return pair.size() == 2 and RoomState.is_count(pair[0]) and RoomState.is_count(pair[1])


## Errors in the optional walk keys of [param data]: each present key must be well formed.
static func _walk_errors(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for key: String in ["cell", "dest"]:
		if data.has(key) and not _is_cell(data[key]):
			errors.append("'%s' is not [x, y] of whole numbers" % key)
	for key: String in ["level", "dest_level", "stay_ticks", "path_index"]:
		if data.has(key) and not RoomState.is_count(data[key]):
			errors.append("'%s' is not a whole number of at least 0" % key)
	if data.has("walk_state") and not str(data["walk_state"]) in WALK_STATE_NAMES:
		errors.append("'walk_state' is not one of %s" % ", ".join(WALK_STATE_NAMES))
	if data.has("purpose") and not str(data["purpose"]) in PURPOSE_NAMES:
		errors.append("'purpose' is not one of %s" % ", ".join(PURPOSE_NAMES))
	return errors


## Returns human-readable errors for saved [param data], empty when it is valid: every key
## present; "lent" a bool; "injury" "none", "light" or "serious"; "id", "name" and "role"
## non-empty strings; "room_id" a string; "skill" a whole
## number from [constant MIN_SKILL] to [constant MAX_SKILL]; "salary_k", "arrives_tick" and
## "recovery_left" whole numbers of at least 0; "appearance" a valid AppearanceRules
## record; the walk keys ("cell", "level", "walk_state", "purpose", "dest", "dest_level",
## "stay_ticks", "path_index") and "lean" are optional and checked only when present. Role and room
## ids are checked against the content and the base by StaffSaveChecks.
static func validate_dict(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for key: String in _KEYS:
		if not data.has(key):
			errors.append("missing '%s'" % key)
	if not errors.is_empty():
		return errors
	for key: String in ["id", "name", "role"]:
		if not (data[key] is String and not str(data[key]).is_empty()):
			errors.append("'%s' is not a non-empty string" % key)
	if not data["room_id"] is String:
		errors.append("'room_id' is not a string")
	var skill_ok: bool = RoomState.is_count(data["skill"])
	if not (skill_ok and data["skill"] >= MIN_SKILL and data["skill"] <= MAX_SKILL):
		errors.append("'skill' is not a whole number from %d to %d" % [MIN_SKILL, MAX_SKILL])
	for key: String in ["salary_k", "arrives_tick", "recovery_left"]:
		if not RoomState.is_count(data[key]):
			errors.append("'%s' is not a whole number of at least 0" % key)
	if not data["lent"] is bool:
		errors.append("'lent' is not a bool")
	if not str(data["injury"]) in INJURY_NAMES or not data["injury"] is String:
		errors.append("'injury' is not one of %s" % ", ".join(INJURY_NAMES))
	if not data["appearance"] is Dictionary:
		errors.append("'appearance' is not a dictionary")
	else:
		var record: Dictionary = data["appearance"]
		errors.append_array(AppearanceRules.validate(record))
	errors.append_array(_walk_errors(data))
	if data.has("lean") and not LeanRules.is_saved(data["lean"]):
		errors.append("'lean' is not one of %s" % ", ".join(LeanRules.ALL))
	return errors
