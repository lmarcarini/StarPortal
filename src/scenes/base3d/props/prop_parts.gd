class_name PropParts
extends RefCounted
## Builds a prop mesh from a list of parts (M16-16): boxes and upright drums, each in one colour,
## merged into one surface per colour with a matte material. A part coloured [constant STRIP_ON]
## is dark when the piece is made dark and emits warm light when lit; a colour with alpha below 1
## gives a translucent surface (glass). Real sizes in metres, standing on y = 0.
## Design: docs/content/base-3d.md section 3

## A strip that is lit when the room is on: warm, dim, never a saturated blue.
const STRIP_ON: Color = Color(0.85, 0.6, 0.25)
const STRIP_OFF: Color = Color(0.1, 0.11, 0.11)


## A box part whose bottom is at [param y0], centred at (x, z).
static func box(x: float, y0: float, z: float, size: Vector3, color: Color) -> Array:
	return [Vector3(x, y0 + size.y * 0.5, z), size, color, false]


## An upright drum part of [param radius] and [param height] standing at y0.
static func drum(
	x: float, y0: float, z: float, radius: float, height: float, color: Color
) -> Array:
	return [Vector3(x, y0 + height * 0.5, z), Vector3(radius, height, radius), color, true]


## The mesh of [param parts]; with [param lit] false the STRIP_ON parts are dark.
static func build(parts: Array, lit: bool) -> Mesh:
	var by_color: Dictionary[Color, SurfaceTool] = {}
	for part: Array in parts:
		var color: Color = part[2]
		if color == STRIP_ON and not lit:
			color = STRIP_OFF
		if not by_color.has(color):
			var fresh := SurfaceTool.new()
			fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
			by_color[color] = fresh
		var centre: Vector3 = part[0]
		by_color[color].append_from(_shape(part), 0, Transform3D(Basis.IDENTITY, centre))
	var out := ArrayMesh.new()
	for color: Color in by_color:
		var tool: SurfaceTool = by_color[color]
		tool.set_material(_mat(color))
		tool.commit(out)
	return out


static func _shape(part: Array) -> Mesh:
	var size: Vector3 = part[1]
	if part[3]:
		var drum_mesh := CylinderMesh.new()
		drum_mesh.top_radius = size.x
		drum_mesh.bottom_radius = size.x
		drum_mesh.height = size.y
		drum_mesh.radial_segments = 10
		drum_mesh.rings = 1
		return drum_mesh
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	return box_mesh


static func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mat.metallic = 0.05
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if color == STRIP_ON:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.1
	return mat
