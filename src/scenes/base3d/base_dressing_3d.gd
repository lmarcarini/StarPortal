class_name BaseDressing3D
extends Node3D
## The props of the built rooms of one level (M16-14): one MultiMeshInstance3D per prop piece,
## filled from each room's Dressing through DressingRules and rebuilt like BaseShell3D (on the
## EventBus base, power and artefact events, and on request). Rooms still being built, and room
## types without a dressing, get nothing. The glowing power props draw their lit variant in a
## running room (PowerRules.is_running). Also the way to ask where a room's people work
## (work_spots).
## Design: docs/content/base-3d.md section 3

var _kit: PropKit = PropKit.new()
var _base: BaseState
var _defs: Dictionary = {}
var _level: int = 1
var _artefacts: ArtefactsState
var _nodes: Dictionary[StringName, MultiMeshInstance3D] = {}


func _ready() -> void:
	for signal_ref: Signal in _events():
		signal_ref.connect(_on_base_changed)


func _exit_tree() -> void:
	for signal_ref: Signal in _events():
		if signal_ref.is_connected(_on_base_changed):
			signal_ref.disconnect(_on_base_changed)


## Shows the props of level [param level] of [param base]; [param defs] maps def id to RoomDef.
func setup(base: BaseState, defs: Dictionary, level: int = 1) -> void:
	_base = base
	_defs = defs
	_level = level
	rebuild()


## Shows the artefacts housed in rooms as crates on the dressing's slots (the held ones, up to
## the room's slots); rebuilt when artefacts arrive or move. Without it no crate is drawn.
func set_artefacts(artefacts: ArtefactsState) -> void:
	_artefacts = artefacts
	rebuild()


## Shows another level.
func show_level(level: int) -> void:
	_level = level
	rebuild()


## Rebuilds every prop from the base state now.
func rebuild() -> void:
	var plan: Dictionary[StringName, Array] = _plan()
	for piece: StringName in _nodes:
		if not plan.has(piece):
			_nodes[piece].multimesh.instance_count = 0
	for piece: StringName in plan:
		_fill(_node(piece), plan[piece])


## The work spots of [param room] in the world, as DressingRules.spots(): {"position": Vector3,
## "yaw": radians, "cell": Vector2i}. One per staff slot of its def; empty for a room that is
## not built or has no dressing.
func work_spots(room: RoomState) -> Array[Dictionary]:
	return DressingRules.spots(room, _def_of(room), Dressing.load_for(room.def_id))


## The rest spots of [param room] in the world (bunk edges, benches), as work_spots().
func rest_spots(room: RoomState) -> Array[Dictionary]:
	return DressingRules.rest_spots(room, _def_of(room), Dressing.load_for(room.def_id))


## The MultiMeshInstance3D of a prop piece, or null when none was ever drawn.
func node_of(piece: StringName) -> MultiMeshInstance3D:
	return _nodes.get(piece)


## Instances drawn of [param piece].
func count(piece: StringName) -> int:
	return _nodes[piece].multimesh.instance_count if _nodes.has(piece) else 0


## Draw calls the props cost: one per surface of every piece that has instances.
func draw_calls() -> int:
	var total: int = 0
	for piece: StringName in _nodes:
		var multi: MultiMesh = _nodes[piece].multimesh
		if multi.instance_count > 0 and multi.mesh != null:
			total += multi.mesh.get_surface_count()
	return total


func _plan() -> Dictionary[StringName, Array]:
	var out: Dictionary[StringName, Array] = {}
	if _base == null or not ShellRules.is_shown(_base, _level):
		return out
	for room: RoomState in BaseRules.rooms_on_level(_base, _level):
		var placed: Dictionary[StringName, Array] = DressingRules.place(
			room,
			_def_of(room),
			Dressing.load_for(room.def_id),
			DressingRules.held(_artefacts, room, _def_of(room))
		)
		var running: bool = PowerRules.is_running(room, _def_of(room))
		for piece: StringName in placed:
			var key: StringName = piece
			if running and PropGenPower.glows(piece):
				key = PropGenPower.lit(piece)
			if not out.has(key):
				out[key] = []
			out[key].append_array(placed[piece])
	return out


func _def_of(room: RoomState) -> RoomDef:
	var def: Variant = _defs.get(room.def_id)
	if def is RoomDef:
		return def
	return null


func _node(piece: StringName) -> MultiMeshInstance3D:
	if _nodes.has(piece):
		return _nodes[piece]
	var node := MultiMeshInstance3D.new()
	node.name = String(piece)
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = _kit.mesh(piece)
	add_child(node)
	_nodes[piece] = node
	return node


func _fill(node: MultiMeshInstance3D, transforms: Array) -> void:
	var multi: MultiMesh = node.multimesh
	multi.instance_count = 0
	multi.instance_count = transforms.size()
	for i: int in transforms.size():
		var xf: Transform3D = transforms[i]
		multi.set_instance_transform(i, xf)


func _on_base_changed(_a: Variant = null, _b: Variant = null) -> void:
	if _base != null and is_inside_tree():
		rebuild()


func _events() -> Array[Signal]:
	return [
		EventBus.room_build_started,
		EventBus.room_built,
		EventBus.room_demolished,
		EventBus.level_dug,
		EventBus.power_allocation_changed,
		EventBus.artefact_arrived,
		EventBus.artefact_moved,
		EventBus.game_loaded,
	]
