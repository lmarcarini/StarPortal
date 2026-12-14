class_name DroneGroundLayer
extends DroneSetLayer
## The ground: its colour from the biome and climate (snow and ice white, dunes ochre), and its
## relief from the terrain (flat, broken, mountainous, marsh, ice, dunes), its textures
## (DroneGroundSurfaces). Cues: snow and ice,
## heat, rough ground, flat ground, bare ground.
## Bible: docs/content/location-record.md section 4 (photo cues)

## Ground colour per WorldDef.Biome.
const _BIOME_COLOUR: Array[Color] = [
	Color(0.32, 0.29, 0.27),
	Color(0.78, 0.82, 0.86),
	Color(0.66, 0.53, 0.34),
	Color(0.42, 0.44, 0.27),
	Color(0.17, 0.27, 0.16),
]
## Relief height (metres) and hump size per WorldDef.Terrain.
const _RELIEF: Array[Vector2] = [
	Vector2(0.0, 30.0),
	Vector2(5.0, 14.0),
	Vector2(16.0, 40.0),
	Vector2(0.4, 12.0),
	Vector2(1.5, 35.0),
	Vector2(3.5, 22.0),
]


func layer_id() -> StringName:
	return &"ground"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var colour: Color = _BIOME_COLOUR[facts.biome]
	if facts.climate == WorldDef.Climate.FROZEN or facts.terrain == WorldDef.Terrain.ICE:
		colour = colour.lerp(Color(0.85, 0.89, 0.93), 0.7)
	elif facts.terrain == WorldDef.Terrain.DUNES:
		colour = colour.lerp(Color(0.72, 0.56, 0.32), 0.6)
	elif facts.terrain == WorldDef.Terrain.MARSH:
		colour = colour.lerp(Color(0.22, 0.28, 0.17), 0.5)
	spec.ground_color = colour.darkened(rng.randf_range(0.0, 0.15))
	spec.terrain = facts.terrain
	spec.ground_surface = DroneGroundSurfaces.ground_of(facts)
	spec.top_surface = DroneGroundSurfaces.top_of(facts)
	spec.ground_accent = _accent(facts, spec.ground_color)
	var relief: Vector2 = _RELIEF[facts.terrain]
	spec.relief_height = relief.x
	spec.relief_scale = relief.y
	spec.relief_offset = Vector2(rng.randf_range(0.0, 50.0), rng.randf_range(0.0, 50.0))


## Peaks and crests (snow on high ground when frozen, bare rock otherwise, bright sand on dunes),
## dark water in marsh pools, dark cracks in ice.
func _accent(facts: WorldFacts, colour: Color) -> Color:
	match facts.terrain:
		WorldDef.Terrain.DUNES:
			return colour.lightened(0.25)
		WorldDef.Terrain.MARSH:
			return Color(0.08, 0.14, 0.15)
		WorldDef.Terrain.ICE:
			return Color(0.45, 0.6, 0.72)
	if facts.climate == WorldDef.Climate.FROZEN:
		return Color(0.82, 0.86, 0.92)
	return colour.lerp(Color(0.5, 0.48, 0.46), 0.6).lightened(0.1)
