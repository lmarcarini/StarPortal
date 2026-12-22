class_name DroneModel3D
extends Node3D
## The Drone as a 3D model, on its station in the Gate hall (DroneStation3D) and in flight
## (DroneLaunch): a light grey quadcopter hull with a
## hazard stripe, four arms to ducted rotors that tick over while it waits, a camera pod under
## its nose, skids and a green status light. Built in code from primitives.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The drone station)

## Rotor turns per second while idle.
const IDLE_TURNS: float = 0.4
## The hull's paint.
const PAINT: Color = Color("#b9b6ac")

const HAZARD: Material = preload("res://src/scenes/stations/materials/hazard.tres")

## Rotor turns per second now (IDLE_TURNS on the pad; faster in flight).
var turns: float = IDLE_TURNS

var _rotors: Array[Node3D] = []
var _paint: StandardMaterial3D = _material(PAINT, 0.5, 0.25)
var _dark: StandardMaterial3D = _material(Color("#25282b"), 0.55, 0.5)
var _accent: StandardMaterial3D = _material(Color("#d0702a"), 0.5, 0.1)


func _ready() -> void:
	var body := CapsuleMesh.new()
	body.radius = 0.2
	body.height = 0.78
	var hull: MeshInstance3D = _mesh(self, body, Vector3.ZERO, _paint)
	hull.rotation.z = PI * 0.5
	hull.scale = Vector3(1, 1, 0.85)
	_box(self, Vector3(0.5, 0.02, 0.12), Vector3(0, 0.19, 0), HAZARD)
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		_arm(Vector3(corner.x * 0.55, 0.02, corner.y * 0.42))
	_pod()
	for side: float in [-0.18, 0.18]:
		_box(self, Vector3(0.7, 0.03, 0.03), Vector3(0, -0.22, side), _dark)
		_box(self, Vector3(0.03, 0.1, 0.03), Vector3(0.2, -0.17, side), _dark)
		_box(self, Vector3(0.03, 0.1, 0.03), Vector3(-0.2, -0.17, side), _dark)
	var status := _material(Color(0.4, 1.0, 0.5), 0.3, 0.0)
	status.emission_enabled = true
	status.emission = Color(0.4, 1.0, 0.5)
	status.emission_energy_multiplier = 3.0
	var dot := SphereMesh.new()
	dot.radius = 0.03
	dot.height = 0.06
	_mesh(self, dot, Vector3(-0.3, 0.12, 0.0), status)


## Darkens the hull to [param tone] (1 as painted) for a scene with a strong exposure.
func set_tone(tone: float) -> void:
	_paint.albedo_color = PAINT * Color(tone, tone, tone, 1.0)


func _process(delta: float) -> void:
	for rotor: Node3D in _rotors:
		rotor.rotation.y += TAU * turns * delta


func _arm(end: Vector3) -> void:
	var arm: MeshInstance3D = _box(self, Vector3(end.length(), 0.05, 0.07), end * 0.5, _paint)
	arm.rotation.y = -atan2(end.z, end.x)
	var duct := TorusMesh.new()
	duct.inner_radius = 0.21
	duct.outer_radius = 0.27
	_mesh(self, duct, end, _dark).scale = Vector3(1, 1.6, 1)
	var rotor := Node3D.new()
	rotor.position = end + Vector3(0, 0.02, 0)
	add_child(rotor)
	_box(rotor, Vector3(0.4, 0.01, 0.05), Vector3.ZERO, _dark)
	_box(rotor, Vector3(0.05, 0.01, 0.4), Vector3.ZERO, _dark)
	var hub := CylinderMesh.new()
	hub.top_radius = 0.04
	hub.bottom_radius = 0.04
	hub.height = 0.05
	_mesh(rotor, hub, Vector3.ZERO, _accent)
	_rotors.append(rotor)


func _pod() -> void:
	var pod := SphereMesh.new()
	pod.radius = 0.11
	pod.height = 0.22
	_mesh(self, pod, Vector3(0.0, -0.13, 0.17), _dark)
	var lens := CylinderMesh.new()
	lens.top_radius = 0.05
	lens.bottom_radius = 0.05
	lens.height = 0.04
	var glass: StandardMaterial3D = _material(Color("#1a3550"), 0.1, 0.8)
	_mesh(self, lens, Vector3(0.0, -0.14, 0.27), glass).rotation.x = PI * 0.5


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, at, material)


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
