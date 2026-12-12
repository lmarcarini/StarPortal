class_name RecordLore
extends RefCounted
## The lore findings a world's record holds (LoreRules) as rows of the Analyst's section: the
## label "Finding", the line itself and who uncovered it and when ("team 12 Jan"). Nothing is
## shown for a finding not yet uncovered, so the record never hints at how many there are.
## Pure: reads the state, translated with the TranslationServer so it stays static.
## Bible: docs/content/act1-locations.md section 4; location-record.md section 5 (the record)

const _SOURCE_KEYS: Dictionary = {
	LoreRules.DRONE_SOURCE: &"WORLD_SOURCE_DRONE",
	LoreRules.TEAM_SOURCE: &"WORLD_SOURCE_TEAM",
}


## One row for each lore finding of [param world_id] uncovered, in the world's order.
static func rows(state: GameState, world_id: StringName) -> Array[RecordText.Row]:
	var list: Array[RecordText.Row] = []
	for entry: WorldLoreDef in LoreRules.known(state, world_id):
		var found: LoreStates.Found = state.worlds.lore.get_found(world_id, entry.id)
		var row := RecordText.Row.new()
		row.label = _tr(&"RECORD_FACT_LORE")
		row.value = _tr(entry.text_key)
		row.note = _note(found)
		row.knowledge = WorldReport.Confidence.GOOD
		list.append(row)
	return list


static func _note(found: LoreStates.Found) -> String:
	var key: StringName = _SOURCE_KEYS.get(found.source, &"WORLD_SOURCE_TEAM")
	var date: Dictionary = TimeMath.date_of(found.tick)
	var month: String = _tr(StringName("COMMAND_MONTH_%d" % date["month"]))
	return _tr(&"WORLD_SOURCE_DATE").format(
		{"source": _tr(key), "day": date["day"], "month": month}
	)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
