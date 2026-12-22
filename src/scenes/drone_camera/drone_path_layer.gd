class_name DronePathLayer
extends DroneSetLayer
## A way leading off from the Ring into the distance, on some worlds: an old road where ruins
## show, a trodden track where the Ring is guarded, a dry riverbed on cracked or sandy ground
## without water, a trail where animals live. Each follows a cue the photo already shows; a
## settlement, which only the thermal camera finds, leaves no path. Every other world, and some
## of these, has none, and looks as if nobody ever came. Runs after the water and what stands on
## the ground; moves the set's plants and rocks off the path.
## Bible: docs/content/act1-locations.md section 6 (way 1, paths and water)

const ROAD: StringName = &"road"
const TRACK: StringName = &"track"
const BED: StringName = &"bed"
const TRAIL: StringName = &"trail"
## Share of the worlds that could have each path that do.
const CHANCE: Dictionary[StringName, float] = {ROAD: 0.75, TRACK: 1.0, BED: 0.65, TRAIL: 0.5}
## Half width at the Ring (m), widening for each metre, sway (m) and how far it goes, by path.
const SHAPE: Dictionary[StringName, Array] = {
	ROAD: [2.2, 0.014, 3.0, 460.0],
	TRACK: [1.5, 0.014, 5.0, 420.0],
	BED: [3.4, 0.02, 9.0, 520.0],
	TRAIL: [0.6, 0.011, 6.0, 300.0],
}
const WAVE: float = 47.0
## Where it begins, from the Ring (m), and the length of it that must be dry.
const START: float = 2.0
const DRY_LENGTH: float = 240.0
const MOVED: Array[StringName] = [&"tree", &"fungus", &"shrub", &"tuft", &"rock"]


func layer_id() -> StringName:
	return &"path"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var look: StringName = look_of(facts, spec)
	if look.is_empty() or rng.randf() > CHANCE[look]:
		return
	var course := DroneCourse.new()
	var shape: Array = SHAPE[look]
	course.origin = Vector2(spec.ring_position.x, spec.ring_position.z)
	course.half_width = shape[0]
	course.widen = shape[1]
	course.sway = shape[2] * (1.0 if rng.randf() < 0.5 else -1.0)
	course.to = shape[3]
	course.wave = WAVE
	course.from = START
	if not _aim(course, rng, spec):
		return
	spec.path = course
	spec.path_look = look
	DroneScatter.clear_strip(spec, course.edge, MOVED, 1.2)


## The path [param facts] could have, by what [param spec]'s picture shows; &"" for none.
static func look_of(facts: WorldFacts, spec: DroneSetSpec) -> StringName:
	if facts.ring_site in [WorldDef.RingSite.SEABED, WorldDef.RingSite.SEALED_DOME]:
		return &""
	if spec.cues.has(PhotoCues.Cue.RUINS):
		return ROAD
	if spec.cues.has(PhotoCues.Cue.GUARDS):
		return TRACK
	var is_dry: bool = facts.water == WorldDef.Water.NONE
	if is_dry and facts.atmosphere != WorldDef.Atmosphere.NONE:
		if spec.cues.has(PhotoCues.Cue.CRACKED_EARTH) or facts.climate == WorldDef.Climate.ARID:
			return BED
	if facts.animals in [WorldDef.Animals.PRESENT, WorldDef.Animals.LARGE]:
		return TRAIL
	return &""


## Turns [param course] the way the photo looks, a little to one side of the Ring; when water is
## in the way, back past the Drone, then any way. False when nothing is dry.
static func _aim(course: DroneCourse, rng: RandomNumberGenerator, spec: DroneSetSpec) -> bool:
	var look: Vector3 = DroneScatter.forward(spec)
	var ahead: float = atan2(look.z, look.x)
	var side: float = 1.0 if rng.randf() < 0.5 else -1.0
	var first: float = rng.randf_range(0.3, 0.55) * side
	var turns: Array[float] = [first, -first, PI + first, PI - first, PI * 0.5, -PI * 0.5]
	for turn: float in turns:
		course.heading = ahead + turn
		if _is_dry(course, spec):
			return true
	return false


static func _is_dry(course: DroneCourse, spec: DroneSetSpec) -> bool:
	if spec.water == null:
		return true
	var along: float = START
	while along < DRY_LENGTH:
		if spec.water.edge(course.point(along)) > -DroneWaterBody.BANK:
			return false
		along += 6.0
	return true
