extends Node
## Captures the Base plan in 3D in one mode (M16-12). Run like base_view_capture.gd. Env
## PLAN3D_MODE: select, build, door, power, security; PLAN3D_OUT: the png path.

const SCENARIO: String = "res://data/scenarios/scenario_gate_station.json"

var _frame: int = 0
var _shell: Node = null
var _view: BaseView = null


func _ready() -> void:
	Station3D.force_enabled = false
	Station3D.skip_lightmaps = true
	SaveService.saves_dir = "user://reference_saves"
	var loaded: Result = SaveService.load_file(SCENARIO, GameDefs.from_registry(Registry))
	var state: GameState = loaded.value
	GameStart.start_scenario(&"reference", state)
	Settings.set_value(&"display", &"base_3d", true)
	_shell = (load("res://src/scenes/shell/shell.tscn") as PackedScene).instantiate()
	add_child(_shell)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == 20:
		(_shell.find_child("ViewSwitcher", true, false) as ViewSwitcher).show_station(&"base")
	elif _frame == 60:
		_view = _shell.find_children("*", "BaseView", true, false)[0]
		_setup(OS.get_environment("PLAN3D_MODE"))
	elif _frame == 120:
		_shoot()


func _setup(mode: String) -> void:
	var plan: BasePlan = _view.get_plan()
	var state: GameState = SimClock.simulation.state
	var rooms: Array[RoomState] = BaseRules.rooms_on_level(state.base, plan.level)
	var room: RoomState = rooms[0]
	for candidate: RoomState in rooms:
		if candidate.def_id == &"room_control":
			room = candidate
	match mode:
		"select":
			plan.select(room.id)
		"power":
			plan.power_view = true
			plan.select(room.id)
		"build":
			_view.get_build().place_at(&"room_research_lab", Vector2i(11, 4))
		"security":
			var squad := SquadState.new()
			squad.post_room = room.id
			squad.pos = Vector3i(room.origin.x, room.origin.y, plan.level)
			state.security.squads.append(squad)
		"door":
			_find_door_edge(room, state)


func _find_door_edge(room: RoomState, state: GameState) -> void:
	var tool: RoomDoorTool = _view.get_build().get_door_tool()
	tool.start()
	var area: Rect2i = BaseRules.footprint(room, state.room_defs[room.def_id])
	for x: int in area.size.x:
		for y: int in area.size.y:
			for side: int in 4:
				var step: Vector2i = RoomDoorState.STEPS[side]
				var cell: Vector2i = area.position + Vector2i(x, y)
				var edge_spot: Vector2 = Vector2(cell) + Vector2(0.5, 0.5) + Vector2(step) * 0.49
				var point: Vector2 = _view_3d().camera.unproject_position(
					PlanPicker.to_world(edge_spot)
				)
				tool.point_to(point)
				if tool.hover != RoomDoorTool.NO_EDGE:
					return


func _view_3d() -> BaseView3D:
	return _shell.find_children("*", "BaseView3D", true, false)[0]


func _shoot() -> void:
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("PLAN3D_OUT"))
	Settings.set_value(&"display", &"base_3d", false)
	get_tree().quit()
