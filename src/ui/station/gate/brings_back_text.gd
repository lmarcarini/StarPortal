class_name BringsBackText
extends RefCounted
## The mission sheet's "Brings back" line (M12-03, docs/content/location-record.md section 3): the
## record sections the team's professions fill on any trip (ProfessionReturns.FIELDS): the Threat
## assessment and each profession's own section, in record order, and a hover text with one summary
## line per profession. Pure; translated with the TranslationServer so it stays static.
## Bible: docs/content/location-record.md sections 3 and 4 (Step 4)

const _F := WorldReport.Fact


## True when [param fact] is a threat category.
static func is_threat(fact: WorldReport.Fact) -> bool:
	return fact >= _F.THREAT_ENVIRONMENTAL and fact <= _F.THREAT_OPERATIONAL


## The record sections the professions [param roles] fill, in record order: "Threats" when any
## fills a threat category, then each profession's own section by its name (RecordText.ROLE_ORDER).
static func sections(roles: Array[StringName]) -> PackedStringArray:
	var names: PackedStringArray = []
	for role: StringName in roles:
		for fact: WorldReport.Fact in ProfessionReturns.FIELDS.get(role, []):
			if is_threat(fact) and names.is_empty():
				names.append(_tr(&"TEAM_BRINGS_THREATS"))
	for role: StringName in RecordText.ROLE_ORDER:
		if role in roles:
			names.append(PersonnelText.role_name(role))
	return names


## "Brings back: Threats · Soldier · Medic" for [param roles]; "Brings back: —" for none.
static func line(roles: Array[StringName]) -> String:
	var names: PackedStringArray = sections(roles)
	var value: String = " · ".join(names) if not names.is_empty() else RecordValues.UNKNOWN_TEXT
	return _tr(&"TEAM_BRINGS_BACK").format({"sections": value})


## One line per profession of [param roles] (each once, in order), its summary rather than
## every field (noise audit, 2026-12-12): "Soldier: Threats, landmarks and the Ring site".
static func help(roles: Array[StringName]) -> String:
	var lines: PackedStringArray = []
	var seen: Array[StringName] = []
	for role: StringName in roles:
		if role in seen or not ProfessionReturns.FIELDS.has(role):
			continue
		seen.append(role)
		lines.append("%s: %s" % [PersonnelText.role_name(role), summary(role)])
	return "\n".join(lines) if not lines.is_empty() else _tr(&"TEAM_BRINGS_BACK_NONE")


## What [param role] brings back, in a few words: "Water, biohazards and medicines"; "" for a
## role that fills no fields.
static func summary(role: StringName) -> String:
	if not ProfessionReturns.FIELDS.has(role):
		return ""
	var key: String = "TEAM_BRINGS_ROLE_%s" % String(role).trim_prefix("role_").to_upper()
	return _tr(StringName(key))


## The record's name of [param fact]: its field label, the threat category's name, or "Overall
## threat" for the single threat; "" for a fact the record does not name.
static func field_name(fact: WorldReport.Fact) -> String:
	if fact == _F.THREAT:
		return _tr(&"RECORD_TRIP_THREAT")
	if is_threat(fact):
		var category := (fact - _F.THREAT_ENVIRONMENTAL) as ThreatRules.Category
		return _tr(ThreatRules.category_key(category))
	var key: StringName = RecordText.FACT_KEYS.get(fact, &"")
	return "" if key.is_empty() else _tr(key)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
