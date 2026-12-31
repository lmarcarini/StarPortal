extends Node
## Captures a team in trouble that opened its own Ring to call (the leader's words and the three
## answers with their costs) in the running game at 1920×1080, in English and Portuguese. Writes
## PNGs into CAPTURE_OUT (default build/trouble_call/). Not part of the game. Run under a display
## (xvfb-run) with --rendering-driver opengl3.
## Reference: docs/content/interface-rethink.md section 4 (A team in trouble calls)

const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
const WORLD: StringName = &"world_stillwater"

var _out: String = ""


func _ready() -> void:
	_out = OS.get_environment("CAPTURE_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://build/trouble_call/")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var shell: Node = (load(SHELL_SCENE) as PackedScene).instantiate()
	add_child(shell)
	# The dialogue screen covers the base, and a software renderer is slow with its 3D views.
	get_viewport().disable_3d = true
	for view: SubViewport in shell.find_children("*", "SubViewport", true, false):
		view.disable_3d = true
	await _until_lit()
	var state: GameState = SimClock.simulation.state
	var plan: ExpeditionState = _send(state)
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		await _call(state, plan)
		await _save("call_" + locale)
		ConversationRules.end_link(state, true)
		SimClock.simulation.submit(AdvanceConversationCommand.new())
		TeamContactRules.hang_up(state, plan)
		await _frames(6)
	get_tree().quit()


## Waits out the opening's fade from black.
func _until_lit() -> void:
	for second: int in 60:
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		image.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		if image.get_pixel(0, 0).v > 0.02:
			return


func _send(state: GameState) -> ExpeditionState:
	var leader := PersonState.new()
	leader.name = "Dr Iris Vale"
	leader.role = StartingStaff.MEDIC
	leader.skill = 3
	leader.appearance = AppearanceRules.roll_seeded("sheet-100", "military")
	state.staff.add_person(leader)
	var plan: ExpeditionState = state.expeditions.free_slot()
	var pick: TeamPick = TeamPick.create(leader.id, [])
	plan.depart(pick, WORLD, ExpeditionState.Purpose.ARCHAEOLOGICAL, state.clock.tick)
	plan.number = state.expeditions.take_number()
	TripPages.open(state, plan)
	return plan


## The team rings about a buried chamber, is let in, and its leader talks up to the answers.
func _call(state: GameState, plan: ExpeditionState) -> void:
	var leader: PersonState = state.staff.find_person(plan.leader_id)
	var cost: FieldEventDef.Setback = FieldEventDef.Setback.SERIOUS
	plan.trouble = HeldTrouble.create(&"buried_chamber", cost, leader)
	plan.trouble.chance = 5
	state.expeditions.caller_number = plan.number
	TeamContactRules.start_call(state, FieldTrouble.RING_CONVERSATION)
	SimClock.simulation.submit(AnswerIncomingCommand.new())
	for guard: int in 40:
		await _frames(1)
		var active: ActiveConversation = state.conversations.active
		if active == null or active.phase == ActiveConversation.Phase.CHOICE:
			return
		SimClock.simulation.submit(AdvanceConversationCommand.new())


func _save(shot: String) -> void:
	await get_tree().create_timer(3.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot + ".png"))
	print("saved ", shot)


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame
