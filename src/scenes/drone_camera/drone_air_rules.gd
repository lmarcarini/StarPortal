class_name DroneAirRules
extends RefCounted
## The air of a Drone set: how much a thing fades into the horizon colour by how far it stands.
## One rule for the ground, the props, the ridges and the landmark (Godot's depth fog, which
## DroneSetRenderer sets from these numbers), so nothing far off stands paler or darker than the
## ground in front of it. It climbs slowly over hundreds of metres and stops short of full, so
## the far ridges still show against the sky.
## Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)

## The fog densities (DroneSetSpec.fog_density) taken as clear air and as a murk.
const CLEAR: float = 0.004
const MURK: float = 0.025
## How quickly the fade climbs near by (the power of the depth), in clear air and in a murk.
const CURVE: Vector2 = Vector2(0.36, 0.2)
## The most anything fades, in clear air and in a murk.
const MOST: Vector2 = Vector2(0.86, 0.97)
## The least and most distance (m) at which the fade is complete.
const REACH: Vector2 = Vector2(150.0, 2200.0)


## The distance in metres at which things have faded all they will.
static func reach(density: float) -> float:
	if density <= 0.0:
		return REACH.y
	return clampf(REACH.y * pow(0.008 / density, 1.1), REACH.x, REACH.y)


## The power the fade climbs by: lower is thicker near by.
static func curve(density: float) -> float:
	return lerpf(CURVE.x, CURVE.y, _murk(density))


## The most a thing fades (0 on an airless world).
static func most(density: float) -> float:
	if density <= 0.0:
		return 0.0
	return lerpf(MOST.x, MOST.y, _murk(density))


## How much a thing [param distance] metres away has faded, 0 to 1.
static func fade_at(density: float, distance: float) -> float:
	return pow(smoothstep(0.0, reach(density), distance), curve(density)) * most(density)


## How much the air hides the sky itself: nothing in clear air, all of it in deep water.
static func sky_fade(density: float) -> float:
	return smoothstep(0.012, 0.05, density)


static func _murk(density: float) -> float:
	return clampf(inverse_lerp(CLEAR, MURK, density), 0.0, 1.0)
