class_name Dressing
extends RefCounted
## The props and work spots of one room type (M16-14), read from data/base3d/dressing/<def id>.json
## and checked on the way in. Everything is in the room's unrotated footprint: a cell (column, row
## from the top-left) plus an offset in metres from that cell's centre (x east, z south), and a yaw
## in degrees (0 faces south, +z; positive turns to the left seen from above). DressingRules turns
## them with the room. Design: docs/content/base-3d.md section 3
##
## JSON: {"room": def id, "props": [{"piece", "cell": [c, r], "at": [x, z], "y", "yaw", "scale",
## "slot"}], "spots": [{"cell": [c, r], "at": [x, z], "yaw", "seated"}]}. "at", "y", "yaw",
## "scale" (a number or [x, y, z]; for the unit pieces it is the size in metres), "slot" (the
## artefact slot a crate shows, see Prop.slot) and "seated" (a chair: the person works
## sitting) are optional. "rest_spots" (optional, same shape) are where people resting in the
## room sit: a bunk's edge, a bench.


## One prop: [member piece] at [member cell] + [member at], [member y] up, turned [member yaw]
## (radians) and scaled.
class Prop:
	extends RefCounted
	var piece: StringName = &""
	var cell: Vector2i = Vector2i.ZERO
	var at: Vector2 = Vector2.ZERO
	var y: float = 0.0
	var yaw: float = 0.0
	var scale: Vector3 = Vector3.ONE
	## Artefact slot this prop shows (-1 for a fixed prop): drawn only while the room holds more
	## artefacts than this number.
	var slot: int = -1


## One work spot: where a person stands or sits, facing [member yaw] (radians).
class Spot:
	extends RefCounted
	var cell: Vector2i = Vector2i.ZERO
	var at: Vector2 = Vector2.ZERO
	var yaw: float = 0.0
	## True when the person sits there (a chair at a desk): they work seated.
	var seated: bool = false


const DIR: String = "res://data/base3d/dressing/"

static var _cache: Dictionary[StringName, Dressing] = {}

## The room def id this dressing is for.
var room_def: StringName = &""
## The props.
var props: Array[Prop] = []
## The work spots.
var spots: Array[Spot] = []
## Where people resting in the room sit (bunk edges, benches).
var rest_spots: Array[Spot] = []
## Problems found while reading (empty when the file is well formed).
var errors: Array[String] = []


## The dressing of a room def, or null when the def has no file. Read once.
static func load_for(def_id: StringName) -> Dressing:
	if _cache.has(def_id):
		return _cache[def_id]
	var path: String = DIR + String(def_id) + ".json"
	if not FileAccess.file_exists(path):
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var out: Dressing = Dressing.new()
	if parsed is Dictionary:
		var dict: Dictionary = parsed
		out = from_dict(dict)
	else:
		out.errors.append("%s is not a JSON object" % path)
	_cache[def_id] = out
	return out


## Every def id that has a dressing file.
static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for file: String in DirAccess.get_files_at(DIR):
		if file.ends_with(".json"):
			out.append(StringName(file.get_basename()))
	out.sort()
	return out


## Reads a dressing from parsed JSON; problems go to [member errors].
static func from_dict(data: Dictionary) -> Dressing:
	var out := Dressing.new()
	out.room_def = StringName(str(data.get("room", "")))
	var props_in: Array = data.get("props", [])
	for entry: Variant in props_in:
		out._add_prop(entry)
	var spots_in: Array = data.get("spots", [])
	for entry: Variant in spots_in:
		out._add_spot(entry, out.spots)
	var rests_in: Array = data.get("rest_spots", [])
	for entry: Variant in rests_in:
		out._add_spot(entry, out.rest_spots)
	return out


func _add_prop(entry: Variant) -> void:
	var d: Dictionary = {}
	if entry is Dictionary:
		d = entry
	var prop := Prop.new()
	prop.piece = StringName(str(d.get("piece", "")))
	prop.cell = Vector2i(_vec(d.get("cell", null), Vector2(-1, -1)))
	prop.at = _vec(d.get("at", null), Vector2.ZERO)
	prop.y = _num(d.get("y", 0.0))
	prop.yaw = deg_to_rad(_num(d.get("yaw", 0.0)))
	prop.scale = _scale(d.get("scale", 1.0))
	prop.slot = int(_num(d.get("slot", -1)))
	if prop.piece == &"" or not d.has("cell"):
		errors.append("prop needs a piece and a cell: %s" % str(entry))
		return
	props.append(prop)


func _add_spot(entry: Variant, into: Array[Spot]) -> void:
	var d: Dictionary = {}
	if entry is Dictionary:
		d = entry
	var spot := Spot.new()
	spot.cell = Vector2i(_vec(d.get("cell", null), Vector2(-1, -1)))
	spot.at = _vec(d.get("at", null), Vector2.ZERO)
	spot.yaw = deg_to_rad(_num(d.get("yaw", 0.0)))
	spot.seated = d.get("seated", false) == true
	if not d.has("cell"):
		errors.append("spot needs a cell: %s" % str(entry))
		return
	into.append(spot)


static func _num(value: Variant) -> float:
	if value is float or value is int:
		var number: float = value
		return number
	return 0.0


static func _vec(value: Variant, fallback: Vector2) -> Vector2:
	if value is Array:
		var list: Array = value
		if list.size() == 2:
			return Vector2(_num(list[0]), _num(list[1]))
	return fallback


static func _scale(value: Variant) -> Vector3:
	if value is Array:
		var list: Array = value
		if list.size() == 3:
			return Vector3(_num(list[0]), _num(list[1]), _num(list[2]))
	return Vector3.ONE * (_num(value) if value is float or value is int else 1.0)
