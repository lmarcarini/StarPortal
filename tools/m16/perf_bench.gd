extends Node
## Measures the Base station's frame time with a full level and 60 people (M16-19). Run with
## xvfb-run, --rendering-driver opengl3 --resolution 1920x1080 (see tools/m16/perf_bench.tscn);
## prints "PERF avg_ms=.. max_ms=.. draw_calls=.. people=.. rooms=.." over 300 frames. The
## numbers are for the record only: nothing here enforces a target. Env PERF_PEOPLE: people
## (default 60).

const SCENARIO: String = "res://data/scenarios/scenario_gate_station.json"
const FRAMES: int = 300
const WARM_UP: int = 120

var _frame: int = 0
var _shell: Node = null
var _last_us: int = 0
var _samples: Array[float] = []
var _people: int = 60


func _ready() -> void:
	Station3D.force_enabled = false
	Station3D.skip_lightmaps = true
	SaveService.saves_dir = "user://reference_saves"
	var loaded: Result = SaveService.load_file(SCENARIO, GameDefs.from_registry(Registry))
	var state: GameState = loaded.value
	GameStart.start_scenario(&"reference", state)
	_shell = (load("res://src/scenes/shell/shell.tscn") as PackedScene).instantiate()
	add_child(_shell)
	var wanted: String = OS.get_environment("PERF_PEOPLE")
	_people = int(wanted) if not wanted.is_empty() else 60


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == 10:
		_fill_level(SimClock.simulation.state)
	elif _frame == 20:
		(_shell.find_child("ViewSwitcher", true, false) as ViewSwitcher).show_station(&"base")
	elif _frame == 40:
		_add_people(SimClock.simulation.state)
		SimClock.simulation.state.clock.is_paused = false
		SimClock.simulation.state.clock.speed_index = 3
	elif _frame > WARM_UP:
		_sample()
	if _frame == WARM_UP + FRAMES:
		_report()


func _sample() -> void:
	var now: int = Time.get_ticks_usec()
	if _last_us > 0:
		_samples.append(float(now - _last_us) / 1000.0)
	_last_us = now


# Every dressed room type on Level 1, wherever it fits, built.
func _fill_level(state: GameState) -> void:
	var gate: RoomState = BaseSpots.gate_room(state.base)
	var target: Rect2i = BaseRules.footprint(gate, state.room_defs[gate.def_id])
	for def_id: StringName in Dressing.ids():
		var spot: Vector2i = BaseSpots.nearest_spot(state.base, state.room_defs, def_id, 1, target)
		if spot != Vector2i(-1, -1) and def_id != &"room_gate":
			var room: RoomState = state.base.add_room(def_id, 1, spot)
			room.build_ticks_left = 0
	RoomDoors.assign_placed(state.base, state.room_defs, state.base.rooms)


func _add_people(state: GameState) -> void:
	var rooms: Array[RoomState] = []
	for room: RoomState in state.base.rooms:
		if room.level == 1 and room.is_built() and room.def_id != StartingBase.CORRIDOR_DEF:
			rooms.append(room)
	var roles: Array[StringName] = [
		StartingStaff.SCIENTIST,
		StartingStaff.ENGINEER,
		StartingStaff.ANALYST,
		StartingStaff.SOLDIER
	]
	var index: int = 0
	while state.staff.people.size() < _people:
		var person := PersonState.new()
		person.name = "Extra %d" % index
		person.role = roles[index % roles.size()]
		person.skill = 3
		person.room_id = rooms[index % rooms.size()].id
		state.staff.add_person(person)
		index += 1


func _report() -> void:
	var total: float = 0.0
	var worst: float = 0.0
	for ms: float in _samples:
		total += ms
		worst = maxf(worst, ms)
	var view: BaseView3D = _shell.find_children("*", "BaseView3D", true, false)[0]
	var state: GameState = SimClock.simulation.state
	print(
		(
			"PERF avg_ms=%.2f max_ms=%.2f draw_calls=%d people=%d rooms=%d renderer=%s"
			% [
				total / maxf(1.0, _samples.size()),
				worst,
				int(
					RenderingServer.get_rendering_info(
						RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
					)
				),
				state.staff.people.size(),
				state.base.rooms.size(),
				RenderingServer.get_video_adapter_name(),
			]
		)
	)
	view.queue_free()
	get_tree().quit()
