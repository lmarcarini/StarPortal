class_name BaseMarkers3D
extends Node3D
## Arrow markers of the Base cut-away (M16-10): a lift or stairs on the shown level gets a small
## amber cone over its cells for each level it joins, pointing up (a level above) or down (a
## level below). A lift or stairs joins the levels that hold the same def at the same origin.
## Rebuilt on the same EventBus events as BaseShell3D.
## Design: docs/content/base-3d.md section 2

## Height of the arrow's centre above the floor, metres, and its size.
const HEIGHT_M: float = 4.2
const SIZE_M: Vector2 = Vector2(1.1, 1.5)
const COLOR: Color = Color(1.0, 0.62, 0.12)


## One arrow: where, and whether it points up.
class Arrow:
	var at: Vector3
	var up: bool

	func _init(place: Vector3, points_up: bool) -> void:
		at = place
		up = points_up


var _base: BaseState
var _defs: Dictionary = {}
var _level: int = 1
var _mesh: CylinderMesh = null


func _ready() -> void:
	for signal_ref: Signal in _events():
		signal_ref.connect(_on_changed)


func _exit_tree() -> void:
	for signal_ref: Signal in _events():
		if signal_ref.is_connected(_on_changed):
			signal_ref.disconnect(_on_changed)


## Shows the markers of level [param level] of [param base] ([param defs]: def id -> RoomDef).
func setup(base: BaseState, defs: Dictionary, level: int) -> void:
	_base = base
	_defs = defs
	show_level(level)


## Shows the markers of another level.
func show_level(level: int) -> void:
	_level = level
	rebuild()


## Removes the markers and draws them again from the base state.
func rebuild() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if _base == null:
		return
	for arrow: Arrow in arrows(_base, _level, _defs):
		_add_arrow(arrow.at, arrow.up)


## The arrows of level [param level]: one per level a lift or stairs there joins.
## Pure; also used by tests.
static func arrows(base: BaseState, level: int, defs: Dictionary) -> Array[Arrow]:
	var out: Array[Arrow] = []
	for room: RoomState in base.rooms:
		var def: RoomDef = defs.get(room.def_id)
		if room.level != level or def == null or not _is_link(room.def_id):
			continue
		var area: Rect2i = BaseRules.footprint(room, def)
		var centre: Vector2 = Vector2(area.position) + Vector2(area.size - Vector2i.ONE) * 0.5
		var at: Vector3 = Vector3(centre.x * BaseKit.CELL_M, HEIGHT_M, centre.y * BaseKit.CELL_M)
		for up: bool in [true, false]:
			if _joins(base, room, level + (-1 if up else 1)):
				out.append(Arrow.new(at + Vector3(0.0, 0.9 if up else -0.9, 0.0), up))
	return out


static func _is_link(def_id: StringName) -> bool:
	return def_id == StartingBase.LIFT_DEF or def_id == BaseRules.STAIRS_DEF


static func _joins(base: BaseState, room: RoomState, other_level: int) -> bool:
	for other: RoomState in base.rooms:
		if (
			other.level == other_level
			and other.def_id == room.def_id
			and other.origin == room.origin
			and not other.is_demolishing()
		):
			return true
	return false


func _add_arrow(at: Vector3, up: bool) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _arrow_mesh()
	node.position = at
	node.rotation.x = 0.0 if up else PI
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _arrow_mesh() -> Mesh:
	if _mesh == null:
		_mesh = CylinderMesh.new()
		_mesh.top_radius = 0.0
		_mesh.bottom_radius = SIZE_M.x * 0.5
		_mesh.height = SIZE_M.y
		_mesh.radial_segments = 4
		var material := StandardMaterial3D.new()
		material.albedo_color = COLOR
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mesh.material = material
	return _mesh


func _on_changed(_a: Variant = null, _b: Variant = null) -> void:
	if _base != null and is_inside_tree():
		rebuild()


func _events() -> Array[Signal]:
	return [
		EventBus.room_build_started,
		EventBus.room_built,
		EventBus.room_demolished,
		EventBus.level_dug,
		EventBus.game_loaded,
	]
