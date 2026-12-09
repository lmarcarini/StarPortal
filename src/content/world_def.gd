class_name WorldDef
extends DefBase
## An authored Ring-bearing world (CAIRN now; story worlds later), placed in the same space as
## the anchors so its address follows from its position.
## Bible: gate-and-address-spec.md#glyphs-and-the-hidden-address-math,
## gate-and-address-spec.md#dialing-outcomes-and-energy, technical-architecture.md#data-model

## State of a world's Ring as the dialing side sees it. BURIED and SHIELDED Rings answer a
## dial with Blocked.
enum RingStatus { OPEN, BURIED, SHIELDED }

## What the land looks like; picks the report templates and the scene's terrain.
enum Biome { BARREN, ICE, DESERT, STEPPE, FOREST }
## The air on the far side, as the pole camera samples it.
enum Atmosphere { NONE, THIN, BREATHABLE, TOXIC }
## Background radiation, as the pole camera measures it.
enum Radiation { NORMAL, RAISED, HIGH }
## What a sample canister or a team finds in the soil and water. UNKNOWN is only ever shown,
## never a world's true value.
enum Biohazard { UNKNOWN, NONE, LOW, HIGH }
## What lives there. UNKNOWN is only ever shown, never a world's true value.
enum Life { UNKNOWN, NONE, PLANTS, ANIMALS, PEOPLE }
## What has been built there. UNKNOWN is only ever shown, never a world's true value.
## WORKED_STONE is cut stone and carvings.
enum Structures { UNKNOWN, NONE, RUINS, WORKED_STONE, SETTLEMENT }
## How dangerous the far side is: the highest threat category (ThreatRules.world_threat), never
## authored. UNKNOWN is only ever shown, never a world's true value.
enum Threat { UNKNOWN, LOW, MED, HIGH }
## The colour of the sky over the far Ring, as a picture shows it.
enum SkyColour { BLACK, VIOLET, PALE, BLUE, OVERCAST, OCHRE, GREEN }
## The sun as a picture shows it; HIDDEN behind cloud or below the horizon.
enum Sun { HIDDEN, WHITE, YELLOW, ORANGE, RED }
## What kind of place the Ring stands on (docs/content/location-record.md section 5).
enum LocationType { PLANET, MOON, OUTPOST, RUINS }
## The broad climate. TOXIC goes only with toxic air.
enum Climate { FROZEN, ARID, TEMPERATE, TROPICAL, TOXIC }
## The ground around the Ring.
enum Terrain { FLAT, BROKEN, MOUNTAINOUS, MARSH, ICE, DUNES }
## The usual weather.
enum Weather { CALM, STORMS, EXTREMES }
## The surface water near the Ring.
enum Water { NONE, STANDING, RIVERS, LAKE, SEA }
## How much plant life there is.
enum Plants { NONE, SPARSE, DENSE }
## What can be seen of animal life: nothing, signs (tracks, bones, nests), animals, or large ones.
enum Animals { NONE, SIGNS, PRESENT, LARGE }
## Where the Ring stands. LEDGE and CANOPY need climbing; SEABED (a Ring on the sea floor) and
## SEALED_DOME (a Ring under a sealed dome, CROWN) are beyond any team. Procedural worlds never
## have SEABED or SEALED_DOME.
enum RingSite { OPEN, LEDGE, HALF_BURIED, CANOPY, ICE_CAVE, IN_WATER, SEABED, SEALED_DOME }
## Strength of whatever does not fit (feeds the Anomalous threat).
enum Anomaly { NONE, FAINT, STRONG }
## How much of a resource there is: minerals, rare material, energy potential.
enum Amount { NONE, LOW, MODERATE, HIGH }

## Most worlds one far log lists.
const MAX_OUT_LINKS: int = 3

## Translation key of the world's name.
@export var name_key: StringName
## Position in light years, in the same space as the anchors.
@export var position_ly: Vector3i
## This world's Ring's origin glyph, 0..35.
@export var origin_glyph: int
## State of this world's Ring.
@export var ring_status: RingStatus = RingStatus.OPEN
## True when the far side is guarded: a lock here is a Hostile lock.
@export var is_guarded: bool = false
## True only for CAIRN, the player's home Ring.
@export var is_home: bool = false

## Facts of an authored world (docs/content/m3-beyond-the-ring.md section 3). Procedural worlds
## derive theirs (WorldFactRules); these fields are read only for authored worlds.
@export_group("Facts")
## The land.
@export var biome: Biome = Biome.BARREN
## The air.
@export var atmosphere: Atmosphere = Atmosphere.NONE
## The sky, as the world's dossier describes it.
@export var sky: SkyColour = SkyColour.BLACK
## The sun, as the world's dossier describes it.
@export var sun: Sun = Sun.WHITE
## Surface temperature at the Ring, in whole degrees Celsius: the average.
@export var temperature_c: int = 0
## The coldest the surface gets, in whole degrees Celsius; at most [member temperature_c].
@export var temperature_coldest_c: int = 0
## The hottest the surface gets, in whole degrees Celsius; at least [member temperature_c].
@export var temperature_hottest_c: int = 0
## Background radiation.
@export var radiation: Radiation = Radiation.NORMAL
## True biohazard; never UNKNOWN.
@export var biohazard: Biohazard = Biohazard.NONE
## True life; never UNKNOWN.
@export var life: Life = Life.NONE
## True structures; never UNKNOWN.
@export var structures: Structures = Structures.NONE

## Named things a team or the MOTH can go to, in the order a Look around lists them.
@export var targets: Array[WorldTargetDef] = []
## Id of the FactionDef that holds this world; &"" when no faction does.
@export var controller: StringName = &""
## The worlds this world's far log lists, in log order: its out-links in the Act 1 graph
## (docs/content/act1-locations.md section 4), 0 to MAX_OUT_LINKS ids of other authored worlds.
@export var out_links: Array[StringName] = []
## The world's lore findings (docs/content/act1-locations.md section 4): lines of its past, each
## uncovered by the professions, purposes or the Drone it lists. Empty for most worlds.
@export var lore: Array[WorldLoreDef] = []

## The location record's hidden facts (docs/content/location-record.md sections 4 and 5;
## WorldRecordFactRules.consistency_errors() says which go together).
@export_group("Record facts")
## What kind of place it is.
@export var location_type: LocationType = LocationType.PLANET
## The broad climate.
@export var climate: Climate = Climate.TEMPERATE
## The ground around the Ring.
@export var terrain: Terrain = Terrain.FLAT
## The usual weather.
@export var weather: Weather = Weather.CALM
## The surface water.
@export var water: Water = Water.NONE
## Plant life.
@export var plants: Plants = Plants.NONE
## Animal life.
@export var animals: Animals = Animals.NONE
## Where the Ring stands.
@export var ring_site: RingSite = RingSite.OPEN
## True when marsh gas fouls the air near the ground (a Harsh condition, rebreathers).
@export var swamp_gas: bool = false
## Surface gravity, in percent of Earth's.
@export var gravity_percent: int = 100
## Length of the local day, in hours.
@export var day_length_hours: int = 24
## Strength of whatever does not fit.
@export var anomaly: Anomaly = Anomaly.NONE
## Mineral deposits.
@export var minerals: Amount = Amount.NONE
## Rare material (a later story hook).
@export var rare_material: Amount = Amount.NONE
## Energy potential.
@export var energy_potential: Amount = Amount.NONE
## Id of the hand-placed set piece of the Drone's picture (DroneSetPieceLayer; e.g. &"sill_slab");
## &"" for none.
@export var set_piece: StringName = &""


## The controller faction and the artefacts of the targets, when set.
func get_references() -> Array[StringName]:
	var found: Array[StringName] = []
	if not controller.is_empty():
		found.append(controller)
	for target: WorldTargetDef in targets:
		if target != null and not target.artefact_id.is_empty():
			found.append(target.artefact_id)
	return found


## Returns the problems of the authored facts: an UNKNOWN true value, a target with an empty or
## repeated id or an empty name key, a controller that is not a faction or a target artefact
## that is not an artefact, temperatures out of order, and a gravity or day length that is not
## above zero.
func get_content_errors(defs: Dictionary[StringName, DefBase]) -> Array[String]:
	var errors: Array[String] = []
	if defs.has(controller) and not defs[controller] is FactionDef:
		errors.append("controller '%s' is not a faction" % controller)
	var unknowns: Array[bool] = [
		biohazard == Biohazard.UNKNOWN,
		life == Life.UNKNOWN,
		structures == Structures.UNKNOWN,
	]
	if unknowns.has(true):
		errors.append("a true fact is UNKNOWN")
	errors.append_array(_record_errors())
	errors.append_array(_out_link_errors(defs))
	errors.append_array(_lore_errors())
	var seen: Dictionary[StringName, bool] = {}
	for target: WorldTargetDef in targets:
		if target == null or target.id.is_empty() or target.name_key.is_empty():
			errors.append("a target needs an id and a name key")
		elif seen.has(target.id):
			errors.append("target %s is repeated" % target.id)
		else:
			seen[target.id] = true
		if target != null and defs.has(target.artefact_id):
			if not defs[target.artefact_id] is ArtefactDef:
				errors.append(
					"target %s: '%s' is not an artefact" % [target.id, target.artefact_id]
				)
	return errors


## Errors of the out-links: more than MAX_OUT_LINKS, a repeat, this world itself, CAIRN, or an id
## that is not an authored world.
func _out_link_errors(defs: Dictionary[StringName, DefBase]) -> Array[String]:
	var errors: Array[String] = []
	if out_links.size() > MAX_OUT_LINKS:
		errors.append("a far log lists at most %d worlds" % MAX_OUT_LINKS)
	var seen: Dictionary[StringName, bool] = {}
	for link: StringName in out_links:
		var other: WorldDef = null
		if defs.has(link) and defs[link] is WorldDef:
			other = defs[link]
		if seen.has(link):
			errors.append("out-link %s is repeated" % link)
		elif link == id or other == null or other.is_home:
			errors.append("out-link '%s' is not another authored world" % link)
		seen[link] = true
	return errors


## Errors of the lore: an entry with no id or text key, a repeated id, or nobody who can uncover it.
func _lore_errors() -> Array[String]:
	var errors: Array[String] = []
	var seen: Dictionary[StringName, bool] = {}
	for entry: WorldLoreDef in lore:
		if entry == null or entry.id.is_empty() or entry.text_key.is_empty():
			errors.append("a lore entry needs an id and a text key")
		elif seen.has(entry.id):
			errors.append("lore %s is repeated" % entry.id)
		elif not entry.has_finder():
			errors.append("lore %s has no profession, purpose or Drone to uncover it" % entry.id)
		if entry != null:
			seen[entry.id] = true
	return errors


## Errors of the record facts' numbers: temperatures out of order, a gravity or day length not
## above zero.
func _record_errors() -> Array[String]:
	var errors: Array[String] = []
	if temperature_coldest_c > temperature_c or temperature_hottest_c < temperature_c:
		errors.append("temperatures must run coldest <= average <= hottest")
	if gravity_percent <= 0 or day_length_hours <= 0:
		errors.append("gravity and day length must be above zero")
	return errors
