extends Node
## Captures the staff portrait on the video link (PortraitWindow) at the sizes the game gives
## it: the team report (320 px) and the dialogue call at 1280×720, 1600×900 and 1920×1080
## (a quarter of the width, at most 40 % of the height), plus the whole team report screen
## at 1920×1080. Writes PNGs into PORTRAIT_OUT (default build/portrait_window/). Not part of
## the game. Run under a display (xvfb-run) with --rendering-driver opengl3.
## Reference: docs/content/portraits.md

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")
const SIDES: Dictionary[String, int] = {
	"report_320": 320, "call_1280": 288, "call_1600": 360, "call_1920": 432
}

var _out: String = ""


func _ready() -> void:
	_out = OS.get_environment("PORTRAIT_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://build/portrait_window/")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var simulation: Simulation = Fixture.simulation()
	SimClock.start(simulation)
	var person: PersonState = simulation.state.staff.people[0]
	if person.appearance.is_empty():
		person.appearance = AppearanceRules.roll_seeded("sheet-100", "military")
	var x: float = 20.0
	var windows: Array[PortraitWindow] = []
	for key: String in SIDES:
		var window := PortraitWindow.new()
		window.position = Vector2(x, 20)
		window.custom_minimum_size = Vector2(SIDES[key], SIDES[key])
		add_child(window)
		window.show_person(person, &"neutral")
		windows.append(window)
		x += SIDES[key] + 20
	for i: int in 30:
		await get_tree().process_frame
	var shot: Image = get_viewport().get_texture().get_image()
	shot.save_png(_out + "/windows.png")
	print("windows: ", windows.map(func(w: PortraitWindow) -> Vector2: return w.size))
	for window: PortraitWindow in windows:
		window.queue_free()
	await _report(simulation, person)
	get_tree().quit()


func _report(simulation: Simulation, person: PersonState) -> void:
	var holder := Control.new()
	holder.size = Vector2(1920, 1080)
	holder.theme = UiThemeBuilder.build(1.0)
	add_child(holder)
	var view: GateStationView = VIEW.instantiate() as GateStationView
	holder.add_child(view)
	view.setup(simulation)
	var other: PersonState = simulation.state.staff.people[1]
	var page := TripPage.new()
	page.number = 3
	page.world_id = Fixture.DialFixture.OPEN_ID
	page.purpose = ExpeditionState.Purpose.SURVEY
	page.ended_tick = simulation.state.clock.tick
	page.outcome = "success"
	page.people = [
		{"id": String(person.id), "name": person.name, "role": String(person.role)},
		{"id": String(other.id), "name": other.name, "role": String(other.role)},
	]
	page.days = [{"event_id": "", "roller": "", "outcome": "quiet"}]
	simulation.state.expeditions.trips.append(page)
	var summary: Dictionary = {
		"purpose": ExpeditionState.Purpose.SURVEY,
		"success": true,
		"early": false,
		"team": [person.name, other.name],
		"days": 1,
		"specimens": 1,
		"found": [&"threat"],
	}
	EventBus.team_debrief.emit(Fixture.DialFixture.OPEN_ID, summary)
	for i: int in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(_out + "/team_report.png")
