class_name DroneBlightMesh
extends RefCounted
## A patch of infection: thin, bent stalks that fork and swell at the tip, in clumps, like a
## fungus feeding on what died there. The rot they stand in is drawn on the ground itself by
## drone_ground.gdshader (DroneGroundMesh hands it the patches), so it follows every slope.
## One mesh a patch, varied only by the prop. Static; touches no scene.
## Bible: docs/content/location-record.md section 4 (photo cues)

const _CLUMPS: int = 6
const _STALKS: int = 7
const _RINGS: int = 11
## Rings of the swollen tip, and where on the stalk it starts.
const _TIP_RINGS: int = 5
const _TIP_FROM: float = 0.86
const _SIDES: int = 6
const _FOOT: Color = Color("#140a0c")
const _FLESH: Color = Color("#7a1f1c")
const _TIP: Color = Color("#b89b74")
## How far below the prop's own height a stalk starts, so none floats on a slope (m).
const _SUNK: float = 0.35

static var _skin: StandardMaterial3D = null


## Returns the stalks of [param prop]: its size is the patch's width and the tallest stalk.
static func build(prop: DronePropSpec) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(prop.position.snappedf(0.001))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for clump: int in _CLUMPS:
		var out: float = prop.size.x * 0.4 * sqrt(clump / float(_CLUMPS))
		var middle: Vector3 = _around(clump * 2.4 + rng.randf(), out)
		var tall: float = prop.size.y * rng.randf_range(0.45, 1.0)
		for _index: int in _STALKS:
			_stalk(tool, rng, middle + _around(rng.randf() * TAU, rng.randf() * 0.28), tall)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = _material()
	var root := Node3D.new()
	root.add_child(node)
	return root


static func _around(angle: float, out: float) -> Vector3:
	return Vector3(cos(angle), 0, sin(angle)) * out


## One stalk from [param foot], leaning away and drooping at its tip, with a fork half the time.
static func _stalk(
	tool: SurfaceTool, rng: RandomNumberGenerator, foot: Vector3, tall: float
) -> void:
	var height: float = tall * rng.randf_range(0.4, 1.0)
	var lean: Vector3 = _around(rng.randf() * TAU, height * rng.randf_range(0.2, 0.9))
	var line: PackedVector3Array = _line(foot - Vector3(0, _SUNK, 0), lean, height + _SUNK)
	var width: float = 0.016 + height * 0.014
	_tube(tool, line, width, 0.0)
	if rng.randf() < 0.5:
		var turned: Vector3 = lean.rotated(Vector3.UP, rng.randf_range(1.2, 2.6)) * 0.7
		_tube(tool, _line(line[4], turned, height * 0.45), width * 0.7, 0.45)


static func _line(from: Vector3, lean: Vector3, height: float) -> PackedVector3Array:
	var line := PackedVector3Array()
	for ring: int in _RINGS:
		var share: float = _share(ring)
		var rise: float = height * (share * 1.7 - 0.8 * share * share * share)
		var sway: float = sin(share * 7.0 + from.x * 9.0) * height * 0.03
		line.append(from + lean * share * share + Vector3(sway, rise, -sway))
	return line


## A tube along [param line], thinning and then swelling at the tip; the vertex colour's red is
## how far up the stalk it is, from [param start].
static func _tube(tool: SurfaceTool, line: PackedVector3Array, width: float, start: float) -> void:
	for ring: int in _RINGS - 1:
		for side: int in _SIDES:
			var low := Vector2i(ring, side)
			var next := Vector2i(ring, side + 1)
			var up := Vector2i(1, 0)
			for corner: Vector2i in [low, low + up, next, next, low + up, next + up]:
				var share: float = _share(corner.x)
				var out: Vector3 = _rim(line, corner)
				tool.set_color(_tint(lerpf(start, 1.0, share)))
				tool.set_normal(out)
				tool.add_vertex(line[corner.x] + out * width * _girth(share))


## Which way point [param corner] (ring, side) of a tube lies from its middle, square to the tube.
static func _rim(line: PackedVector3Array, corner: Vector2i) -> Vector3:
	var before: Vector3 = line[maxi(corner.x - 1, 0)]
	var along: Vector3 = (line[mini(corner.x + 1, _RINGS - 1)] - before).normalized()
	var across: Vector3 = along.cross(Vector3(0.31, 0.12, 0.94)).normalized()
	return across.rotated(along, TAU * (corner.y % _SIDES) / _SIDES)


## How far up the stalk [param ring] lies (0 to 1); the tip has rings of its own to be round.
static func _share(ring: int) -> float:
	var stem: int = _RINGS - 1 - _TIP_RINGS
	if ring <= stem:
		return _TIP_FROM * ring / stem
	return lerpf(_TIP_FROM, 1.0, float(ring - stem) / _TIP_RINGS)


static func _girth(share: float) -> float:
	var stem: float = lerpf(1.2, 0.45, minf(share / _TIP_FROM, 1.0))
	if share <= _TIP_FROM:
		return stem
	var across: float = (share - _TIP_FROM) / (1.0 - _TIP_FROM) * 2.0 - 1.0
	return maxf(stem * (1.0 - share) * 7.0, 1.9 * sqrt(maxf(1.0 - across * across, 0.0)))


## Black at the foot, raw flesh along the stalk, pale at the swollen tip.
static func _tint(share: float) -> Color:
	var skin: Color = _FOOT.lerp(_FLESH, smoothstep(0.1, 0.6, share))
	return skin.lerp(_TIP, smoothstep(0.8, 0.9, share))


static func _material() -> StandardMaterial3D:
	if _skin == null:
		_skin = StandardMaterial3D.new()
		_skin.vertex_color_use_as_albedo = true
		_skin.vertex_color_is_srgb = true
		_skin.roughness = 0.5
	return _skin
