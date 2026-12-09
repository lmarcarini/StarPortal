class_name DroneAnomalyLayer
extends DroneSetLayer
## Odd lights: a few glowing orbs hanging in the air where the anomaly is faint, more of them and
## columns of light where it is strong. Cue: odd lights.
## Bible: docs/content/location-record.md section 4 (photo cues)


func layer_id() -> StringName:
	return &"anomaly"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	if not spec.cues.has(PhotoCues.Cue.ODD_LIGHTS):
		return
	var is_strong: bool = facts.anomaly == WorldDef.Anomaly.STRONG
	var hue: float = rng.randf_range(0.45, 0.85)
	for _index: int in 8 if is_strong else 3:
		var at: Vector3 = DroneScatter.in_view(spec, rng, 8.0, 36.0, 3.5)
		at.y += rng.randf_range(1.2, 5.0)
		var size: float = rng.randf_range(0.4, 0.9) * (1.5 if is_strong else 1.0)
		var colour: Color = Color.from_hsv(
			fposmod(hue + rng.randf_range(-0.06, 0.06), 1.0), 0.45, 1.0
		)
		spec.props.append(DronePropSpec.create(&"odd_light", at, Vector3.ONE * size, colour))
	if not is_strong:
		return
	for _index: int in 2:
		var base: Vector3 = DroneScatter.in_view(spec, rng, 18.0, 40.0, 6.0)
		var beam := DronePropSpec.create(
			&"light_beam", base, Vector3(1.2, 30.0, 1.2), Color.from_hsv(hue, 0.4, 1.0)
		)
		spec.props.append(beam)
