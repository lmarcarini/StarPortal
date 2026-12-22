class_name DroneStation3D
extends Node3D
## The Drone's launch station in the Gate hall, right of the ramp: a pad on a steel pedestal with
## light bars, a charging arm and a technician's desk (the Blender model [constant MODEL], made by
## tools/gate/build_drone_station.py), and the Drone (DroneModel3D) resting on the pad. It is seen
## only once the Gate Room's Drone bay is built. Its lights are blue while the Drone rests on the
## pad, blink amber while it is away and go dark when there is no Drone to fly. Reads the
## simulation's state only.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The drone station)

## What the station shows: nothing (the bay is not built), the Drone on the pad, the Drone away,
## or no Drone (lost and being rebuilt).
enum Status { UNBUILT, DOCKED, AWAY, EMPTY }

## The station's model.
const MODEL: String = "res://art/3d/gate/drone_station.glb"
## The hall's materials by the model's surface names (StationGlow follows the status).
const MATERIALS: Dictionary[String, Material] = {
	"StationMetal": preload("res://src/scenes/stations/materials/gunmetal.tres"),
	"StationDeck": preload("res://src/scenes/stations/materials/tread.tres"),
	"StationRail": preload("res://src/scenes/stations/materials/rail.tres"),
	"StationHazard": preload("res://src/scenes/stations/drone_station/station_hazard.tres"),
	"StationPanel": preload("res://src/scenes/stations/drone_station/station_panel.tres"),
	"StationScreen": preload("res://src/scenes/stations/drone_station/station_screen.tres"),
	"StationReadout": preload("res://src/scenes/stations/drone_station/station_readout.tres"),
}
## Light colours, and the blinks per second while the Drone is away.
const BLUE: Color = Color(0.35, 0.7, 1.0)
const AMBER: Color = Color(1.0, 0.62, 0.15)
const BLINK_HZ: float = 1.6
## The lights' glow, and the reach (metres) and energy of the light they throw on the pad.
const GLOW: float = 0.9
const LAMP_RANGE: float = 3.2
const LAMP_ENERGY: float = 0.2
## How dark the Drone's hull is under the hall's exposure (DroneModel3D.set_tone).
const DRONE_TONE: float = 0.5

var _status: Status = Status.UNBUILT
var _time: float = 0.0
var _drone: DroneModel3D = DroneModel3D.new()
var _lamp: OmniLight3D = OmniLight3D.new()
var _glow: StandardMaterial3D = StandardMaterial3D.new()
## The Gate station's view, or null (untyped so the hall loads without the UI scripts).
var _view: Node = null


func _init() -> void:
	var model: Node3D = (load(MODEL) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	_glow.albedo_color = Color(0.05, 0.06, 0.07)
	_glow.roughness = 0.3
	_glow.emission_enabled = true
	_dress(model)
	var pad: Node3D = model.find_child("DronePad", true, false) as Node3D
	_drone.name = "Drone"
	_drone.set_tone(DRONE_TONE)
	_drone.position = pad.position
	add_child(_drone)
	_lamp.name = "PadLamp"
	_lamp.position = pad.position + Vector3(0, 0.7, 0.5)
	_lamp.omni_range = LAMP_RANGE
	_lamp.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(_lamp)
	show_status(Status.UNBUILT)


func _ready() -> void:
	_view = get_viewport().get_parent()
	while _view != null and not _view.has_method(&"get_drone_screen"):
		_view = _view.get_parent()
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	_refresh()


## Shows [param status]: the station or not, the Drone on the pad or not, and the lights.
func show_status(status: Status) -> void:
	_status = status
	visible = status != Status.UNBUILT
	_drone.visible = status == Status.DOCKED
	var lit: bool = status == Status.DOCKED
	if status == Status.AWAY:
		lit = fmod(_time * BLINK_HZ, 1.0) < 0.6
	var colour: Color = AMBER if status == Status.AWAY else BLUE
	_glow.emission = colour
	_glow.emission_energy_multiplier = GLOW if lit else 0.04
	_lamp.light_color = colour
	_lamp.light_energy = LAMP_ENERGY if lit else 0.0


## What the station shows now.
func get_status() -> Status:
	return _status


## The Drone on the pad.
func get_drone() -> DroneModel3D:
	return _drone


## The status for [param state], with the Drone seen flying or not ([param away]).
static func status_of(state: GameState, away: bool) -> Status:
	if state == null or not DroneRules.has_bay(state):
		return Status.UNBUILT
	if away or state.probes.is_flight_out():
		return Status.AWAY
	return Status.DOCKED if state.probes.rack > 0 else Status.EMPTY


func _refresh() -> void:
	var screen: Object = _view.call(&"get_drone_screen") if _view != null else null
	var away: bool = screen != null and screen.call(&"is_away") == true
	show_status(status_of(_state(), away))


## Autoloads are looked up by path: the content validator loads the hall without them.
func _state() -> GameState:
	var clock: Node = get_node_or_null(^"/root/SimClock")
	var simulation: Object = clock.get(&"simulation") if clock != null else null
	var state: Object = simulation.get(&"state") if simulation != null else null
	return state as GameState


## Gives every surface of [param model] the hall's material for its name.
func _dress(model: Node) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		for s: int in part.mesh.get_surface_count():
			var original: Material = part.mesh.surface_get_material(s)
			var key: String = original.resource_name if original != null else ""
			part.set_surface_override_material(s, _material_for(key))


func _material_for(key: String) -> Material:
	return _glow if key == "StationGlow" else MATERIALS.get(key, MATERIALS["StationMetal"])
