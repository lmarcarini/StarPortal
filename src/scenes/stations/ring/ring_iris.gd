class_name RingIris
extends RefCounted
## The Shutter in the 3D Ring: an iris of blades that turn in from the rim like a camera's. All
## the blades share one mesh, built for how far the iris is closed, and never reach past the hole's
## rim. Pure geometry; [Ring3D] drives it.
## Bible: docs/content/interface-reference.md sections 5 and 7

## Where the blades stand in front of the horizon, and how far each leans over the next (metres).
const DEPTH: float = 0.25
const LEAN: float = 0.1
## Points along a blade's rim.
const ARC: int = 8


## Adds [param count] blades to [param ring], hidden; returns them.
static func build(ring: Node3D, count: int) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for i: int in count:
		var blade: MeshInstance3D = MeshInstance3D.new()
		blade.name = "IrisBlade%d" % i
		blade.position.z = DEPTH
		blade.rotation.z = TAU * i / count
		blade.material_override = _metal()
		blade.visible = false
		ring.add_child(blade)
		out.append(blade)
	return out


## Closes [param blades] to [param amount] (0 open, 1 closed).
static func pose(blades: Array[MeshInstance3D], amount: float) -> void:
	if blades.is_empty() or blades[0].get_meta(&"amount", 0.0) == amount:
		return
	var mesh: ArrayMesh = _blade(amount, TAU / blades.size()) if amount > 0.0 else null
	for blade: MeshInstance3D in blades:
		blade.set_meta(&"amount", amount)
		blade.visible = amount > 0.0
		blade.mesh = mesh


## One blade closed to [param amount], [param share] radians of the rim wide: from the rim's arc in
## to the edge of the hole left open, which is a corner at the middle once closed.
static func _blade(amount: float, share: float) -> ArrayMesh:
	# The blade's leading edge stays tangent to the hole it leaves open.
	var swing: float = amount * PI * 0.5
	var hole: float = RingMesh.R_IN * cos(swing)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var inner: Array[Vector3] = []
	var outer: Array[Vector3] = []
	for k: int in ARC + 1:
		var along: float = float(k) / ARC
		var lift: float = LEAN * along
		var a: Vector2 = Vector2.from_angle(swing) * hole
		var b: Vector2 = Vector2.from_angle(swing + share) * hole
		var edge: Vector2 = a.lerp(b, along)
		var rim: Vector2 = Vector2.from_angle(share * along) * RingMesh.R_IN
		inner.append(Vector3(edge.x, edge.y, lift + LEAN))
		outer.append(Vector3(rim.x, rim.y, lift))
	for k: int in ARC:
		for at: Vector3 in [inner[k], outer[k + 1], outer[k], inner[k], inner[k + 1], outer[k + 1]]:
			tool.set_uv(Vector2(at.x, at.y) / RingMesh.R_IN)
			tool.add_vertex(at)
	tool.generate_normals()
	return tool.commit()


static func _metal() -> StandardMaterial3D:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.42, 0.44, 0.46)
	metal.metallic = 0.6
	metal.roughness = 0.42
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	return metal
