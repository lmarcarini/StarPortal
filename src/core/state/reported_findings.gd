class_name ReportedFindings
extends RefCounted
## What each world's reports to the government have already been paid for
## (ReportWorldCommand, M11-07): per world, per finding, the share of its full value paid (the
## percent its state of knowledge paid: 10, 50 or 100) and the rate it is paid at (the percent of
## its value fixed when it was first reported: 200 for the first of its kind, then lower), with
## its kind, so a later report pays only the difference and each kind's repeats count across
## worlds. Saved shape: {world id: {finding id: {"kind": text, "percent": 1..100,
## "rate": 1..1000}}}.
## Bible: docs/content/location-record.md section 6 (reports)

## Most a stored rate may be, in percent.
const MAX_RATE: int = 1000


## One finding already reported.
class Paid:
	extends RefCounted
	## The kind of finding ("climate:frozen", "animals"), counted for repeats.
	var kind: String = ""
	## Share of the full value paid so far, in percent.
	var percent: int = 0
	## The rate it is paid at, in percent of its full value.
	var rate: int = 100


## The paid findings, by world id, then by finding id.
var by_world: Dictionary[StringName, Dictionary] = {}


## The paid record of [param finding_id] on [param world_id], or null when never reported.
func paid_of(world_id: StringName, finding_id: String) -> Paid:
	var findings: Dictionary = by_world.get(world_id, {})
	return findings.get(finding_id)


## Records [param finding_id] on [param world_id] as paid up to [param paid].
func record(world_id: StringName, finding_id: String, paid: Paid) -> void:
	if not by_world.has(world_id):
		by_world[world_id] = {}
	by_world[world_id][finding_id] = paid


## The number of worlds other than [param world_id] with a finding of [param kind] reported.
func worlds_with_kind(kind: String, world_id: StringName) -> int:
	var count: int = 0
	for other: StringName in by_world:
		if other == world_id:
			continue
		for finding_id: String in by_world[other]:
			var paid: Paid = by_world[other][finding_id]
			if paid.kind == kind:
				count += 1
				break
	return count


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	var data: Dictionary = {}
	for world_id: StringName in by_world:
		var findings: Dictionary = {}
		for finding_id: String in by_world[world_id]:
			var paid: Paid = by_world[world_id][finding_id]
			findings[finding_id] = {"kind": paid.kind, "percent": paid.percent, "rate": paid.rate}
		data[String(world_id)] = findings
	return data


## Builds the record from saved [param value]; unreadable entries are dropped.
static func from_dict(value: Variant) -> ReportedFindings:
	var reported := ReportedFindings.new()
	if not value is Dictionary:
		return reported
	var data: Dictionary = value
	for world_id: Variant in data:
		if not data[world_id] is Dictionary:
			continue
		var findings: Dictionary = data[world_id]
		for finding_id: Variant in findings:
			if not findings[finding_id] is Dictionary:
				continue
			var entry: Dictionary = findings[finding_id]
			var paid := Paid.new()
			paid.kind = str(entry.get("kind", ""))
			paid.percent = type_convert(entry.get("percent", 0), TYPE_INT)
			paid.rate = type_convert(entry.get("rate", 100), TYPE_INT)
			reported.record(StringName(str(world_id)), str(finding_id), paid)
	return reported


## Errors for saved [param value], empty when valid: an object of non-empty world ids, each an
## object of non-empty finding ids, each with a non-empty "kind", "percent" a whole number from
## 1 to 100 and "rate" a whole number from 1 to MAX_RATE.
static func validate_dict(value: Variant) -> Array[String]:
	if not value is Dictionary:
		return ["'reported' is not an object"]
	var errors: Array[String] = []
	var data: Dictionary = value
	for world_id: Variant in data:
		if str(world_id).is_empty() or not data[world_id] is Dictionary:
			errors.append("reported of '%s' is not an object of a world id" % world_id)
			continue
		var findings: Dictionary = data[world_id]
		for finding_id: Variant in findings:
			var where := "reported %s/%s" % [world_id, finding_id]
			if str(finding_id).is_empty() or not findings[finding_id] is Dictionary:
				errors.append("%s is not an object of a finding id" % where)
				continue
			var entry: Dictionary = findings[finding_id]
			errors.append_array(_entry_errors(where, entry))
	return errors


static func _entry_errors(where: String, entry: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var kind: Variant = entry.get("kind")
	if not kind is String or str(kind).is_empty():
		errors.append("%s kind is not a non-empty string" % where)
	if not _is_whole_in(entry.get("percent"), 1, 100):
		errors.append("%s percent is not a whole number from 1 to 100" % where)
	if not _is_whole_in(entry.get("rate"), 1, MAX_RATE):
		errors.append("%s rate is not a whole number from 1 to %d" % [where, MAX_RATE])
	return errors


static func _is_whole_in(value: Variant, low: int, high: int) -> bool:
	if not JsonLimits.is_exact_int(value):
		return false
	var number: float = value
	return number >= low and number <= high
