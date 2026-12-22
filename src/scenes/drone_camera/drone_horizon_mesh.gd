class_name DroneHorizonMesh
extends RefCounted
## Draws a DroneHorizonSpec: the far ground, one surface from the set's square edge over every
## ridge to the far end (DroneFarGround), wearing the ground's own material and standing in the
## same air, so nothing separates the set from its horizon; and the far landmark.
## Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)

## Rings of vertices from the set's edge to the far end.
const RINGS: int = 52
## Vertices along each cell of the set's edge.
const PER_CELL: int = 2
## Ground colour varies in patches this wide (m), by this much, away from the set.
const PATCH: float = 70.0
const PATCH_SHADE: float = 0.16


## Returns the horizon node of [param spec] (null when the spec has no horizon).
static func build(spec: DroneSetSpec) -> Node3D:
	if spec.horizon == null:
		return null
	var root := Node3D.new()
	root.name = &"Horizon"
	root.add_child(_far_ground(spec))
	if spec.horizon.landmark != null:
		root.add_child(DroneLandmarkMeshes.build(spec, spec.horizon.landmark))
	return root


## A matte material for a far piece faded by [param haze] into [param haze_color]: lit like the
## set, its own colour dimmed by the haze and the horizon colour glowing in its place; the
## scene's fog does not touch it.
static func far_material(haze: float, haze_color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(1, 1, 1).darkened(haze)
	material.roughness = 1.0
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_fog = true
	material.emission_enabled = haze > 0.0
	material.emission = haze_color * haze
	return material


## The square edge of the set as points (the ground mesh's own edge vertices, in order).
static func edge_points(spec: DroneSetSpec) -> PackedVector2Array:
	var cells: int = spec.ground_cells
	var half: float = spec.ground_size / 2.0
	var step: float = spec.ground_size / cells
	var points := PackedVector2Array()
	for index: int in cells:
		points.append(Vector2(-half + index * step, -half))
	for index: int in cells:
		points.append(Vector2(half, -half + index * step))
	for index: int in cells:
		points.append(Vector2(half - index * step, half))
	for index: int in cells:
		points.append(Vector2(-half, half - index * step))
	return points


static func _far_ground(spec: DroneSetSpec) -> MeshInstance3D:
	var rays: PackedVector2Array = _rays(spec)
	var count: int = rays.size()
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	for ring: int in RINGS + 1:
		for index: int in count:
			var at: Vector2 = rays[index]
			var near: float = at.length()
			at *= pow(spec.horizon.far_radius / near, float(ring) / RINGS)
			var height: float = DroneFarGround.height(spec, at.x, at.y)
			if ring == 0 and index % PER_CELL != 0:
				height = _edge_height(spec, rays, index)
			vertices.append(Vector3(at.x, height, at.y))
			colours.append(_colour(spec, at, height))
	var indices := PackedInt32Array()
	for ring: int in RINGS:
		for index: int in count:
			var a: int = ring * count + index
			var b: int = ring * count + (index + 1) % count
			indices.append_array([a, a + count, b, b, a + count, b + count])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals(spec, vertices, count)
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = &"FarGround"
	node.mesh = mesh
	node.material_override = DroneGroundMesh.material_of(spec)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Where each line of vertices leaves the set: its edge points with more between them.
static func _rays(spec: DroneSetSpec) -> PackedVector2Array:
	var edge: PackedVector2Array = edge_points(spec)
	var rays := PackedVector2Array()
	for index: int in edge.size():
		var next: Vector2 = edge[(index + 1) % edge.size()]
		for part: int in PER_CELL:
			rays.append(edge[index].lerp(next, float(part) / PER_CELL))
	return rays


## The height, on the set's own straight edge, of a vertex between two of its edge points.
static func _edge_height(spec: DroneSetSpec, rays: PackedVector2Array, index: int) -> float:
	var part: int = index % PER_CELL
	var from: Vector2 = rays[index - part]
	var to: Vector2 = rays[(index - part + PER_CELL) % rays.size()]
	return lerpf(
		spec.ground_height(from.x, from.y), spec.ground_height(to.x, to.y), float(part) / PER_CELL
	)


## The ground's own colour, shaded in wide patches away from the set, taking the ridge's top
## colour as it climbs.
static func _colour(spec: DroneSetSpec, at: Vector2, height: float) -> Color:
	var radius: float = at.length()
	var away: float = smoothstep(70.0, 200.0, radius)
	var colour: Color = DroneTerrainRules.vertex_color(spec, minf(height, spec.relief_height))
	if spec.terrain == WorldDef.Terrain.ICE:
		colour = colour.lerp(spec.ground_color, away)
	var shade: float = DroneHorizonRules.noise(at / PATCH, spec.seed_value) - 0.5
	colour = colour * (1.0 + shade * 2.0 * PATCH_SHADE * away)
	colour.a = 1.0
	for band: DroneHorizonSpec.Band in spec.horizon.bands:
		if absf(radius - band.radius) < band.radius * DroneFarGround.FRONT:
			var climbed: float = (height - spec.relief_height) / band.tallest
			return colour.lerp(band.top, smoothstep(0.1, 0.8, climbed))
	return colour


## Smooth normals from each vertex's neighbours; the first ring takes the set's own
## (DroneGroundMesh.normal_at), so light runs over the join.
static func _normals(
	spec: DroneSetSpec, vertices: PackedVector3Array, count: int
) -> PackedVector3Array:
	var normals := PackedVector3Array()
	for index: int in vertices.size():
		if index < count:
			normals.append(DroneGroundMesh.normal_at(spec, vertices[index].x, vertices[index].z))
			continue
		var ring_start: int = index - index % count
		var along: Vector3 = (
			vertices[ring_start + (index + 1) % count]
			- vertices[ring_start + (index + count - 1) % count]
		)
		var out: Vector3 = vertices[mini(index + count, vertices.size() - 1)]
		if index + count >= vertices.size():
			out = vertices[index]
		normals.append((out - vertices[index - count]).cross(along).normalized() * -1.0)
	return normals
