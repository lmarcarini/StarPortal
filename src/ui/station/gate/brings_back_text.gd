class_name BringsBackText
extends RefCounted
## The mission sheet's "Brings back" line (M12-03, docs/content/location-record.md section 3):
## the record sections the team's professions fill on any trip (ProfessionReturns.FIELDS),
## in record order, and a hover text with one summary line per profession. Pure; translated with the
## TranslationServer so it stays static.
## Bible: docs/content/location-record.md sections 3 and 4 (Step 4)

const _F := WorldReport.Fact
## Record sections in record order, as the keys of their short names.
const SECTION_KEYS: Array[StringName] = [
	&"TEAM_BRINGS_OVERVIEW",
	&"TEAM_BRINGS_ENVIRONMENT",
	&"TEAM_BRINGS_THREATS",
	&"TEAM_BRINGS_DISCOVERIES",
	&"TEAM_BRINGS_RESOURCES",
]
## Overview facts a profession can fill.
const OVERVIEW_FACTS: Array[WorldReport.Fact] = [_F.RING_SITE, _F.STAR_SYSTEM, _F.LOCATION_TYPE]


## The record section (SECTION_KEYS index) [param fact] belongs to.
static func section_of(fact: WorldReport.Fact) -> int:
	if fact in OVERVIEW_FACTS:
		return 0
	if fact in RecordText.ENVIRONMENT_FACTS:
		return 1
	if fact >= _F.THREAT_ENVIRONMENTAL and fact <= _F.THREAT_OPERATIONAL:
		return 2
	if fact in RecordText.DISCOVERY_FACTS:
		return 3
	return 4


## The section title keys the professions [param roles] fill, in record order.
static func sections(roles: Array[StringName]) -> Array[StringName]:
	var used: Array[bool] = [false, false, false, false, false]
	for role: StringName in roles:
		for fact: WorldReport.Fact in ProfessionReturns.FIELDS.get(role, []):
			used[section_of(fact)] = true
	var keys: Array[StringName] = []
	for index: int in SECTION_KEYS.size():
		if used[index]:
			keys.append(SECTION_KEYS[index])
	return keys


## "Brings back: Environment · Threats" for [param roles]; "Brings back: —" for none.
static func line(roles: Array[StringName]) -> String:
	var names: PackedStringArray = []
	for key: StringName in sections(roles):
		names.append(_tr(key))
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
	if fact >= _F.THREAT_ENVIRONMENTAL and fact <= _F.THREAT_OPERATIONAL:
		var category := (fact - _F.THREAT_ENVIRONMENTAL) as ThreatRules.Category
		return _tr(ThreatRules.category_key(category))
	var key: StringName = RecordText.FACT_KEYS.get(fact, &"")
	return "" if key.is_empty() else _tr(key)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
