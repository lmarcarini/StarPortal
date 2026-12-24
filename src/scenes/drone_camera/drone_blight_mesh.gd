class_name DroneBlightMesh
extends RefCounted
## A patch of infection: clumps of growths in the shape and colours of its biome
## (DroneBlightLook). The rot they stand in is drawn on the ground itself by
## drone_ground.gdshader (DroneGroundMesh hands it the patches), so it follows every slope.
## One mesh a patch, varied only by the prop. Static; touches no scene.
## Bible: docs/content/location-record.md section 4 (photo cues)

const _RINGS: int = 13
## Rings of a stalk's swollen tip, and where on the stalk it starts.
const _TIP_RINGS: int = 6
const _TIP_FROM: float = 0.86
## How far a briar's thorns stand out, in widths.
const _THORN: float = 3.6
## The shapes whose growths may fork.
const _FORKED: Array[int] = [DroneBlightLook.Shape.STALK, DroneBlightLook.Shape.BRIAR]
const _SIDES: int = 6
const _FOOT: Color = Color("#140a0c")
## How far below the prop's own height a growth starts, so none floats on a slope (m).
const _SUNK: float = 0.35

static var _skin: StandardMaterial3D = null


## Returns the growths of [param prop]: its size is the patch's width and the tallest stalk, its
## model the name of its look.
static func build(prop: DronePropSpec) -> Node3D:
	var look: DroneBlightLook = DroneBlightLook.of(prop.model)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(prop.position.snappedf(0.001))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for clump: int in look.clumps:
		var out: float = prop.size.x * 0.4 * sqrt(clump / float(look.clumps))
		var middle: Vector3 = _around(clump * 2.4 + rng.randf(), out)
		var tall: float = prop.size.y * look.height * rng.randf_range(0.45, 1.0)
		for _index: int in look.crowd:
			var foot: Vector3 = middle + _around(rng.randf() * TAU, rng.randf() * 0.28)
			_growth(tool, rng, look, Vector4(foot.x, foot.y, foot.z, tall))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = _material()
	var root := Node3D.new()
	root.add_child(node)
	return root


static func _around(angle: float, out: float) -> Vector3:
	return Vector3(cos(angle), 0, sin(angle)) * out


## One growth from [param place] (its foot, and how tall its clump is), leaning any way; the
## _FORKED shapes fork half the time.
static func _growth(
	tool: SurfaceTool, rng: RandomNumberGenerator, look: DroneBlightLook, place: Vector4
) -> void:
	var foot := Vector3(place.x, place.y - _SUNK, place.z)
	var height: float = place.w * rng.randf_range(0.4, 1.0)
	var lean: Vector3 = _around(rng.randf() * TAU, height * rng.randf_range(0.2, 0.9))
	var line: PackedVector3Array = _line(look, foot, lean, height + _SUNK)
	var width: float = (0.016 + height * 0.014) * look.girth
	_tube(tool, look, line, Vector2(width, 0.0))
	if _FORKED.has(look.shape) and rng.randf() < 0.5:
		var turned: Vector3 = lean.rotated(Vector3.UP, rng.randf_range(1.2, 2.6)) * 0.7
		_tube(tool, look, _line(look, line[5], turned, height * 0.45), Vector2(width * 0.7, 0.45))


static func _line(
	look: DroneBlightLook, from: Vector3, lean: Vector3, height: float
) -> PackedVector3Array:
	var line := PackedVector3Array()
	for ring: int in _RINGS:
		var share: float = _share(look, ring)
		var bend: Vector2 = _bend(look, share)
		var sway: float = sin(share * 7.0 + from.x * 9.0) * height * 0.03
		if look.shape == DroneBlightLook.Shape.SPINE:
			sway = 0.0
		line.append(from + lean * bend.x + Vector3(sway, height * bend.y, -sway))
	return line


## How far along its lean (x) and up its height (y) a growth is, [param share] of the way along.
static func _bend(look: DroneBlightLook, share: float) -> Vector2:
	match look.shape:
		DroneBlightLook.Shape.FINGER:
			return Vector2(1.0 - cos(share * 2.4), 1.05 * sin(share * 2.4))
		DroneBlightLook.Shape.BRIAR:
			return Vector2(share + 0.16 * sin(share * 15.0), share + 0.05 * sin(share * 19.0))
		DroneBlightLook.Shape.SPINE:
			return Vector2(share * 0.8, share)
		DroneBlightLook.Shape.LOOP:
			return Vector2(share * 2.6, 1.1 * sin(share * PI))
	return Vector2(share * share, share * 1.7 - 0.8 * share * share * share)


## A tube along [param line]; [param start] is its width and how far up the growth it begins.
static func _tube(
	tool: SurfaceTool, look: DroneBlightLook, line: PackedVector3Array, start: Vector2
) -> void:
	var up := Vector2i(1, 0)
	for ring: int in _RINGS - 1:
		for side: int in _SIDES:
			var low := Vector2i(ring, side)
			var next := Vector2i(ring, side + 1)
			for corner: Vector2i in [low, low + up, next, next, low + up, next + up]:
				var share: float = _share(look, corner.x)
				var out: Vector3 = _rim(line, corner)
				tool.set_color(_tint(look, lerpf(start.y, 1.0, share)))
				tool.set_normal(out)
				var width: float = start.x * _girth(look, share) * _thorn(look, corner)
				tool.add_vertex(line[corner.x] + out * width)


## Which way point [param corner] (ring, side) of a tube lies from its middle, square to the tube.
static func _rim(line: PackedVector3Array, corner: Vector2i) -> Vector3:
	var before: Vector3 = line[maxi(corner.x - 1, 0)]
	var along: Vector3 = (line[mini(corner.x + 1, _RINGS - 1)] - before).normalized()
	var across: Vector3 = Vector3(0.31, 0.12, 0.94)
	across = (across - along * across.dot(along)).normalized()
	return across.rotated(along, TAU * (corner.y % _SIDES) / _SIDES)


## How far along the growth [param ring] lies (0 to 1); a stalk's tip has rings of its own, to
## be round.
static func _share(look: DroneBlightLook, ring: int) -> float:
	var stem: int = _RINGS - 1 - _TIP_RINGS
	if look.shape != DroneBlightLook.Shape.STALK:
		return ring / float(_RINGS - 1)
	if ring <= stem:
		return _TIP_FROM * ring / stem
	return lerpf(_TIP_FROM, 1.0, float(ring - stem) / _TIP_RINGS)


static func _girth(look: DroneBlightLook, share: float) -> float:
	match look.shape:
		DroneBlightLook.Shape.FINGER:
			return maxf(1.25 * (1.0 - share * share) + 0.12 * sin(share * 40.0), 0.05)
		DroneBlightLook.Shape.BRIAR:
			return 1.25 - 1.05 * share
		DroneBlightLook.Shape.SPINE:
			return 1.3 * (1.0 - share) + 0.02
		DroneBlightLook.Shape.LOOP:
			return 0.8 + 0.45 * sin(share * 25.0)
	return _stalk_girth(share)


## A briar has a thorn at every ring but its ends, each on another side.
static func _thorn(look: DroneBlightLook, corner: Vector2i) -> float:
	var is_end: bool = corner.x == 0 or corner.x == _RINGS - 1
	if look.shape != DroneBlightLook.Shape.BRIAR or is_end:
		return 1.0
	return _THORN if corner.y % _SIDES == corner.x * 2 % _SIDES else 1.0


static func _stalk_girth(share: float) -> float:
	var stem: float = lerpf(1.2, 0.45, minf(share / _TIP_FROM, 1.0))
	if share <= _TIP_FROM:
		return stem
	var across: float = (share - _TIP_FROM) / (1.0 - _TIP_FROM) * 2.0 - 1.0
	return maxf(stem * (1.0 - share) * 7.0, 1.9 * sqrt(maxf(1.0 - across * across, 0.0)))


## Black at the foot, the look's flesh along the growth, its tip's colour at the end; what
## arches over wears its tip's colour at the crown.
static func _tint(look: DroneBlightLook, share: float) -> Color:
	var skin: Color = _FOOT.lerp(look.flesh, smoothstep(0.1, 0.6, share))
	match look.shape:
		DroneBlightLook.Shape.BRIAR:
			return look.flesh.lerp(look.tip, smoothstep(0.4, 1.0, share))
		DroneBlightLook.Shape.LOOP:
			return _FOOT.lerp(look.flesh, 0.7).lerp(
				look.tip, smoothstep(0.55, 1.0, sin(share * PI))
			)
		DroneBlightLook.Shape.SPINE:
			return skin.lerp(look.tip, smoothstep(0.45, 0.95, share))
	return skin.lerp(look.tip, smoothstep(0.8, 0.9, share))


static func _material() -> StandardMaterial3D:
	if _skin == null:
		_skin = StandardMaterial3D.new()
		_skin.vertex_color_use_as_albedo = true
		_skin.vertex_color_is_srgb = true
		_skin.cull_mode = BaseMaterial3D.CULL_DISABLED
		_skin.roughness = 0.5
	return _skin
