extends Node3D
## Captures a small base with doors, a sealed blast door, a bulkhead, a lift and stairs (M16-11).
## Run with xvfb-run --rendering-driver opengl3, after `--`: `--quarter=N --shot=path.png`.

var _shot: String = ""


func _ready() -> void:
	var quarter: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--quarter="):
			quarter = int(arg.get_slice("=", 1))
		elif arg.begins_with("--shot="):
			_shot = arg.get_slice("=", 1)
	var defs: Dictionary = {}
	for def: DefBase in Registry.get_all_of(RoomDef):
		defs[def.id] = def
	var base: BaseState = _base()
	var shell := BaseShell3D.new()
	add_child(shell)
	shell.setup(base, defs, 1)
	shell.set_quarter(quarter)
	var markers := BaseMarkers3D.new()
	add_child(markers)
	markers.setup(base, defs, 1)
	_stage(quarter)
	await _capture()


func _base() -> BaseState:
	var base := BaseState.new()
	base.grid_size = Vector2i(14, 9)
	base.levels.append(LevelState.new())
	base.levels.append(LevelState.new())
	for x: int in range(0, 14):
		base.add_room(&"room_corridor", 1, Vector2i(x, 4))
	var room: RoomState = base.add_room(&"room_research_lab", 1, Vector2i(2, 0))
	room.doors.append(RoomDoorState.create(Vector2i(3, 3), 2))
	var other: RoomState = base.add_room(&"room_workshop", 1, Vector2i(7, 5))
	var blast: RoomDoorState = RoomDoorState.create(Vector2i(7, 5), 3)
	blast.kind = RoomDoorState.Kind.BLAST
	blast.mode = RoomDoorState.Mode.SEALED
	other.doors.append(blast)
	var plain: RoomDoorState = RoomDoorState.create(Vector2i(8, 5), 3)
	plain.kind = RoomDoorState.Kind.BLAST
	other.doors.append(plain)
	var bulkhead := DoorState.new()
	bulkhead.cell = Vector2i(5, 4)
	bulkhead.mode = DoorState.Mode.SEALED
	base.doors.append(bulkhead)
	var open_bulkhead := DoorState.new()
	open_bulkhead.cell = Vector2i(10, 4)
	base.doors.append(open_bulkhead)
	base.add_room(&"room_lift", 1, Vector2i(11, 5))
	base.add_room(&"room_lift", 2, Vector2i(11, 5))
	base.add_room(&"room_stairs", 1, Vector2i(11, 1))
	base.add_room(&"room_stairs", 2, Vector2i(11, 1))
	return base


func _stage(quarter: int) -> void:
	var lights := BaseLights.new()
	add_child(lights)
	lights.follow(-PI * 0.5 * quarter)
	var world := WorldEnvironment.new()
	world.environment = load("res://src/scenes/base3d/base_environment.tres")
	add_child(world)
	var camera := Camera3D.new()
	camera.fov = 40.0
	add_child(camera)
	var target := Vector3(19.5, 0.0, 12.0)
	camera.position = target + Basis(Vector3.UP, -PI * 0.5 * quarter) * Vector3(22.0, 26.0, 22.0)
	camera.look_at(target)


func _capture() -> void:
	for i: int in 8:
		await get_tree().process_frame
	if _shot.is_empty():
		return
	get_viewport().get_texture().get_image().save_png(_shot)
	get_tree().quit()
