class_name DeskBackdrop
extends Control
## The desk under a folder that is a view of its own (Documents, Personnel): the wood, the
## filing cabinet in the right panel's slot and the key back to the desk, exactly where the
## Office has them, so opening a drawer never leaves the room. It rereads the unread papers
## and the blackout while shown. Fills the window, like the Office. Reads state only.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## A drawer was opened, or &"" for the key back to the desk.
signal drawer_requested(drawer: StringName)

## Seconds between two reads of the state while shown.
const POLL_SECONDS: float = 0.5

var desk_key: RefKey = back_key("DeskKey")
var cabinet := FilingCabinet.new()
var surface := DeskSurface.new()

var _simulation: Simulation = null
var _poll: float = 0.0


func _init() -> void:
	name = &"DeskBackdrop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.has_rail = false
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for child: Control in [surface, cabinet, desk_key]:
		add_child(child)
	desk_key.pressed.connect(drawer_requested.emit.bind(&""))
	cabinet.drawer_opened.connect(drawer_requested.emit)
	resized.connect(_layout)


## The key back to the desk, named [param node_name], on its spot in the desk's top left
## corner ([constant DeskLayout.KEY]); the same on every folder, book and board.
static func back_key(node_name: String) -> RefKey:
	var key := RefKey.new()
	key.name = node_name
	key.label = "DESK_BACK"
	key.goes_back = true
	key.label_size = 20
	key.position = DeskLayout.KEY.position
	key.size = DeskLayout.KEY.size
	return key


## Reads [param simulation] (after a start or a load).
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	refresh()


## Rereads the unread papers and the blackout.
func refresh() -> void:
	if _simulation == null:
		return
	surface.set_blackout(PowerAlarm.is_blackout(_simulation.state))
	cabinet.show_state(_simulation.state)


## The open folder's rect on the desk, for a window [param width] wide.
static func folder(width: float) -> Rect2:
	var desk: Rect2 = DeskLayout.region(&"desk", width)
	var top: Vector2 = DeskLayout.FOLDER_INSET
	return Rect2(desk.position + top, desk.size - top - Vector2(top.x, 14))


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_SECONDS
		refresh()


func _layout() -> void:
	desk_key.position = DeskLayout.region(&"desk", size.x).position + DeskLayout.KEY.position
	var slot: Rect2 = DeskLayout.region(&"cabinet", size.x)
	cabinet.position = slot.position
	cabinet.size = slot.size
