class_name DroneWarmUp
extends RefCounted
## A Drone picture that shows a bit of everything (every kind of weather, water, moving things and
## each kit model's materials), drawn once out of sight while the game loads so the first flight
## does not stop to prepare the graphics card. Its materials are kept for the rest of the run.
## Bible: docs/content/act1-locations.md section 6 (way 1)

## How far in front of the camera the extra props stand, and the gap between them (m).
const AHEAD: float = 9.0
const GAP: float = 1.2
## Size of an extra prop (m).
const PROP_SIZE: Vector3 = Vector3(0.8, 1.2, 0.8)
## Least fog: the engine prepares every material again for fog, and nearly every world has some.
const LEAST_FOG: float = 0.002

static var _materials: Dictionary[Material, bool] = {}


## True once a picture was kept in this run.
static func is_done() -> bool:
	return not _materials.is_empty()


## The set of [param scene]'s world with everything a set can have; null when it has no facts.
static func spec_of(scene: WorldScene) -> DroneSetSpec:
	var spec: DroneSetSpec = DroneSetBuilder.for_scene(scene)
	if spec == null:
		return null
	spec.fog_density = maxf(spec.fog_density, LEAST_FOG)
	spec.precip = DroneSetSpec.Precip.SNOW
	spec.precip_amount = 0.1
	spec.cloud_cover = maxf(spec.cloud_cover, 0.3)
	spec.shimmer = maxf(spec.shimmer, 0.1)
	spec.sky_body_size = maxf(spec.sky_body_size, 0.1)
	spec.sun_energy = maxf(spec.sun_energy, 0.5)
	if spec.water == null:
		spec.water = _water(spec)
	_add_movers(spec)
	_add_props(spec)
	return spec


## The picture of [param spec], to be drawn once when it enters the tree. Its materials are kept.
static func picture(spec: DroneSetSpec) -> SubViewport:
	var made: SubViewport = DroneCamera.framed(spec, "")
	DroneCamera.draw_once(made)
	keep(made)
	return made


## Keeps every material drawn under [param root].
static func keep(root: Node) -> void:
	for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
		_keep((node as GeometryInstance3D).material_override)
		if node is MeshInstance3D:
			var drawn := node as MeshInstance3D
			_keep_mesh(drawn.mesh)
			for surface: int in drawn.get_surface_override_material_count():
				_keep(drawn.get_surface_override_material(surface))
		elif node is MultiMeshInstance3D:
			_keep_mesh((node as MultiMeshInstance3D).multimesh.mesh)
		elif node is GPUParticles3D:
			_keep((node as GPUParticles3D).process_material)
			_keep_mesh((node as GPUParticles3D).draw_pass_1)


static func _keep_mesh(mesh: Mesh) -> void:
	if mesh == null:
		return
	for surface: int in mesh.get_surface_count():
		_keep(mesh.surface_get_material(surface))


static func _keep(material: Material) -> void:
	if material != null:
		_materials[material] = true


static func _water(spec: DroneSetSpec) -> DroneWaterBody:
	var look: Vector3 = DroneScatter.forward(spec)
	var water := DroneWaterBody.new()
	water.kind = DroneWaterBody.Kind.LAKE
	water.toward = atan2(look.z, look.x)
	water.level = spec.natural_height(look.x * water.shore, look.z * water.shore)
	return water


static func _add_movers(spec: DroneSetSpec) -> void:
	var at: Vector3 = DroneScatter.forward(spec) * 40.0
	for kind: StringName in [DroneMotionLayer.BIRDS, DroneMotionLayer.MIST]:
		var mover := DroneMoverSpec.new()
		mover.kind = kind
		mover.position = at + Vector3(0, 6, 0)
		mover.size = Vector2(1, 1) if kind == DroneMotionLayer.BIRDS else Vector2(20, 8)
		mover.count = 8
		spec.movers.append(mover)


## A row of every model a prop can wear by default, across the view.
static func _add_props(spec: DroneSetSpec) -> void:
	var kinds: Array[StringName] = []
	var models: Array[StringName] = []
	for kind: StringName in DroneModels.BY_KIND:
		for model: StringName in DroneModels.BY_KIND[kind]:
			kinds.append(kind)
			models.append(model)
	var ahead: Vector3 = (spec.camera_target - spec.camera_position).normalized()
	var side: Vector3 = ahead.cross(Vector3.UP).normalized()
	for index: int in models.size():
		var row: int = index % 9
		var at: Vector3 = spec.camera_position + ahead * (AHEAD + index / 9 * GAP)
		at += side * (row - 4) * GAP
		var prop: DronePropSpec = DronePropSpec.create(
			kinds[index], at, PROP_SIZE, spec.ground_color
		)
		prop.model = models[index]
		spec.props.append(prop)
