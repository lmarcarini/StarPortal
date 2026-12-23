class_name DroneGroundSurfaces
extends RefCounted
## Which ground texture a Drone set's ground wears (CC0 ambientCG sets in art/3d/textures/): one
## for the ground and one for its peaks and steep slopes, from the world's biome, climate and
## terrain. The texture only adds detail; the spec's ground colours still set the hue.
## Bible: docs/content/act1-locations.md section 6 (way 1, terrain)

const GRASS: StringName = &"Ground037"
const MUD: StringName = &"Ground049A"
const SAND: StringName = &"Ground054"
const GRAVEL: StringName = &"Gravel022"
const ROCK: StringName = &"Rock030"
const SNOW: StringName = &"Snow004"
const _FOLDER: String = "res://art/3d/textures/%s/%s_1K-JPG_%s.jpg"
const _TEXTURED: String = "res://src/scenes/drone_camera/drone_textured.gdshader"

static var _textured: Dictionary[String, ShaderMaterial] = {}


## The ground's own surface for [param facts].
static func ground_of(facts: WorldFacts) -> StringName:
	if facts.climate == WorldDef.Climate.FROZEN or facts.terrain == WorldDef.Terrain.ICE:
		return SNOW
	if facts.terrain == WorldDef.Terrain.DUNES or facts.biome == WorldDef.Biome.DESERT:
		return SAND
	if facts.terrain == WorldDef.Terrain.MARSH:
		return MUD
	if facts.biome == WorldDef.Biome.FOREST or facts.biome == WorldDef.Biome.STEPPE:
		return GRASS
	if facts.terrain == WorldDef.Terrain.FLAT:
		return GRAVEL
	return ROCK


## The surface of peaks and steep slopes for [param facts]: snow when frozen, sand on dunes,
## bare rock otherwise.
static func top_of(facts: WorldFacts) -> StringName:
	if facts.climate == WorldDef.Climate.FROZEN or facts.terrain == WorldDef.Terrain.ICE:
		return SNOW
	if facts.terrain == WorldDef.Terrain.DUNES:
		return SAND
	return ROCK


## The colour texture of [param surface].
static func colour_texture(surface: StringName) -> Texture2D:
	return DroneAssets.texture(_FOLDER % [surface, surface, "Color"])


## The normal map of [param surface].
static func normal_texture(surface: StringName) -> Texture2D:
	return DroneAssets.texture(_FOLDER % [surface, surface, "NormalGL"])


## A material of [param colour] wearing [param surface] (drone_textured.gdshader), shared by
## every prop of that colour and surface.
static func textured(colour: Color, surface: StringName) -> ShaderMaterial:
	var key: String = "%s_%s" % [colour.to_html(false), surface]
	if _textured.has(key):
		return _textured[key]
	var made := ShaderMaterial.new()
	made.shader = DroneAssets.shader(_TEXTURED)
	made.set_shader_parameter(&"tint", colour)
	made.set_shader_parameter(&"surface_colour", colour_texture(surface))
	made.set_shader_parameter(&"surface_normal", normal_texture(surface))
	_textured[key] = made
	return made
