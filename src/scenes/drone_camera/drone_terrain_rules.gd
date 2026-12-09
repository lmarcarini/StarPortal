class_name DroneTerrainRules
extends RefCounted
## Pure rules of the ground's shape and tint: how each WorldDef.Terrain bends the smooth noise
## the set gives (dunes ridge, mountains peak, broken ground steps, marsh sinks into pools, ice
## lies almost flat), and the colour of one ground vertex from its height.
## Bible: docs/content/act1-locations.md section 6 (way 1, terrain)

## How far into the relief range the ground is "low" (marsh pools) or cracked (ice).
const POOL_LEVEL: float = 0.3
## Ice crack lines: one every CRACK_STEP of the relief range, CRACK_WIDTH wide.
const CRACK_STEP: float = 0.16
const CRACK_WIDTH: float = 0.1


## The shape of [param raw] (smooth noise, 0..1) at [param at] (the ground position over the
## relief scale) for [param terrain]; also 0..1.
static func shape(raw: float, at: Vector2, terrain: int) -> float:
	match terrain:
		WorldDef.Terrain.DUNES:
			var along: float = at.x * 0.8 + at.y * 0.6
			var ridge: float = 1.0 - absf(sin(along * PI * 1.5 + raw * 2.5))
			return clampf(ridge * (0.55 + raw * 0.6), 0.0, 1.0)
		WorldDef.Terrain.MOUNTAINOUS:
			var peak: float = 1.0 - absf(raw * 2.0 - 1.0)
			return pow(peak, 1.6) * 1.15
		WorldDef.Terrain.BROKEN:
			return lerpf(raw, floorf(raw * 5.0) / 5.0, 0.7)
		WorldDef.Terrain.MARSH:
			return raw * raw * 0.8
		WorldDef.Terrain.ICE:
			return lerpf(raw, 0.5, 0.5)
	return raw


## The colour of a ground vertex at [param height] for a set with the ground colour and accent
## the layer chose. Peaks and dune crests take the accent; marsh pools and ice cracks take it
## too (a dark water and a dark crack), so those read from far.
static func vertex_color(spec: DroneSetSpec, height: float) -> Color:
	if spec.relief_height <= 0.0:
		return spec.ground_color
	var level: float = clampf(height / spec.relief_height, 0.0, 1.0)
	match spec.terrain:
		WorldDef.Terrain.MARSH:
			return spec.ground_color.lerp(
				spec.ground_accent, 1.0 - smoothstep(0.0, POOL_LEVEL, level)
			)
		WorldDef.Terrain.ICE:
			var cracked: bool = fposmod(level, CRACK_STEP) < CRACK_STEP * CRACK_WIDTH
			return spec.ground_accent if cracked else spec.ground_color
	return spec.ground_color.lerp(spec.ground_accent, smoothstep(0.35, 0.9, level))
