class_name DroneGroundMesh
extends RefCounted
## The ground's mesh: a grid of the set's size whose heights come from the spec and whose
## vertices are tinted by height (DroneTerrainRules.vertex_color).
## Bible: docs/content/act1-locations.md section 6 (way 1, terrain)


## Returns the ground node of [param spec].
static func build(spec: DroneSetSpec) -> MeshInstance3D:
	var cells: int = spec.ground_cells
	var step: float = spec.ground_size / cells
	var origin: float = -spec.ground_size / 2.0
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	for row: int in cells + 1:
		for column: int in cells + 1:
			var x: float = origin + column * step
			var z: float = origin + row * step
			var height: float = spec.ground_height(x, z)
			vertices.append(Vector3(x, height, z))
			colours.append(DroneTerrainRules.vertex_color(spec, height))
	var indices := PackedInt32Array()
	for row: int in cells:
		for column: int in cells:
			var first: int = row * (cells + 1) + column
			var next: int = first + cells + 1
			indices.append_array([first, first + 1, next, first + 1, next + 1, next])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var smooth := SurfaceTool.new()
	smooth.create_from(mesh, 0)
	smooth.generate_normals()
	var node := MeshInstance3D.new()
	node.name = &"Ground"
	node.mesh = smooth.commit()
	var material := SetKit.material(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	node.material_override = material
	return node
