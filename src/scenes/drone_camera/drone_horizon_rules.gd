class_name DroneHorizonRules
extends RefCounted
## Pure rules of a Drone set's far distance (DroneHorizonSpec): which ridge lines a terrain
## has, the shape of their tops, how hazy the distance is, and which far landmark a world shows.
## Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)

## The shape of a ridge line's tops.
enum Shape { SMOOTH, RIDGED, MESA, DUNE }

## Far landmarks.
const VOLCANO: StringName = &"far_volcano"
const GIANT_TREE: StringName = &"far_tree"
const TOWER: StringName = &"far_tower"
const FAR_RING: StringName = &"far_ring"
## Tops around one band.
const SAMPLES: int = 256
## Ridge lines per terrain (WorldDef.Terrain), nearest first: radius (m), tallest top (m), how
## many humps around the set, and their Shape.
const BANDS: Array = [
	[[450.0, 2.0, 6.0, Shape.SMOOTH]],
	[
		[420.0, 22.0, 26.0, Shape.MESA],
		[900.0, 70.0, 18.0, Shape.MESA],
		[1700.0, 130.0, 12.0, Shape.RIDGED],
	],
	[
		[320.0, 70.0, 26.0, Shape.RIDGED],
		[800.0, 260.0, 18.0, Shape.RIDGED],
		[1800.0, 600.0, 11.0, Shape.RIDGED],
	],
	[[420.0, 4.0, 14.0, Shape.SMOOTH], [1100.0, 18.0, 9.0, Shape.SMOOTH]],
	[
		[450.0, 14.0, 22.0, Shape.RIDGED],
		[1000.0, 60.0, 14.0, Shape.RIDGED],
		[2000.0, 200.0, 7.0, Shape.MESA],
	],
	[
		[420.0, 9.0, 24.0, Shape.DUNE],
		[900.0, 26.0, 14.0, Shape.DUNE],
		[1800.0, 50.0, 8.0, Shape.SMOOTH],
	],
]
## A flat world's chance of a low range far off, and that range.
const FLAT_FAR_CHANCE: float = 0.5
const FLAT_FAR_BAND: Array = [1600.0, 60.0, 5.0, Shape.SMOOTH]
## How hazy the farthest band is, per WorldDef.Atmosphere (none on an airless world).
const HAZE: Array[float] = [0.0, 0.35, 0.55, 0.75]
## The most the far distance fades, so a ridge never vanishes into the sky.
const MAX_HAZE: float = 0.85
## Height of the tree line on the nearer bands, per WorldDef.Plants.
const TREE_LINE: Array[float] = [0.0, 6.0, 16.0]


## The ridge lines of [param terrain], each [radius, tallest, humps, Shape]; a flat world adds
## a low far range when [param far_roll] is under FLAT_FAR_CHANCE.
static func bands_of(terrain: int, far_roll: float) -> Array:
	var listed: Array = BANDS[terrain]
	var found: Array = listed.duplicate()
	if terrain == WorldDef.Terrain.FLAT and far_roll < FLAT_FAR_CHANCE:
		found.append(FLAT_FAR_BAND)
	return found


## The tops of one band: [param samples] heights around the set, from [param shape] noise with
## [param humps] humps around, at most [param tallest] metres, varied by [param seed_value].
## The ring closes: the last top runs into the first.
static func profile(
	shape: Shape, humps: float, tallest: float, seed_value: int, samples: int = SAMPLES
) -> PackedFloat32Array:
	var tops := PackedFloat32Array()
	tops.resize(samples)
	for index: int in samples:
		var angle: float = TAU * index / samples
		tops[index] = shaped(shape, angle, humps, seed_value) * tallest
	return tops


## The 0..1 height of [param shape] at [param angle] around the set.
static func shaped(shape: Shape, angle: float, humps: float, seed_value: int) -> float:
	var at := Vector2(cos(angle), sin(angle)) * humps / TAU
	var raw: float = clampf((_fbm(at, seed_value) - 0.5) * 2.4 + 0.5, 0.0, 1.0)
	match shape:
		Shape.RIDGED:
			var ridge: float = 1.0 - absf(raw * 2.0 - 1.0)
			var crags: float = _fbm(at * 3.7, seed_value + 7)
			return clampf(pow(ridge, 1.6) * 0.85 + crags * 0.2 * ridge, 0.0, 1.0)
		Shape.MESA:
			var plateau: float = smoothstep(0.46, 0.54, raw)
			return clampf(
				plateau * (0.75 + 0.25 * _fbm(at * 0.5, seed_value + 3)) + raw * 0.12, 0.0, 1.0
			)
		Shape.DUNE:
			var swell: float = 0.5 + 0.5 * sin(angle * humps + raw * 4.0)
			return clampf(swell * swell * (0.4 + raw * 0.8), 0.0, 1.0)
	return clampf(smoothstep(0.2, 0.85, raw), 0.0, 1.0)


## A tree line's ragged tops in metres (0 to [param tall]) at [param angle].
static func tree_line(angle: float, tall: float, seed_value: int) -> float:
	if tall <= 0.0:
		return 0.0
	var at := Vector2(cos(angle), sin(angle)) * 40.0
	var crown: float = _value(at, seed_value + 11) * 0.6 + _value(at * 3.1, seed_value + 13) * 0.4
	var gaps: float = smoothstep(0.3, 0.45, _value(at * 0.12, seed_value + 17))
	return crown * tall * gaps


## How much the band at [param radius] fades into the horizon colour, the farthest band at
## [param farthest] fading by [param haze].
static func haze_at(radius: float, farthest: float, haze: float) -> float:
	if farthest <= 0.0:
		return 0.0
	return clampf(haze * pow(clampf(radius / farthest, 0.0, 1.0), 0.7), 0.0, MAX_HAZE)


## The far landmark [param facts] show, or &"" for none: a second Ring for a strong anomaly, a
## tower for any building, a smoking peak for a hot or energy-rich mountain world, a giant tree
## for a dense forest.
static func landmark_of(facts: WorldFacts) -> StringName:
	if facts.anomaly == WorldDef.Anomaly.STRONG:
		return FAR_RING
	if facts.location_type == WorldDef.LocationType.RUINS:
		return TOWER
	if facts.structures in [WorldDef.Structures.RUINS, WorldDef.Structures.WORKED_STONE]:
		return TOWER
	if facts.structures == WorldDef.Structures.SETTLEMENT:
		return TOWER
	var high: bool = facts.terrain in [WorldDef.Terrain.MOUNTAINOUS, WorldDef.Terrain.BROKEN]
	var hot: bool = facts.temperature_hottest_c >= 60
	if high and (hot or facts.energy_potential == WorldDef.Amount.HIGH):
		return VOLCANO
	if facts.plants == WorldDef.Plants.DENSE and facts.biome == WorldDef.Biome.FOREST:
		return GIANT_TREE
	return &""


## The height in metres of a landmark of [param kind].
static func landmark_height(kind: StringName) -> float:
	match kind:
		VOLCANO:
			return 280.0
		GIANT_TREE:
			return 170.0
		TOWER:
			return 70.0
		FAR_RING:
			return 90.0
	return 0.0


static func _fbm(at: Vector2, seed_value: int) -> float:
	return (
		_value(at, seed_value) * 0.6
		+ _value(at * 2.1, seed_value + 1) * 0.3
		+ _value(at * 4.3, seed_value + 2) * 0.1
	)


## Smooth value noise in 0..1 (hash of the lattice corners; no global randomness).
static func _value(at: Vector2, seed_value: int) -> float:
	var cell := at.floor()
	var local := at - cell
	var smooth := local * local * (Vector2(3, 3) - 2.0 * local)
	var a: float = _corner(cell, seed_value)
	var b: float = _corner(cell + Vector2(1, 0), seed_value)
	var c: float = _corner(cell + Vector2(0, 1), seed_value)
	var d: float = _corner(cell + Vector2(1, 1), seed_value)
	return lerpf(lerpf(a, b, smooth.x), lerpf(c, d, smooth.x), smooth.y)


static func _corner(cell: Vector2, seed_value: int) -> float:
	var mixed: int = (int(cell.x) * 73856093) ^ (int(cell.y) * 19349663) ^ (seed_value & 0x7fffffff)
	return float(posmod(mixed * 2654435761, 65536)) / 65535.0
