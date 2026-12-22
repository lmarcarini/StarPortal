class_name DroneCourse
extends RefCounted
## A winding strip across the land of a Drone set, as plain numbers: a river, a dry riverbed, an
## old road or a trail. It runs both ways or one way from an origin along a heading and sways to
## either side of it; it widens with distance so it still shows far off. The ground's shader
## (drone_ground.gdshader) works out the same line, so the two must stay the same.
## Bible: docs/content/act1-locations.md section 6 (way 1, paths and water)

## The second, quicker sway: its share of the first, and how much quicker it is.
const SECOND_SWAY: float = 0.4
const SECOND_WAVE: float = 2.3

## Where it starts from (x and z), and the angle it runs in (from +x turning towards +z).
var origin: Vector2 = Vector2.ZERO
var heading: float = 0.0
## How far it sways to either side, and over what length (m).
var sway: float = 5.0
var wave: float = 34.0
## Half its width at the origin, and how much wider that gets for each metre along.
var half_width: float = 2.0
var widen: float = 0.0
## Where along the heading it begins and ends (m; negative is behind the origin).
var from: float = 0.0
var to: float = 500.0


## The middle of the strip [param along] metres from the origin.
func point(along: float) -> Vector2:
	var ahead := Vector2.from_angle(heading)
	return origin + ahead * along + ahead.orthogonal() * -_centre(along)


## How far [param at] is inside the strip, in metres (negative outside).
func edge(at: Vector2) -> float:
	var ahead := Vector2.from_angle(heading)
	var offset: Vector2 = at - origin
	var along: float = offset.dot(ahead)
	var aside: float = -offset.dot(ahead.orthogonal())
	var slope: float = (
		(sway / wave)
		* (cos(along / wave) + SECOND_SWAY * SECOND_WAVE * cos(along * SECOND_WAVE / wave))
	)
	var away: float = absf(aside - _centre(along)) / sqrt(1.0 + slope * slope)
	var past: float = maxf(maxf(from - along, along - to), 0.0)
	return half_width + widen * absf(along) - away - past


## The course as plain values.
func to_array() -> Array:
	return [
		origin.snappedf(0.001),
		snappedf(heading, 0.0001),
		snappedf(sway, 0.001),
		wave,
		snappedf(half_width, 0.001),
		widen,
		from,
		to
	]


func _centre(along: float) -> float:
	return sway * (sin(along / wave) + SECOND_SWAY * sin(along * SECOND_WAVE / wave))
