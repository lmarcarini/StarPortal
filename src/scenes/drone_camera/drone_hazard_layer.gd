class_name DroneHazardLayer
extends DroneSetLayer
## The signs of dangers that are not a landform, an animal or a ruin (2026-12-24, the blind
## threat-reading experiment, docs/playtest/threat-reading.md): diseased growth where there is a
## biohazard, drifting spores, gas rising off a swamp, lamps still burning on ruins that have
## power, and specks on the picture where there is radiation. How many there are follows how bad
## it is. Runs after every layer that places ruins and water; only plants that hide a lit post go.
## Bible: docs/content/location-record.md section 4 (photo cues)

## Patches of diseased growth, by WorldDef.Biohazard.
const BLIGHT: Dictionary[int, int] = {WorldDef.Biohazard.LOW: 2, WorldDef.Biohazard.HIGH: 7}
## Clouds of spores in a humid, infected thicket.
const SPORE_CLOUDS: int = 5
## Lamps on ruins, by WorldDef.Amount of energy.
const LAMPS: Dictionary[int, int] = {WorldDef.Amount.MODERATE: 1, WorldDef.Amount.HIGH: 6}
## Lit stone posts by the Ring, by WorldDef.Amount of energy: nothing grows in front of them, so
## they show where a thicket hides the ruins.
const POSTS: Dictionary[int, int] = {WorldDef.Amount.MODERATE: 1, WorldDef.Amount.HIGH: 3}
## How speckled the picture is, by WorldDef.Radiation.
const SPECKS: Dictionary[int, float] = {
	WorldDef.Radiation.RAISED: 0.12, WorldDef.Radiation.HIGH: 0.8
}
## Ruins a lamp can hang on.
const _WORKS: Array[StringName] = [&"ruin_column", &"ruin_wall", &"carved_slab", &"stone_block"]
const _SICK: Color = Color("#7f7638")
const _SPORE: Color = Color("#a8a06a")
const _GAS: Color = Color("#b9cc4a")
const _LAMP: Color = Color("#ff5a1c")


func layer_id() -> StringName:
	return &"hazard"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	spec.specks = SPECKS.get(facts.radiation, 0.0)
	var patches: int = BLIGHT.get(facts.biohazard, 0)
	for _index: int in patches:
		_blight(facts, rng, spec)
	var biological: ThreatRules.Assessment = ThreatRules.assess(
		facts, ThreatRules.Category.BIOLOGICAL
	)
	if biological.reasons.has(&"THREAT_REASON_SPORES"):
		_spores(rng, spec)
	if facts.swamp_gas:
		_gas(rng, spec)
	var technological: ThreatRules.Assessment = ThreatRules.assess(
		facts, ThreatRules.Category.TECHNOLOGICAL
	)
	if technological.reasons.has(&"THREAT_REASON_LIVE_MECHANISM"):
		_lamps(LAMPS[facts.energy_potential], rng, spec)
		_posts(POSTS[facts.energy_potential], rng, spec)


## One patch of swollen, blotched growth, bigger where the biohazard is severe.
func _blight(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var big: float = 1.35 if facts.biohazard == WorldDef.Biohazard.HIGH else 1.0
	var width: float = rng.randf_range(1.8, 2.8) * big
	var at: Vector3 = DroneScatter.in_view(spec, rng, 5.0, 17.0, 3.5)
	var colour: Color = _SICK.lightened(rng.randf_range(0.0, 0.15))
	var patch := DronePropSpec.create(&"blight", at, Vector3(width, width * 0.35, width), colour)
	spec.props.append(patch.with_yaw(rng.randf_range(0.0, TAU)))


func _spores(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	for _index: int in SPORE_CLOUDS:
		var at: Vector3 = DroneScatter.in_view(spec, rng, 4.0, 13.0, 2.5)
		at.y += rng.randf_range(0.8, 2.6)
		var cloud := DronePropSpec.create(&"spore_cloud", at, Vector3(3.6, 1.8, 3.6), _SPORE)
		spec.props.append(cloud.with_yaw(rng.randf_range(0.0, TAU)))


## A plume over every pond.
func _gas(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	for pond: Vector4 in spec.ponds:
		var off := Vector2.from_angle(rng.randf_range(0.0, TAU)) * pond.w * 0.4
		var at := Vector3(pond.x + off.x, pond.y, pond.z + off.y)
		spec.props.append(
			DronePropSpec.create(
				&"gas_plume", at, Vector3(2.2, rng.randf_range(3.2, 4.6), 2.2), _GAS
			)
		)


## Lamps on the camera's side of the nearest ruins, up to [param count].
func _lamps(count: int, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var works: Array[DronePropSpec] = []
	for prop: DronePropSpec in spec.props:
		if _WORKS.has(prop.kind):
			works.append(prop)
	works.sort_custom(func(a: DronePropSpec, b: DronePropSpec) -> bool: return a.size.y > b.size.y)
	for work: DronePropSpec in works.slice(0, count):
		var size := Vector3.ONE * rng.randf_range(0.45, 0.6)
		var top: Vector3 = work.position + Vector3(0, work.size.y + size.y * 0.4, 0)
		spec.props.append(DronePropSpec.create(&"live_lamp", top, size, _LAMP))


## [param count] lit posts on the camera's side of the Ring, left and right of it.
func _posts(count: int, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var toward: float = DroneScatter.toward_camera(spec)
	var side: float = 1.0 if rng.randf() < 0.5 else -1.0
	for index: int in count:
		var turn: float = (0.95 + 0.35 * floorf(index / 2.0)) * side
		var at: Vector3 = DroneScatter.around_ring(spec, toward + turn, 3.9 + index * 0.4)
		var post := DronePropSpec.create(&"live_post", at, Vector3(0.6, 2.3, 0.6), _LAMP)
		DroneScatter.clear_view(spec, at)
		spec.props.append(post.with_yaw(toward + rng.randf_range(-0.3, 0.3)))
		side = -side
