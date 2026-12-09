class_name BaseShell3D
extends Node3D
## The 3D shell of one level of the base (M16-09, M16-11): one MultiMeshInstance3D per piece
## (floors, bare floors, walls, corners, rock, site outline, door frames and slabs, hall furniture),
## filled from ShellRules and rebuilt on request. It rebuilds by itself, in the same frame, when the
## EventBus reports that a room was started, built, demolished or had its doors changed, a level was
## dug or a game loaded. The base state is held by reference, so rebuild() shows its current state.
## Design: docs/content/base-3d.md sections 2 and 3

## Every piece this node draws, in draw order.
const PIECES: Array[StringName] = [
	BaseKit.FLOOR,
	BaseKit.HALL_FLOOR,
	BaseKit.WALL,
	BaseKit.SHORT_WALL,
	BaseKit.WALL_CORNER_INNER,
	BaseKit.WALL_CORNER_OUTER,
	BaseKit.SHORT_CORNER_INNER,
	BaseKit.SHORT_CORNER_OUTER,
	ShellPlan.ROCK,
	ShellPlan.SITE_OUTLINE,
	ShellPlan.BARE_FLOOR,
	BaseKit.DOOR_FRAME,
	BaseKit.DOOR_FRAME_BLAST,
	ShellPlan.DOOR_SLAB,
	ShellPlan.CABLE_TRAY,
	ShellPlan.LIFT_POST,
	ShellPlan.LIFT_PLATFORM,
	ShellPlan.STAIR_LANDING,
	BaseKit.STAIRS,
]

var _kit: BaseKit = BaseKit.new()
var _base: BaseState
var _defs: Dictionary = {}
var _level: int = 1
var _quarter: int = 0
var _plan: ShellPlan = ShellPlan.new()
var _nodes: Dictionary[StringName, MultiMeshInstance3D] = {}


func _ready() -> void:
	_make_nodes()
	for signal_ref: Signal in _events():
		signal_ref.connect(_on_base_changed)


func _exit_tree() -> void:
	for signal_ref: Signal in _events():
		if signal_ref.is_connected(_on_base_changed):
			signal_ref.disconnect(_on_base_changed)


## Shows level [param level] of [param base]; [param defs] maps def id to RoomDef.
func setup(base: BaseState, defs: Dictionary, level: int = 1) -> void:
	_base = base
	_defs = defs
	_level = level
	rebuild()


## Shows another level.
func show_level(level: int) -> void:
	_level = level
	rebuild()


## Turns the cut-away to the camera quarter [param quarter] (0..3, see ShellRules.build()).
func set_quarter(quarter: int) -> void:
	_quarter = posmod(quarter, 4)
	rebuild()


## Rebuilds the level from the base state now.
func rebuild() -> void:
	_make_nodes()
	_plan = ShellPlan.new() if _base == null else _plan_now()
	for piece: StringName in PIECES:
		_fill(_nodes[piece], piece)


## The plan drawn last (the sites carry the progress for labels).
func plan() -> ShellPlan:
	return _plan


## The level shown.
func level() -> int:
	return _level


## The camera quarter the cut-away is set for.
func quarter() -> int:
	return _quarter


## The MultiMeshInstance3D of a piece (a name in PIECES), or null.
func node_of(piece: StringName) -> MultiMeshInstance3D:
	return _nodes.get(piece)


## Number of MultiMeshInstance3D nodes: one per piece type.
func multimesh_count() -> int:
	return _nodes.size()


## Draw calls the shell costs: one per surface of every piece that has instances.
func draw_calls() -> int:
	var total: int = 0
	for piece: StringName in _nodes:
		var multi: MultiMesh = _nodes[piece].multimesh
		if multi.instance_count > 0 and multi.mesh != null:
			total += multi.mesh.get_surface_count()
	return total


func _plan_now() -> ShellPlan:
	return ShellRules.build(_base, _level, _defs, _quarter)


func _on_base_changed(_a: Variant = null, _b: Variant = null) -> void:
	if _base != null and is_inside_tree():
		rebuild()


func _events() -> Array[Signal]:
	return [
		EventBus.room_build_started,
		EventBus.room_built,
		EventBus.room_demolished,
		EventBus.level_dug,
		EventBus.game_loaded,
		EventBus.room_doors_changed,
		EventBus.door_changed,
	]


func _make_nodes() -> void:
	if not _nodes.is_empty():
		return
	for piece: StringName in PIECES:
		var node := MultiMeshInstance3D.new()
		node.name = String(piece)
		node.multimesh = MultiMesh.new()
		node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		node.multimesh.mesh = _mesh_of(piece)
		node.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if (piece == ShellPlan.SITE_OUTLINE)
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		)
		add_child(node)
		_nodes[piece] = node


func _fill(node: MultiMeshInstance3D, piece: StringName) -> void:
	var transforms: Array[Transform3D] = _plan.of(piece)
	var multi: MultiMesh = node.multimesh
	multi.instance_count = 0
	multi.instance_count = transforms.size()
	for i: int in transforms.size():
		multi.set_instance_transform(i, transforms[i])


func _mesh_of(piece: StringName) -> Mesh:
	if piece == ShellPlan.ROCK:
		return ShellMeshes.rock()
	if piece == ShellPlan.SITE_OUTLINE:
		return ShellMeshes.outline()
	if ShellPlan.OWN_PIECES.has(piece):
		return ShellMeshes.of(piece)
	return _kit.mesh(piece)
