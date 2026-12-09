class_name DroneSkyLayer
extends DroneSetLayer
## The sky and the light: sky colour, the sun (its colour and height), haze from the air and
## swamp gas, a darker sky in storms and a giant planet over a moon. Cues: storm, haze,
## giant planet.
## Bible: docs/content/location-record.md section 4 (photo cues)

## Sky top hue, saturation and value per WorldDef.SkyColour; the horizon is lighter.
const _SKY_HSV: Array[Vector3] = [
	Vector3(0.7, 0.12, 0.05),
	Vector3(0.78, 0.35, 0.3),
	Vector3(0.12, 0.08, 0.7),
	Vector3(0.58, 0.38, 0.45),
	Vector3(0.6, 0.03, 0.45),
	Vector3(0.09, 0.4, 0.45),
	Vector3(0.3, 0.3, 0.35),
]
## Sun hue and saturation per WorldDef.Sun.
const _SUN_HS: Array[Vector2] = [
	Vector2.ZERO, Vector2(0.0, 0.0), Vector2(0.14, 0.5), Vector2(0.07, 0.6), Vector2(0.01, 0.7)
]
## Fog density per WorldDef.Atmosphere.
const _HAZE: Array[float] = [0.0, 0.004, 0.01, 0.03]
## The least fog of a world whose photo shows haze.
const HAZE_FOG: float = 0.025


func layer_id() -> StringName:
	return &"sky"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var sky: Vector3 = _SKY_HSV[facts.sky]
	var hue: float = fposmod(sky.x + rng.randf_range(-0.02, 0.02), 1.0)
	var value: float = sky.z * (0.6 if facts.weather != WorldDef.Weather.CALM else 1.0)
	spec.sky_top = Color.from_hsv(hue, sky.y, value)
	spec.sky_horizon = Color.from_hsv(hue, sky.y * 0.7, minf(value + 0.3, 0.9))
	_set_sun(facts, rng, spec)
	spec.ambient_color = spec.sky_horizon.lerp(Color.WHITE, 0.3)
	spec.ambient_energy = 0.5 if facts.sun != WorldDef.Sun.HIDDEN else 0.35
	_tame_bright_ground(spec)
	var haze: float = _HAZE[facts.atmosphere]
	if facts.swamp_gas or ThreatReasons.has_haze(facts):
		haze = maxf(haze, 0.02)
	spec.fog_density = haze
	spec.fog_color = spec.sky_horizon
	if spec.cues.has(PhotoCues.Cue.HAZE):
		spec.fog_density = maxf(spec.fog_density, HAZE_FOG)
		spec.fog_color = spec.fog_color.lerp(_haze_tint(facts), 0.55)
	if facts.location_type == WorldDef.LocationType.MOON:
		spec.sky_body_size = rng.randf_range(0.25, 0.4)
		spec.sky_body_yaw = rng.randf_range(0.3, 0.7) * (1.0 if rng.randf() < 0.5 else -1.0)
		spec.sky_body_height = rng.randf_range(0.2, 0.45)
		spec.sky_body_color = spec.sky_horizon.lerp(Color(0.6, 0.45, 0.35), 0.5)


## A bright ground (snow, ice, sand) throws back most of the light, so the sun and the sky
## light are turned down by how bright it is, or the picture burns out.
func _tame_bright_ground(spec: DroneSetSpec) -> void:
	var brightness: float = smoothstep(0.25, 0.7, spec.ground_color.get_luminance())
	spec.ambient_energy *= lerpf(1.0, 0.45, brightness)
	spec.sun_energy *= lerpf(1.0, 0.3, brightness)


## The colour of the haze: ochre under an ochre sky, otherwise a murky green.
func _haze_tint(facts: WorldFacts) -> Color:
	if facts.sky == WorldDef.SkyColour.OCHRE:
		return Color(0.62, 0.5, 0.26)
	return Color(0.34, 0.5, 0.24)


func _set_sun(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var yaw: float = rng.randf_range(-PI, PI)
	var height: float = rng.randf_range(0.35, 0.9)
	spec.sun_direction = Vector3(sin(yaw) * cos(height), -sin(height), cos(yaw) * cos(height))
	if facts.sun == WorldDef.Sun.HIDDEN:
		spec.sun_energy = 0.0
		return
	var tint: Vector2 = _SUN_HS[facts.sun]
	spec.sun_color = Color.from_hsv(tint.x, tint.y, 1.0)
	spec.sun_energy = 1.1
