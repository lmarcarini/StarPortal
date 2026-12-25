extends Node
## Captures the start of the Kindred story in the running game at 1920×1080: the footprints, one
## rubbing and the Laboratory's report in the Archive, then the Committee's call about the dead
## city. Writes PNGs into CAPTURE_OUT (default build/kindred/). Not part of the game. Run under a
## display (xvfb-run) with --rendering-driver opengl3.
## Reference: docs/content/first-contact.md section 3

const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
const PAPERS: Array[StringName] = [&"doc_footprints", &"doc_writing_harbour", &"doc_old_writing"]
const SETTLE_FRAMES: int = 6

var _out: String = ""


func _ready() -> void:
	_out = OS.get_environment("CAPTURE_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://build/kindred/")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var shell: Node = (load(SHELL_SCENE) as PackedScene).instantiate()
	add_child(shell)
	_stop_3d(shell)
	await _frames(SETTLE_FRAMES)
	var state: GameState = SimClock.simulation.state
	for paper: StringName in PAPERS:
		DeliverDocumentCommand.deliver(state, paper)
	shell.call(&"open_view", ViewSwitcher.ARCHIVE)
	var archive: ArchiveView = shell.find_children("*", "ArchiveView", true, false)[0]
	for paper: StringName in PAPERS:
		archive.open_document(paper)
		await _shoot(String(paper))
	for clue: StringName in KindredTrail.CLUES:
		state.flags[KindredTrail.clue_flag(clue)] = true
	ConversationRules.start(state, KindredTrail.CONVERSATION, &"phone", &"")
	await _until_node(state, &"l3")
	await _shoot("call")
	await _until_node(state, &"ask")
	await _shoot("call_answers")
	get_tree().quit()


## The papers and the call cover the base, so its 3D views are not drawn: a software renderer
## takes seconds a frame for them.
func _stop_3d(shell: Node) -> void:
	get_viewport().disable_3d = true
	for view: SubViewport in shell.find_children("*", "SubViewport", true, false):
		view.disable_3d = true


## Continues the open conversation until it stands at node [param node].
func _until_node(state: GameState, node: StringName) -> void:
	for guard: int in 40:
		await _frames(1)
		var active: ActiveConversation = state.conversations.active
		if active == null or active.node == node:
			return
		SimClock.simulation.submit(AdvanceConversationCommand.new())


func _shoot(shot: String) -> void:
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot + ".png"))
	print("saved ", shot)


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame
