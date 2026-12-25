class_name RoomFloors3D
extends Node3D
## The floors of one level's rooms, each kind with its own pattern, colours and light
## ([RoomFinish]), and that light on the walls behind. A room that is off is dark, so a glance
## tells what runs. Halls keep the kit's grating. Lies just over the shell's floor tiles and is
## rebuilt only when a room, its power or the level changes.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

const FLOOR: Shader = preload("res://src/scenes/base3d/room_floor.gdshader")
const WASH: Shader = preload("res://src/scenes/base3d/wall_wash.gdshader")
## Height over the floor tiles, and of the light on the walls, metres.
const LIFT: float = 0.012
const WASH_M: float = 1.5
## How far the light on a wall stands in from the cell's edge, metres.
const WASH_IN: float = 0.24

var _base: BaseState = null
var _defs: Dictionary = {}
var _level: int = 1
var _signature: int = 0


## Shows the floors of level [param level] of [param base]; [param defs] maps def id to RoomDef.
func setup(base: BaseState, defs: Dictionary, level: int) -> void:
	_base = base
	_defs = defs
	_level = level
	refresh()


## Shows another level.
func show_level(level: int) -> void:
	_level = level
	refresh()


func _process(_delta: float) -> void:
	refresh()


## Rebuilds the floors when something about them changed.
func refresh() -> void:
	if _base == null:
		return
	var rooms: Array[RoomState] = floored(_base, _defs, _level)
	var parts: Array = [_level, _base.get_instance_id()]
	for room: RoomState in rooms:
		var def: RoomDef = _defs[room.def_id]
		parts.append_array([room.id, room.origin, room.rotated, PowerRules.is_running(room, def)])
	if hash(parts) == _signature:
		return
	_signature = hash(parts)
	for child: Node in get_children():
		child.queue_free()
	for room: RoomState in rooms:
		var def: RoomDef = _defs[room.def_id]
		_add_room(room, def)


## The rooms of level [param level] that have a floor of their own: built, and not halls.
static func floored(base: BaseState, defs: Dictionary, level: int) -> Array[RoomState]:
	return BaseRules.rooms_on_level(base, level).filter(
		func(room: RoomState) -> bool:
			return (
				room.is_built() and defs.has(room.def_id) and not BasePaths.HALLS.has(room.def_id)
			)
	)


func _add_room(room: RoomState, def: RoomDef) -> void:
	var cells: Rect2i = BaseRules.footprint(room, def)
	var size_m: Vector2 = Vector2(cells.size) * BaseKit.CELL_M
	var middle: Vector2 = Vector2(cells.position) + Vector2(cells.size - Vector2i.ONE) * 0.5
	var finish: RoomFinish = RoomFinish.of(room.def_id)
	var power: float = 1.0 if PowerRules.is_running(room, def) else 0.0
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size_m
	plane.material = _floor_material(finish, size_m, power)
	var ground: MeshInstance3D = _piece(plane)
	ground.position = Vector3(middle.x, 0.0, middle.y) * BaseKit.CELL_M + Vector3.UP * LIFT
	add_child(ground)
	if power > 0.0:
		_add_wash(ground, size_m, finish.light)


func _floor_material(finish: RoomFinish, size_m: Vector2, power: float) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = FLOOR
	material.set_shader_parameter(&"tint_a", finish.first)
	material.set_shader_parameter(&"tint_b", finish.second)
	material.set_shader_parameter(&"light", finish.light)
	material.set_shader_parameter(&"room_m", size_m)
	material.set_shader_parameter(&"pattern", finish.pattern)
	material.set_shader_parameter(&"power", power)
	return material


## The light on the four walls, each sheet facing into the room: only those on the far walls
## face the camera.
func _add_wash(ground: Node3D, size_m: Vector2, light: Color) -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = WASH
	material.set_shader_parameter(&"light", light)
	for side: int in 4:
		var along: float = size_m.x if side % 2 == 0 else size_m.y
		var away: float = size_m.y if side % 2 == 0 else size_m.x
		var sheet: QuadMesh = QuadMesh.new()
		sheet.size = Vector2(along - WASH_IN * 2.0, WASH_M)
		sheet.material = material
		var node: MeshInstance3D = _piece(sheet)
		var yaw: Basis = Basis(Vector3.UP, PI * 0.5 * side)
		node.basis = yaw
		node.position = yaw * Vector3(0, WASH_M * 0.5, WASH_IN - away * 0.5)
		ground.add_child(node)


static func _piece(mesh: Mesh) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
