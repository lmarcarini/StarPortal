class_name PersonStudioLook
extends RefCounted
## The materials of a photographed person (trial, 2026-12-29): the light of the drawn portraits
## ([PortraitRelief]) falls on the 3D form and is turned into their eight tones ([PortraitTones]),
## with their dark contour and the cool edge light on the shadow side. [PortraitStudio] uses it.
## Bible: docs/content/portraits.md ("Style")

const SKIN: Shader = preload("res://src/ui/portrait/body3d/studio_skin.gdshader")
const HAIR: Shader = preload("res://src/ui/portrait/body3d/studio_hair.gdshader")
const CLOTH: Shader = preload("res://src/ui/portrait/body3d/studio_cloth.gdshader")
const EYES: Shader = preload("res://src/ui/portrait/body3d/studio_eyes.gdshader")
const CONTOUR: Shader = preload("res://src/ui/portrait/body3d/studio_contour.gdshader")


## Changes the materials of [param mesh], a figure of [param record], to the studio's, with the
## larger [param paint] for the face.
static func dress(mesh: ArrayMesh, record: Dictionary, paint: Texture2D) -> void:
	var contour: ShaderMaterial = _contour(0.003)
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
				made.set_shader_parameter(&"hair", PortraitTones.cloth(hair)[2])
				made.next_pass = contour
			PersonMesh.HAIR:
				var ink: Color = made.get_shader_parameter(&"colour")
				made.shader = HAIR
				made.set_shader_parameter(
					&"tones", _linear(PortraitTones.cloth(ink.to_html(false)))
				)
				made.next_pass = _contour(0.05)
			PersonMesh.EYES:
				made.shader = EYES
			_:
				made.shader = CLOTH
				made.next_pass = contour


## The contour, moved [param back] metres from the camera: the farther, the fewer lines inside.
static func _contour(back: float) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = CONTOUR
	made.set_shader_parameter(&"back", back)
	return made


## An array of colours reaches a shader as it is.
static func _linear(tones: PackedColorArray) -> PackedVector3Array:
	var out := PackedVector3Array()
	for tone: Color in tones:
		var flat: Color = tone.srgb_to_linear()
		out.append(Vector3(flat.r, flat.g, flat.b))
	return out
