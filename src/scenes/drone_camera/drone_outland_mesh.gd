class_name DroneOutlandMesh
extends RefCounted
## Draws DroneSetSpec.outland (up to about two thousand props) cheaply: props of the same model
## and colour in the same piece of land share one MultiMesh. The land is cut in sectors and
## rings, so the engine skips what is behind the camera and draws far pieces with the models'
## simpler levels of detail. They cast no shadow (the sun's shadows end at 40 metres).
## Bible: docs/content/act1-locations.md section 6 (way 1, props)

const SECTORS: int = 8
## Where the rings of land end (m); the last goes on to the end.
const RING_ENDS: Array[float] = [70.0, 130.0, 230.0]
## Under 1 the engine takes a simpler level of detail sooner.
const DETAIL: float = 0.35
## How far a prop is sunk, as a share of its height, so none floats over the coarser far ground.
const SUNK: float = 0.05


## Returns the node of the outland of [param spec].
static func build(spec: DroneSetSpec) -> Node3D:
	var root := Node3D.new()
	root.name = &"Outland"
	var groups: Dictionary[String, Array] = {}
	for prop: DronePropSpec in spec.outland:
		var model: StringName = DroneModels.model_of(prop)
		if model.is_empty():
			root.add_child(_single(prop))
			continue
		var key: String = "%s|%s|%s" % [model, prop.color.to_html(false), piece_of(prop.position)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(prop)
	for key: String in groups:
		var node: MultiMeshInstance3D = _group(groups[key])
		if node != null:
			root.add_child(node)
	return root


## A prop with no kit model (a pond), drawn by itself.
static func _single(prop: DronePropSpec) -> Node3D:
	var node: Node3D = DroneNatureMeshes.build(prop)
	if node == null:
		node = SetKit.box(prop.size, Vector3(0, prop.size.y / 2.0, 0), prop.color)
	node.position = prop.position
	return node


## The piece of land [param at] is in: ring times SECTORS plus sector.
static func piece_of(at: Vector3) -> int:
	var sector: int = int(fposmod(atan2(at.z, at.x) / TAU, 1.0) * SECTORS) % SECTORS
	var away: float = Vector2(at.x, at.z).length()
	var ring: int = 0
	while ring < RING_ENDS.size() and away > RING_ENDS[ring]:
		ring += 1
	return ring * SECTORS + sector


static func _group(props: Array) -> MultiMeshInstance3D:
	var first: DronePropSpec = props[0]
	var mesh: Mesh = DroneModels.tinted_mesh(DroneModels.model_of(first), first.color)
	if mesh == null:
		return null
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = props.size()
	for index: int in props.size():
		var prop: DronePropSpec = props[index]
		many.set_instance_transform(index, _stand(prop, mesh.get_aabb()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.lod_bias = DETAIL
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _stand(prop: DronePropSpec, box: AABB) -> Transform3D:
	var fit: Vector3 = DroneModels.fit_scale(prop, box)
	var basis := Basis(Vector3.UP, prop.yaw) * Basis.from_scale(fit)
	return Transform3D(basis, prop.position - Vector3(0, prop.size.y * SUNK, 0))
