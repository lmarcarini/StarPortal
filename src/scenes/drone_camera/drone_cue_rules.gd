class_name DroneCueRules
extends RefCounted
## Whether a Drone set shows a photo cue (PhotoCues.Cue): the evidence of each cue in the
## description, by prop kinds and by the sky, ground and light the layers wrote. The tests ask it
## for every cue of PhotoCues, so a cue no layer draws shows as a failure. Pure.
## Bible: docs/content/location-record.md section 4 (photo cues)

## Prop kinds that show each kind of cue.
const _KINDS: Dictionary[PhotoCues.Cue, Array] = {
	PhotoCues.Cue.CRACKED_EARTH: [&"crack"],
	PhotoCues.Cue.BARE_GROUND: [&"rock"],
	PhotoCues.Cue.ANIMALS: [&"tracks", &"bones", &"nest", &"animal"],
	PhotoCues.Cue.WATER: [&"pond", &"river", &"lake", &"sea"],
	PhotoCues.Cue.RUINS: [&"ruin_wall", &"ruin_column", &"stone_block", &"carved_slab"],
	PhotoCues.Cue.ODD_LIGHTS: [&"odd_light"],
	PhotoCues.Cue.RING_SITE:
	[&"ledge", &"mound", &"canopy_leaves", &"ice_arch", &"ring_pool", &"seabed_roof", &"dome"],
	PhotoCues.Cue.GUARDS: [&"guard"],
}
## Trees and fungus it takes for a forest to show.
const FOREST_MIN: int = 20


## True when [param spec] draws [param cue].
static func is_drawn(spec: DroneSetSpec, cue: PhotoCues.Cue) -> bool:
	match cue:
		PhotoCues.Cue.SNOW_ICE:
			return spec.ground_color.get_luminance() >= 0.5 or _count(spec, [&"ice_arch"]) > 0
		PhotoCues.Cue.HEAT:
			return spec.shimmer > 0.0 or spec.terrain == WorldDef.Terrain.DUNES
		PhotoCues.Cue.ROUGH_GROUND:
			return spec.relief_height >= 5.0
		PhotoCues.Cue.FLAT_GROUND:
			return spec.relief_height < 1.0
		PhotoCues.Cue.STORM:
			return spec.precip != DroneSetSpec.Precip.NONE
		PhotoCues.Cue.HAZE:
			return spec.fog_density >= 0.02
		PhotoCues.Cue.DENSE_PLANTS:
			return _count(spec, [&"tree", &"fungus"]) >= FOREST_MIN
		PhotoCues.Cue.GIANT_PLANET:
			return spec.sky_body_size > 0.0
	var kinds: Array = _KINDS.get(cue, [])
	return _count(spec, kinds) > 0


## How many props of [param kinds] [param spec] has.
static func _count(spec: DroneSetSpec, kinds: Array) -> int:
	var total: int = 0
	for prop: DronePropSpec in spec.props:
		if kinds.has(prop.kind):
			total += 1
	return total
