class_name PersonMesh
extends RefCounted
## Puts one person's mesh together from the pieces [PersonLook] names (trial, 2026-12-28): pushes
## each piece's shapes as far as the record asks and joins the pieces that share a material, so a
## person is one mesh of four or five surfaces with no morphing left to do while the game runs. At
## the base's distance a person is one surface: the body's colours go into the vertices.
## Bible: docs/content/portraits.md

const CLOTH: Shader = preload("res://src/ui/portrait/body3d/person_cloth.gdshader")
const SKIN: Shader = preload("res://src/ui/portrait/body3d/person_skin.gdshader")
const EYES: Shader = preload("res://src/ui/portrait/body3d/person_eyes.gdshader")
const HAIR: Shader = preload("res://src/ui/portrait/body3d/person_hair.gdshader")
const PLAIN: Shader = preload("res://src/ui/portrait/body3d/person_far.gdshader")
const FACE: Texture2D = preload("res://art/3d/people/face.png")
const FACE_NEAR: Texture2D = preload("res://art/3d/people/face_near.png")
const STRANDS: Texture2D = preload("res://art/3d/people/hair.png")


## The mesh of [param record]'s person from [param models], the piece meshes by name, at the level
## of detail [param detail].
static func build(
	record: Dictionary, models: Dictionary[String, ArrayMesh], detail: String = PersonLook.HALL
) -> ArrayMesh:
	if detail == PersonLook.FAR:
		return _build_far(record, models)
	var out := ArrayMesh.new()
	var weights: Dictionary[String, float] = PersonLook.shapes(record)
	var groups: Dictionary[String, Array] = PersonLook.pieces(record)
	for material: String in groups:
		var joined := Joined.new()
		for piece: String in groups[material]:
			var mesh: ArrayMesh = models.get(piece)
			if mesh != null:
				joined.add(mesh, weights)
		if joined.points.is_empty():
			continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, joined.arrays())
		out.surface_set_material(out.get_surface_count() - 1, _material(material, record))
		if material == "skin" and detail == PersonLook.NEAR:
			var skin := out.surface_get_material(out.get_surface_count() - 1) as ShaderMaterial
			skin.set_shader_parameter(&"paint", FACE_NEAR)
	return out


static func _build_far(record: Dictionary, models: Dictionary[String, ArrayMesh]) -> ArrayMesh:
	var weights: Dictionary[String, float] = PersonLook.shapes(record)
	var body: Dictionary[String, Color] = PersonLook.body_colours(record)
	var groups: Dictionary[String, Array] = PersonLook.pieces(record)
	var joined := Joined.new()
	for kind: String in groups:
		for piece: String in groups[kind]:
			var mesh: ArrayMesh = models.get(piece)
			if mesh == null:
				continue
			var start: int = joined.points.size()
			joined.add(mesh, weights)
			if kind != "cloth":
				joined.colour(start, body["eye" if kind == "eyes" else kind], kind)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, joined.arrays())
	var made: ShaderMaterial = _material("cloth", record)
	made.shader = PLAIN
	out.surface_set_material(0, made)
	return out


static func _material(kind: String, record: Dictionary) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	var body: Dictionary[String, Color] = PersonLook.body_colours(record)
	match kind:
		"cloth":
			made.shader = CLOTH
			made.set_shader_parameter(&"paint", load(PersonLook.paint_path(record)))
			var colours: Dictionary[String, Color] = PersonLook.cloth_colours(record)
			for part: String in colours:
				made.set_shader_parameter(StringName(part), colours[part])
		"skin":
			made.shader = SKIN
			made.set_shader_parameter(&"paint", FACE)
			made.set_shader_parameter(&"skin", body["skin"])
			made.set_shader_parameter(&"hair", body["hair"])
			made.set_shader_parameter(&"stubble", PersonLook.stubble(record))
		"eyes":
			made.shader = EYES
			made.set_shader_parameter(&"iris", body["eye"])
		_:
			made.shader = HAIR
			made.set_shader_parameter(&"strands", STRANDS)
			made.set_shader_parameter(&"colour", body["wear" if kind == "wear" else "hair"])
			made.set_shader_parameter(&"grain", 0.0 if kind == "wear" else 1.0)
	return made


## Pieces joined into one surface.
class Joined:
	extends RefCounted

	var points := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _uvs := PackedVector2Array()
	var _shade := PackedColorArray()
	var _bones := PackedInt32Array()
	var _weights := PackedFloat32Array()
	var _indices := PackedInt32Array()

	## Adds [param mesh] with each shape pushed as far as [param pushed] says.
	func add(mesh: ArrayMesh, pushed: Dictionary[String, float]) -> void:
		var from: Array = mesh.surface_get_arrays(0)
		var spots: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
		var facing: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
		_push(mesh, pushed, spots, facing)
		var start: int = points.size()
		var corners: PackedInt32Array = from[Mesh.ARRAY_INDEX]
		for index: int in corners:
			_indices.append(start + index)
		var uvs: PackedVector2Array = from[Mesh.ARRAY_TEX_UV]
		var shade: PackedColorArray = from[Mesh.ARRAY_COLOR]
		var bones: PackedInt32Array = from[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = from[Mesh.ARRAY_WEIGHTS]
		points.append_array(spots)
		_normals.append_array(facing)
		_uvs.append_array(uvs)
		_shade.append_array(shade)
		_bones.append_array(bones)
		_weights.append_array(weights)

	## Gives the points from [param start] on the plain colour [param ink] of a piece of [param kind]
	## (skin, eyes, hair or wear): alpha 0 tells person_far.gdshader so.
	func colour(start: int, ink: Color, kind: String) -> void:
		var flat: Color = ink
		for i: int in range(start, points.size()):
			var light: float = lerpf(0.45, 1.0, _shade[i].r)
			if kind == "eyes":
				var white: bool = _uvs[i].length() > 0.6
				light = 0.55 if white else 0.12
				_shade[i] = Color(light, light, light, 0.0)
				continue
			if kind == "hair" and _shade[i].g > 0.5:
				light *= 0.5
			_shade[i] = Color(flat.r * light, flat.g * light, flat.b * light, 0.0)

	## The surface's arrays, for ArrayMesh.
	func arrays() -> Array:
		var out: Array = []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = points
		out[Mesh.ARRAY_NORMAL] = _normals
		out[Mesh.ARRAY_TEX_UV] = _uvs
		out[Mesh.ARRAY_COLOR] = _shade
		out[Mesh.ARRAY_BONES] = _bones
		out[Mesh.ARRAY_WEIGHTS] = _weights
		out[Mesh.ARRAY_INDEX] = _indices
		return out

	func _push(
		mesh: ArrayMesh,
		pushed: Dictionary[String, float],
		spots: PackedVector3Array,
		facing: PackedVector3Array
	) -> void:
		var base_spots: PackedVector3Array = spots.duplicate()
		var base_facing: PackedVector3Array = facing.duplicate()
		var whole: bool = mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED
		var kept: Array[Array] = mesh.surface_get_blend_shape_arrays(0)
		for shape: int in kept.size():
			var share: float = pushed.get(String(mesh.get_blend_shape_name(shape)), 0.0)
			if share == 0.0:
				continue
			var to_spots: PackedVector3Array = kept[shape][Mesh.ARRAY_VERTEX]
			var to_facing: PackedVector3Array = kept[shape][Mesh.ARRAY_NORMAL]
			for i: int in spots.size():
				var spot: Vector3 = to_spots[i] - base_spots[i] if whole else to_spots[i]
				var way: Vector3 = to_facing[i] - base_facing[i] if whole else to_facing[i]
				spots[i] += spot * share
				facing[i] += way * share
		for i: int in facing.size():
			facing[i] = facing[i].normalized()
