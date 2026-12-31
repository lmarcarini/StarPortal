extends Node
## Captures the first contact in the running game at 1920×1080: the knocking and the voice heard
## on a hail, the Ushen at the first meeting, and the card that ends Act 1 after each. Writes
## PNGs into CAPTURE_OUT (default build/first_contact/). Not part of the game. Run under a
## display (xvfb-run) with --rendering-driver opengl3.
## Reference: docs/content/first-contact.md section 2

const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
const HEARTH: StringName = &"world_hearth"
const SETTLE_FRAMES: int = 6

var _out: String = ""


func _ready() -> void:
	_out = OS.get_environment("CAPTURE_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://build/first_contact/")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var shell: Node = (load(SHELL_SCENE) as PackedScene).instantiate()
	add_child(shell)
	_stop_3d(shell)
	await _until_lit()
	var state: GameState = SimClock.simulation.state
	state.gate.mode = GateState.RingMode.LOCKED
	state.gate.connected_world_id = HEARTH
	FactionRules.meet(state, Act1Rules.FIRST_PEOPLE)
	ConversationRules.start(state, &"conv_ushen_knock", &"wormhole", HEARTH)
	await _until_node(state, &"l1")
	await _shoot("knock")
	await _until_node(state, &"ask")
	await _shoot("knock_answers")
	SimClock.simulation.submit(ChooseOptionCommand.new(1))
	await _until_node(state, &"voice")
	await _shoot("voice")
	await _until_node(state, &"ask_word")
	await _shoot("voice_answers")
	ConversationDriver.play(state, [1])
	EventBus.act_completed.emit(1)
	await _shoot("act_card_voice")
	(shell.find_child("ActCard", false, false) as ActCard).close()
	await _frames(SETTLE_FRAMES)
	FirstMeeting.ring(state, HEARTH, _send(state))
	await _until_node(state, &"l3")
	await _shoot("meeting")
	await _until_node(state, &"ask_lamp")
	await _shoot("meeting_answers")
	ConversationDriver.play(state, [1, 1])
	EventBus.act_completed.emit(1)
	await _shoot("act_card")
	get_tree().quit()


## Sends a Contact team led by a new medic, so the caller has a name and a
## face; returns its trip number.
func _send(state: GameState) -> int:
	var medic := PersonState.new()
	medic.name = "Dr Iris Vale"
	medic.role = StartingStaff.MEDIC
	medic.skill = 3
	medic.appearance = AppearanceRules.roll_seeded("sheet-100", "military")
	state.staff.add_person(medic)
	var pick: TeamPick = TeamPick.create(medic.id, [])
	var plan: ExpeditionState = state.expeditions.free_slot()
	plan.depart(pick, HEARTH, ExpeditionState.Purpose.CONTACT, state.clock.tick)
	plan.number = state.expeditions.take_number()
	TripPages.open(state, plan)
	return plan.number


## The dialogue screen and the act card cover the base, so its 3D views are not drawn: a
## software renderer takes seconds a frame for them.
func _stop_3d(shell: Node) -> void:
	get_viewport().disable_3d = true
	for view: SubViewport in shell.find_children("*", "SubViewport", true, false):
		view.disable_3d = true


## Waits until the game's opening fade is over (at most a minute): it covers everything in black.
func _until_lit() -> void:
	for second: int in 60:
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		image.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		if image.get_pixel(0, 0).v > 0.02:
			return


## Continues the open conversation until it stands at node [param node].
func _until_node(state: GameState, node: StringName) -> void:
	for guard: int in 40:
		await _frames(1)
		var active: ActiveConversation = state.conversations.active
		if active == null or active.node == node:
			return
		SimClock.simulation.submit(AdvanceConversationCommand.new())


func _shoot(shot: String) -> void:
	await get_tree().create_timer(3.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot + ".png"))
	print("saved ", shot)


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame
