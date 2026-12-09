class_name ShellMeshes
extends RefCounted
## The two shell pieces that are not in the kit: the rock block and the site's hazard strip,
## made once from simple shapes with grey / hazard-striped materials.
## Design: docs/content/base-3d.md section 2

static var _rock: Mesh
static var _outline: Mesh
static var _cache: Dictionary[StringName, Mesh] = {}


## A dark cell-sized block as tall as a full wall (centred on its origin).
static func rock() -> Mesh:
	if _rock == null:
		var box := BoxMesh.new()
		box.size = Vector3(BaseKit.CELL_M, ShellRules.WALL_HEIGHT_M, BaseKit.CELL_M)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.12, 0.11, 0.1)
		mat.roughness = 1.0
		box.material = mat
		_rock = box
	return _rock


## A unit flat strip, yellow and black stripes in world space; scale it to length and width.
static func outline() -> Mesh:
	if _outline == null:
		var box := BoxMesh.new()
		box.size = Vector3(1.0, 0.02, 1.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _stripes()
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3(0.7, 0.7, 0.7)
		mat.roughness = 0.8
		box.material = mat
		_outline = box
	return _outline


static func _stripes() -> Texture2D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
	for y: int in 32:
		for x: int in 32:
			var yellow: bool = ((x + y) % 32) < 16
			img.set_pixel(x, y, Color(0.9, 0.7, 0.05) if yellow else Color(0.08, 0.08, 0.08))
	return ImageTexture.create_from_image(img)


## The mesh of a hall / door piece that is not in the kit (see the ShellPlan constants).
static func of(piece: StringName) -> Mesh:
	if not _cache.has(piece):
		_cache[piece] = _make(piece)
	return _cache[piece]


static func _make(piece: StringName) -> Mesh:
	match piece:
		ShellPlan.BARE_FLOOR:
			return _box(
				Vector3(3.0, 0.04, 3.0), Vector3(0, -0.02, 0), Color(0.13, 0.125, 0.12), 1.0
			)
		ShellPlan.DOOR_SLAB:
			return _slab()
		ShellPlan.CABLE_TRAY:
			return _tray()
		ShellPlan.LIFT_POST:
			return _box(Vector3(0.22, 2.25, 0.22), Vector3(0, 1.125, 0), Color(0.55, 0.4, 0.1), 0.6)
		ShellPlan.LIFT_PLATFORM:
			return _box(Vector3(1, 0.12, 1), Vector3(0, 0.06, 0), Color(0.3, 0.31, 0.33), 0.5)
	return _box(Vector3(1, 0.14, 1), Vector3(0, 0.0, 0), Color(0.34, 0.35, 0.37), 0.6)


static func _material(color: Color, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	return mat


static func _box(size: Vector3, at: Vector3, color: Color, rough: float) -> Mesh:
	var out := ArrayMesh.new()
	_add_box(out, size, at, _material(color, rough))
	return out


static func _add_box(out: ArrayMesh, size: Vector3, at: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	var arrays: Array = box.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in verts.size():
		verts[i] += at
	arrays[Mesh.ARRAY_VERTEX] = verts
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(out.get_surface_count() - 1, mat)


## A closed door leaf across the frame opening (local x along the edge): dark steel with a red
## emissive strip at the top.
static func _slab() -> Mesh:
	var out := ArrayMesh.new()
	_add_box(
		out, Vector3(2.7, 2.05, 0.16), Vector3(0, 1.025, 0), _material(Color(0.3, 0.3, 0.32), 0.6)
	)
	var glow := _material(Color(0.9, 0.1, 0.08), 0.5)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.1, 0.05)
	glow.emission_energy_multiplier = 2.5
	_add_box(out, Vector3(2.3, 0.22, 0.2), Vector3(0, 1.75, 0), glow)
	_add_box(out, Vector3(2.3, 0.22, 0.2), Vector3(0, 0.3, 0), glow)
	return out


## A cable tray running along local z: a dark trough with two muted cables (olive, dull orange).
static func _tray() -> Mesh:
	var out := ArrayMesh.new()
	_add_box(
		out, Vector3(0.34, 0.06, 2.9), Vector3(0, 0.03, 0), _material(Color(0.2, 0.2, 0.21), 0.7)
	)
	_add_box(
		out, Vector3(0.08, 0.08, 2.9), Vector3(-0.08, 0.1, 0), _material(Color(0.4, 0.22, 0.1), 0.8)
	)
	_add_box(
		out,
		Vector3(0.08, 0.08, 2.9),
		Vector3(0.08, 0.1, 0),
		_material(Color(0.27, 0.28, 0.2), 0.85)
	)
	return out
