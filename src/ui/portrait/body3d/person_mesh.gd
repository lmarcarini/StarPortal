class_name PersonMesh
extends RefCounted
## Puts one person's mesh together from the pieces [PersonLook] names (trial, 2026-12-28): pushes
## each piece's shapes as far as the record asks and joins the pieces that share a material, so a
## person is one mesh of four or five surfaces with no morphing left to do while the game runs. At
## the base's distance a person is one surface: the body's colours go into the vertices.
## Bible: docs/content/portraits.md

## A portrait's shoulders and chest against the model's, as the drawn ones are laid out, how much
## longer the neck is and how far under the chin the collar is, in metres.
const BUST := Vector2(0.75, 0.62)
const NECK_LONGER: float = 0.0
const COLLAR: float = 0.082
## Half the width of a portrait's neck at most, by whether it is a woman's.
const NECKS: Dictionary[bool, float] = {false: 0.05, true: 0.042}
## How far over that line the cloth's edge is before the throat.
const RIM: float = 0.02
## Bones of tools/people/base.py; those after the head are the limbs'.
const CHEST_BONE: int = 2
const HEAD_BONE: int = 4
const CLOTH: Shader = preload("res://src/ui/portrait/body3d/person_cloth.gdshader")
const SKIN: Shader = preload("res://src/ui/portrait/body3d/person_skin.gdshader")
const EYES: Shader = preload("res://src/ui/portrait/body3d/person_eyes.gdshader")
const HAIR: Shader = preload("res://src/ui/portrait/body3d/person_hair.gdshader")
const PLAIN: Shader = preload("res://src/ui/portrait/body3d/person_far.gdshader")
const FACE: Texture2D = preload("res://art/3d/people/face.png")
const FACE_NEAR: Texture2D = preload("res://art/3d/people/face_near.png")
const MARKS: Texture2D = preload("res://art/3d/people/marks.png")
const STRANDS: Texture2D = preload("res://art/3d/people/hair.png")


## The mesh of [param record]'s person from [param models], the piece meshes by name, at the level
## of detail [param detail].
static func build(
	record: Dictionary, models: Dictionary[String, ArrayMesh], detail: String = PersonLook.HALL
) -> ArrayMesh:
	if detail == PersonLook.FAR:
		return _build_far(record, models)
	var out := ArrayMesh.new()
	var face: PersonFace = _face(record, models)
	var weights: Dictionary[String, float] = PersonLook.shapes(record)
	var groups: Dictionary[String, Array] = PersonLook.pieces(record)
	if record.get("accessory") == "scar":
		# Painted on the skin; only a figure far away wears it as a piece.
		groups.erase("wear")
	var surfaces: Dictionary[String, Joined] = {}
	for material: String in groups:
		surfaces[material] = Joined.new()
		for piece: String in groups[material]:
			var mesh: ArrayMesh = models.get(piece)
			if mesh != null:
				surfaces[material].add(
					mesh, weights, face if material != "cloth" else null, _fit(piece)
				)
	if detail == PersonLook.NEAR:
		var collar: float = face.chin() - COLLAR
		surfaces["cloth"].lay_out(collar)
		var neck: float = NECKS[record.get("sex") == "female"]
		PersonCollar.fit(surfaces["cloth"], surfaces["skin"], collar, neck)
		surfaces["skin"].turn_out()
	for material: String in surfaces:
		if surfaces[material].points.is_empty():
			continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surfaces[material].arrays())
		out.surface_set_material(out.get_surface_count() - 1, _material(material, record))
	if detail == PersonLook.NEAR:
		PersonStudioLook.dress(
			out, record, FACE_NEAR, Vector2(face.eyes(), face.chin() - COLLAR + RIM)
		)
	return out


## How closely [param piece] keeps to the face's outline (PersonFace.move).
static func _fit(piece: String) -> float:
	if piece == "head":
		return 1.0
	return 1.13 if piece.begins_with("beard") else 0.0


## The proportions of [param record]'s drawn head for the model in [param models].
static func _face(record: Dictionary, models: Dictionary[String, ArrayMesh]) -> PersonFace:
	var weights: Dictionary[String, float] = PersonLook.shapes(record)
	var head := Joined.new()
	head.add(models["head"], weights)
	head.fill_edges()
	var eyes := Joined.new()
	eyes.add(models["eyes"], weights)
	return PersonFace.make(record, head.points, head.uvs, eyes.points)


static func _build_far(record: Dictionary, models: Dictionary[String, ArrayMesh]) -> ArrayMesh:
	var weights: Dictionary[String, float] = PersonLook.shapes(record)
	var body: Dictionary[String, Color] = PersonLook.body_colours(record)
	var groups: Dictionary[String, Array] = PersonLook.pieces(record)
	var joined := Joined.new()
	var face: PersonFace = _face(record, models)
	for kind: String in groups:
		for piece: String in groups[kind]:
			var mesh: ArrayMesh = models.get(piece)
			if mesh == null:
				continue
			var start: int = joined.points.size()
			joined.add(mesh, weights, face if kind != "cloth" else null)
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
			made.set_shader_parameter(&"marks", MARKS)
			made.set_shader_parameter(&"lips", 1.0 if record.get("sex") == "female" else 0.4)
			var marks: Dictionary[String, float] = PersonLook.marks(record)
			for mark: String in marks:
				made.set_shader_parameter(StringName(mark), marks[mark])
		"eyes":
			made.shader = EYES
			made.set_shader_parameter(&"iris", body["eye"])
		_:
			made.shader = HAIR
			made.set_shader_parameter(&"strands", STRANDS)
			made.set_shader_parameter(&"colour", body["wear" if kind == "wear" else "hair"])
			made.set_shader_parameter(&"grain", 0.0 if kind == "wear" else 1.0)
			made.set_shader_parameter(&"skin", body["skin"])
	return made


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

	## Adds points along the long edges, so that the outline of a plain head can be read off them.
	## They have no place on the paint: the landmarks are read off the model's own points.
	func fill_edges() -> void:
		for i: int in _indices.size():
			var a: int = _indices[i]
			var b: int = _indices[i + 1 if i % 3 < 2 else i - 2]
			var steps: int = int(points[a].distance_to(points[b]) / 0.006) if a < b else 0
			for step: int in range(1, steps):
				var share: float = float(step) / steps
				points.append(points[a].lerp(points[b], share))

	## Adds [param mesh] with each shape pushed as far as [param pushed] says, then given the
	## proportions of [param face] when there is one.
	func add(
		mesh: ArrayMesh,
		pushed: Dictionary[String, float],
		face: PersonFace = null,
		fit: float = 0.0
	) -> void:
		var from: Array = mesh.surface_get_arrays(0)
		var spots: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
		var facing: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
		_push(mesh, pushed, spots, facing)
		if face != null:
			face.move(spots, facing, fit)
		var start: int = points.size()
		var corners: PackedInt32Array = from[Mesh.ARRAY_INDEX]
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

	## Gives the points from [param start] on the plain colour [param ink] of a piece of [param kind]
	## (skin, eyes, hair or wear): alpha 0 tells person_far.gdshader so.
	func colour(start: int, ink: Color, kind: String) -> void:
		var flat: Color = ink
		for i: int in range(start, points.size()):
			var light: float = lerpf(0.45, 1.0, _shade[i].r)
			if kind == "eyes":
				var white: bool = uvs[i].length() > 0.6
				light = 0.55 if white else 0.12
				_shade[i] = Color(light, light, light, 0.0)
				continue
			if kind == "hair" and _shade[i].g > 0.5:
				light *= 0.5
			_shade[i] = Color(flat.r * light, flat.g * light, flat.b * light, 0.0)

	## Lays out the clothes under the height [param collar] as in a drawn portrait.
	func lay_out(collar: float) -> void:
		for i: int in points.size():
			var at: Vector3 = points[i]
			var low: float = collar + (at.y - collar) * BUST.y - NECK_LONGER
			points[i] = Vector3(at.x * BUST.x, low, at.z)

	## Point [param i] follows the chest by [param share] where it followed the shoulders, which
	## would lift it as the arms hang down.
	func hold(i: int, share: float) -> void:
		for slot: int in range(i * 4, i * 4 + 4):
			if _bones[slot] <= HEAD_BONE:
				continue
			var chest: int = _bones.slice(i * 4, i * 4 + 4).find(CHEST_BONE)
			if chest >= 0:
				_weights[i * 4 + chest] += _weights[slot] * share
				_weights[slot] *= 1.0 - share
			elif share > 0.5:
				_bones[slot] = CHEST_BONE

	## Finds the way out of the surface again at every point, after the shape has changed; points in
	## one place, where the paint has a seam, share it.
	func turn_out() -> void:
		var sums: Dictionary[Vector3i, Vector3] = {}
		for corner: int in range(0, _indices.size(), 3):
			var a: Vector3 = points[_indices[corner]]
			var b: Vector3 = points[_indices[corner + 1]]
			var c: Vector3 = points[_indices[corner + 2]]
			var way: Vector3 = (c - a).cross(b - a)
			for k: int in 3:
				var key := Vector3i(points[_indices[corner + k]] * 20000.0)
				sums[key] = sums.get(key, Vector3.ZERO) + way
		for i: int in points.size():
			var way: Vector3 = sums.get(Vector3i(points[i] * 20000.0), Vector3.ZERO)
			if way.length_squared() > 0.0:
				_normals[i] = way.normalized()

	## Shuts the air in round point [param i]: [param share] of it is left.
	func shut(i: int, share: float) -> void:
		_shade[i].r *= share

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
