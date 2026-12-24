class_name DroneGroundMesh
extends RefCounted
## The ground's mesh: a grid of the set's size whose heights come from the spec and whose
## vertices are tinted by height (DroneTerrainRules.vertex_color), textured by DroneGroundSurfaces
## through drone_ground.gdshader.
## Bible: docs/content/act1-locations.md section 6 (way 1, terrain)

## How much of the ground's colour a path takes over, and its colour from the ground's, by path.
const PATH_STRENGTH: Dictionary[StringName, float] = {
	DronePathLayer.ROAD: 0.95,
	DronePathLayer.TRACK: 0.9,
	DronePathLayer.BED: 0.9,
	DronePathLayer.TRAIL: 0.8,
}
## Most infected patches the shader takes.
const MOST_PATCHES: int = 8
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
	material.shader = DroneAssets.shader(_SHADER)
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
	material.set_shader_parameter(&"wind", spec.wind)
	_infect(material, spec)
	material.set_shader_parameter(&"cloud_shadow", spec.cloud_shadow)
	if spec.path != null:
		_set_path(material, spec)
	return material


## Tells the ground where the path runs (the same line as DroneCourse) and how it looks.
static func _set_path(material: ShaderMaterial, spec: DroneSetSpec) -> void:
	var path: DroneCourse = spec.path
	material.set_shader_parameter(&"path_origin", path.origin)
	material.set_shader_parameter(&"path_ahead", Vector2.from_angle(path.heading))
	material.set_shader_parameter(&"path_sway", Vector2(path.sway, path.wave))
	material.set_shader_parameter(&"path_width", Vector2(path.half_width, path.widen))
	material.set_shader_parameter(&"path_ends", Vector2(path.from, path.to))
	material.set_shader_parameter(&"path_colour", _path_colour(spec))
	material.set_shader_parameter(&"path_strength", PATH_STRENGTH[spec.path_look])
	material.set_shader_parameter(&"path_paved", spec.path_look == DronePathLayer.ROAD)


static func _path_colour(spec: DroneSetSpec) -> Color:
	match spec.path_look:
		DronePathLayer.ROAD:
			return spec.ground_color.lerp(Color(0.6, 0.57, 0.52), 0.8)
		DronePathLayer.BED:
			return spec.ground_color.lerp(Color(0.8, 0.74, 0.64), 0.6)
	var is_bright: bool = spec.ground_color.get_luminance() > 0.45
	if is_bright:
		return spec.ground_color.darkened(0.35)
	return spec.ground_color.lerp(Color(0.56, 0.43, 0.29), 0.85)


## Hands the shader the infected patches (DroneHazardLayer): x, z and radius of each.
static func _infect(material: ShaderMaterial, spec: DroneSetSpec) -> void:
	var patches := PackedVector3Array()
	for prop: DronePropSpec in spec.props:
		if prop.kind == &"blight" and patches.size() < MOST_PATCHES:
			patches.append(Vector3(prop.position.x, prop.position.z, prop.size.x * 0.5))
			var look: DroneBlightLook = DroneBlightLook.of(prop.model)
			material.set_shader_parameter(&"rot_colour", look.rot)
			material.set_shader_parameter(&"vein_colour", look.vein)
	material.set_shader_parameter(&"patch_count", patches.size())
	patches.resize(MOST_PATCHES)
	material.set_shader_parameter(&"patches", patches)
