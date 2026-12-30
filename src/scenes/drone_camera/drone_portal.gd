class_name DronePortal
extends Node3D
## The open wormhole in the Ring of a Drone's set: the same water as in the base's Ring
## (horizon_water.gdshaderinc), already open and calm, and its blue light on what stands round
## it. The wormhole stays open for the whole flight, so every picture the Drone takes shows it.
## Sized for a Ring of the base's own size; the caller scales it. The water is still with
## reduced motion.
## Bible: docs/content/location-record.md section 4 (Step 3)

const _SHADER: String = "res://src/scenes/drone_camera/drone_portal.gdshader"
## The Ring's builder and the settings, reached when a portal is made or runs: this script loads
## before the autoloads in the photo tools (tools/horizon).
const _RING_BUILDER: String = "res://src/scenes/stations/ring/ring_3d_build.gd"
const _SETTINGS: NodePath = ^"/root/Settings"
const LIGHT_COLOUR: Color = Color(0.36, 0.66, 1.0)
## The light's strength in the dark and under a full sun, its reach (m), and how far in front of
## the water it hangs.
const LIGHT_ENERGY: float = 1.5
const LIGHT_IN_SUN: float = 0.25
const LIGHT_RANGE: float = 9.0
const LIGHT_AHEAD: float = 1.8
## The colour of the water to the thermal camera: as cold as deep water.
const _TINT: Color = Color(0.247, 0.663, 0.961)

var _material := ShaderMaterial.new()
var _time: float = 0.0


## A portal in the light of a sun of strength [param sun] (DroneSetSpec.sun_energy).
func _init(sun: float = 0.0) -> void:
	name = &"Portal"
	_material.shader = DroneAssets.shader(_SHADER)
	_material.set_shader_parameter(&"tint", _TINT)
	_material.set_shader_parameter(&"amount", 1.0)
	_material.set_shader_parameter(&"ripples", _no_ripples())
	var water := MeshInstance3D.new()
	water.name = &"Water"
	water.mesh = (load(_RING_BUILDER) as GDScript).call(&"disc")
	water.scale = Vector3.ONE * (RingMesh.R_IN + 0.02)
	water.material_override = _material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(water)
	var light := OmniLight3D.new()
	light.name = &"Light"
	light.light_color = LIGHT_COLOUR
	light.light_energy = lerpf(LIGHT_ENERGY, LIGHT_IN_SUN, clampf(sun, 0.0, 1.0))
	light.omni_range = LIGHT_RANGE
	light.position = Vector3(0, 0, LIGHT_AHEAD)
	light.set_meta(DroneThermal.UNSEEN, true)
	add_child(light)


## Moves the water on by [param seconds] (what _process does each frame).
func advance(seconds: float) -> void:
	_time += seconds
	_material.set_shader_parameter(&"time", _time)


## Seconds the water has moved.
func get_time() -> float:
	return _time


func _process(delta: float) -> void:
	var settings: Node = get_node_or_null(_SETTINGS)
	if settings == null or settings.call(&"get_bool", &"display", &"ambient_movement"):
		advance(delta)


## The shader's ripples with none running (z below 0).
static func _no_ripples() -> PackedVector4Array:
	var none := PackedVector4Array()
	none.resize(6)
	none.fill(Vector4(0, 0, -1, 0))
	return none
