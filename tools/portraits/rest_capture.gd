extends Node
## Captures people resting in Quarters in the 3D Base view: the construction fixture's grown base
## (it has Quarters on level 2) late at night with four unassigned people, the camera on the
## Quarters of level 2. Writes REST_OUT (default build/rest_capture.png). Run with xvfb-run,
## --rendering-driver opengl3 --resolution 1920x1080. Not part of the game.
## Reference: docs/content/base-3d.md section 4

const ConstructionFixture := preload("res://tests/base/construction_fixture.gd")

var _frame: int = 0
var _shell: Node = null


func _ready() -> void:
	Station3D.skip_lightmaps = true
	SaveService.saves_dir = "user://reference_saves"
	var state: GameState = ConstructionFixture.grown()
	for i: int in 4:
		var person := PersonState.new()
		person.name = "Rester %d" % i
		person.role = &"role_scientist"
		person.skill = 3
		person.appearance = AppearanceRules.roll_seeded("rest-%d" % i, "science")
		state.staff.add_person(person)
	state.clock.tick = 12 * 60
	GameStart.start_scenario(&"reference", state)
	_shell = (load("res://src/scenes/shell/shell.tscn") as PackedScene).instantiate()
	add_child(_shell)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == 20:
		var found: Node = _shell.find_child("ViewSwitcher", true, false)
		(found as ViewSwitcher).show_station(&"base")
	elif _frame == 30:
		SimClock.simulation.state.clock.is_paused = true
		SimClock.step_ticks(240)
	elif _frame == 60:
		_aim()
	elif _frame == 90:
		while StaffSprite3D.pending() > 0:
			StaffSprite3D.build_next()
	elif _frame == 120:
		var path: String = OS.get_environment("REST_OUT")
		if path.is_empty():
			path = ProjectSettings.globalize_path("res://build/rest_capture.png")
		get_viewport().get_texture().get_image().save_png(path)
		get_tree().quit()


func _aim() -> void:
	var view: BaseView3D = _shell.find_children("*", "BaseView3D", true, false)[0]
	var state: GameState = SimClock.simulation.state
	view.show_level(2)
	for room: RoomState in state.base.rooms:
		if room.def_id == &"room_quarters" and room.level == 2:
			var area: Rect2i = BaseRules.footprint(room, state.room_defs[room.def_id])
			var centre: Vector2 = Vector2(area.position) + Vector2(area.size) * 0.5
			view.camera.target = PlanPicker.to_world(centre)
			view.camera.zoom_by(0.95)
