class_name DroneReadings
extends RefCounted
## What the Drone's summary card says after a flight (M18-02/M18-06,
## docs/content/m18-simple-record.md section 1): a headline for the outcome, then the three facts
## the Drone measures, Biome, Temperature and Atmosphere. Pure: reads the state, changes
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


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
