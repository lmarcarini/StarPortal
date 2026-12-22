class_name HoverPallet
extends Node3D
## The metal hover pallet that carries an artefact through the base (owner, 2026-12-22): it rests
## on its feet under the artefact, and to move it lifts a little, glides along a path with the
## load on its deck, floating slightly, and settles again. The same pallet serves the Gate hall
## and the Base cut-away. The owner calls [method advance]; with ambient movement off a move is
## a jump. Presentation only.
## Bible: docs/content/m4-core-systems.md section 5 (The hover pallet)

const SCENE: PackedScene = preload("res://art/3d/artefacts/hover_pallet.glb")
## What stands on the deck for an artefact without a model of its own.
const CRATE: PackedScene = preload("res://art/3d/essentials/Prop_Crate.gltf")
## Height of the deck over the pallet's origin (DECK_TOP in build_hover_pallet.py), metres.
const DECK: float = 0.24
## How high it lifts, and how far it floats up and down there.
const LIFT: float = 0.26
const FLOAT: float = 0.035
## Seconds to lift or settle.
const LIFT_SECONDS: float = 1.1
## Metres a second at full glide, and how fast it gets there and brakes.
const SPEED: float = 1.5
const ACCEL: float = 0.9
## The lift pads' glow at rest and in the air, and the light they throw on the floor.
const GLOW_REST: float = 0.25
const GLOW_AIR: float = 5.0
const LIGHT_AIR: float = 1.4
const _GLOW_NAME: String = "PalletGlow"

## What stands on the deck.
var load_model: Node3D = null

var _body: Node3D = Node3D.new()
var _glow: StandardMaterial3D = null
var _light: OmniLight3D = OmniLight3D.new()
var _path: PackedVector3Array = PackedVector3Array()
var _length: float = 0.0
var _gone: float = 0.0
var _pace: float = 0.0
var _top_pace: float = SPEED
var _lift: float = 0.0
var _time: float = 0.0


func _init() -> void:
	add_child(_body)
	var pallet: Node3D = SCENE.instantiate() as Node3D
	_body.add_child(pallet)
	_find_glow(pallet)
	_light.light_color = Color(0.45, 0.85, 1.0)
	_light.omni_range = 1.7
	_light.position.y = 0.04
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_body.add_child(_light)
	_show_lift()


## Stands the model of [param def] on the deck (a crate when it has none).
func carry(def: ArtefactDef) -> void:
	if load_model != null:
		load_model.queue_free()
	var scene: PackedScene = CRATE if def == null or def.model == null else def.model
	load_model = scene.instantiate() as Node3D
	load_model.position.y = DECK
	_body.add_child(load_model)


## Rests it at [param at], at once.
func put(at: Vector3) -> void:
	_path = PackedVector3Array()
	_lift = 0.0
	position = at
	_show_lift()


## Glides along [param path] (positions of its parent), at most [param pace] metres a second.
func go(path: PackedVector3Array, pace: float = SPEED) -> void:
	if path.is_empty():
		return
	if path.size() == 1 or not Settings.get_bool(&"display", &"ambient_movement"):
		put(path[path.size() - 1])
		return
	_path = path
	_length = length_of(path)
	_gone = 0.0
	_pace = 0.0
	_top_pace = pace
	position = path[0]


## True from [method go] until it has settled at the end.
func is_moving() -> bool:
	return not _path.is_empty()


## How far it is lifted, 0 (on its feet) to 1.
func lift() -> float:
	return _lift


## Index of the last point of its path that it has reached; 0 when it rests.
func passed() -> int:
	var left: float = _gone + 0.001
	for i: int in range(1, _path.size()):
		left -= _path[i - 1].distance_to(_path[i])
		if left < 0.0:
			return i - 1
	return maxi(0, _path.size() - 1)


## Moves it on by [param delta] seconds.
func advance(delta: float) -> void:
	if not is_moving():
		return
	_time += delta
	var arrived: bool = _gone >= _length
	_lift = move_toward(_lift, 0.0 if arrived else 1.0, delta / LIFT_SECONDS)
	if _lift >= 1.0 and not arrived:
		var brake: float = sqrt(2.0 * ACCEL * maxf(0.0, _length - _gone)) + 0.05
		_pace = minf(minf(_pace + ACCEL * delta, _top_pace), brake)
		_gone = minf(_length, _gone + _pace * delta)
		position = FloorPaths3D.along(_path, _gone / maxf(_length, 0.001))
	if arrived and _lift <= 0.0:
		put(_path[_path.size() - 1])
		return
	_show_lift()


## The length of [param path], in metres.
static func length_of(path: PackedVector3Array) -> float:
	var total: float = 0.0
	for i: int in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	return total


func _show_lift() -> void:
	var eased: float = smoothstep(0.0, 1.0, _lift)
	_body.position.y = eased * (LIFT + FLOAT * sin(_time * 2.1))
	_body.rotation = Vector3(sin(_time * 1.3), 0.0, sin(_time * 1.7)) * 0.012 * eased
	_light.light_energy = LIGHT_AIR * eased
	_light.visible = eased > 0.0
	if _glow != null:
		_glow.emission_energy_multiplier = lerpf(GLOW_REST, GLOW_AIR, eased)


# Gives this pallet its own copy of the pads' material, so each one lights alone.
func _find_glow(pallet: Node3D) -> void:
	for node: Node in pallet.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		for i: int in part.mesh.get_surface_count():
			var found: StandardMaterial3D = part.mesh.surface_get_material(i) as StandardMaterial3D
			if found != null and found.resource_name == _GLOW_NAME:
				_glow = found.duplicate() as StandardMaterial3D
				part.set_surface_override_material(i, _glow)
