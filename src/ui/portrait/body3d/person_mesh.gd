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
const STRANDS: Texture2D = preload("res://art/3d/people/hair.png")


## The mesh of [param record]'s person from [param models], the piece meshes by name, at the level
## of detail [param detail].
static func build(
	record: Dictionary, models: Dictionary[String, ArrayMesh], detail: String = PersonLook.HALL
) -> ArrayMesh:
	var surfaces: Dictionary[String, Joined] = _joined(record, models, detail)
	if detail == PersonLook.FAR:
		return _as_one(surfaces, record)
	var out := ArrayMesh.new()
	for material: String in surfaces:
		if surfaces[material].points.is_empty():
			continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surfaces[material].arrays())
		out.surface_set_material(out.get_surface_count() - 1, _material(material, record))
	if detail == PersonLook.NEAR:
		PersonStudioLook.dress(out, record, surfaces["cloth"].lowest("collar"))
	return out


## The pieces of [param record]'s person in their shapes, joined by the material they take.
static func _joined(
	record: Dictionary, models: Dictionary[String, ArrayMesh], detail: String
) -> Dictionary[String, Joined]:
	var out: Dictionary[String, Joined] = {}
	var weights: Dictionary[String, float] = PersonLook.shapes(record)
	var groups: Dictionary[String, Array] = PersonLook.pieces(record, detail)
	var balls: PackedVector3Array = models["eyes"].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var eyes: PersonEyes = PersonEyes.of(balls)
	for material: String in groups:
		var joined := Joined.new()
		out[material] = joined
		for piece: String in groups[material]:
			var mesh: ArrayMesh = models.get(piece)
			if mesh == null:
				continue
			var start: int = joined.points.size()
			var turned: bool = piece.begins_with("hair_") and PersonLook.is_flipped(record)
			if piece.begins_with("wear_patch_"):
				turned = PersonWear.is_on_right(record)
			joined.add(piece, mesh, weights, turned)
			if piece == "head":
				eyes.clear(joined.points, start, PersonEyes.LID)
			elif piece == "lashes":
				eyes.clear(joined.points, start, PersonEyes.LASH)
	return out


## A person of the base's cut-away: one surface, with the body's colours in the vertices.
static func _as_one(surfaces: Dictionary[String, Joined], record: Dictionary) -> ArrayMesh:
	var body: Dictionary[String, Color] = PersonLook.body_colours(record)
	var joined := Joined.new()
	for kind: String in surfaces:
		if kind == "skin":
			surfaces[kind].grow_hair(body["skin"], body["hair"], record)
		elif kind != "cloth":
			surfaces[kind].colour(body["eye" if kind == "eyes" else kind], kind)
		joined.append(surfaces[kind])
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
			_paint_skin(made, record)
		"eyes":
			made.shader = EYES
			made.set_shader_parameter(&"iris", body["eye"])
		_:
			made.shader = HAIR
			made.set_shader_parameter(&"strands", STRANDS)
			made.set_shader_parameter(&"colour", body["wear" if kind == "wear" else "hair"])
			made.set_shader_parameter(&"grain", 0.0 if kind == "wear" else 1.0)
	return made


static func _paint_skin(made: ShaderMaterial, record: Dictionary) -> void:
	var body: Dictionary[String, Color] = PersonLook.body_colours(record)
	made.shader = SKIN
	for picture: String in ["a", "b", "c", "d"]:
		var paint: Texture2D = load(PersonLook.face_path(record, picture))
		made.set_shader_parameter(StringName("paint_" + picture), paint)
	made.set_shader_parameter(&"strands", STRANDS)
	made.set_shader_parameter(&"skin", body["skin"])
	made.set_shader_parameter(&"hair", body["hair"])
	made.set_shader_parameter(&"hairline", PersonLook.hairline(record))
	made.set_shader_parameter(&"scalp", PersonLook.scalp(record))
	var marks: Dictionary[String, float] = PersonLook.marks(record)
	for mark: String in marks:
		made.set_shader_parameter(StringName(mark), marks[mark])
	PersonWear.mark(made, record)


## Pieces joined into one surface.
class Joined:
	extends RefCounted

	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var _normals := PackedVector3Array()
	var _shade := PackedColorArray()
	var _bones := PackedInt32Array()
	var _weights := PackedFloat32Array()
	var _indices := PackedInt32Array()
	## The first point of each piece, by name.
	var _starts: Dictionary[String, int] = {}

	## Adds [param mesh], the piece [param piece], with each shape pushed as far as [param pushed]
	## says, and [param turned] left for right.
	func add(
		piece: String, mesh: ArrayMesh, pushed: Dictionary[String, float], turned: bool = false
	) -> void:
		var from: Array = mesh.surface_get_arrays(0)
		var spots: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
		var facing: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
		_push(mesh, pushed, spots, facing)
		var corners: PackedInt32Array = from[Mesh.ARRAY_INDEX]
		if turned:
			var mirror := Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)))
			spots = mirror * spots
			facing = mirror * facing
			corners.reverse()
		var start: int = points.size()
		_starts[piece] = start
		for index: int in corners:
			_indices.append(start + index)
		var places: PackedVector2Array = from[Mesh.ARRAY_TEX_UV]
		var shade: PackedColorArray = from[Mesh.ARRAY_COLOR]
		var bones: PackedInt32Array = from[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = from[Mesh.ARRAY_WEIGHTS]
		points.append_array(spots)
		_normals.append_array(facing)
		uvs.append_array(places)
		_shade.append_array(shade)
		_bones.append_array(bones)
		_weights.append_array(weights)

	## Adds all of [param other].
	func append(other: Joined) -> void:
		var start: int = points.size()
		for index: int in other._indices:
			_indices.append(start + index)
		points.append_array(other.points)
		uvs.append_array(other.uvs)
		_normals.append_array(other._normals)
		_shade.append_array(other._shade)
		_bones.append_array(other._bones)
		_weights.append_array(other._weights)

	## The lowest height of the pieces whose names start with [param prefix].
	func lowest(prefix: String) -> float:
		var out: float = INF
		var names: Array[String] = _starts.keys()
		for i: int in names.size():
			if not names[i].begins_with(prefix):
				continue
			var end: int = _starts[names[i + 1]] if i + 1 < names.size() else points.size()
			for k: int in range(_starts[names[i]], end):
				out = minf(out, points[k].y)
		return out

	## Gives every point the plain colour [param ink] of a piece of [param kind] (eyes, hair or
	## wear): alpha 0 tells person_far.gdshader so.
	func colour(ink: Color, kind: String) -> void:
		var flat: Color = ink.srgb_to_linear()
		for i: int in points.size():
			var light: float = _shade[i].r * 1.2 * (1.0 - _shade[i].g)
			if kind == "eyes":
				light = 0.6 if uvs[i].length() > 1.0 else 0.12
				_shade[i] = Color(light, light, light, 0.0)
				continue
			_shade[i] = Color(flat.r * light, flat.g * light, flat.b * light).linear_to_srgb()
			_shade[i].a = 0.0

	## The same for the skin, with the hair's colour [param ink] on the scalp.
	func grow_hair(skin: Color, ink: Color, record: Dictionary) -> void:
		var bare: Color = skin.srgb_to_linear() * Color(0.9, 0.83, 0.8)
		var grown: Color = ink.srgb_to_linear() * 0.9
		var line: Vector3 = PersonLook.hairline(record)
		for i: int in points.size():
			var inside: float = _shade[i].g * line.x + _shade[i].b * line.y
			var here: Color = bare.lerp(grown, inside * PersonLook.scalp(record))
			here *= lerpf(0.45, 1.0, _shade[i].r)
			_shade[i] = here.linear_to_srgb()
			_shade[i].a = 0.0

	## The surface's arrays, for ArrayMesh.
	func arrays() -> Array:
		var out: Array = []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = points
		out[Mesh.ARRAY_NORMAL] = _normals
		out[Mesh.ARRAY_TEX_UV] = uvs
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
