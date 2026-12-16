class_name OfficeView
extends GameView
## The Office (owner, 2026-12-16): the director's desk, drawn top-down over the station area,
## in place of the old folder tabs. Every object on it is a control: the request rail across
## the top (the opening orders hang there while the checklist is open), the ledger (opens
## the money breakdown), the field reports (a folder per recent world; opens its record) and
## the filing cabinet in the right panel's slot (Documents, Worlds, Personnel, Artefacts and
## Log open their folder). Candidate files join the desk later. In a blackout the desk is
## on emergency light. Reads state only; opening something goes out as
## [signal folder_requested] or [signal record_requested], which the switcher follows.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Asks to show [param view_id] on [param section] (a drawer, a sub-tab or a Base mode).
signal folder_requested(view_id: StringName, section: StringName)
## Asks to open the location record of [param world_id].
signal record_requested(world_id: StringName)

## Seconds between two reads of the state while shown.
const POLL_SECONDS: float = 0.5
## Drawer to folder and section.
const DRAWER_TARGETS: Dictionary[StringName, Array] = {
	&"documents": [ViewSwitcher.ARCHIVE, &"documents"],
	&"worlds": [ViewSwitcher.ARCHIVE, &"worlds"],
	&"personnel": [ViewSwitcher.PERSONNEL, &"roster"],
	&"artefacts": [ViewSwitcher.ARCHIVE, &"artefacts"],
	&"log": [ViewSwitcher.ARCHIVE, &"log"],
}

var surface := DeskSurface.new()
var ledger := LedgerSheet.new()
var cabinet := FilingCabinet.new()
var orders := OpeningOrders.new()
var reports := FieldReports.new()

var _simulation: Simulation = null
var _poll: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for child: Control in [surface, orders, ledger, reports, cabinet]:
		add_child(child)
	ledger.pressed.connect(func() -> void: folder_requested.emit(ViewSwitcher.COMMAND, &""))
	cabinet.drawer_opened.connect(_on_drawer)
	orders.open_view.connect(folder_requested.emit)
	reports.record_requested.connect(record_requested.emit)
	resized.connect(_layout)
	_layout()


## Reads [param simulation] (after a start or a load).
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	refresh()


## Rereads everything on the desk from the state.
func refresh() -> void:
	if _simulation == null:
		return
	var state: GameState = _simulation.state
	surface.set_blackout(PowerAlarm.is_blackout(state))
	ledger.show_state(state)
	cabinet.show_state(state)
	orders.show_state(state)
	reports.show_state(state)


func get_default_focus() -> Control:
	return ledger


func get_title_key() -> StringName:
	return &"VIEW_OFFICE"


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_SECONDS
		refresh()


func _on_drawer(drawer: StringName) -> void:
	var target: Array = DRAWER_TARGETS[drawer]
	folder_requested.emit(target[0], target[1])


func _layout() -> void:
	var width: float = size.x
	ledger.position = DeskLayout.region(&"ledger", width).position - position
	ledger.size = DeskLayout.region(&"ledger", width).size
	var cabinet_rect: Rect2 = DeskLayout.region(&"cabinet", width)
	cabinet.position = cabinet_rect.position
	cabinet.size = cabinet_rect.size
	var field: Rect2 = DeskLayout.region(&"reports", width)
	reports.position = field.position
	reports.size = field.size
	var rail: Rect2 = DeskLayout.region(&"rail", width)
	orders.position = rail.position + Vector2(24, 22)
	orders.size = Vector2(330, 250)
