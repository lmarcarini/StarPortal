class_name GateDesk3D
extends Node3D
## The gate desk (diegetic portal controls, step 1): the instruments the portal view's keys
## became, fitted to the Gate hall's two side consoles. On the left console, from the wall to
## the ramp: the radio (a handset over a speaker grille, a WORLD lamp and a TEAM lamp), the
## clipboard (the mission sheet) and the Close breaker (a red T-handle behind a hazard-striped
## flip cover). On the right console: the Drone's launch cradle, with the Drone sitting in it.
## Each part has a lamp, set by the portal view (set_lamp), and a marker (PARTS, with a radius)
## that the view projects to place its click spots. Built in code from boxes and cylinders; not
## in the hall's light bake, so it is lit as a moving object.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The gate desk)

## Part markers, as the view's spots know them.
const PARTS: Array[StringName] = [
	&"desk_radio", &"desk_radio_team", &"desk_clipboard", &"desk_breaker", &"desk_cradle"
]
## Top of the side consoles, and the centre of each console's depth.
const TOP: float = 1.9
const MID_Z: float = 1.6
## The consoles' centres across the hall.
const LEFT_X: float = -4.65
const RIGHT_X: float = 4.65
## Blinks per second of a blinking lamp.
const BLINK_HZ: float = 1.6
## How much larger than life the instruments are built, so they read from the camera.
const SCALE: float = 1.35
## The lamp of a part that is off.
const DARK: Color = Color(0.08, 0.08, 0.08)

const GUNMETAL: Material = preload("res://src/scenes/stations/materials/gunmetal.tres")
const CABINET: Material = preload("res://src/scenes/stations/materials/cabinet.tres")
const HAZARD: Material = preload("res://src/scenes/stations/materials/hazard.tres")
const SEAM: Material = preload("res://src/scenes/stations/materials/seam.tres")

var _lamps: Dictionary[StringName, StandardMaterial3D] = {}
var _colours: Dictionary[StringName, Color] = {}
var _blinks: Dictionary[StringName, bool] = {}
var _drone: Node3D = null
var _cover: Node3D = null
var _time: float = 0.0
## Where the part being built goes (a pivot at the part's place, at SCALE).
var _into: Node3D = self


func _init() -> void:
	name = "GateDesk"


func _ready() -> void:
	_build_radio(_pivot(Vector3(LEFT_X - 0.85, TOP, MID_Z)))
	_build_clipboard(_pivot(Vector3(LEFT_X + 0.2, TOP, MID_Z)))
	_build_breaker(_pivot(Vector3(LEFT_X + 1.05, TOP, MID_Z)))
	_build_cradle(_pivot(Vector3(RIGHT_X, TOP, MID_Z)))


## Lights part [param part]'s lamp in [param colour] (DARK for off), blinking when [param blink].
func set_lamp(part: StringName, colour: Color, blink: bool = false) -> void:
	_colours[part] = colour
	_blinks[part] = blink
	_paint(part)


## The colour part [param part]'s lamp was last set to.
func get_lamp(part: StringName) -> Color:
	return _colours.get(part, DARK)


## Shows the Drone in its cradle ([param docked]) or the cradle empty (the Drone is out).
func set_docked(docked: bool) -> void:
	if _drone != null:
		_drone.visible = docked


## True while the Drone sits in its cradle.
func is_docked() -> bool:
	return _drone != null and _drone.visible


## Opens or closes the breaker's flip cover.
func set_cover_open(open: bool) -> void:
	if _cover != null:
		_cover.rotation.x = deg_to_rad(80.0) if open else 0.0


## True while the breaker's flip cover is up.
func is_cover_open() -> bool:
	return _cover != null and _cover.rotation.x > 0.1


func _process(delta: float) -> void:
	_time += delta
	for part: StringName in _blinks:
		if _blinks[part]:
			_paint(part)


func _paint(part: StringName) -> void:
	var lamp: StandardMaterial3D = _lamps.get(part)
	if lamp == null:
		return
	var colour: Color = _colours.get(part, DARK)
	var on: bool = not _blinks.get(part, false) or fmod(_time * BLINK_HZ, 1.0) < 0.6
	lamp.albedo_color = colour if on else DARK
	lamp.emission = colour if on else Color.BLACK
	lamp.emission_enabled = on and colour != DARK


func _build_radio(at: Vector3) -> void:
	_box(Vector3(0.95, 0.5, 0.55), at + Vector3(0, 0.25, 0), GUNMETAL)
	_box(Vector3(0.5, 0.3, 0.02), at + Vector3(-0.15, 0.25, 0.285), SEAM)
	_box(Vector3(0.7, 0.08, 0.16), at + Vector3(-0.05, 0.56, 0.05), CABINET)
	_box(Vector3(0.12, 0.14, 0.14), at + Vector3(-0.38, 0.54, 0.05), CABINET)
	_box(Vector3(0.12, 0.14, 0.14), at + Vector3(0.28, 0.54, 0.05), CABINET)
	_box(Vector3(0.06, 0.12, 0.05), at + Vector3(0.3, 0.12, 0.3), CABINET)
	_lamp(&"desk_radio", at + Vector3(0.3, 0.38, 0.29))
	_lamp(&"desk_radio_team", at + Vector3(0.3, 0.24, 0.29))
	_marker(&"desk_radio", at + Vector3(-0.12, 0.3, 0.2), 0.42)
	_marker(&"desk_radio_team", at + Vector3(0.33, 0.3, 0.2), 0.22)


func _build_clipboard(at: Vector3) -> void:
	var board := Node3D.new()
	board.position = at + Vector3(0, 0.22, 0.05)
	board.rotation.x = deg_to_rad(55.0)
	_into.add_child(board)
	_box(Vector3(0.6, 0.04, 0.75), Vector3.ZERO, CABINET, board)
	_box(Vector3(0.5, 0.01, 0.62), Vector3(0, 0.025, 0.03), _flat(Color(0.86, 0.82, 0.7)), board)
	_box(Vector3(0.24, 0.05, 0.08), Vector3(0, 0.05, -0.33), GUNMETAL, board)
	_box(Vector3(0.6, 0.22, 0.3), at + Vector3(0, 0.11, -0.12), GUNMETAL)
	_lamp(&"desk_clipboard", at + Vector3(0.22, 0.24, -0.2))
	_marker(&"desk_clipboard", at + Vector3(0, 0.25, 0.1), 0.4)


func _build_breaker(at: Vector3) -> void:
	_box(Vector3(0.6, 0.35, 0.5), at + Vector3(0, 0.175, 0), GUNMETAL)
	_box(Vector3(0.08, 0.4, 0.08), at + Vector3(0, 0.55, -0.05), CABINET)
	_box(Vector3(0.5, 0.09, 0.09), at + Vector3(0, 0.76, -0.05), _flat(Color(0.7, 0.1, 0.08)))
	_cover = Node3D.new()
	_cover.position = at + Vector3(0, 0.35, 0.26)
	_into.add_child(_cover)
	_box(Vector3(0.6, 0.5, 0.03), Vector3(0, 0.25, 0), HAZARD, _cover)
	_lamp(&"desk_breaker", at + Vector3(0.22, 0.1, 0.26))
	_marker(&"desk_breaker", at + Vector3(0, 0.45, 0.1), 0.42)


func _build_cradle(at: Vector3) -> void:
	_box(Vector3(1.1, 0.1, 0.8), at + Vector3(0, 0.05, 0), GUNMETAL)
	for side: float in [-0.5, 0.5]:
		_box(Vector3(0.06, 0.2, 0.7), at + Vector3(side, 0.15, 0), CABINET)
	_drone = Node3D.new()
	_drone.position = at + Vector3(0, 0.26, 0)
	_into.add_child(_drone)
	_cylinder(Vector2(0.3, 0.14), Vector3.ZERO, CABINET, _drone)
	for angle: float in [45.0, 135.0]:
		var arm: MeshInstance3D = _box(Vector3(0.95, 0.04, 0.06), Vector3.ZERO, GUNMETAL, _drone)
		arm.rotation.y = deg_to_rad(angle)
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		_cylinder(Vector2(0.13, 0.02), Vector3(corner.x, 0.12, corner.y) * 0.33, SEAM, _drone)
	_lamp(&"desk_cradle", at + Vector3(-0.42, 0.06, 0.41))
	_marker(&"desk_cradle", at + Vector3(0, 0.25, 0.1), 0.6)


func _box(size: Vector3, at: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(mesh, at, material, parent)


func _cylinder(size: Vector2, at: Vector3, material: Material, parent: Node3D) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = size.x
	mesh.bottom_radius = size.x
	mesh.height = size.y
	_mesh(mesh, at, material, parent)


func _mesh(mesh: Mesh, at: Vector3, material: Material, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = material
	(parent if parent != null else _into).add_child(node)
	return node


func _lamp(part: StringName, at: Vector3) -> void:
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = DARK
	lamp.emission_energy_multiplier = 2.5
	_lamps[part] = lamp
	var mesh := SphereMesh.new()
	mesh.radius = 0.05
	mesh.height = 0.1
	_mesh(mesh, at, lamp, null)


func _marker(part: StringName, at: Vector3, radius: float) -> void:
	var marker := Marker3D.new()
	marker.name = String(part)
	marker.position = at
	marker.set_meta(&"radius", radius * SCALE)
	_into.add_child(marker)


## Starts a part at [param at]: its pieces are built around the origin of a pivot there.
func _pivot(at: Vector3) -> Vector3:
	_into = Node3D.new()
	_into.position = at
	_into.scale = Vector3.ONE * SCALE
	add_child(_into)
	return Vector3.ZERO


func _flat(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.8
	return material
