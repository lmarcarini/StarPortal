class_name ShellRules
extends RefCounted
## Turns one level of the BaseState into the pieces of the 3D shell (pure, no Nodes): a floor
## per cell (hall floor under corridors, lifts and stairs), a wall on every edge where a built
## room meets rock, bare floor, a site or a different room, corners where two walls meet, a ring
## of rock blocks, and a hazard outline for every room under construction.
## Design: docs/content/base-3d.md sections 2 and 3
##
## Decisions: levels are dug whole, so "rock" is the one-cell ring just outside the grid and a dug
## cell with no room is bare floor. An undug (or missing) level has no shell at all. A room
## under construction is a site: bare floor plus an outline, no walls. Wall height: halls and
## every edge shared with a room or a site are short; an edge to rock or bare floor is short on
## the two sides facing the camera and full on the far two (see [method facing]). Where two
## different rooms meet there is one wall, owned by the cell with the east or south side.
## Door frames replace the walls on their edges (see ShellDoors); halls get trays, lifts and
## stairs their pieces (ShellHalls). Floors: room tile, hall grating, bare dark concrete.

## Full-wall height in metres (kit wall after scaling), also the rock height.
const WALL_HEIGHT_M: float = 2.25
## Site outline strip: width and height above the floor, metres.
const OUTLINE_W: float = 0.25
const OUTLINE_Y: float = 0.03

## Vertex offset of the cell at a corner (0 NW, 1 NE, 2 SE, 3 SW), from the vertex they share.
const _CORNER_CELL: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1)
]
const _DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


## The plan for level [param level] (1 the top) of [param base] with the camera in
## [param quarter] (0..3; 0 looks from the south-east, each step turns the camera a quarter
## clockwise seen from above). [param defs] maps def id to RoomDef.
static func build(base: BaseState, level: int, defs: Dictionary, quarter: int) -> ShellPlan:
	var plan := ShellPlan.new()
	if not is_shown(base, level):
		return plan
	var cells: ShellCells = ShellCells.from_base(base, level, defs)
	_floors(plan, cells)
	_rock(plan, cells)
	var doors: Array[Dictionary] = ShellDoors.collect(base, level, cells)
	_walls(plan, cells, posmod(quarter, 4), doors)
	ShellDoors.place(plan, doors)
	ShellHalls.links(plan, base, level, defs)
	_sites(plan, cells, defs)
	return plan


## True when level [param level] exists and is dug (an undug level shows nothing).
static func is_shown(base: BaseState, level: int) -> bool:
	return level >= 1 and level <= base.levels.size() and base.levels[level - 1].is_dug()


## True when side [param side] (0 N, 1 E, 2 S, 3 W) faces a camera in [param quarter].
static func facing(side: int, quarter: int) -> bool:
	return posmod(side - quarter, 4) == 1 or posmod(side - quarter, 4) == 2


## The side opposite to [param side].
static func opposite(side: int) -> int:
	return posmod(side + 2, 4)


static func _floors(plan: ShellPlan, cells: ShellCells) -> void:
	for y: int in cells.grid.y:
		for x: int in cells.grid.x:
			var cell := Vector2i(x, y)
			var piece: StringName = BaseKit.FLOOR
			if cells.hall.get(cell):
				piece = BaseKit.HALL_FLOOR
			elif cells.region_of(cell) == ShellCells.BARE:
				piece = ShellPlan.BARE_FLOOR
			plan.add(piece, BaseKit.floor_transform(cell))


static func _rock(plan: ShellPlan, cells: ShellCells) -> void:
	plan.pieces[ShellPlan.ROCK] = []
	for y: int in range(-1, cells.grid.y + 1):
		for x: int in range(-1, cells.grid.x + 1):
			var cell := Vector2i(x, y)
			if not cells.inside(cell):
				var at: Vector3 = BaseKit.cell_center(cell) + Vector3.UP * WALL_HEIGHT_M * 0.5
				plan.add(ShellPlan.ROCK, Transform3D(Basis.IDENTITY, at))


## Walls and then corners. A wall is stored by its edge key: (x, y, 0) the edge on the north of
## cell (x, y), (x, y, 1) the edge on its west; value [cell, side, short].
static func _walls(
	plan: ShellPlan, cells: ShellCells, quarter: int, doors: Array[Dictionary]
) -> void:
	var edges: Dictionary[Vector3i, Wall] = {}
	for y: int in cells.grid.y:
		for x: int in cells.grid.x:
			for side: int in 4:
				_edge(edges, cells, Vector2i(x, y), side, quarter)
	var cut: Dictionary[Vector3i, bool] = {}
	for rec: Dictionary in doors:
		cut[rec["key"]] = true
	for key: Vector3i in edges:
		if not cut.has(key):
			_place_wall(plan, cells, edges[key])
	_corners(plan, cells, edges)


static func _place_wall(plan: ShellPlan, cells: ShellCells, wall: Wall) -> void:
	var piece: StringName = BaseKit.SHORT_WALL if wall.short else BaseKit.WALL
	plan.add(piece, BaseKit.wall_transform(wall.cell, wall.side))
	if wall.short:
		ShellHalls.tray(plan, cells, wall.cell, wall.side, wall.cell + _DIRS[wall.side])


static func _edge(
	edges: Dictionary[Vector3i, Wall], cells: ShellCells, cell: Vector2i, side: int, quarter: int
) -> void:
	var here: StringName = cells.region_of(cell)
	var beyond: Vector2i = cell + _DIRS[side]
	var there: StringName = cells.region_of(beyond)
	if here == there or here == ShellCells.BARE:
		return
	var short: bool = cells.hall.get(cell, false) or cells.hall.get(beyond, false)
	if there == ShellCells.ROCK or there == ShellCells.BARE:
		short = short or cells.site.has(beyond) or facing(side, quarter)
	else:
		if side == 0 or side == 3:
			return
		short = true
	edges[edge_key(cell, side)] = Wall.new(cell, side, short)


## The key of the edge on side [param side] of [param cell].
static func edge_key(cell: Vector2i, side: int) -> Vector3i:
	match side:
		0:
			return Vector3i(cell.x, cell.y, 0)
		1:
			return Vector3i(cell.x + 1, cell.y, 1)
		2:
			return Vector3i(cell.x, cell.y + 1, 0)
	return Vector3i(cell.x, cell.y, 1)


## A corner piece at every vertex where exactly two walls meet at a right angle. Its cell is the
## one between the two walls; outer when that cell has a built room, inner otherwise.
static func _corners(plan: ShellPlan, cells: ShellCells, edges: Dictionary[Vector3i, Wall]) -> void:
	for vy: int in range(0, cells.grid.y + 1):
		for vx: int in range(0, cells.grid.x + 1):
			var found: Array[Wall] = _at_vertex(edges, vx, vy)
			if found.size() != 2 or found[0].dir % 2 == found[1].dir % 2:
				continue
			var corner: int = _corner_of(found[0].dir, found[1].dir)
			var cell: Vector2i = Vector2i(vx, vy) + _CORNER_CELL[corner]
			var region: StringName = cells.region_of(cell)
			var inner: bool = region == ShellCells.BARE or region == ShellCells.ROCK
			var short: bool = found[0].short and found[1].short
			plan.add(_corner_piece(inner, short), BaseKit.corner_transform(cell, corner))


## The walls touching vertex (vx, vy), each with its dir (0 N, 1 E, 2 S, 3 W) pointing away.
static func _at_vertex(edges: Dictionary[Vector3i, Wall], vx: int, vy: int) -> Array[Wall]:
	var out: Array[Wall] = []
	var keys: Array[Vector3i] = [
		Vector3i(vx, vy - 1, 1), Vector3i(vx, vy, 0), Vector3i(vx, vy, 1), Vector3i(vx - 1, vy, 0)
	]
	for dir: int in 4:
		if edges.has(keys[dir]):
			var wall: Wall = edges[keys[dir]]
			wall.dir = dir
			out.append(wall)
	return out


## The corner (0 NW, 1 NE, 2 SE, 3 SW) of the cell between two perpendicular wall directions.
static func _corner_of(a: int, b: int) -> int:
	var dirs: Array[int] = [a, b]
	if dirs.has(2) and dirs.has(1):
		return 0
	if dirs.has(2) and dirs.has(3):
		return 1
	if dirs.has(0) and dirs.has(3):
		return 2
	return 3


static func _corner_piece(inner: bool, short: bool) -> StringName:
	if short:
		return BaseKit.SHORT_CORNER_INNER if inner else BaseKit.SHORT_CORNER_OUTER
	return BaseKit.WALL_CORNER_INNER if inner else BaseKit.WALL_CORNER_OUTER


## One hazard outline (four strips just inside the footprint) per room under construction.
static func _sites(plan: ShellPlan, cells: ShellCells, defs: Dictionary) -> void:
	plan.pieces[ShellPlan.SITE_OUTLINE] = []
	for room: RoomState in cells.site_rooms:
		var def: RoomDef = defs[room.def_id]
		var area: Rect2i = BaseRules.footprint(room, def)
		var total: int = maxi(maxi(1, def.build_ticks), room.build_ticks_left)
		(
			plan
			. sites
			. append(
				{
					"room_id": room.id,
					"def_id": room.def_id,
					"cells": area,
					"ticks_left": room.build_ticks_left,
					"ticks_total": total,
					"fraction": 1.0 - float(room.build_ticks_left) / total,
				}
			)
		)
		for strip: Transform3D in _outline(area):
			plan.add(ShellPlan.SITE_OUTLINE, strip)


static func _outline(area: Rect2i) -> Array[Transform3D]:
	var half: float = BaseKit.CELL_M * 0.5
	var lo := Vector2(area.position) * BaseKit.CELL_M - Vector2(half, half)
	var size := Vector2(area.size) * BaseKit.CELL_M
	var mid: Vector2 = lo + size * 0.5
	var out: Array[Transform3D] = []
	var along: Array[Vector3] = [
		Vector3(size.x, 0.0, -(size.y - OUTLINE_W) * 0.5),
		Vector3(size.x, 0.0, (size.y - OUTLINE_W) * 0.5),
	]
	for off: Vector3 in along:
		out.append(
			_strip(Vector3(mid.x, OUTLINE_Y, mid.y) + Vector3(0, 0, off.z), off.x, OUTLINE_W)
		)
	var across: Array[float] = [-(size.x - OUTLINE_W) * 0.5, (size.x - OUTLINE_W) * 0.5]
	for dx: float in across:
		out.append(_strip(Vector3(mid.x + dx, OUTLINE_Y, mid.y), OUTLINE_W, size.y))
	return out


static func _strip(at: Vector3, width: float, depth: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(width, 1.0, depth)), at)


## One wall segment: its cell and side, whether it is short, and (set while looking at a vertex)
## the direction it leaves that vertex in.
class Wall:
	extends RefCounted
	var cell: Vector2i
	var side: int
	var short: bool
	var dir: int = 0

	func _init(at: Vector2i, on_side: int, is_short: bool) -> void:
		cell = at
		side = on_side
		short = is_short
