class_name DroneReadings
extends RefCounted
## What the Drone's summary card says after a flight (M18-02/M18-06,
## docs/content/m18-simple-record.md section 1): a headline for the outcome, then the three facts
## the Drone measures, Biome, Temperature and Atmosphere, then the papers its first photo of the
## world released (DocumentDelivery), by title. Pure: reads the state, changes
## nothing; translates with the TranslationServer so it can stay static.
## Bible: docs/content/m18-simple-record.md section 1

## Headline keys, indexed by DroneRules.Outcome.
const OUTCOME_KEYS: Array[StringName] = [&"DRONE_OUTCOME_OK", &"DRONE_OUTCOME_LOST"]


## The headline of a flight that ended with [param outcome] (a DroneRules.Outcome).
static func headline(outcome: int) -> String:
	return _tr(OUTCOME_KEYS[clampi(outcome, 0, OUTCOME_KEYS.size() - 1)])


## The Drone's three facts of [param world_id] in [param state], one line each ("Biome: Barren");
## "—" for any not on file.
static func lines(state: GameState, world_id: StringName) -> PackedStringArray:
	var temperature: String = RecordFolderText.value(state, world_id, WorldReport.Fact.TEMPERATURE)
	var atmosphere: String = RecordFolderText.value(state, world_id, WorldReport.Fact.ATMOSPHERE)
	return [
		"%s: %s" % [_tr(&"RECORD_FACT_BIOME"), RecordFolderText.biome(state, world_id)],
		"%s: %s" % [_tr(&"RECORD_FACT_TEMPERATURE"), temperature],
		"%s: %s" % [_tr(&"RECORD_FACT_ATMOSPHERE"), atmosphere],
	]


## "Papers released to you: Field note 14; Rubbing. In Documents, in the Office." when the last
## photo of [param world_id] released any; else "".
static func papers(state: GameState, world_id: StringName) -> String:
	# By the photo's own tick: the clock may run while the player watches the feed.
	var taken: int = -1
	for photo: Dictionary in state.probes.photos:
		if photo["world_id"] == String(world_id):
			taken = photo["tick"]
	if taken < 0:
		return ""
	var titles: PackedStringArray = []
	for def: DocumentDef in state.document_defs:
		var here: bool = def.arrival_world_id == world_id and state.archive.has_document(def.id)
		if not here or def.arrival != DocumentDef.Arrival.ON_FIRST_LOCK:
			continue
		if state.archive.received_tick.get(def.id, -1) == taken:
			titles.append(DocumentText.title(def))
	if titles.is_empty():
		return ""
	return _tr(&"DRONE_PAPERS").format({"titles": "; ".join(titles)})


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
