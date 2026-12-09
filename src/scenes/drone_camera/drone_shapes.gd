class_name DroneShapes
extends RefCounted
## Small builders of flat-coloured primitive meshes for the Drone set's props: boxes, cylinders
## (cones with a zero top), squashed spheres and discs. Materials are shared by colour, so a
## forest of fifty trees makes a handful of materials, not hundreds. Static; touches no scene.
## Bible: docs/content/act1-locations.md section 6 (way 1, props)

static var _materials: Dictionary[String, StandardMaterial3D] = {}


## The shared flat material of [param color]; [param glow] makes it unshaded, an [param alpha]
## under 1 makes it see-through (and visible from both sides).
static func material(color: Color, glow: bool = false, alpha: float = 1.0) -> StandardMaterial3D:
	var key: String = "%s_%s_%s" % [color.to_html(false), glow, alpha]
	if _materials.has(key):
		return _materials[key]
	var made := StandardMaterial3D.new()
	made.albedo_color = Color(color, alpha)
	made.roughness = 0.9
	if glow:
		made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 1.0:
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[key] = made
	return made


## A box of [param size] centred at [param at].
static func box(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material(color)
	return _node(mesh, at)


## A cylinder standing on [param at] (its foot), [param height] high; a [param top] radius of 0
## makes a cone.
static func cylinder(
	top: float, bottom: float, height: float, at: Vector3, color: Color, sides: int = 8
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.material = material(color)
	return _node(mesh, at + Vector3(0, height / 2.0, 0))


## An ellipsoid of full [param size] centred at [param at].
static func blob(
	size: Vector3, at: Vector3, color: Color, glow: bool = false, alpha: float = 1.0
) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = material(color, glow, alpha)
	var node: MeshInstance3D = _node(mesh, at)
	node.scale = size
	return node


## A flat disc of [param radius] whose top is at [param at].
static func disc(
	radius: float, at: Vector3, color: Color, alpha: float = 1.0, sides: int = 24
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.1
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.material = material(color, false, alpha)
	return _node(mesh, at - Vector3(0, 0.05, 0))


static func _node(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	return node
