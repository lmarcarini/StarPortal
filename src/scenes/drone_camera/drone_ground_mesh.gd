class_name DroneGroundMesh
extends RefCounted
## The ground's mesh: a grid of the set's size whose heights come from the spec and whose
## vertices are tinted by height (DroneTerrainRules.vertex_color), textured by DroneGroundSurfaces
## through drone_ground.gdshader.
## Bible: docs/content/act1-locations.md section 6 (way 1, terrain)

const _SHADER: String = "res://src/scenes/drone_camera/drone_ground.gdshader"


## Returns the ground node of [param spec].
static func build(spec: DroneSetSpec) -> MeshInstance3D:
	var cells: int = spec.ground_cells
	var step: float = spec.ground_size / cells
	var origin: float = -spec.ground_size / 2.0
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	for row: int in cells + 1:
		for column: int in cells + 1:
			var x: float = origin + column * step
			var z: float = origin + row * step
			var height: float = spec.ground_height(x, z)
			vertices.append(Vector3(x, height, z))
			normals.append(normal_at(spec, x, z))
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
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = &"Ground"
	node.mesh = mesh
	node.material_override = material_of(spec)
	return node


## The way the ground faces at ([param x], [param z]), from its slope across one cell.
static func normal_at(spec: DroneSetSpec, x: float, z: float) -> Vector3:
	var step: float = spec.ground_size / spec.ground_cells
	var across: float = spec.ground_height(x - step, z) - spec.ground_height(x + step, z)
	var along: float = spec.ground_height(x, z - step) - spec.ground_height(x, z + step)
	return Vector3(across, step * 2.0, along).normalized()


## The ground's material: its textures (DroneGroundSurfaces) over the vertex colours.
static func material_of(spec: DroneSetSpec) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(_SHADER) as Shader
	material.set_shader_parameter(
		&"ground_colour", DroneGroundSurfaces.colour_texture(spec.ground_surface)
	)
	material.set_shader_parameter(
		&"ground_normal", DroneGroundSurfaces.normal_texture(spec.ground_surface)
	)
	material.set_shader_parameter(
		&"top_colour", DroneGroundSurfaces.colour_texture(spec.top_surface)
	)
	material.set_shader_parameter(
		&"top_normal", DroneGroundSurfaces.normal_texture(spec.top_surface)
	)
	material.set_shader_parameter(&"relief_height", spec.relief_height)
	return material
