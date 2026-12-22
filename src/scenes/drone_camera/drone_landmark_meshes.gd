class_name DroneLandmarkMeshes
extends RefCounted
## The far landmarks of DroneHorizonSpec as simple shapes in one colour, faded like the ridges
## (DroneHorizonMesh.far_material): a smoking peak, a giant tree, a broken tower, a second Ring
## half sunk in the ground.
## Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)

## How deep a landmark's foot is sunk, as a share of its height.
const SUNK: float = 0.12


## Returns the node of [param mark], standing on the far ground of [param spec] at its yaw and
## distance, faded into the fog's colour.
static func build(spec: DroneSetSpec, mark: DroneHorizonSpec.Landmark) -> Node3D:
	var root := Node3D.new()
	root.name = &"Landmark"
	root.position = Vector3(cos(mark.yaw), 0.0, sin(mark.yaw)) * mark.distance
	var drop: float = mark.height * SUNK
	root.position.y = DroneFarGround.height(spec, root.position.x, root.position.z) - drop
	var material: StandardMaterial3D = DroneHorizonMesh.far_material(mark.haze, spec.fog_color)
	material.vertex_color_use_as_albedo = false
	material.albedo_color = mark.color.darkened(mark.haze)
	match mark.kind:
		DroneHorizonRules.VOLCANO:
			_volcano(root, mark, drop, material)
		DroneHorizonRules.GIANT_TREE:
			_tree(root, mark, drop, material)
		DroneHorizonRules.TOWER:
			_tower(root, mark, drop, material)
		DroneHorizonRules.FAR_RING:
			_ring(root, mark, drop, material)
	return root


static func _volcano(
	root: Node3D, mark: DroneHorizonSpec.Landmark, drop: float, material: Material
) -> void:
	var tall: float = mark.height + drop
	var cone := CylinderMesh.new()
	cone.top_radius = mark.height * 0.18
	cone.bottom_radius = mark.height * 1.7
	cone.height = tall
	cone.radial_segments = 24
	root.add_child(_piece(cone, Vector3(0, tall / 2.0, 0), material))
	var plume: StandardMaterial3D = material.duplicate() as StandardMaterial3D
	plume.albedo_color = Color(0.55, 0.53, 0.5, 0.8).darkened(mark.haze)
	plume.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for index: int in 4:
		var puff := SphereMesh.new()
		var size: float = mark.height * (0.22 + index * 0.1)
		puff.radius = size
		puff.height = size * 2.0
		var at := Vector3(index * mark.height * 0.12, tall + size * (0.6 + index * 1.1), 0)
		root.add_child(_piece(puff, at, plume))


static func _tree(
	root: Node3D, mark: DroneHorizonSpec.Landmark, drop: float, material: Material
) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = mark.height * 0.04
	trunk.bottom_radius = mark.height * 0.08
	trunk.height = mark.height * 0.7 + drop
	root.add_child(_piece(trunk, Vector3(0, trunk.height / 2.0, 0), material))
	for index: int in 3:
		var crown := SphereMesh.new()
		var size: float = mark.height * (0.3 - index * 0.05)
		crown.radius = size
		crown.height = size * 1.1
		var side: float = (index - 1) * mark.height * 0.22
		var at := Vector3(side, drop + mark.height * (0.78 + 0.06 * (1 - absi(index - 1))), 0)
		root.add_child(_piece(crown, at, material))


static func _tower(
	root: Node3D, mark: DroneHorizonSpec.Landmark, drop: float, material: Material
) -> void:
	var wide: float = mark.height * 0.16
	var tall: float = mark.height + drop
	var body := CylinderMesh.new()
	body.top_radius = wide * 0.75
	body.bottom_radius = wide
	body.height = tall
	body.radial_segments = 8
	root.add_child(_piece(body, Vector3(0, tall / 2.0, 0), material))
	var broken := BoxMesh.new()
	broken.size = Vector3(wide * 0.6, mark.height * 0.22, wide * 0.6)
	root.add_child(_piece(broken, Vector3(wide * 0.35, tall + mark.height * 0.1, 0), material))


static func _ring(
	root: Node3D, mark: DroneHorizonSpec.Landmark, drop: float, material: Material
) -> void:
	var torus := TorusMesh.new()
	torus.outer_radius = mark.height * 0.5
	torus.inner_radius = mark.height * 0.41
	torus.rings = 32
	torus.ring_segments = 6
	var band := _piece(torus, Vector3(0, drop + mark.height * 0.3, 0), material)
	band.rotation = Vector3(PI / 2.0, 0.0, 0.0)
	root.add_child(band)
	root.rotation.y = -mark.yaw + PI / 2.0


static func _piece(mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
