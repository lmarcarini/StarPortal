extends Node3D
## Captures one dressed room (M16-14). Run with xvfb-run --rendering-driver opengl3, after `--`:
## `--room=room_control --quarter=N [--rotated] [--on] [--held=N] --shot=path.png`
## (--on switches the room on and lights the power props; --held=N houses N artefacts in it).

var _shot: String = ""


func _ready() -> void:
	var room_id: StringName = &"room_control"
	var quarter: int = 0
	var rotated: bool = false
	var on: bool = false
	var held: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--room="):
			room_id = StringName(arg.get_slice("=", 1))
		elif arg.begins_with("--quarter="):
			quarter = int(arg.get_slice("=", 1))
		elif arg.begins_with("--shot="):
			_shot = arg.get_slice("=", 1)
		elif arg == "--rotated":
			rotated = true
		elif arg.begins_with("--held="):
			held = int(arg.get_slice("=", 1))
		elif arg == "--on":
			on = true
	var defs: Dictionary = {}
	for def: DefBase in Registry.get_all_of(RoomDef):
		defs[def.id] = def
	var def: RoomDef = defs[room_id]
	var size: Vector2i = Vector2i(def.size_cells.y, def.size_cells.x) if rotated else def.size_cells
	var base := BaseState.new()
	base.grid_size = size + Vector2i(2, 2)
	base.levels.append(LevelState.new())
	var room: RoomState = base.add_room(room_id, 1, Vector2i(1, 1))
	room.rotated = rotated
	room.powered_on = on
	var shell := BaseShell3D.new()
	add_child(shell)
	shell.setup(base, defs, 1)
	shell.set_quarter(quarter)
	var dressing := BaseDressing3D.new()
	add_child(dressing)
	dressing.setup(base, defs, 1)
	dressing.set_artefacts(_artefacts(room, held))
	_stage(quarter, size)
	await _capture()


func _artefacts(room: RoomState, held: int) -> ArtefactsState:
	var out := ArtefactsState.new()
	for uid: int in held:
		var record := ArtefactRecord.new()
		record.uid = uid
		record.room_uid = ArtefactRules.room_uid_of(room.id)
		out.items.append(record)
	return out


func _stage(quarter: int, size: Vector2i) -> void:
	var lights := BaseLights.new()
	add_child(lights)
	lights.follow(-PI * 0.5 * quarter)
	var world := WorldEnvironment.new()
	world.environment = load("res://src/scenes/base3d/base_environment.tres")
	add_child(world)
	var camera := Camera3D.new()
	camera.fov = 40.0
	add_child(camera)
	var target := Vector3(
		(1.0 + size.x * 0.5 - 0.5) * BaseKit.CELL_M,
		0.8,
		(1.0 + size.y * 0.5 - 0.5) * BaseKit.CELL_M
	)
	var reach: float = maxf(size.x, size.y) * BaseKit.CELL_M * 0.5
	var away: Vector3 = Vector3(0.8, 1.0, 0.8) * (reach * 1.75 + 6.0)
	camera.position = target + Basis(Vector3.UP, -PI * 0.5 * quarter) * away
	camera.look_at(target)


func _capture() -> void:
	for i: int in 8:
		await get_tree().process_frame
	if _shot.is_empty():
		return
	get_viewport().get_texture().get_image().save_png(_shot)
	get_tree().quit()
