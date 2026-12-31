class_name PersonStudioLook
extends RefCounted
## The materials of a photographed person: the figure's own colours with pores,
## strands and folds, under the lamps of [PortraitStudio], which uses it.
## Bible: docs/content/portraits.md ("Style")

const SKIN: Shader = preload("res://src/ui/portrait/body3d/studio_skin.gdshader")
const HAIR: Shader = preload("res://src/ui/portrait/body3d/studio_hair.gdshader")
const CLOTH: Shader = preload("res://src/ui/portrait/body3d/studio_cloth.gdshader")
const EYES: Shader = preload("res://src/ui/portrait/body3d/studio_eyes.gdshader")
const PORES: Texture2D = preload("res://art/3d/people/pores.png")
## Metres of one pixel of the drawn portrait on the chest.
const PIXEL: float = 0.00457
## The collar's line over the lowest point of its cloth, in metres.
const OVER: Dictionary[String, float] = {
	"ring": -0.002, "stand": -0.002, "shirt": 0.016, "zipped": 0.016
}

## The fronts whose collar is the shirt's.
const LINED: Array[String] = ["suit", "blazer", "coat"]


## Changes the materials of [param mesh], a figure of [param record], to the studio's;
## [param collar] is the height of the lowest point of its collar in the mesh.
static func dress(mesh: ArrayMesh, record: Dictionary, collar: float) -> void:
	for surface: int in mesh.get_surface_count():
		var made := mesh.surface_get_material(surface) as ShaderMaterial
		match made.shader:
			PersonMesh.SKIN:
				made.shader = SKIN
				made.set_shader_parameter(&"pores", PORES)
			PersonMesh.HAIR:
				made.shader = HAIR
			PersonMesh.EYES:
				made.shader = EYES
			PersonMesh.CLOTH:
				made.shader = CLOTH
				_wear(made, record)
				made.set_shader_parameter(&"collar", collar + OVER[PersonLook.collar(record)])


## Puts the front and the details of [param record]'s uniform on [param cloth].
static func _wear(cloth: ShaderMaterial, record: Dictionary) -> void:
	var front: String = PersonLook.front_path(record)
	var kind: String = front.get_file().trim_prefix("front_").get_basename()
	cloth.set_shader_parameter(&"front", PersonPaints.of(front))
	cloth.set_shader_parameter(&"pixel", PIXEL)
	cloth.set_shader_parameter(&"lined", 1.0 if kind in LINED else 0.0)
	var details: ImageTexture = PersonDetails.picture_of(record)
	if details != null:
		cloth.set_shader_parameter(&"details", details)
