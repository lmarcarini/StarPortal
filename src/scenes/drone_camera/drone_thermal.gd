class_name DroneThermal
extends RefCounted
## The Drone's thermal camera (research E16) on a built set: [method set_on] gives every surface
## a temperature and paints it as a grey of that heat under a black sky, and the feed shader's
## thermal palette turns heat into colour (navy, blue, cyan, green, yellow, orange, red, white).
## Scenery is cool and varies with its colour (dark surfaces hold heat, plants, water and ice
## stay cold) and with the sun on it; warm bodies (animals, guards and DroneHeatLayer's hidden
## props) glow from inside, houses less than bodies. Off gives the set its own look back; the
## hidden props show only while it is on.
## Bible: docs/content/location-record.md section 4 (Step 3, upgrades)

## Meta set on the node of a warm prop: its heat, 0 to 1 (its meshes glow at that heat).
const WARM: StringName = &"drone_warm"
## Meta set on the node of a hidden heat prop (shown only while thermal is on).
const HIDDEN: StringName = &"drone_heat"
## Heat of the warm prop kinds; a living body is hottest.
const WARM_HEAT: Dictionary[StringName, float] = {
	&"animal": 0.95,
	&"guard": 1.0,
	DroneHeatLayer.ANIMAL: 0.95,
	DroneHeatLayer.PERSON: 1.0,
	DroneHeatLayer.HOUSE: 0.8,
	DroneMotionLayer.BIRDS: 0.8,
}
## Meta set on a node that heat does not show (dust, mist): hidden while thermal is on.
const UNSEEN: StringName = &"drone_unseen"
## Meta naming the mesh whose heat this one shares (the far ground is as warm as the set's).
const HEAT_LIKE: StringName = &"drone_heat_like"
## Meta that keeps the set's own environment, and a mesh's own material, while thermal is on.
const _DAY: StringName = &"drone_day_environment"
const _OWN: StringName = &"drone_own_material"
## Steps the scenery's heat is rounded to (one material each).
const _STEPS: int = 24
const _SKY: Color = Color(0.0, 0.0, 0.0)

static var _materials: Dictionary[String, StandardMaterial3D] = {}


## True when props of [param kind] show warm.
static func is_warm(kind: StringName) -> bool:
	return WARM_HEAT.has(kind)


## True when props of [param kind] show only while thermal is on.
static func is_hidden(kind: StringName) -> bool:
	return kind in [DroneHeatLayer.ANIMAL, DroneHeatLayer.PERSON, DroneHeatLayer.HOUSE]


## The heat of a warm prop of [param kind] (0 when it is not warm).
static func heat_of_kind(kind: StringName) -> float:
	return WARM_HEAT.get(kind, 0.0)


## The heat, 0 to 1, of scenery coloured [param colour]: cool overall; darker is warmer (it
## holds the sun's heat), green (plants) and blue or white (water, ice, snow) colder.
static func heat_of(colour: Color) -> float:
	var light: float = colour.get_luminance()
	var green: float = maxf(colour.g - maxf(colour.r, colour.b), 0.0)
	var blue: float = maxf(colour.b - colour.r, 0.0)
	return clampf(0.3 - 0.16 * light - 0.5 * green - 0.25 * blue, 0.05, 0.32)


## The node of hidden heat prop [param prop] (a DroneHeatLayer kind), or null for another kind.
## It starts hidden.
static func build_hidden(prop: DronePropSpec) -> Node3D:
	var node: Node3D = null
	match prop.kind:
		DroneHeatLayer.ANIMAL:
			node = DroneNatureMeshes.build(
				DronePropSpec.create(&"animal", Vector3.ZERO, prop.size, prop.color)
			)
		DroneHeatLayer.PERSON:
			node = SetKit.figure(&"scientist")
			node.scale = Vector3.ONE * (prop.size.y / 1.41)
		DroneHeatLayer.HOUSE:
			node = DroneModels.house(prop.size)
	if node != null:
		node.set_meta(HIDDEN, true)
		node.visible = false
	return node


## Turns the thermal look of the set under [param set_root] on or off.
static func set_on(set_root: Node, on: bool) -> void:
	if set_root == null:
		return
	_paint(set_root, on, 0.0)
	for child: Node in set_root.get_children():
		if child is WorldEnvironment:
			_set_environment(child as WorldEnvironment, on)


static func _paint(node: Node, on: bool, warm: float) -> void:
	if node is DroneTeam:
		(node as DroneTeam).set_thermal(on)
		return
	var own_heat: float = node.get_meta(WARM, 0.0)
	var heat: float = maxf(warm, own_heat)
	if node.has_meta(HIDDEN):
		(node as Node3D).visible = on
	if node.has_meta(UNSEEN):
		(node as Node3D).visible = not on
	if node is GeometryInstance3D and not node is GPUParticles3D and not node is CPUParticles3D:
		_paint_geometry(node as GeometryInstance3D, on, heat)
	for child: Node in node.get_children():
		_paint(child, on, heat)


static func _paint_geometry(geometry: GeometryInstance3D, on: bool, warm: float) -> void:
	if not on:
		if geometry.has_meta(_OWN):
			geometry.material_override = _own_material(geometry)
			geometry.remove_meta(_OWN)
		return
	if not geometry.has_meta(_OWN):
		geometry.set_meta(_OWN, [geometry.material_override])
	if warm > 0.0:
		geometry.material_override = _warm(warm)
		return
	geometry.material_override = _cold(heat_of(_colour_of(geometry)))


## The colour [param geometry] shows without thermal: its material's, or its vertices' average.
static func _colour_of(geometry: GeometryInstance3D) -> Color:
	var like: Variant = geometry.get_meta(HEAT_LIKE, null)
	if like is GeometryInstance3D:
		var same: GeometryInstance3D = like
		return _colour_of(same)
	var own: Material = _own_material(geometry)
	var mesh_node := geometry as MeshInstance3D
	var many := geometry as MultiMeshInstance3D
	if own == null and many != null:
		own = many.multimesh.mesh.surface_get_material(0)
	if own == null and mesh_node != null and mesh_node.mesh != null:
		own = mesh_node.get_active_material(0)
	if own is ShaderMaterial:
		var tint: Variant = (own as ShaderMaterial).get_shader_parameter(&"tint")
		if tint is Color:
			return tint
		if mesh_node != null and mesh_node.mesh != null:
			return _vertex_average(mesh_node.mesh)
	var base := own as BaseMaterial3D
	if base == null:
		return Color(0.5, 0.5, 0.5)
	if base.vertex_color_use_as_albedo and mesh_node != null and mesh_node.mesh != null:
		return _vertex_average(mesh_node.mesh)
	return base.albedo_color


static func _own_material(geometry: GeometryInstance3D) -> Material:
	var stored: Array = geometry.get_meta(_OWN, [null])
	return stored[0]


static func _vertex_average(mesh: Mesh) -> Color:
	var stored: Variant = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	if not stored is PackedColorArray:
		return Color(0.5, 0.5, 0.5)
	var colours: PackedColorArray = stored
	if colours.is_empty():
		return Color(0.5, 0.5, 0.5)
	var sum := Color(0, 0, 0, 0)
	for index: int in range(0, colours.size(), maxi(colours.size() / 256, 1)):
		sum += colours[index]
	return sum / sum.a


static func _set_environment(world: WorldEnvironment, on: bool) -> void:
	if not on:
		if world.has_meta(_DAY):
			var day: Variant = world.get_meta(_DAY)
			if day is Environment:
				world.environment = day
			world.remove_meta(_DAY)
		return
	if not world.has_meta(_DAY):
		world.set_meta(_DAY, world.environment)
	var night := Environment.new()
	night.background_mode = Environment.BG_COLOR
	night.background_color = _SKY
	night.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	night.ambient_light_color = Color.WHITE
	night.ambient_light_energy = 0.55
	night.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	night.fog_enabled = true
	night.fog_light_color = _SKY
	night.fog_density = 0.008
	world.environment = night


## Scenery of [param heat]: a grey of that heat, lit by the sun so its sunny side is warmer.
static func _cold(heat: float) -> StandardMaterial3D:
	var step: int = roundi(heat * _STEPS)
	var key: String = "cold_%d" % step
	if not _materials.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = Color.from_hsv(0.0, 0.0, float(step) / _STEPS)
		made.roughness = 1.0
		_materials[key] = made
	return _materials[key]


## A warm body of [param heat]: it glows from inside, a little hotter where the sun is on it.
static func _warm(heat: float) -> StandardMaterial3D:
	var key: String = "warm_%d" % roundi(heat * 100.0)
	if not _materials.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = Color(0.2, 0.2, 0.2)
		made.roughness = 1.0
		made.emission_enabled = true
		made.emission = Color.from_hsv(0.0, 0.0, heat * 0.86)
		made.disable_fog = true
		_materials[key] = made
	return _materials[key]
