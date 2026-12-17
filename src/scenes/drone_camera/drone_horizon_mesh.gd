class_name DroneHorizonMesh
extends RefCounted
## Draws a DroneHorizonSpec: the skirt (the ground carried on from the set's square edge out to
## the first ridge, wearing the ground's own material so no seam shows), each ridge line as a
## lit band facing the set (drone_far.gdshader), and the far landmark. The far pieces fade by
## their own haze, with the scene's fog off on them; a band's foot fades as much as the fog has
## faded the skirt's end in front of it, so the two meet without a line.
## Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)

const _FAR_SHADER: String = "res://src/scenes/drone_camera/drone_far.gdshader"

## Rings of skirt vertices from the set's edge out to the first band.
const SKIRT_RINGS: int = 24
## How much of the fog at a band's foot its tops keep, so a fogged world's ridges do not float.
const TOP_FOG: float = 0.92
## How far below the ground a band's foot reaches, as a share of its radius.
const FOOT_DROP: float = 0.04


## Returns the horizon node of [param spec] (null when the spec has no horizon).
static func build(spec: DroneSetSpec) -> Node3D:
	if spec.horizon == null:
		return null
	var root := Node3D.new()
	root.name = &"Horizon"
	root.add_child(_skirt(spec))
	for index: int in spec.horizon.bands.size():
		var band: DroneHorizonSpec.Band = spec.horizon.bands[index]
		var fogged: float = fog_at(spec, band.radius)
		var foot: float = maxf(band.haze, fogged)
		var top: float = maxf(band.haze, fogged * TOP_FOG)
		root.add_child(_band(band, index, Vector2(foot, top), spec.horizon.haze_color))
	if spec.horizon.landmark != null:
		root.add_child(DroneLandmarkMeshes.build(spec.horizon.landmark, spec.horizon.haze_color))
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


## How much the scene's fog has faded a point [param distance] metres away (Godot's exponential
## fog).
static func fog_at(spec: DroneSetSpec, distance: float) -> float:
	return 1.0 - exp(-distance * spec.fog_density)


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


## Height of the skirt at [param at]: the ground's own relief, settling to level ground by the
## first band.
static func skirt_height(spec: DroneSetSpec, at: Vector2) -> float:
	var settle: float = (
		1.0 - smoothstep(spec.horizon.relief_reach, spec.horizon.skirt_radius, at.length())
	)
	return spec.ground_height(at.x, at.y) * settle


static func _skirt(spec: DroneSetSpec) -> MeshInstance3D:
	var edge: PackedVector2Array = edge_points(spec)
	var count: int = edge.size()
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	var far: float = spec.horizon.skirt_radius
	var farthest: float = spec.horizon.bands[spec.horizon.bands.size() - 1].radius
	for ring: int in SKIRT_RINGS + 1:
		var t: float = pow(float(ring) / SKIRT_RINGS, 2.0)
		for point: Vector2 in edge:
			var at: Vector2 = point * lerpf(1.0, far / point.length(), t)
			var height: float = skirt_height(spec, at)
			vertices.append(Vector3(at.x, height, at.y))
			var haze: float = 0.0
			if spec.fog_density <= 0.0:
				haze = DroneHorizonRules.haze_at(at.length(), farthest, spec.horizon.haze)
			colours.append(
				DroneTerrainRules.vertex_color(spec, height).lerp(spec.horizon.haze_color, haze)
			)
	var indices := PackedInt32Array()
	for ring: int in SKIRT_RINGS:
		for index: int in count:
			var a: int = ring * count + index
			var b: int = ring * count + (index + 1) % count
			indices.append_array([a, b, a + count, b, b + count, a + count])
	var node := MeshInstance3D.new()
	node.name = &"Skirt"
	node.mesh = _smoothed(vertices, colours, indices)
	node.material_override = DroneGroundMesh.material_of(spec)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _band(
	band: DroneHorizonSpec.Band, index: int, haze: Vector2, haze_color: Color
) -> MeshInstance3D:
	var count: int = band.heights.size()
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	var normals := PackedVector3Array()
	var tallest: float = 0.0
	for height: float in band.heights:
		tallest = maxf(tallest, height)
	for sample: int in count + 1:
		var angle: float = TAU * sample / count
		var height: float = band.heights[sample % count]
		var out := Vector3(cos(angle), 0.0, sin(angle)) * band.radius
		vertices.append(out + Vector3(0, -band.radius * FOOT_DROP, 0))
		vertices.append(out + Vector3(0, height, 0))
		var facing: Vector3 = Vector3(-out.x, 0.0, -out.z).normalized() + Vector3(0, 1.4, 0)
		normals.append(facing.normalized())
		normals.append(facing.normalized())
		var foot: Color = band.foot
		foot.a = haze.x
		colours.append(foot)
		var rise: float = clampf(height / tallest if tallest > 0.0 else 0.0, 0.0, 1.0)
		var top: Color = band.foot.lerp(band.top, rise)
		top.a = lerpf(haze.x, haze.y, smoothstep(0.0, 0.25, rise))
		colours.append(top)
	var indices := PackedInt32Array()
	for sample: int in count:
		var a: int = sample * 2
		indices.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = StringName("Band%d" % index)
	node.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = load(_FAR_SHADER) as Shader
	material.set_shader_parameter(&"haze_colour", haze_color)
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _smoothed(
	vertices: PackedVector3Array, colours: PackedColorArray, indices: PackedInt32Array
) -> Mesh:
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
	return smooth.commit()
