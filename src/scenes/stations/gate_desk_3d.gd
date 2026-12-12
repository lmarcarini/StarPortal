class_name GateDesk3D
extends Node3D
## The Drone's launch pad in the Gate hall (diegetic portal controls): a steel column right of
## the ramp, near the camera, topped by a round pad with a hazard ring, its own lamp and a
## stencil, and the Drone sitting on it: a white quadcopter with four ducted rotors that tick
## over while it waits, a camera pod under its nose, skids and a status light. The portal view
## projects the pad's marker (PARTS) to place its click spot and sets its lamp (set_lamp); the
## Drone shows while it is docked (set_docked). Built in code; not in the hall's light bake.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The Drone pad)

## Part markers, as the view's spots know them.
const PARTS: Array[StringName] = [&"desk_cradle"]
## Where the pad stands, and the height of its top.
const PAD_AT: Vector3 = Vector3(2.45, 0.0, 6.2)
const PAD_TOP: float = 1.3
## Rotor turns per second while idle.
const IDLE_TURNS: float = 0.35
## Blinks per second of a blinking lamp.
const BLINK_HZ: float = 1.6
## The lamp of a part that is off.
const DARK: Color = Color(0.08, 0.08, 0.08)

const GUNMETAL: Material = preload("res://src/scenes/stations/materials/gunmetal.tres")
const HAZARD: Material = preload("res://src/scenes/stations/materials/hazard.tres")

var _lamps: Dictionary[StringName, StandardMaterial3D] = {}
var _colours: Dictionary[StringName, Color] = {}
var _blinks: Dictionary[StringName, bool] = {}
var _drone: Node3D = null
var _rotors: Array[Node3D] = []
var _time: float = 0.0
var _paint: StandardMaterial3D = _material(Color("#b4b1a6"), 0.55, 0.2)
var _dark: StandardMaterial3D = _material(Color("#2a2d30"), 0.6, 0.4)
var _accent: StandardMaterial3D = _material(Color("#e0782a"), 0.5, 0.0)


func _init() -> void:
	name = "GateDesk"


func _ready() -> void:
	var pad := Node3D.new()
	pad.position = PAD_AT
	add_child(pad)
	_build_stand(pad)
	_drone = Node3D.new()
	_drone.position = Vector3(0, PAD_TOP + 0.24, 0)
	pad.add_child(_drone)
	_build_drone(_drone)
	var marker := Marker3D.new()
	marker.name = "desk_cradle"
	marker.position = Vector3(0, PAD_TOP + 0.25, 0)
	marker.set_meta(&"radius", 0.95)
	pad.add_child(marker)


## Lights part [param part]'s lamp in [param colour] (DARK for off), blinking when [param blink].
func set_lamp(part: StringName, colour: Color, blink: bool = false) -> void:
	_colours[part] = colour
	_blinks[part] = blink
	_paint_lamp(part)


## The colour part [param part]'s lamp was last set to.
func get_lamp(part: StringName) -> Color:
	return _colours.get(part, DARK)


## Shows the Drone on its pad ([param docked]) or the pad empty (the Drone is out).
func set_docked(docked: bool) -> void:
	if _drone != null:
		_drone.visible = docked


## True while the Drone sits on its pad.
func is_docked() -> bool:
	return _drone != null and _drone.visible


func _process(delta: float) -> void:
	_time += delta
	for rotor: Node3D in _rotors:
		rotor.rotation.y += TAU * IDLE_TURNS * delta
	for part: StringName in _blinks:
		if _blinks[part]:
			_paint_lamp(part)


func _paint_lamp(part: StringName) -> void:
	var lamp: StandardMaterial3D = _lamps.get(part)
	if lamp == null:
		return
	var colour: Color = _colours.get(part, DARK)
	var on: bool = not _blinks.get(part, false) or fmod(_time * BLINK_HZ, 1.0) < 0.6
	lamp.albedo_color = colour if on else DARK
	lamp.emission = colour if on else Color.BLACK
	lamp.emission_enabled = on and colour != DARK


func _build_stand(pad: Node3D) -> void:
	_cylinder(pad, Vector3(0.62, 0.08, 0.62), Vector3(0, 0.04, 0), GUNMETAL)
	_cylinder(pad, Vector3(0.22, PAD_TOP - 0.1, 0.22), Vector3(0, PAD_TOP * 0.5, 0), GUNMETAL)
	_cylinder(pad, Vector3(1.0, 0.1, 1.0), Vector3(0, PAD_TOP, 0), _dark)
	_cylinder(pad, Vector3(1.04, 0.06, 1.04), Vector3(0, PAD_TOP - 0.04, 0), HAZARD)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.7
	ring.outer_radius = 0.78
	_mesh(pad, ring, Vector3(0, PAD_TOP + 0.05, 0), _accent).scale = Vector3(1, 0.25, 1)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = DARK
	lamp.emission_energy_multiplier = 3.0
	_lamps[&"desk_cradle"] = lamp
	var bulb := SphereMesh.new()
	bulb.radius = 0.07
	bulb.height = 0.14
	_mesh(pad, bulb, Vector3(-0.72, PAD_TOP + 0.08, 0.72), lamp)
	var label := Label3D.new()
	label.text = "DRONE  ·  LAUNCH"
	label.font = RefText.LABEL
	label.font_size = 64
	label.pixel_size = 0.004
	label.modulate = RefPaint.HAZARD_YELLOW
	label.outline_size = 0
	label.position = Vector3(0, PAD_TOP * 0.62, 0.23)
	pad.add_child(label)
	var light := OmniLight3D.new()
	light.position = Vector3(0.4, PAD_TOP + 1.4, 0.9)
	light.light_color = Color(1.0, 0.9, 0.75)
	light.light_energy = 0.7
	light.omni_range = 3.2
	pad.add_child(light)


func _build_drone(drone: Node3D) -> void:
	var body := CapsuleMesh.new()
	body.radius = 0.2
	body.height = 0.78
	var hull: MeshInstance3D = _mesh(drone, body, Vector3.ZERO, _paint)
	hull.rotation.z = PI * 0.5
	hull.scale = Vector3(1, 1, 0.85)
	_box(drone, Vector3(0.5, 0.02, 0.12), Vector3(0, 0.19, 0), HAZARD)
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		_build_arm(drone, Vector3(corner.x * 0.55, 0.02, corner.y * 0.42))
	var pod := SphereMesh.new()
	pod.radius = 0.11
	pod.height = 0.22
	_mesh(drone, pod, Vector3(0.0, -0.13, 0.17), _dark)
	var lens := CylinderMesh.new()
	lens.top_radius = 0.05
	lens.bottom_radius = 0.05
	lens.height = 0.04
	_mesh(drone, lens, Vector3(0.0, -0.14, 0.27), _material(Color("#1a3550"), 0.1, 0.8)).rotation.x = (
		PI * 0.5
	)
	for side: float in [-0.18, 0.18]:
		_box(drone, Vector3(0.7, 0.03, 0.03), Vector3(0, -0.22, side), _dark)
		_box(drone, Vector3(0.03, 0.1, 0.03), Vector3(0.2, -0.17, side), _dark)
		_box(drone, Vector3(0.03, 0.1, 0.03), Vector3(-0.2, -0.17, side), _dark)
	var status := StandardMaterial3D.new()
	status.albedo_color = Color(0.4, 1.0, 0.5)
	status.emission_enabled = true
	status.emission = Color(0.4, 1.0, 0.5)
	status.emission_energy_multiplier = 3.0
	var dot := SphereMesh.new()
	dot.radius = 0.03
	dot.height = 0.06
	_mesh(drone, dot, Vector3(-0.3, 0.12, 0.0), status)


func _build_arm(drone: Node3D, end: Vector3) -> void:
	var arm: MeshInstance3D = _box(drone, Vector3(end.length(), 0.05, 0.07), end * 0.5, _paint)
	arm.rotation.y = -atan2(end.z, end.x)
	var duct := TorusMesh.new()
	duct.inner_radius = 0.21
	duct.outer_radius = 0.27
	_mesh(drone, duct, end, _dark).scale = Vector3(1, 1.6, 1)
	var rotor := Node3D.new()
	rotor.position = end + Vector3(0, 0.02, 0)
	drone.add_child(rotor)
	_box(rotor, Vector3(0.4, 0.01, 0.05), Vector3.ZERO, _dark)
	_box(rotor, Vector3(0.05, 0.01, 0.4), Vector3.ZERO, _dark)
	_cylinder(rotor, Vector3(0.04, 0.05, 0.04), Vector3.ZERO, _accent)
	_rotors.append(rotor)


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, at, material)


func _cylinder(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = size.x
	mesh.bottom_radius = size.z
	mesh.height = size.y
	_mesh(parent, mesh, at, material)


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = material
	parent.add_child(node)
	return node


static func _material(colour: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = roughness
	material.metallic = metallic
	return material
