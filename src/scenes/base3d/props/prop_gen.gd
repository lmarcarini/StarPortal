class_name PropGen
extends RefCounted
## The dressing props the kits do not have, made once from simple shapes: a unit box, a unit ramp,
## a lit screen and the Gate's Ring (the generated Ring mesh of the Gate Room station, M5-03).
## Unit pieces are scaled by the dressing's "scale" to their size in metres; all stand on y = 0
## with their middle on the origin (the ramp climbs towards north, -z).
## Design: docs/content/base-3d.md section 3

## The Gate station script that builds the Ring (loaded at run time, see _ring).
const RING_BUILD: String = "res://src/scenes/stations/ring/ring_3d_build.gd"

const BOX: StringName = &"gen_box"
const PLATE: StringName = &"gen_plate"
const RAMP: StringName = &"gen_ramp"
const SCREEN: StringName = &"gen_screen"
const RING: StringName = &"gen_ring"

## Every generated piece name.
const NAMES: Array[StringName] = [
	BOX,
	PLATE,
	RAMP,
	SCREEN,
	RING,
	PropGenFurniture.BUNK,
	PropGenFurniture.MEDBED,
	PropGenFurniture.CABINET,
	PropGenFurniture.NOTICEBOARD,
	PropGenFurniture.KITRACK,
	PropGenFurniture.BENCH,
	PropGenPower.GENERATOR,
	PropGenPower.GENERATOR_ON,
	PropGenPower.CAPACITORS,
	PropGenPower.CAPACITORS_ON,
	PropGenPower.SWITCHBOARD,
	PropGenVault.WEAPONRACK,
	PropGenVault.VAULTSHELF,
	PropGenVault.CONTAINMENT,
	PropGenVault.CRATE,
	PropGenLab.BENCH,
	PropGenLab.CABINET,
	PropGenLab.RIG
]


## The mesh of a generated piece, or null for another name.
static func make(piece: StringName) -> Mesh:
	match piece:
		BOX:
			return _box(_mat(Color(0.2, 0.21, 0.23), 0.7, 0.3))
		PLATE:
			return _box(_mat(Color(0.34, 0.33, 0.3), 0.8, 0.1))
		SCREEN:
			return _box(_screen_mat())
		RAMP:
			return _ramp(_ramp_mat())
		RING:
			return _ring()
	var furniture: Mesh = PropGenFurniture.make(piece)
	if furniture != null:
		return furniture
	var power: Mesh = PropGenPower.make(piece)
	if power != null:
		return power
	var vault: Mesh = PropGenVault.make(piece)
	return vault if vault != null else PropGenLab.make(piece)


static func _mat(color: Color, rough: float, metal: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	mat.metallic = metal
	return mat


static func _screen_mat() -> StandardMaterial3D:
	var mat: StandardMaterial3D = _mat(Color(0.05, 0.07, 0.06), 0.4, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.4, 0.34)
	mat.emission_energy_multiplier = 0.55
	return mat


static func _box(mat: Material) -> Mesh:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = mat
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
	out.surface_set_material(0, mat)
	return _lifted(out)


## A mesh with its bottom moved onto y = 0.
static func _lifted(mesh: ArrayMesh) -> Mesh:
	var shift: float = -mesh.get_aabb().position.y
	var arrays: Array = mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in verts.size():
		verts[i].y += shift
	arrays[Mesh.ARRAY_VERTEX] = verts
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, mesh.surface_get_material(0))
	return out


## Unit wedge: height 1 at the north edge, 0 at the south edge.
static func _ramp(mat: Material) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-0.5, 0.0, 0.5)
	var b := Vector3(0.5, 0.0, 0.5)
	var c := Vector3(0.5, 0.0, -0.5)
	var d := Vector3(-0.5, 0.0, -0.5)
	var up := Vector3(0.0, 1.0, 0.0)
	_quad(st, a, b, c, d)
	_quad(st, d + up, c + up, b, a)
	_tri(st, a, d + up, d)
	_tri(st, b, c, c + up)
	_tri(st, d, d + up, c + up)
	_tri(st, d, c + up, c)
	st.generate_normals()
	st.set_material(mat)
	return st.commit()


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v: Vector3 in [a, b, c]:
		st.add_vertex(v)


## The Ring's band, glyphs and clamps as one mesh with three surfaces, centred on its middle.
static func _ring() -> Mesh:
	var holder := Node3D.new()
	# Loaded by path, not by class name: Ring3DBuild needs the Registry autoload, and a static
	# reference would pull it into every script that sees PropGen (breaks validate.sh).
	var build: Script = load(RING_BUILD)
	build.call(&"body", holder)
	var out := ArrayMesh.new()
	for child: Node in holder.get_children():
		var part: MeshInstance3D = child as MeshInstance3D
		if part == null or part.mesh == null or part.mesh.get_surface_count() == 0:
			continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part.mesh.surface_get_arrays(0))
		out.surface_set_material(out.get_surface_count() - 1, part.material_override)
	holder.free()
	return out


static func _ramp_mat() -> StandardMaterial3D:
	var mat: StandardMaterial3D = _mat(Color(0.26, 0.26, 0.27), 0.65, 0.3)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat
