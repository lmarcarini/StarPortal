class_name ExpeditionSaveChecks
extends RefCounted
## Validation of saved ExpeditionState data. Pure static.
## Bible: docs/content/m3-beyond-the-ring.md section 9 (saves)


## Errors for saved expedition [param data], empty when valid: a known mode and purpose;
## while idle nothing else set; while away or missing a purpose, a world, a target only for a
## Salvage, a leader and 0 to 4 other distinct person ids; "departed_tick" a
## tick exactly while away, else -1; "day_results" fewer than the purpose's days and only
## while away or missing ("missed" only as the last, exactly while missing); "recalled" a bool,
## true only while away; "missed_tick" a tick exactly while missing, "signal_tick" -1 or a tick
## from it, only while missing; "number" (optional) a whole number of at least 0; "loadout" 0 to
## ExpeditionState.MAX_LOADOUT distinct kit ids, none while idle;
## the optional "today", "trouble" and "heard_hurt" as _day_errors() says. Documents are checked by
## document_errors() (ExpeditionsState keeps them).
static func errors(data: Dictionary) -> Array[String]:
	var mode: int = ExpeditionState.MODE_NAMES.find(data.get("mode"))
	var purpose: int = ExpeditionState.PURPOSE_NAMES.find(data.get("purpose"))
	if not data.get("mode") is String or mode < 0:
		return ["'mode' is not one of %s" % str(ExpeditionState.MODE_NAMES)]
	if not data.get("purpose") is String or purpose < 0:
		return ["'purpose' is not one of %s" % str(ExpeditionState.PURPOSE_NAMES)]
	var found: Array[String] = []
	for key: String in ["world_id", "target_id", "leader_id"]:
		if not data.get(key) is String:
			found.append("'%s' is not a string" % key)
	if not data.get("member_ids") is Array:
		found.append("'member_ids' is not an array")
	if not data.get("day_results") is Array:
		found.append("'day_results' is not an array")
	for key: String in ["departed_tick", "missed_tick", "signal_tick"]:
		if not (JsonLimits.is_exact_int(data.get(key)) and data[key] >= -1):
			found.append("'%s' is not -1 or a tick" % key)
	if not data.get("recalled") is bool:
		found.append("'recalled' is not a bool")
	found.append_array(_loadout_errors(data.get("loadout"), mode))
	if not found.is_empty():
		return found
	var number: Variant = data.get("number", 0)
	if not (JsonLimits.is_exact_int(number) and number >= 0):
		found.append("'number' is not a whole number of at least 0")
	if mode == ExpeditionState.Mode.IDLE:
		found.append_array(_idle_errors(data, purpose))
	else:
		found.append_array(_team_errors(data, purpose))
		found.append_array(_trip_errors(data, mode, purpose))
	found.append_array(_day_errors(data, mode))
	return found


## Errors of the running day's optional keys: "today" a day result and "trouble" a HeldTrouble,
## each only while away and never both; "heard_hurt" distinct person ids; "call_tick" (only while
## away or missing) and "shut_out" whole numbers of at least 0.
static func _day_errors(data: Dictionary, mode: int) -> Array[String]:
	var found: Array[String] = []
	var has_result: bool = str(data.get("today", "")) != ""
	if has_result and not data["today"] in ExpeditionState.DAY_RESULTS:
		found.append("'today' is not one of %s" % str(ExpeditionState.DAY_RESULTS))
	if data.has("trouble"):
		found.append_array(HeldTrouble.errors(data["trouble"]))
	if (has_result or data.has("trouble")) and mode != ExpeditionState.Mode.AWAY:
		found.append("'today' and 'trouble' are set only while away")
	if has_result and data.has("trouble"):
		found.append("a day has both a result and a trouble")
	for key: String in ["call_tick", "shut_out"]:
		if data.has(key) and not SaveFields.is_tick(data[key]):
			found.append("'%s' is not a whole number of at least 0" % key)
	if data.has("call_tick") and mode == ExpeditionState.Mode.IDLE:
		found.append("'call_tick' is set only while away or missing")
	found.append_array(SaveFields.id_list_errors(data.get("heard_hurt", []), "heard_hurt"))
	return found


## Errors of the saved [param loadout] of a team in [param mode]: an array of distinct kit ids,
## at most ExpeditionState.MAX_LOADOUT, and empty while idle.
static func _loadout_errors(loadout: Variant, mode: int) -> Array[String]:
	var found: Array[String] = SaveFields.id_list_errors(loadout, "loadout")
	if not found.is_empty():
		return found
	var kits: Array = loadout
	if kits.size() > ExpeditionState.MAX_LOADOUT:
		found.append("'loadout' holds more than %d kits" % ExpeditionState.MAX_LOADOUT)
	if mode == ExpeditionState.Mode.IDLE and not kits.is_empty():
		found.append("an idle expedition carries kits")
	return found


## A document entry rebuilt from saved [param data].
static func document_from(data: Dictionary) -> Dictionary:
	return {
		"world_id": str(data.get("world_id", "")),
		"kind": str(data.get("kind", "")),
		"target_id": str(data.get("target_id", "")),
		"tick": type_convert(data.get("tick", 0), TYPE_INT),
	}


static func _idle_errors(data: Dictionary, purpose: int) -> Array[String]:
	var others: Array = data["member_ids"]
	var results: Array = data["day_results"]
	var is_clear: bool = (
		purpose == ExpeditionState.Purpose.NONE
		and str(data["world_id"]).is_empty()
		and str(data["target_id"]).is_empty()
		and str(data["leader_id"]).is_empty()
		and others.is_empty()
		and results.is_empty()
		and _is_unset(data["departed_tick"])
		and _rescue_unset(data)
	)
	return [] if is_clear else ["an idle expedition has a team or a trip set"]


static func _team_errors(data: Dictionary, purpose: int) -> Array[String]:
	var found: Array[String] = []
	if purpose == ExpeditionState.Purpose.NONE:
		found.append("a trip has no purpose")
	if str(data["world_id"]).is_empty():
		found.append("a trip has no world")
	var is_salvage: bool = purpose == ExpeditionState.Purpose.SALVAGE
	if not is_salvage and not str(data["target_id"]).is_empty():
		found.append("only a Salvage has a target")
	var leader: String = str(data["leader_id"])
	if leader.is_empty():
		found.append("a trip has no leader")
	var others: Array = data["member_ids"]
	var ids: Array[String] = [leader]
	for person: Variant in others:
		if person is String and not str(person).is_empty() and not ids.has(str(person)):
			ids.append(str(person))
	if others.size() >= ExpeditionState.MAX_TEAM or ids.size() != others.size() + 1:
		found.append("'member_ids' is not 0 to 4 distinct person ids other than the leader")
	return found


static func _trip_errors(data: Dictionary, mode: int, purpose: int) -> Array[String]:
	var results: Array = data["day_results"]
	var is_missing: bool = mode == ExpeditionState.Mode.MISSING
	var is_away: bool = mode == ExpeditionState.Mode.AWAY or is_missing
	var found: Array[String] = _rescue_errors(data, mode)
	if is_away == _is_unset(data["departed_tick"]):
		found.append("'departed_tick' is set exactly while away or missing")
	if not results.all(func(result: Variant) -> bool: return result is String):
		return found + ["'day_results' is not an array of results"]
	if not results.all(func(result: String) -> bool: return result in ExpeditionState.DAY_RESULTS):
		found.append("'day_results' is not an array of %s" % str(ExpeditionState.DAY_RESULTS))
	# A trip saved on a long stay (removed 2026-12-18) may have twice the field days done.
	var stay: int = 2 if data.get("long_stay", false) == true else 1
	var limit: int = PurposeRules.days(purpose) * stay if is_away else 1
	# A team at the far Ring has done all its days (ExpeditionState.call_tick).
	var is_done: bool = is_missing or SaveFields.read_int(data.get("call_tick"), -1) >= 0
	if results.size() >= limit + (1 if is_done else 0):
		found.append("'day_results' has more field days than the trip")
	var missed_at: int = results.find(ExpeditionState.DAY_MISSED)
	var missed_last: bool = missed_at >= 0 and missed_at == results.size() - 1
	if is_missing != missed_last or results.count(ExpeditionState.DAY_MISSED) > 1:
		found.append("'day_results' ends with one \"missed\" exactly while missing")
	return found


## Errors of the recall and rescue fields for [param mode].
static func _rescue_errors(data: Dictionary, mode: int) -> Array[String]:
	var found: Array[String] = []
	if data["recalled"] == true and mode != ExpeditionState.Mode.AWAY:
		found.append("'recalled' is true only while away")
	var is_missing: bool = mode == ExpeditionState.Mode.MISSING
	if is_missing == _is_unset(data["missed_tick"]):
		found.append("'missed_tick' is set exactly while missing")
	var signal_tick: float = data["signal_tick"]
	var missed_tick: float = data["missed_tick"]
	if not _is_unset(signal_tick) and (not is_missing or signal_tick < missed_tick):
		found.append("'signal_tick' is set only while missing, from 'missed_tick'")
	return found


static func _rescue_unset(data: Dictionary) -> bool:
	return (
		data["recalled"] == false
		and _is_unset(data["missed_tick"])
		and _is_unset(data["signal_tick"])
	)


## Errors for saved [param documents]: an array of objects with a world id, a kind
## (ExpeditionState.DOCUMENT_KINDS), a target id and a tick.
static func document_errors(documents: Variant) -> Array[String]:
	if not documents is Array:
		return ["'documents' is not an array"]
	var found: Array[String] = []
	var list: Array = documents
	for index: int in list.size():
		if not list[index] is Dictionary:
			found.append("document %d is not an object" % index)
			continue
		var entry: Dictionary = list[index]
		var is_valid: bool = (
			entry.get("world_id") is String
			and not str(entry["world_id"]).is_empty()
			and ExpeditionState.DOCUMENT_KINDS.has(entry.get("kind"))
			and entry.get("target_id") is String
			and JsonLimits.is_exact_int(entry.get("tick"))
			and entry["tick"] >= 0
		)
		if not is_valid:
			found.append("document %d is not a world id, kind, target id and tick" % index)
	return found


static func _is_unset(tick: Variant) -> bool:
	var number: float = tick
	return is_equal_approx(number, -1.0)
