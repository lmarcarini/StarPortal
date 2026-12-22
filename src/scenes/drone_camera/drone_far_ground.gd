class_name DroneFarGround
extends RefCounted
## The shape of the ground past the set's square, out to the last ridge: the set's own relief
## carried on and settling with distance, and the ridge lines of DroneHorizonSpec as real slopes
## rising out of it, cut by the water. DroneHorizonMesh draws it and DroneOutlandLayer stands
## props on it. Pure.
## Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)

## How much of the set's relief carries on as far as the first ridge.
const FAR_RELIEF: float = 0.35
## Where a ridge starts, and where it ends behind its top, as shares of its radius.
const FRONT: float = 0.34
const BACK: float = 0.3
## The same start for a cliff (a mesa's side).
const CLIFF_FRONT: float = 0.1
## How far a ridge's spurs lean sideways down its slope, in radians.
const SPUR: float = 0.035
## How much a ridge's side is broken up, by lumps this share of its radius wide.
const CRAGS: float = 0.5
const CRAG_SIZE: float = 0.07
## The far edge is lifted this much (m), to the Drone's own height, so no sky shows under it.
const EDGE_LIFT: float = 12.0


## The height of the ground at ([param x], [param z]).
static func height(spec: DroneSetSpec, x: float, z: float) -> float:
	var radius: float = Vector2(x, z).length()
	var land: float = _relief(spec, x, z, radius) + rise(spec.horizon, radius, atan2(z, x))
	return spec.carved(land, Vector2(x, z))


## How far the ridges (and the lifted far edge) raise the ground at [param radius] and
## [param angle] from the middle.
static func rise(horizon: DroneHorizonSpec, radius: float, angle: float) -> float:
	var tallest: float = 0.0
	for band: DroneHorizonSpec.Band in horizon.bands:
		tallest = maxf(tallest, _ridge(band, radius, angle))
	return maxf(tallest, EDGE_LIFT * smoothstep(0.4, 1.0, radius / horizon.far_radius))


static func _relief(spec: DroneSetSpec, x: float, z: float, radius: float) -> float:
	var horizon: DroneHorizonSpec = spec.horizon
	if spec.relief_height <= 0.0 or radius >= horizon.skirt_radius * 2.0:
		return 0.0
	var settle: float = lerpf(
		1.0, FAR_RELIEF, smoothstep(horizon.relief_reach, horizon.skirt_radius, radius)
	)
	settle *= 1.0 - smoothstep(horizon.skirt_radius, horizon.skirt_radius * 2.0, radius)
	return spec.natural_height(x, z) * settle


static func _ridge(band: DroneHorizonSpec.Band, radius: float, angle: float) -> float:
	var from_top: float = (radius - band.radius) / band.radius
	var front: float = CLIFF_FRONT if band.is_cliff else FRONT
	if from_top <= -front or from_top >= BACK:
		return 0.0
	var share: float = (
		smoothstep(-front, 0.0, from_top)
		if from_top < 0.0
		else 1.0 - smoothstep(0.0, BACK, from_top)
	)
	var lean: float = sin(angle * band.humps * 1.7) * SPUR * (1.0 - share)
	var at := Vector2(cos(angle), sin(angle)) * radius / (band.radius * CRAG_SIZE)
	var crag: float = 1.0 + (DroneHorizonRules.noise(at, band.crag_seed) - 0.5) * CRAGS
	return band.height_at(angle + lean) * share * crag
