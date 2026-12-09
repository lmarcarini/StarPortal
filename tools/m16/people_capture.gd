extends Node
## Captures the people of the starting base in the 3D Base station at noon (M16-13): everybody at
## work, a few called to the Gate Room so they are walking. Run with xvfb-run, --rendering-driver
## opengl3 --resolution 1920x1080 (see tools/m16/people_capture.tscn). Env PEOPLE_OUT: the png
## path; PEOPLE_ROOM: a room def id to zoom to (empty: the whole level); PEOPLE_ZOOM: camera zoom
## 0..1 (default 0.7 on a room); PEOPLE_QUARTER: turn the camera that many quarters;
## PEOPLE_NIGHT=1: ten at night instead.

const SCENARIO: String = "res://data/scenarios/scenario_gate_station.json"

var _frame: int = 0
var _shell: Node = null
var _walkers: int = 0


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
		var found: Node = _shell.find_child("ViewSwitcher", true, false)
		(found as ViewSwitcher).show_station(&"base")
	elif _frame == 40:
		_stage()
	elif _frame == 60:
		_build_sheets()
	elif _frame == 90:
		_shoot()


func _stage() -> void:
	var state: GameState = SimClock.simulation.state
	state.clock.is_paused = true
	var night: bool = OS.get_environment("PEOPLE_NIGHT") == "1"
	state.clock.tick = (23 if night else 12) * 60
	SimClock.step_ticks(4)
	for person: PersonState in state.staff.people:
		if _walkers < 4 and not night and not person.lent and person.has_position():
			if not MusterRules.in_gate_room(state, person):
				SimClock.simulation.submit(MusterCommand.create(person.id))
				_walkers += 1
	SimClock.step_ticks(1)


func _build_sheets() -> void:
	while StaffSprite3D.pending() > 0:
		StaffSprite3D.build_next()


func _shoot() -> void:
	var view: BaseView3D = _shell.find_children("*", "BaseView3D", true, false)[0]
	var quarters: int = int(OS.get_environment("PEOPLE_QUARTER"))
	view.camera.snap_to(quarters)
	view.shell.set_quarter(quarters)
	var room_def: String = OS.get_environment("PEOPLE_ROOM")
	if not room_def.is_empty():
		_aim(view, StringName(room_def))
	await get_tree().process_frame
	await get_tree().process_frame
	_build_sheets()
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("PEOPLE_OUT"))
	Settings.set_value(&"display", &"base_3d", false)
	get_tree().quit()


func _aim(view: BaseView3D, def_id: StringName) -> void:
	var state: GameState = SimClock.simulation.state
	for room: RoomState in state.base.rooms:
		if room.def_id == def_id and room.level == 1:
			var def: RoomDef = state.room_defs[room.def_id]
			var area: Rect2i = BaseRules.footprint(room, def)
			var centre: Vector2 = Vector2(area.position) + Vector2(area.size) * 0.5
			view.camera.target = PlanPicker.to_world(centre)
			var zoom: String = OS.get_environment("PEOPLE_ZOOM")
			view.camera.zoom_by(float(zoom) if not zoom.is_empty() else 0.7)
			return
