class_name DroneRingSiteLayer
extends DroneSetLayer
## Where the Ring stands, and who stands by it: on a ledge, half buried, under a forest canopy,
## in an ice cave, in a pool, on the seabed or under a sealed dome, with guards in front when
## the world is guarded. Runs after the layers that place props, because it may lift or sink the
## Ring and so moves the Drone's target. Cues: Ring site, guards.
## Bible: docs/content/location-record.md section 4 (photo cues)

## How far a ledge lifts the Ring.
const LEDGE_HEIGHT: float = 1.5
## Full size of a sealed dome in Ring radii (its lower half is under the ground): it closes over
## the whole Ring, clamps included.
const DOME_SIZE: Vector3 = Vector3(3.5, 5.6, 3.5)
const _WATER: Color = Color("#2e5a70")
const _GUARD: Color = Color("#55654a")


func layer_id() -> StringName:
	return &"ring_site"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	if spec.cues.has(PhotoCues.Cue.RING_SITE):
		_site(facts.ring_site, rng, spec)
	if spec.cues.has(PhotoCues.Cue.GUARDS):
		_guards(rng, spec)


func _site(site: WorldDef.RingSite, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var ground := Vector3(spec.ring_position.x, spec.ground_height(0, 0), spec.ring_position.z)
	var rock: Color = spec.ground_color.lerp(Color(0.45, 0.43, 0.41), 0.5)
	match site:
		WorldDef.RingSite.LEDGE:
			spec.props.append(
				DronePropSpec.create(&"ledge", ground, Vector3(9.0, LEDGE_HEIGHT, 6.0), rock)
			)
			spec.ring_position.y = ground.y + LEDGE_HEIGHT
		WorldDef.RingSite.HALF_BURIED:
			_mounds(rng, spec, ground)
			spec.ring_position.y = ground.y - spec.ring_radius * 0.95
		WorldDef.RingSite.CANOPY:
			_canopy(rng, spec, ground)
		WorldDef.RingSite.ICE_CAVE:
			var ice := Color(0.62, 0.8, 0.92)
			spec.props.append(
				DronePropSpec.create(&"ice_arch", ground, Vector3(10.5, 7.5, 8.0), ice).with_yaw(
					DroneScatter.toward_camera(spec)
				)
			)
		WorldDef.RingSite.IN_WATER:
			spec.props.append(
				DronePropSpec.create(
					&"ring_pool", ground + Vector3(0, 0.8, 0), Vector3(15.0, 0.1, 15.0), _WATER
				)
			)
		WorldDef.RingSite.SEABED:
			_seabed(spec, ground)
		WorldDef.RingSite.SEALED_DOME:
			var dome: Vector3 = DOME_SIZE * spec.ring_radius
			spec.props.append(DronePropSpec.create(&"dome", ground, dome, Color(0.7, 0.78, 0.82)))
	spec.camera_target = spec.ring_position + Vector3(0, spec.ring_radius * 0.9, 0)


## Heaps of earth against both sides of the Ring.
func _mounds(rng: RandomNumberGenerator, spec: DroneSetSpec, ground: Vector3) -> void:
	var earth: Color = spec.ground_color.darkened(0.12)
	for side: float in [-1.0, 1.0]:
		var size := Vector3(rng.randf_range(4.5, 6.0), rng.randf_range(2.2, 3.2), 4.0)
		var at: Vector3 = ground + Vector3(side * 3.6, 0, rng.randf_range(-0.5, 0.5))
		spec.props.append(
			DronePropSpec.create(&"mound", at, size, earth).with_yaw(rng.randf_range(0.0, PI))
		)


## Trees round the Ring and their leaves closing over it.
func _canopy(rng: RandomNumberGenerator, spec: DroneSetSpec, ground: Vector3) -> void:
	var leaf: Color = Color.from_hsv(0.3, 0.55, 0.3)
	var toward: float = DroneScatter.toward_camera(spec)
	var lift: float = spec.ring_position.y  # a set piece may have raised the Ring
	for index: int in 4:
		var angle: float = toward + PI * (0.55 + index * 0.3)
		var at: Vector3 = DroneScatter.around_ring(spec, angle, rng.randf_range(4.5, 6.0))
		spec.props.append(DronePropSpec.create(&"tree", at, Vector3(4.0, 9.0 + lift, 4.0), leaf))
		var top: Vector3 = (
			ground
			+ Vector3(sin(angle), 0, cos(angle)) * 2.5
			+ Vector3(0, 8.0 + lift + rng.randf(), 0)
		)
		spec.props.append(
			DronePropSpec.create(&"canopy_leaves", top, Vector3(8.0, 1.8, 8.0), leaf.darkened(0.1))
		)


## Deep water over the Ring: a blue murk and a bright surface above.
func _seabed(spec: DroneSetSpec, ground: Vector3) -> void:
	spec.fog_color = Color(0.08, 0.24, 0.32)
	spec.fog_density = maxf(spec.fog_density, 0.05)
	spec.ambient_color = spec.ambient_color.lerp(Color(0.3, 0.6, 0.75), 0.6)
	var roof := Vector3(ground.x, spec.camera_position.y + 5.0, ground.z)
	spec.props.append(
		DronePropSpec.create(
			&"seabed_roof", roof, Vector3(120.0, 0.1, 120.0), Color(0.35, 0.7, 0.85)
		)
	)


## Soldiers on either side of the Ring, facing the camera.
func _guards(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var toward: float = DroneScatter.toward_camera(spec)
	var count: int = 3 + rng.randi_range(0, 1)
	for index: int in count:
		var spread: float = (index - (count - 1) / 2.0) * 0.5
		var at: Vector3 = DroneScatter.around_ring(spec, toward + spread, rng.randf_range(4.2, 5.2))
		var guard := DronePropSpec.create(&"guard", at, Vector3(0.5, 1.85, 0.5), _GUARD)
		spec.props.append(guard.with_yaw(toward + spread + rng.randf_range(-0.3, 0.3)))
