class_name PlanOverlay3D
extends Node3D
## What the plan draws on the 3D floor (M16-12), made from the same objects the 2D plan reads:
## the selected room's amber outline, the cell cursor, the placing ghost (a translucent green
## or red slab over its footprint; it turns with the room), the DOOR tool's edge, the POWER
## tint of each room (amber on, grey off; bright while its breaker is pointed at), the
## STAFF assign tint (green rooms take the person) and a marker where a security squad stands.
## Rebuilt only when what it shows changes.
## Design: docs/content/base-3d.md section 2

const SELECT: Color = Color(1.0, 0.72, 0.2)
const CURSOR: Color = Color(0.92, 0.9, 0.82)
const GOOD: Color = Color(0.5, 0.84, 0.54, 0.45)
const BAD: Color = Color(0.9, 0.33, 0.24, 0.45)
const AMBER_TINT: Color = Color(0.91, 0.64, 0.24, 0.4)
const GREY_TINT: Color = Color(0.45, 0.47, 0.46, 0.45)
## The room whose breaker is pointed at: its outline, and its floor.
const LIT: Color = Color(1.0, 0.95, 0.72)
const LIT_TINT: Color = Color(1.0, 0.93, 0.62, 0.75)
## How much darker the other rooms' tints get while one room is lit.
const LIT_DIM: float = 0.55
const SQUAD: Color = Color(0.9, 0.9, 0.78)
const DARK_TINT: Color = Color(0.03, 0.04, 0.03, 0.5)


## One shape: its kind (&"outline", &"slab", &"edge", &"marker"), the cells (an edge or a
## marker: the one cell), the colour and, for an edge, the side.
class Spec:
	var kind: StringName
	var cells: Rect2i
	var color: Color
	var side: int

	func _init(of: StringName, area: Rect2i, ink: Color, edge_side: int = 0) -> void:
		kind = of
		cells = area
		color = ink
		side = edge_side

	func same(other: Spec) -> bool:
		return (
			kind == other.kind
			and cells == other.cells
			and color == other.color
			and side == other.side
		)


var _plan: BasePlan = null
var _build: BaseBuild = null
var _shown: Array[Spec] = []


## Draws for [param plan] and [param build] (the ghost and the door tool).
func bind(plan: BasePlan, build: BaseBuild) -> void:
	_plan = plan
	_build = build


func _process(_delta: float) -> void:
	var simulation: Simulation = SimClock.simulation
	if _plan == null or simulation == null:
		return
	var specs: Array[Spec] = specs_now(simulation.state)
	if _same(specs, _shown):
		return
	_shown = specs
	_rebuild()


## What is shown now, compared between frames.
func specs_now(state: GameState) -> Array[Spec]:
	var out: Array[Spec] = []
	_rooms(state, out)
	var room: RoomState = state.base.find_room(_plan.selected())
	if room != null and room.level == _plan.level:
		out.append(Spec.new(&"outline", _area(state, room), SELECT))
	var lit: RoomState = state.base.find_room(_plan.lit_room)
	if lit != null and lit.level == _plan.level:
		out.append(Spec.new(&"outline", _area(state, lit), LIT))
	if _plan.has_focus():
		out.append(Spec.new(&"outline", Rect2i(_plan.cursor, Vector2i.ONE), CURSOR))
	_ghost(out)
	_door_edge(out)
	for squad: SquadState in state.security.squads:
		if squad.pos.z == _plan.level:
			out.append(Spec.new(&"marker", Rect2i(squad.pos.x, squad.pos.y, 1, 1), SQUAD))
	return out


func _rooms(state: GameState, out: Array[Spec]) -> void:
	var assigning: bool = _plan.staff_layer.assign.is_active()
	if not _plan.power_view and not assigning:
		return
	for room: RoomState in BaseRules.rooms_on_level(state.base, _plan.level):
		if room.def_id == StartingBase.CORRIDOR_DEF or not state.room_defs.has(room.def_id):
			continue
		var tint: Color = _tint(state, room, assigning)
		out.append(Spec.new(&"slab", _area(state, room), tint))


func _tint(state: GameState, room: RoomState, assigning: bool) -> Color:
	if assigning:
		return GOOD if _plan.staff_layer.assign.allows(room.id) else DARK_TINT
	if room.id == _plan.lit_room:
		return LIT_TINT
	var def: RoomDef = state.room_defs[room.def_id]
	var on: bool = BasePlanPainter.state_of(room, def) == BasePlanPainter.ON
	var tint: Color = AMBER_TINT if on else GREY_TINT
	return tint if _plan.lit_room.is_empty() else tint.darkened(LIT_DIM)


func _ghost(out: Array[Spec]) -> void:
	var ghost: PlacementGhost = _build.get_ghost() if _build != null else null
	if ghost == null or not ghost.is_placing():
		return
	var color: Color = GOOD if ghost.reason().is_empty() else BAD
	if ghost.is_corridor():
		for cell: Vector2i in ghost.run:
			out.append(Spec.new(&"slab", Rect2i(cell, Vector2i.ONE), color))
		return
	out.append(Spec.new(&"slab", ghost.area(), color))
	out.append(Spec.new(&"outline", ghost.area(), Color(color, 1.0)))


func _door_edge(out: Array[Spec]) -> void:
	var tool: RoomDoorTool = _build.get_door_tool() if _build != null else null
	if tool == null or not tool.is_active():
		return
	if tool.selected != RoomDoorTool.NO_EDGE:
		var picked: Vector3i = tool.selected
		out.append(Spec.new(&"edge", Rect2i(picked.x, picked.y, 1, 1), Color(BAD, 1.0), picked.z))
	if tool.hover == RoomDoorTool.NO_EDGE or tool.hover == tool.selected:
		return
	var color: Color = SELECT if tool.hover_has_door else Color(GOOD, 1.0)
	out.append(Spec.new(&"edge", Rect2i(tool.hover.x, tool.hover.y, 1, 1), color, tool.hover.z))


func _area(state: GameState, room: RoomState) -> Rect2i:
	return BaseRules.footprint(room, state.room_defs[room.def_id])


static func _same(a: Array[Spec], b: Array[Spec]) -> bool:
	if a.size() != b.size():
		return false
	for index: int in a.size():
		if not a[index].same(b[index]):
			return false
	return true


func _rebuild() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	for spec: Spec in _shown:
		var node: Node3D = _node_of(spec)
		if node != null:
			add_child(node)


func _node_of(spec: Spec) -> Node3D:
	match spec.kind:
		&"outline":
			return PlanFrames.outline(spec.cells, spec.color)
		&"slab":
			return PlanFrames.slab(spec.cells, spec.color)
		&"edge":
			return PlanFrames.edge(spec.cells.position, spec.side, spec.color)
		&"marker":
			return PlanFrames.marker(BaseKit.cell_center(spec.cells.position), spec.color)
	return null
