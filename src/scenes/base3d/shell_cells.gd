class_name ShellCells
extends RefCounted
## What stands on each cell of one level: the region of every built room cell (a room is one
## region, all corridors/lifts/stairs of one def are one region so no wall splits a hall), which
## cells are hall floor and which are under construction. Pure; used by ShellRules.
## Design: docs/content/base-3d.md section 3

## Region of a cell outside the grid (rock).
const ROCK: StringName = &"#rock"
## Region of a dug cell with no built room (bare floor, sites included).
const BARE: StringName = &""

## The grid size in cells.
var grid: Vector2i = Vector2i.ONE
## Cell -> region id of cells covered by a built room.
var region: Dictionary[Vector2i, StringName] = {}
## Cell -> true for cells whose floor is hall floor (built or under construction).
var hall: Dictionary[Vector2i, bool] = {}
## Cell -> true for corridor cells (built or under construction).
var corridor: Dictionary[Vector2i, bool] = {}
## Cell -> true for cells of a room under construction.
var site: Dictionary[Vector2i, bool] = {}
## The rooms under construction on the level.
var site_rooms: Array[RoomState] = []


## The cells of level [param level] of [param base]; [param defs] maps def id to RoomDef.
static func from_base(base: BaseState, level: int, defs: Dictionary) -> ShellCells:
	var cells := ShellCells.new()
	cells.grid = base.grid_size
	for room: RoomState in base.rooms:
		var def: RoomDef = defs.get(room.def_id)
		if room.level == level and def != null:
			cells._add(room, def)
	return cells


## True when [param cell] is inside the grid.
func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < grid.x and cell.y < grid.y


## The region of [param cell]: ROCK outside the grid, BARE with no built room.
func region_of(cell: Vector2i) -> StringName:
	if not inside(cell):
		return ROCK
	return region.get(cell, BARE)


func _add(room: RoomState, def: RoomDef) -> void:
	var is_hall: bool = BasePaths.HALLS.has(room.def_id)
	var key: StringName = StringName("hall_" + String(room.def_id)) if is_hall else room.id
	if not room.is_built():
		site_rooms.append(room)
	var area: Rect2i = BaseRules.footprint(room, def)
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var cell := Vector2i(x, y)
			hall[cell] = is_hall
			if room.def_id == &"room_corridor":
				corridor[cell] = true
			if room.is_built():
				region[cell] = key
			else:
				site[cell] = true
