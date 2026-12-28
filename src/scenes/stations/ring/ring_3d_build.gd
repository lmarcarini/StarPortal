class_name Ring3DBuild
extends RefCounted
## The parts of [Ring3D], built once from the Blender model [constant MODEL] (made by
## tools/gate/build_ring_gate.py): the body, the cradle it stands in and the crown; the glyph
## track with the game's 36 glyphs on its face (it turns while the Ring dials); eight clamps,
## each a housing, a lens (the seal lamp), a bolt that slides in and two jaws that close on the
## lens when its seal locks; the horizon disc and the Shutter's iris blades.
## Bible: docs/content/interface-reference.md sections 5 and 7

## The Ring's model.
const MODEL: String = "res://art/3d/gate/ring_gate.glb"
## Fixed parts of the model.
const BODY_PARTS: Array[String] = ["GateBody", "GateCradle", "GateCrown"]
## A clamp's parts in the model (modelled once, at the top), and their node names in a clamp.
const LOCK_PARTS: Dictionary[String, String] = {
	"LockHousing": "Housing",
	"LockLens": "Lens",
	"LockBolt": "Bolt",
	"LockJawL": "JawL",
	"LockJawR": "JawR",
}
## The first clamp's angle (degrees clockwise from the top); the others follow every 45. The
## top and the bottom stay clear (the ramp meets the Ring at the bottom).
const LOCK_FIRST: float = 22.5
## How far a bolt slides toward the centre to lock (metres), and how far each jaw swings open
## while its seal is not locked (radians).
const BOLT_TRAVEL: float = 0.28
const JAW_OPEN: float = 0.38
## The bolt's overshoot as it locks (the back ease's strength).
const KICK: float = 1.4

## Lamp materials: lit amber (glowing), dark glass.
static var lamp_on: StandardMaterial3D = _lamp(true)
static var lamp_off: StandardMaterial3D = _lamp(false)

static var _materials: Dictionary[String, Material] = {}
static var _shared: ArrayMesh = null


## Adds the body, cradle, crown and the glyph track ("Track": the track and its "Glyphs") to
## [param ring].
static func body(ring: Node3D) -> void:
	var model: Node = _model()
	for part: String in BODY_PARTS:
		ring.add_child(_copy(model, part, part))
	var track: Node3D = Node3D.new()
	track.name = "Track"
	ring.add_child(track)
	track.add_child(_copy(model, "GlyphTrack", "GlyphTrack"))
	var glyphs: MeshInstance3D = MeshInstance3D.new()
	glyphs.name = "Glyphs"
	glyphs.mesh = RingMesh.glyphs(_glyph_defs())
	glyphs.material_override = material_for("GateGlyph")
	track.add_child(glyphs)
	model.free()


## Adds the eight clamps to [param ring]; returns their pivots in seal order. Each has the
## children Housing, Lens, Bolt, JawL and JawR, and starts open.
static func locks(ring: Node3D) -> Array[Node3D]:
	var model: Node = _model()
	var out: Array[Node3D] = []
	for i: int in RingLook.SEALS:
		var pivot: Node3D = Node3D.new()
		pivot.name = "Clamp%d" % i
		pivot.rotation.z = -deg_to_rad(lock_angle(i))
		for part: String in LOCK_PARTS:
			var node: MeshInstance3D = _copy(model, part, LOCK_PARTS[part])
			node.set_meta(&"rest", node.transform)
			pivot.add_child(node)
		set_lock(pivot, 0.0, false)
		ring.add_child(pivot)
		out.append(pivot)
	model.free()
	return out


## Clamp [param i]'s angle in degrees, clockwise from the top.
static func lock_angle(i: int) -> float:
	return LOCK_FIRST + 360.0 / RingLook.SEALS * i


## Clamp [param lock]'s lens (its seal lamp).
static func lens_of(lock: Node3D) -> MeshInstance3D:
	return lock.get_node("Lens") as MeshInstance3D


## Sets [param lock] to [param amount] locked (0 open, 1 locked): the bolt slides in, the jaws
## close. [param locking] gives the bolt a small overshoot on its way in.
static func set_lock(lock: Node3D, amount: float, locking: bool) -> void:
	lock.set_meta(&"amount", amount)
	var shown: float = ease_back(amount) if locking else smoothstep(0.0, 1.0, amount)
	var bolt: Node3D = lock.get_node("Bolt") as Node3D
	var rest: Transform3D = bolt.get_meta(&"rest")
	bolt.position = rest.origin + Vector3.DOWN * BOLT_TRAVEL * shown
	for jaw: String in ["JawL", "JawR"]:
		var node: Node3D = lock.get_node(jaw) as Node3D
		var side: float = -1.0 if jaw == "JawL" else 1.0
		node.rotation.z = side * JAW_OPEN * (1.0 - clampf(shown, 0.0, 1.0))


## An ease out with a small overshoot past 1 before settling (the bolt's clunk).
static func ease_back(t: float) -> float:
	var u: float = clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + (KICK + 1.0) * u * u * u + KICK * u * u


## The material for the model's surface material [param surface_name] (GateStone, GateMetal,
## GateTrim, GateLens, GateGlyph); the hall's own textures, set up once.
static func material_for(surface_name: String) -> Material:
	if _materials.is_empty():
		_materials = _make_materials()
	return _materials.get(surface_name, _materials["GateStone"])


## A flat unit disc facing +z, UV 0..1, with rings close enough for the waves to bend.
static func disc() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: int = 48
	var spokes: int = 128
	for r: int in rings:
		for s: int in spokes:
			var pts: Array[Vector2] = []
			for corner: Vector2i in [
				Vector2i(r, s), Vector2i(r + 1, s), Vector2i(r + 1, s + 1), Vector2i(r, s + 1)
			]:
				var a: float = TAU * corner.y / spokes
				pts.append(Vector2(sin(a), cos(a)) * float(corner.x) / rings)
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(pts[k] * 0.5 + Vector2(0.5, 0.5))
				st.add_vertex(Vector3(pts[k].x, pts[k].y, 0))
	return st.commit()


## Adds [param count] iris blades round the hole to [param ring]; returns their pivots.
static func iris(ring: Node3D, count: int) -> Array[Node3D]:
	var blade: BoxMesh = BoxMesh.new()
	blade.size = Vector3(RingMesh.R_IN * 1.25, RingMesh.R_IN * 0.95, 0.05)
	var out: Array[Node3D] = []
	for i: int in count:
		var pivot: Node3D = Node3D.new()
		pivot.name = "IrisBlade%d" % i
		pivot.rotation.z = TAU * i / count
		var mesh: MeshInstance3D = MeshInstance3D.new()
		mesh.mesh = blade
		mesh.material_override = material_for("GateMetal")
		pivot.add_child(mesh)
		pivot.visible = false
		ring.add_child(pivot)
		out.append(pivot)
	return out


## Closes the iris [param blades] to [param amount] (0 open, 1 closed): each blade slides in
## from beyond the rim toward the centre.
static func set_iris(blades: Array[Node3D], amount: float) -> void:
	for i: int in blades.size():
		var pivot: Node3D = blades[i]
		pivot.set_meta(&"amount", amount)
		pivot.visible = amount > 0.0
		var mesh: Node3D = pivot.get_child(0) as Node3D
		var out: float = lerpf(RingMesh.R_IN * 1.6, RingMesh.R_IN * 0.45, amount)
		mesh.position = Vector3(0, out, 0.25 + 0.01 * i)
		mesh.rotation.z = lerpf(0.0, 0.35, amount)


## Whether the failure flash is on now for [param ring].
static func flash_on(ring: RingLayer) -> bool:
	return ring.is_flashing_failure() and int(Time.get_ticks_msec() / 100) % 2 == 0


## The whole Ring as one mesh ([method merged]), built once and shared: the Rings on other worlds.
static func shared() -> ArrayMesh:
	if _shared == null:
		_shared = merged()
	return _shared


## The whole Ring as one mesh (clamps locked, no cradle), one surface per material.
static func merged() -> ArrayMesh:
	var holder: Node3D = Node3D.new()
	body(holder)
	for lock: Node3D in locks(holder):
		set_lock(lock, 1.0, false)
	holder.get_node("GateCradle").free()
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var at: Transform3D = _relative(part, holder)
		for s: int in part.mesh.get_surface_count():
			var mat: Material = part.get_active_material(s)
			if not tools.has(mat):
				tools[mat] = SurfaceTool.new()
				tools[mat].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[mat].append_from(part.mesh, s, at)
	var out: ArrayMesh = ArrayMesh.new()
	for mat: Material in tools:
		tools[mat].commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	holder.free()
	return out


static func _relative(node: Node3D, root: Node3D) -> Transform3D:
	var at: Transform3D = node.transform
	var parent: Node = node.get_parent()
	while parent != root and parent is Node3D:
		at = (parent as Node3D).transform * at
		parent = parent.get_parent()
	return at


static func _model() -> Node:
	return (load(MODEL) as PackedScene).instantiate()


## A copy of the model's part [param part] named [param node_name], with the Ring's materials.
static func _copy(model: Node, part: String, node_name: String) -> MeshInstance3D:
	var source: MeshInstance3D = model.find_child(part, true, false) as MeshInstance3D
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = node_name
	if source == null:
		push_error("Ring model has no part %s" % part)
		return mesh
	mesh.mesh = source.mesh
	mesh.transform = source.transform
	for s: int in source.mesh.get_surface_count():
		var original: Material = source.mesh.surface_get_material(s)
		var key: String = original.resource_name if original != null else ""
		mesh.set_surface_override_material(s, material_for(key))
	if part == "LockLens":
		mesh.material_override = lamp_off
	return mesh


static func _glyph_defs() -> Array[GlyphDef]:
	var defs: Array[GlyphDef] = []
	for i: int in GateAddress.GLYPH_COUNT:
		defs.append(Registry.get_def(StringName(GlyphIcon.GLYPH_ID_FORMAT % i)) as GlyphDef)
	return defs


static func _make_materials() -> Dictionary[String, Material]:
	var metal: StandardMaterial3D = (
		preload("res://src/scenes/stations/materials/gunmetal.tres").duplicate()
		as StandardMaterial3D
	)
	metal.albedo_color = Color(0.2, 0.19, 0.17)
	metal.uv1_world_triplanar = false
	metal.uv1_scale = Vector3.ONE * 1.5
	var trim: StandardMaterial3D = StandardMaterial3D.new()
	trim.albedo_color = Color(0.56, 0.44, 0.27)
	trim.metallic = 0.85
	trim.roughness = 0.38
	var glyph: StandardMaterial3D = trim.duplicate() as StandardMaterial3D
	glyph.albedo_color = Color(0.78, 0.68, 0.5)
	glyph.roughness = 0.3
	glyph.emission_enabled = true
	glyph.emission = Color(0.9, 0.62, 0.3)
	glyph.emission_energy_multiplier = 0.12
	return {
		"GateStone": _stone(),
		"GateMetal": metal,
		"GateTrim": trim,
		"GateGlyph": glyph,
		"GateLens": lamp_off,
	}


## Weathered stone: a soft noise (low contrast) over a warm grey, mapped in the Ring's own space.
static func _stone() -> StandardMaterial3D:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.frequency = 0.06
	var shade: Gradient = Gradient.new()
	shade.set_color(0, Color(0.74, 0.74, 0.74))
	shade.set_color(1, Color.WHITE)
	var texture: NoiseTexture2D = NoiseTexture2D.new()
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = shade
	var stone: StandardMaterial3D = StandardMaterial3D.new()
	stone.albedo_color = Color(0.5, 0.48, 0.44)
	stone.albedo_texture = texture
	stone.metallic = 0.2
	stone.roughness = 0.72
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.5
	return stone


static func _lamp(on: bool) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.5, 0.08) if on else Color(0.16, 0.12, 0.07)
	m.roughness = 0.2
	if on:
		m.emission_enabled = true
		m.emission = Color(1.0, 0.45, 0.05)
		m.emission_energy_multiplier = 2.5
	return m
