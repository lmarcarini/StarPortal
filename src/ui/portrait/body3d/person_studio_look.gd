class_name PersonStudioLook
extends RefCounted
## The materials of a photographed person (trial, 2026-12-29): the light of the drawn portraits
## ([PortraitRelief]) falls on the 3D form, wrapped softly round it, and runs through their tones
## ([PortraitTones]) without steps, with the cool edge light on the shadow side. [PortraitStudio]
## uses it.
## Bible: docs/content/portraits.md ("Style")

const SKIN: Shader = preload("res://src/ui/portrait/body3d/studio_skin.gdshader")
const HAIR: Shader = preload("res://src/ui/portrait/body3d/studio_hair.gdshader")
const CLOTH: Shader = preload("res://src/ui/portrait/body3d/studio_cloth.gdshader")
const EYES: Shader = preload("res://src/ui/portrait/body3d/studio_eyes.gdshader")
## Metres of one pixel of the drawn portrait in the picture ([PortraitStudio]).
const PIXEL: float = 0.00492


## Changes the materials of [param mesh], a figure of [param record], to the studio's, with the
## larger [param paint] for the face; [param heights] are those of the eyes and of the
## collar's line in the mesh.
static func dress(mesh: ArrayMesh, record: Dictionary, paint: Texture2D, heights: Vector2) -> void:
	var body: Dictionary[String, Color] = PersonLook.body_colours(record)
	for surface: int in mesh.get_surface_count():
		var made := mesh.surface_get_material(surface) as ShaderMaterial
		match made.shader:
			PersonMesh.SKIN:
				made.shader = SKIN
				made.set_shader_parameter(&"paint", paint)
				made.set_shader_parameter(
					&"tones", _linear(PortraitTones.skin(body["skin"].to_html(false)))
				)
				var hair: String = body["hair"].to_html(false)
				made.set_shader_parameter(&"rouge", 1.0 if record.get("sex") == "female" else 0.0)
				made.set_shader_parameter(&"hair", PortraitTones.cloth(hair)[2])
			PersonMesh.HAIR:
				var ink: Color = made.get_shader_parameter(&"colour")
				made.shader = HAIR
				made.set_shader_parameter(
					&"tones", _linear(PortraitTones.cloth(ink.to_html(false)))
				)
			PersonMesh.EYES:
				made.shader = EYES
			_:
				made.shader = CLOTH
				made.set_shader_parameter(&"eyes", heights.x)
				made.set_shader_parameter(&"collar", heights.y)
				made.set_shader_parameter(&"front", load(PersonLook.front_path(record)))
				made.set_shader_parameter(&"pixel", PIXEL / PersonLook.scale(record))
				_wear(made, record)


## Puts the details of [param record]'s uniform on [param cloth].
static func _wear(cloth: ShaderMaterial, record: Dictionary) -> void:
	var details: ImageTexture = PersonDetails.picture_of(record)
	if details == null:
		return
	cloth.set_shader_parameter(&"details", details)
	if PersonDetails.worn(record).any(func(name: String) -> bool: return name.begins_with("patch")):
		# The uniform's own paint has the patch on the sleeve, out of the picture.
		cloth.set_shader_parameter(&"accent", cloth.get_shader_parameter(&"top"))


## An array of colours reaches a shader as it is.
static func _linear(tones: PackedColorArray) -> PackedVector3Array:
	var out := PackedVector3Array()
	for tone: Color in tones:
		var flat: Color = tone.srgb_to_linear()
		out.append(Vector3(flat.r, flat.g, flat.b))
	return out
