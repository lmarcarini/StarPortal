class_name DroneBlightLook
extends RefCounted
## What an infection looks like in each biome, and in a marsh: the shape of its growths, how they
## crowd, and their colours and those of the ground under them. All are the same sign (black rot,
## veins, something growing out of it), so a player who has learnt one knows the rest. Read by
## DroneBlightMesh for the growths and DroneGroundMesh for the ground. Pure data.
## Bible: docs/content/location-record.md section 4 (photo cues)

## STALK: thin and bent, swollen at the tip. FINGER: thick, curling back over the patch.
## BRIAR: a crooked, forked, thorned stem. SPINE: a straight needle. LOOP: a root that
## leaves the ground and goes back in.
enum Shape { STALK, FINGER, BRIAR, SPINE, LOOP }

## The look of each WorldDef.Biome; barren ground has no life of its own and wears the desert's.
const NAMES: Dictionary[int, StringName] = {
	WorldDef.Biome.BARREN: &"desert",
	WorldDef.Biome.ICE: &"ice",
	WorldDef.Biome.DESERT: &"desert",
	WorldDef.Biome.STEPPE: &"steppe",
	WorldDef.Biome.FOREST: &"forest",
}

static var _looks: Dictionary[StringName, DroneBlightLook] = {}

var shape: Shape = Shape.STALK
## Clumps in a patch and growths in a clump.
var clumps: int = 6
var crowd: int = 7
## How thick and how tall a growth is beside a stalk (1).
var girth: float = 1.0
var height: float = 1.0
## The growth's colour along its length and at its tip.
var flesh: Color = Color("#7a1f1c")
var tip: Color = Color("#b89b74")
## The dead ground and the veins that run through it.
var rot: Color = Color("#29191c")
var vein: Color = Color("#7e2022")


## The name of the look an infection takes in the world of [param facts]: its biome's, or the
## marsh's own.
static func name_for(facts: WorldFacts) -> StringName:
	if facts.terrain == WorldDef.Terrain.MARSH:
		return &"marsh"
	return NAMES.get(facts.biome, &"forest")


## The look named [param name]; the forest's when there is no such name.
static func of(name: StringName) -> DroneBlightLook:
	if not _looks.has(name):
		_looks[name] = _make(name)
	return _looks[name]


static func _make(name: StringName) -> DroneBlightLook:
	var look := DroneBlightLook.new()
	match name:
		&"steppe":
			look._grow(Shape.FINGER, Vector2i(5, 5), Vector2(3.0, 0.9))
			look._paint(["#a8323a", "#2a0d14", "#26161d", "#8f2f45"])
		&"desert":
			look._grow(Shape.BRIAR, Vector2i(6, 6), Vector2(1.6, 1.05))
			look._paint(["#2a1614", "#a8481c", "#22130f", "#a83a14"])
		&"ice":
			look._grow(Shape.SPINE, Vector2i(6, 8), Vector2(2.6, 0.95))
			look._paint(["#5a2a6e", "#d9c6e6", "#2a1c38", "#7c3a94"])
		&"marsh":
			look._grow(Shape.LOOP, Vector2i(7, 5), Vector2(2.4, 0.8))
			look._paint(["#8a7466", "#eadfc4", "#17120e", "#b8a48c"])
	return look


## [param numbers] is clumps and crowd, [param scale] girth and height.
func _grow(grown: Shape, numbers: Vector2i, scale: Vector2) -> void:
	shape = grown
	clumps = numbers.x
	crowd = numbers.y
	girth = scale.x
	height = scale.y


## [param colours]: flesh, tip, rot and vein.
func _paint(colours: Array[String]) -> void:
	flesh = Color(colours[0])
	tip = Color(colours[1])
	rot = Color(colours[2])
	vein = Color(colours[3])
