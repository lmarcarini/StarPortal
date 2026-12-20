class_name WorldReportText
extends RefCounted
## Pure text helpers of report facts, as the location folder and the expedition text show them:
## the threat, the targets, a fact's source and day, and a world's address. Every value is read
## through WorldReportRules, never from the true facts directly. The World Report panel and the
## Archive's Worlds tab that used the rest were removed in M19-03.
## Bible: docs/content/m3-beyond-the-ring.md section 2 (World Report fields; threat and
## confidence never lie), section 3 (worlds) and section 7 (World Report sketch)

## Keys of the confidences, indexed by WorldReport.Confidence.
const CONFIDENCE_KEYS: Array[StringName] = [
	&"WORLD_CONFIDENCE_NONE",
	&"WORLD_CONFIDENCE_POOR",
	&"WORLD_CONFIDENCE_FAIR",
	&"WORLD_CONFIDENCE_GOOD",
]
const _THREAT_KEYS: Array[StringName] = [
	&"WORLD_THREAT_UNKNOWN", &"WORLD_THREAT_LOW", &"WORLD_THREAT_MED", &"WORLD_THREAT_HIGH"
]
## Source name keys by source id; an unlisted source shows its id.
const _SOURCE_KEYS: Dictionary[StringName, StringName] = {
	&"pole_camera": &"WORLD_SOURCE_POLE_CAMERA",
	&"canister": &"WORLD_SOURCE_CANISTER",
	&"moth": &"WORLD_SOURCE_MOTH",
	&"drone": &"WORLD_SOURCE_DRONE",
	&"team": &"WORLD_SOURCE_TEAM",
	&"console": &"WORLD_SOURCE_CONSOLE",
}


## The threat as the report shows it: UNKNOWN, a range such as "LOW–MED", or one value.
static func threat(facts: WorldFacts, report: WorldReport) -> String:
	var reading: WorldReportRules.ThreatReading = WorldReportRules.threat_reading(
		facts.world_id, facts.threat, report.confidence_of(WorldReport.Fact.THREAT)
	)
	if reading.low == reading.high:
		return _tr(_THREAT_KEYS[reading.low])
	return _tr(&"WORLD_THREAT_RANGE").format(
		{"low": _tr(_THREAT_KEYS[reading.low]), "high": _tr(_THREAT_KEYS[reading.high])}
	)


## The targets the report lists, comma separated; "unknown" before any is known, "none" when
## known and empty.
static func targets(facts: WorldFacts, report: WorldReport) -> String:
	if not WorldReportRules.is_known(report, WorldReport.Fact.TARGETS):
		return _tr(&"WORLD_VALUE_UNKNOWN")
	var names: PackedStringArray = []
	for target: WorldTarget in WorldReportRules.shown_targets(facts, report):
		names.append(_tr(target.name_key))
	return _tr(&"WORLD_TARGETS_NONE") if names.is_empty() else ", ".join(names)


## The source of [param entry] and its day, e.g. "MOTH 2 Jan".
static func source(entry: WorldReport.Entry) -> String:
	var key: StringName = _SOURCE_KEYS.get(entry.source, &"")
	var name: String = String(entry.source) if key.is_empty() else _tr(key)
	var date: Dictionary = TimeMath.date_of(entry.tick)
	var month: String = _tr(StringName("COMMAND_MONTH_%d" % date["month"]))
	return _tr(&"WORLD_SOURCE_DATE").format({"source": name, "day": date["day"], "month": month})


## The address the Address Book holds for [param world_id], or null.
static func address_of(world_id: StringName, state: GameState) -> GateAddress:
	for entry: AddressEntry in state.address_book.entries:
		if entry.world_id == world_id and AddressEntry.is_valid_key(entry.address_key):
			var glyphs: Array[int] = AddressEntry.glyphs_of(entry.address_key)
			var origin: int = glyphs.pop_back()
			return GateAddress.create(glyphs, origin)
	return null


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
