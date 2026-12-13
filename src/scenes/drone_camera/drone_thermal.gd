class_name DroneThermal
extends RefCounted
## The Drone's thermal camera (research E16) on a built set: [method set_on] paints every surface
## one cold grey under a dark sky and fog, and warm bodies (animals, guards and DroneHeatLayer's
## hidden props) flat white, which the feed shader's thermal palette turns dark blue and
## white-hot. Off gives the set its own look back. The hidden props show only while it is on.
## Bible: docs/content/location-record.md section 4 (Step 3, upgrades)

## Meta set on the node of a warm prop (its meshes paint warm).
const WARM: StringName = &"drone_warm"
## Meta set on the node of a hidden heat prop (shown only while thermal is on).
const HIDDEN: StringName = &"drone_heat"
## Meta that keeps the set's own environment while thermal is on.
const _DAY: StringName = &"drone_day_environment"
## Prop kinds that show warm.
const WARM_KINDS: Array[StringName] = [
	&"animal", &"guard", DroneHeatLayer.ANIMAL, DroneHeatLayer.PERSON, DroneHeatLayer.HOUSE
]
const _COLD: Color = Color(0.17, 0.17, 0.18)
const _SKY: Color = Color(0.015, 0.02, 0.04)

static var _cold_material: StandardMaterial3D = null
static var _warm_material: StandardMaterial3D = null


## True when props of [param kind] show warm.
static func is_warm(kind: StringName) -> bool:
	return WARM_KINDS.has(kind)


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
			node = DroneShapes.box(prop.size, Vector3(0, prop.size.y / 2.0, 0), prop.color)
	if node != null:
		node.set_meta(HIDDEN, true)
		node.visible = false
	return node


## Turns the thermal look of the set under [param set_root] on or off.
static func set_on(set_root: Node, on: bool) -> void:
	if set_root == null:
		return
	_paint(set_root, on, false)
	for child: Node in set_root.get_children():
		if child is WorldEnvironment:
			_set_environment(child as WorldEnvironment, on)


static func _paint(node: Node, on: bool, warm: bool) -> void:
	var is_hot: bool = warm or node.has_meta(WARM)
	if node.has_meta(HIDDEN):
		(node as Node3D).visible = on
	if node is GeometryInstance3D and not node is GPUParticles3D and not node is CPUParticles3D:
		var geometry := node as GeometryInstance3D
		geometry.material_override = null if not on else (_warm() if is_hot else _cold())
	for child: Node in node.get_children():
		_paint(child, on, is_hot)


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
	night.ambient_light_energy = 0.4
	night.fog_enabled = true
	night.fog_light_color = _SKY
	night.fog_density = 0.012
	world.environment = night


static func _cold() -> StandardMaterial3D:
	if _cold_material == null:
		_cold_material = StandardMaterial3D.new()
		_cold_material.albedo_color = _COLD
		_cold_material.roughness = 1.0
	return _cold_material


static func _warm() -> StandardMaterial3D:
	if _warm_material == null:
		_warm_material = StandardMaterial3D.new()
		_warm_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_warm_material.albedo_color = Color.WHITE
		_warm_material.disable_fog = true
	return _warm_material
