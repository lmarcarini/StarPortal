extends Node
## Captures callers with the place they call from behind them (CallerPlace, PlaceBackdrop): the
## unknown caller, the liaison, a leader home in the Gate hall and a team on several worlds,
## side by side in the portrait window (places.png), then whole dialogue screens (caller.png,
## hail.png). Writes into PORTRAIT_OUT (default build/portrait_places/). Not part of the game.
## Run under a display (xvfb-run) with --rendering-driver opengl3.
## Reference: docs/content/portraits.md ("Places behind a caller")

const WORLDS: Array[StringName] = [
	&"world_sill", &"world_cistern", &"world_harbour", &"world_lintel", &"world_tollgate"
]
const SIDE: int = 432
const COLUMNS: int = 4

var _out: String = ""
var _simulation: Simulation = null


func _ready() -> void:
	_out = OS.get_environment("PORTRAIT_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://build/portrait_places/")
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = Vector2i(1840, 920)
	_run.call_deferred()


func _run() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_simulation = GameSetup.build_new(ClassicStart.new_game(5, defs.balance), defs).value
	var state: GameState = _simulation.state
	state.clock.mode = ClockState.Mode.RUNNING
	EventBus.bind_simulation(_simulation)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	add_child(grid)
	_speaker(grid, &"speaker_caller", &"dark_room")
	_speaker(grid, &"speaker_liaison", &"office")
	_person(grid, 0, CallerPlace.HALL)
	for index: int in WORLDS.size():
		_person(grid, index, WORLDS[index])
	await _save("places.png", 90)
	grid.queue_free()
	_screen(&"conv_caller_waystation", &"phone", &"")
	await _save("caller.png", 100)
	var plan: ExpeditionState = state.expedition
	plan.leader_id = state.staff.people[0].id
	plan.world_id = WORLDS[1]
	plan.mode = ExpeditionState.Mode.AWAY
	state.conversations.active = null
	_screen(TeamContactRules.HAIL_CONVERSATION, &"wormhole", plan.world_id)
	await _save("hail.png", 100)
	EventBus.bind_simulation(null)
	get_tree().quit()


func _window(grid: Control, place: StringName) -> PortraitWindow:
	var window := PortraitWindow.new()
	window.custom_minimum_size = Vector2(SIDE, SIDE)
	window.portrait_defs = _simulation.state.portrait_defs
	grid.add_child(window)
	window.set_channel(&"wormhole", String(place).trim_prefix("world_"))
	window.set_place(_simulation.state, place)
	return window


func _speaker(grid: Control, id: StringName, place: StringName) -> void:
	var window: PortraitWindow = _window(grid, place)
	window.set_channel(&"phone", "")
	window.show_speaker(_simulation.state.speaker_defs[id], &"neutral")


func _person(grid: Control, index: int, place: StringName) -> void:
	var person := PersonState.new()
	person.id = StringName("place_%d" % index)
	person.appearance = AppearanceRules.roll_seeded("place-%d" % index, "military")
	_window(grid, place).show_person(person, &"neutral")


func _screen(conversation: StringName, channel: StringName, world: StringName) -> void:
	for child: Node in find_children("*", "DialogueScreen", false, false):
		child.free()
	var screen := DialogueScreen.new()
	add_child(screen)
	screen.size = Vector2(1840, 920)
	screen.bind(_simulation)
	ConversationRules.start(_simulation.state, conversation, channel, world)
	_simulation.submit(SetFlagCommand.create(&"place_capture", 1))


func _save(file: String, frames: int) -> void:
	for index: int in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
