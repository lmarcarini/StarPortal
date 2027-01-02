class_name HeldTrouble
extends RefCounted
## A field event that went wrong and whose setback has not landed yet (ExpeditionState.trouble):
## the team is waiting for a word from the base, or is cut off until its day ends (FieldTrouble).
## Saved shape: {"event_id", "setback": FieldEventDef.SETBACK_NAMES, "roller_id", "called": bool,
## "dialled" (optional, written when true), "risked" (optional, written when true),
## "chance" (optional, written when known)}.
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Trouble during the day)

## The field event (FieldEvents id).
var event_id: StringName = &""
## The setback of the failed check, before the team softens it (ExpeditionFieldDay.softened).
var setback: FieldEventDef.Setback = FieldEventDef.Setback.WASTED
## Person id of who rolled; &"" when nobody was there (or, in older saves, nobody of the
## profession).
var roller_id: StringName = &""
## True once the leader has called the base about it.
var called: bool = false
## True once the team has opened its own Ring to call about it, answered or not.
var dialled: bool = false
## True once the base told the team to take the risk: the check is rolled again on the next tick.
var risked: bool = false
## The success chance of the check, in percent; -1 when unknown (an older save).
var chance: int = -1


## A new trouble from the failed check of [param event] by [param roller] (null for no one).
static func create(
	event: StringName, cost: FieldEventDef.Setback, roller: PersonState
) -> HeldTrouble:
	var trouble := HeldTrouble.new()
	trouble.event_id = event
	trouble.setback = cost
	trouble.roller_id = &"" if roller == null else roller.id
	return trouble


## The chance, in percent, that taking the risk works: the check's own, or the lowest there is
## when that is unknown.
func risk_percent() -> int:
	return chance if chance >= 0 else FieldCheck.MIN_PERCENT


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	var data: Dictionary = {
		"event_id": String(event_id),
		"setback": FieldEventDef.SETBACK_NAMES[setback],
		"roller_id": String(roller_id),
		"called": called,
	}
	if dialled:
		data["dialled"] = true
	if risked:
		data["risked"] = true
	if chance >= 0:
		data["chance"] = chance
	return data


## Builds one from saved [param data]; null when there is none. Call errors() first.
static func from_value(data: Variant) -> HeldTrouble:
	if not data is Dictionary:
		return null
	var entry: Dictionary = data
	var trouble := HeldTrouble.new()
	trouble.event_id = StringName(str(entry.get("event_id", "")))
	var index: int = FieldEventDef.SETBACK_NAMES.find(str(entry.get("setback", "")))
	trouble.setback = maxi(0, index) as FieldEventDef.Setback
	trouble.roller_id = StringName(str(entry.get("roller_id", "")))
	trouble.called = entry.get("called", false) == true
	trouble.dialled = entry.get("dialled", false) == true
	trouble.risked = entry.get("risked", false) == true
	trouble.chance = type_convert(entry.get("chance", -1), TYPE_INT)
	return trouble


## Errors for saved [param data], empty when valid: a known event and setback, a roller id and
## whether the leader called.
static func errors(data: Variant) -> Array[String]:
	if not data is Dictionary:
		return ["'trouble' is not an object"]
	var entry: Dictionary = data
	var is_valid: bool = (
		entry.get("event_id") is String
		and FieldEvents.find(StringName(str(entry["event_id"]))) != null
		and entry.get("setback") is String
		and FieldEventDef.SETBACK_NAMES.has(str(entry["setback"]))
		and entry.get("roller_id") is String
		and entry.get("called") is bool
		and entry.get("dialled", false) is bool
		and entry.get("risked", false) is bool
		and (not entry.has("chance") or JsonLimits.is_exact_int(entry["chance"]))
	)
	return [] if is_valid else ["'trouble' is not a field event, setback, roller and call"]
